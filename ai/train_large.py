"""Train the NutriLens food recognition CNN on the large dataset (FR-05).

Data: Food121-224 (Hugging Face, ItsNotRohit/Food121-224, MIT licence, 121,000
photos: Food-101 plus Indian/Pakistani dishes) in ../dataset/external/food121,
Khana (khana.omkar.xyz, 131,819 photos of 80 Indian dishes, for research and
education) in ../dataset/external/khana, and our own photos in
../dataset/processed (adds paratha and nihari).

Method (CNN with transfer learning, Table 3.15): the ImageNet base
(MobileNetV2 or EfficientNetB0) is frozen. Each photo goes through it once and
its feature vector is saved, then the classifier head is trained on those
vectors. Fine-tuning the base is left out: this laptop has no GPU.

    python train_large.py features mobilenetv2   # slow step, resumes if stopped
    python train_large.py train mobilenetv2      # head, final model, test metrics

Output: model/nutrilens.keras, model/labels.txt, model/metrics.json
"""

import io
import json
import random
import sys
import time
from pathlib import Path

import numpy as np
import pyarrow.parquet as pq
import tensorflow as tf
from PIL import Image

ROOT = Path(__file__).resolve().parent
DATA = ROOT.parent / "dataset"
EXT = DATA / "external" / "food121" / "data"
FEAT = ROOT / "features"
OUT = ROOT / "model"
SIZE = 224
SEED = 42
# Names in Food121 that are the same dish as our app's labels.
RENAME = {"dal": "daal", "chapati": "roti"}
KHANA = DATA / "external" / "khana" / "khana"
# Khana folder names that are the same dish as an existing label.
KHANA_RENAME = {"chapati": "roti", "aloo paratha": "paratha", "garlic naan": "naan", "vada pav": "vadapav",
                "steamed momo": "momos", "onion pakoda": "pakoda", "masala dosa": "dosa",
                "margherita pizza": "pizza", "pepperoni pizza": "pizza", "chicken pizza": "pizza",
                "paneer pizza": "pizza"}


def khana_label(folder):
    return KHANA_RENAME.get(folder, folder.replace(" ", "_"))


def backbone(name):
    if name == "mobilenetv2":
        base = tf.keras.applications.MobileNetV2(input_shape=(SIZE, SIZE, 3), include_top=False, weights="imagenet")
        prep = tf.keras.applications.mobilenet_v2.preprocess_input
    elif name == "efficientnetb0":
        base = tf.keras.applications.EfficientNetB0(input_shape=(SIZE, SIZE, 3), include_top=False, weights="imagenet")
        prep = lambda x: x  # EfficientNet scales the pixels itself
    else:
        raise SystemExit("backbone must be mobilenetv2 or efficientnetb0")
    base.trainable = False
    inp = tf.keras.Input((SIZE, SIZE, 3))
    x = base(prep(inp), training=False)
    x = tf.keras.layers.GlobalAveragePooling2D()(x)
    return tf.keras.Model(inp, x)


def labels():
    names = (DATA / "external" / "food121" / "class_names.txt").read_text(encoding="utf-8").split()
    ours = [l.strip() for l in (DATA / "labels.txt").read_text(encoding="utf-8").splitlines() if l.strip()]
    out = [RENAME.get(n, n) for n in names]
    out += [l for l in ours if l not in out]
    if KHANA.is_dir():  # appended last, so the earlier label numbers stay the same
        out += sorted({khana_label(d.name) for d in KHANA.iterdir() if d.is_dir()} - set(out))
    out += [l for l in ("karahi", "aloo_gosht") if l not in out]  # extra_dishes.py
    return names, out


