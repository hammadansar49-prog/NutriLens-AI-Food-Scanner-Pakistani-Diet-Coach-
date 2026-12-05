"""Train the NutriLens food recognition CNN (FR-05).

Transfer learning on MobileNetV2 (Section 2, Table 3.15): the ImageNet base is
frozen while a new classifier head learns the Pakistani dishes, then the top of
the base is fine-tuned with a small learning rate.

Input:  ../dataset/processed/<label>/*.jpg  (224 x 224, made by preprocess.py)
Output: model/nutrilens.keras, model/labels.txt, model/metrics.json
"""

import json
import random
from pathlib import Path

import numpy as np
import tensorflow as tf

ROOT = Path(__file__).resolve().parent
DATA = ROOT.parent / "dataset"
OUT = ROOT / "model"
SIZE = 224
SEED = 42


def load():
    labels = [l.strip() for l in (DATA / "labels.txt").read_text(encoding="utf-8").splitlines() if l.strip()]
    train, val = [], []
    rng = random.Random(SEED)
    for i, label in enumerate(labels):
        files = sorted((DATA / "processed" / label).glob("*.jpg"))
        rng.shuffle(files)
        n_val = max(1, round(len(files) * 0.2))
        val += [(str(f), i) for f in files[:n_val]]
        train += [(str(f), i) for f in files[n_val:]]
    return labels, train, val


def dataset(items, training, weights=None):
    paths = [p for p, _ in items]
    ys = [y for _, y in items]
    ds = tf.data.Dataset.from_tensor_slices((paths, ys))
    if training:
        ds = ds.shuffle(len(items), seed=SEED)

    table = tf.constant([weights[i] for i in range(len(weights))] if weights else [1.0], tf.float32)

    def read(path, y):
        img = tf.image.decode_jpeg(tf.io.read_file(path), channels=3)
        img = tf.image.resize(img, (SIZE, SIZE))
        if weights:
            return img, y, tf.gather(table, y)
        return img, y

    return ds.map(read).batch(16).prefetch(tf.data.AUTOTUNE)


def build(n):
    augment = tf.keras.Sequential([
        tf.keras.layers.RandomFlip("horizontal"),
        tf.keras.layers.RandomRotation(0.08),
        tf.keras.layers.RandomZoom(0.15),
        tf.keras.layers.RandomContrast(0.15),
    ])
    base = tf.keras.applications.MobileNetV2(input_shape=(SIZE, SIZE, 3), include_top=False, weights="imagenet")
    base.trainable = False
    inp = tf.keras.Input((SIZE, SIZE, 3))
    x = augment(inp)
    x = tf.keras.applications.mobilenet_v2.preprocess_input(x)
    x = base(x, training=False)
    x = tf.keras.layers.GlobalAveragePooling2D()(x)
    x = tf.keras.layers.Dropout(0.3)(x)
    out = tf.keras.layers.Dense(n, activation="softmax")(x)
    return tf.keras.Model(inp, out), base


def main():
    tf.keras.utils.set_random_seed(SEED)
    labels, train, val = load()
    counts = np.bincount([y for _, y in train], minlength=len(labels))
    # Classes with fewer photos (e.g. nihari) count more, so they are not ignored (sample weights).
    weights = {i: float(len(train) / (len(labels) * max(c, 1))) for i, c in enumerate(counts)}
    tr, va = dataset(train, True, weights), dataset(val, False)
    model, base = build(len(labels))
    stop = tf.keras.callbacks.EarlyStopping(patience=5, restore_best_weights=True, monitor="val_accuracy")

    model.compile(tf.keras.optimizers.Adam(1e-3), loss="sparse_categorical_crossentropy", metrics=["accuracy"])
    model.fit(tr, validation_data=va, epochs=25, callbacks=[stop], verbose=2)

    base.trainable = True
    for layer in base.layers[:-30]:
        layer.trainable = False
    model.compile(tf.keras.optimizers.Adam(1e-5), loss="sparse_categorical_crossentropy", metrics=["accuracy"])
    model.fit(tr, validation_data=va, epochs=15, callbacks=[stop], verbose=2)

    probs = model.predict(va, verbose=0)
    pred = probs.argmax(1)
    true = np.array([y for _, y in val])
    confusion = np.zeros((len(labels), len(labels)), int)
    for t, p in zip(true, pred):
        confusion[t, p] += 1
    per_class = {l: {"photos_train": int(counts[i]), "photos_val": int(confusion[i].sum()),
                     "accuracy": round(float(confusion[i, i] / max(confusion[i].sum(), 1)), 3)}
                 for i, l in enumerate(labels)}
    metrics = {"model": "MobileNetV2 transfer learning", "val_accuracy": round(float((pred == true).mean()), 3),
               "val_images": len(val), "train_images": len(train), "per_class": per_class,
               "confusion_matrix": {"labels": labels, "rows_true_cols_predicted": confusion.tolist()}}

    OUT.mkdir(exist_ok=True)
    model.save(OUT / "nutrilens.keras")
    (OUT / "labels.txt").write_text("\n".join(labels) + "\n", encoding="utf-8")
    (OUT / "metrics.json").write_text(json.dumps(metrics, indent=2), encoding="utf-8")
    print(json.dumps({k: metrics[k] for k in ("val_accuracy", "val_images", "per_class")}, indent=2))


if __name__ == "__main__":
    main()