def own_photos(all_labels):
    """Our photos, split 80/10/10 per class with a fixed seed."""
    rng = random.Random(SEED)
    split = {"train": [], "val": [], "test": []}
    # Our few nihari photos are among the check photos of extra_dishes.py, so they are not used here.
    for label in (l for l in all_labels if l != "nihari" and (DATA / "processed" / l).is_dir()):
        files = sorted((DATA / "processed" / label).glob("*.jpg"))
        rng.shuffle(files)
        n = len(files)
        n_test, n_val = max(1, round(n * 0.1)), max(1, round(n * 0.1))
        y = all_labels.index(label)
        split["test"] += [(f.read_bytes(), y) for f in files[:n_test]]
        split["val"] += [(f.read_bytes(), y) for f in files[n_test:n_test + n_val]]
        split["train"] += [(f.read_bytes(), y) for f in files[n_test + n_val:]]
    return split


def khana_photos(all_labels):
    """Khana photos (500 x 500), split 80/10/10 per folder with a fixed seed."""
    rng = random.Random(SEED)
    split = {"train": [], "val": [], "test": []}
    for d in sorted(p for p in KHANA.iterdir() if p.is_dir()):
        files = sorted(f for f in d.iterdir() if f.is_file() and not f.name.startswith("."))
        rng.shuffle(files)
        n = len(files) // 10
        y = all_labels.index(khana_label(d.name))
        split["test"] += [(f, y) for f in files[:n]]
        split["val"] += [(f, y) for f in files[n:2 * n]]
        split["train"] += [(f, y) for f in files[2 * n:]]
    return split


def decode(data):
    if isinstance(data, Path):
        data = data.read_bytes()
    return np.asarray(Image.open(io.BytesIO(data)).convert("RGB").resize((SIZE, SIZE)), dtype=np.uint8)


def embed(model, items, path):
    if path.exists():
        print("have", path.name, flush=True)
        return
    t, xs, ys, bad = time.time(), [], [], 0
    for i in range(0, len(items), 64):
        imgs = []
        for d, y in items[i:i + 64]:
            try:
                imgs.append(decode(d))
                ys.append(y)
            except Exception:  # a broken or non-image file is left out
                bad += 1
        if imgs:
            xs.append(model.predict_on_batch(np.stack(imgs).astype("float32")).astype(np.float16))
        if i % 1280 == 0:
            done = i + 64
            print(f"{path.name}: {done}/{len(items)} ({done / (time.time() - t):.1f} photos/s)", flush=True)
    print(f"{path.name}: done, {bad} unreadable files left out", flush=True)
    np.savez(path, x=np.concatenate(xs), y=np.array(ys, np.int16))


def features(name):
    names, all_labels = labels()
    remap = [all_labels.index(RENAME.get(n, n)) for n in names]
    d = FEAT / name
    d.mkdir(parents=True, exist_ok=True)
    model = backbone(name)
    rng = random.Random(SEED)
    for f in sorted(EXT.glob("*.parquet")):
        split = "test" if f.name.startswith("test") else "train"
        t = pq.read_table(f)
        imgs, ys = t.column("image").to_pylist(), t.column("label").to_pylist()
        items = [(im["bytes"], remap[y]) for im, y in zip(imgs, ys)]
        del t, imgs
        if split == "train":  # 10% of each training file becomes validation
            rng.shuffle(items)
            n_val = len(items) // 10
            embed(model, items[:n_val], d / f"val-{f.stem}.npz")
            embed(model, items[n_val:], d / f"train-{f.stem}.npz")
        else:
            embed(model, items, d / f"test-{f.stem}.npz")
    for split, items in own_photos(all_labels).items():
        embed(model, items, d / f"{split}-own.npz")
    if KHANA.is_dir():
        for split, items in khana_photos(all_labels).items():
            for j in range(0, len(items), 20000):  # parts, so a stopped run resumes
                embed(model, items[j:j + 20000], d / f"{split}-khana-{j // 20000}.npz")


def load(d, split):
    parts = [np.load(p) for p in sorted(d.glob(f"{split}-*.npz"))]
    return np.concatenate([p["x"] for p in parts]).astype("float32"), np.concatenate([p["y"] for p in parts]).astype("int64")


def subset(x, y, keep):
    """Only the photos of the kept dishes, renumbered 0..len(keep)-1."""
    new = np.full(y.max() + 1, -1)
    new[keep] = np.arange(len(keep))
    m = new[y] >= 0
    return x[m], new[y[m]]


def train(name, classes=None):
    _, all_labels = labels()
    d = FEAT / name
    (xt, yt), (xv, yv), (xs, ys) = load(d, "train"), load(d, "val"), load(d, "test")
    if classes:  # e.g. classes_pk.txt: only the dishes the app is for
        wanted = (ROOT / classes).read_text(encoding="utf-8").split()
        keep = np.array([all_labels.index(l) for l in wanted])
        (xt, yt), (xv, yv), (xs, ys) = subset(xt, yt, keep), subset(xv, yv, keep), subset(xs, ys, keep)
        all_labels = wanted
    n = len(all_labels)
    counts = np.bincount(yt, minlength=n)
    # Classes with few photos (our paratha and nihari) count more, so they are not ignored.
    weights = {i: float(min(len(yt) / (n * max(c, 1)), 20.0)) for i, c in enumerate(counts)}

    tf.keras.utils.set_random_seed(SEED)
    head = tf.keras.Sequential([
        tf.keras.Input((xt.shape[1],)),
        tf.keras.layers.Dropout(0.2),
        tf.keras.layers.Dense(1024, activation="relu"),
        tf.keras.layers.Dropout(0.5),
        tf.keras.layers.Dense(n, activation="softmax"),
    ])
    # Label smoothing (0.1): the model is less over-sure, so its confidence score means more (FR-06).
    head.compile(tf.keras.optimizers.Adam(1e-3), loss=tf.keras.losses.CategoricalCrossentropy(label_smoothing=0.1),
                 metrics=["accuracy"])
    stop = tf.keras.callbacks.EarlyStopping(patience=4, restore_best_weights=True, monitor="val_accuracy")
    head.fit(xt, tf.one_hot(yt, n), validation_data=(xv, tf.one_hot(yv, n)), epochs=40, batch_size=256,
             class_weight=weights, callbacks=[stop], verbose=2)

    probs = head.predict(xs, batch_size=1024, verbose=0)
    top3 = np.argsort(probs, 1)[:, ::-1][:, :3]
    pred = top3[:, 0]
    per_class = {}
    for i, l in enumerate(all_labels):
        m = ys == i
        per_class[l] = {"photos_train": int(counts[i]), "photos_test": int(m.sum()),
                        "accuracy": round(float((pred[m] == i).mean()), 3) if m.any() else None}
    metrics = {
        "model": f"{name} transfer learning (frozen ImageNet base, trained classifier head)",
        "dataset": "Food121-224 (Hugging Face, MIT) + Khana (research and education use) + own Pakistani photos",
        "classes": n, "train_images": int(len(yt)), "val_images": int(len(yv)), "test_images": int(len(ys)),
        "val_accuracy": round(float(max(head.history.history["val_accuracy"])), 3),
        "test_accuracy": round(float((pred == ys).mean()), 3),
        "test_top3_accuracy": round(float((top3 == ys[:, None]).any(1).mean()), 3),
        "per_class": per_class,
    }

    base = backbone(name)
    full = tf.keras.Model(base.input, head(base.output))
    OUT.mkdir(exist_ok=True)
    tag = name + ("-" + Path(classes).stem if classes else "")
    full.save(OUT / f"nutrilens-{tag}.keras")
    (OUT / f"metrics-{tag}.json").write_text(json.dumps(metrics, indent=2), encoding="utf-8")
    (OUT / f"labels-{tag}.txt").write_text("\n".join(all_labels) + "\n", encoding="utf-8")
    print(json.dumps({k: v for k, v in metrics.items() if k != "per_class"}, indent=2))
    for l in ("biryani", "daal", "roti", "naan", "paratha", "nihari", "samosa", "chicken_curry"):
        print(l, per_class.get(l))


if __name__ == "__main__":
    {"features": features, "train": train}[sys.argv[1]](*sys.argv[2:])
