"""Add nihari, karahi and aloo gosht to the training features (FR-05, Table 3.13).

Training photos: SmartFoodAnalyzer dataset (Kaggle alishba7800/smf-dataset, the data
of Nutrients 2026, 18, 3173; academic use, no licence is stated) in
../dataset/external/smf. Most of its files are turned, blurred or flipped copies of
fewer photos, so copies are grouped by feature similarity and a group is never
split between training, validation and test.

Check photos: openly licensed photos from Wikimedia Commons, looked at one by one, in
../dataset/external/commons_test. They are real photos by many people, so they say more
about the app than the test photos of the dataset above.

    python extra_dishes.py features   # after train_large.py features efficientnetb0
    python train_large.py train efficientnetb0 classes_pk.txt
    python extra_dishes.py check      # train on 2/3 of the check photos, test on the other 1/3, three times
    python extra_dishes.py finish     # the app's model: a last training step with all check photos

Output: features/efficientnetb0/{train,val,test}-smf.npz and commons_check.npz,
model/nutrilens.keras, model/labels.txt, model/metrics.json
"""

import json
import random
import sys

import numpy as np
import tensorflow as tf

from train_large import DATA, FEAT, OUT, ROOT, SEED, backbone, decode, labels, load

SMF = DATA / "external" / "smf"
COMMONS = DATA / "external" / "commons_test"
FOLDERS = {"nihari": "nihari", "chicken_karahi": "karahi", "beef_mutton_karahi": "karahi", "aloo_gosht": "aloo_gosht"}
# Files that do not show the dish (aloo paratha, spice boxes, raw meat); their copies go too.
WRONG = {
    'aloo_gosht/aloo_gosht_18.jpg',
    'aloo_gosht/aug_0_4859.jpg',
    'aloo_gosht/aug_0_5077.jpg',
    'aloo_gosht/aug_0_7749.jpg',
    'aloo_gosht/aug_blur_aloo_gosht_18.jpg',
    'aloo_gosht/aug_noisy_aloo_gosht_18.jpg',
    'nihari/nihari_228.jpg',
    'nihari/nihari_269.jpg',
    'beef_mutton_karahi/beef_mutton_karahi_252.jpg',
}
SAME = 0.75  # cosine similarity above which two files are taken as the same photo
# Commons photos that show the dish, one per photographed plate (numbers in the file names).
GOOD = {
    "nihari": [1, 13, 14, 15, 16, 17, 19, 22, 23, 25, 26, 27, 28, 3, 34, 35, 36, 38, 4, 7, 9],
    "karahi": [10, 11, 12, 13, 17, 18, 19, 2, 20, 21, 22, 4, 5],
    "aloo_gosht": [1, 2, 3, 9],
}


def unit(x):
    return x / np.linalg.norm(x, axis=1, keepdims=True)


def embed(model, files):
    """Features of each photo and of its mirror image; saved, so new files are added only."""
    cache = FEAT / "efficientnetb0" / "smf_cache.npz"
    have = dict(np.load(cache)) if cache.exists() else {}
    todo = [f for f in files if f"{f.parent.name}/{f.name}" not in have]
    for i in range(0, len(todo), 32):
        part = np.stack([decode(f) for f in todo[i:i + 32]]).astype("float32")
        a, b = model.predict_on_batch(part), model.predict_on_batch(part[:, :, ::-1])
        for f, x, y in zip(todo[i:i + 32], a, b):
            have[f"{f.parent.name}/{f.name}"] = np.stack([x, y])
    np.savez(cache, **have)
    return np.stack([have[f"{f.parent.name}/{f.name}"] for f in files])


def groups(x):
    """Group number per file: files joined by a chain of similar pairs are one photo."""
    a, b = unit(x[:, 0]), unit(x[:, 1])
    near = np.maximum(a @ a.T, a @ b.T) > SAME
    g = np.full(len(x), -1)
    for i in range(len(x)):
        if g[i] < 0:
            stack = [i]
            g[i] = i
            while stack:
                for j in np.flatnonzero(near[stack.pop()] & (g < 0)):
                    g[j] = i
                    stack.append(j)
    return g


def features():
    _, names = labels()
    d = FEAT / "efficientnetb0"
    model = backbone("efficientnetb0")
    check = [(f, l) for l, ids in GOOD.items() for f in (COMMONS / l / f"commons_-{i}.jpg" for i in ids)]
    xc = model.predict(np.stack([decode(f) for f, _ in check]).astype("float32"), verbose=0)
    np.savez(d / "commons_check.npz", x=xc, y=np.array([names.index(l) for _, l in check]))

    files = [f for folder in FOLDERS for f in sorted((SMF / folder).iterdir())]
    y = np.array([names.index(FOLDERS[f.parent.name]) for f in files])
    x = embed(model, files)
    seen = np.maximum(unit(x[:, 0]) @ unit(xc).T, unit(x[:, 1]) @ unit(xc).T).max(1) > SAME
    g = groups(x)
    seen |= np.array([f"{f.parent.name}/{f.name}" in WRONG for f in files])
    seen |= np.isin(g, g[seen])  # every copy of a photo that is also a check photo is left out
    print(len(files), "files,", seen.sum(), "left out: check photos or not the dish")

    split = np.full(len(files), "train", dtype=object)
    rng = random.Random(SEED)
    for l in sorted(set(FOLDERS.values())):
        ids = sorted(set(g[(y == names.index(l)) & ~seen]))
        rng.shuffle(ids)
        n = max(2, round(len(ids) * 0.15))
        split[np.isin(g, ids[:n])] = "test"
        split[np.isin(g, ids[n:2 * n])] = "val"
        print(l, "different photos:", len(ids), "test", n, "val", n)
    split[seen] = "out"
    for s in ("train", "val", "test"):
        m = np.flatnonzero(split == s)
        if s != "train":  # one file per photo, so copies do not count twice
            m = np.array([i for i in m if i == m[g[m] == g[i]][0]])
        np.savez(d / f"{s}-smf.npz", x=x[m, 0].astype(np.float16), y=y[m].astype(np.int16))
        print(s, len(m), "files")


def data():
    """The app's dishes, and training, test and check features with their numbers in that list."""
    _, names = labels()
    wanted = (ROOT / "classes_pk.txt").read_text(encoding="utf-8").split()
    new = np.array([wanted.index(l) if l in wanted else -1 for l in names])
    d = FEAT / "efficientnetb0"
    c = np.load(d / "commons_check.npz")
    out = []
    for x, y in (load(d, "train"), load(d, "test"), (c["x"], c["y"])):
        m = new[y] >= 0
        out.append((x[m], new[y[m]]))
    return wanted, out


def last_step(train, extra, n):
    """Three more rounds at a low learning rate, with the few real photos repeated 20 times."""
    model = tf.keras.models.load_model(OUT / "nutrilens-efficientnetb0-classes_pk.keras")
    head = model.layers[-1]
    weight = np.minimum(len(train[1]) / (n * np.maximum(np.bincount(train[1], minlength=n), 1)), 20)
    x = np.concatenate([train[0], np.repeat(extra[0], 20, 0)])
    y = np.concatenate([train[1], np.repeat(extra[1], 20)])
    tf.keras.utils.set_random_seed(1)
    # The average of the weights over the step is kept; it did best on the validation photos.
    head.compile(tf.keras.optimizers.Adam(3e-4, use_ema=True, ema_momentum=0.995),
                 loss=tf.keras.losses.CategoricalCrossentropy(label_smoothing=0.1))
    head.fit(x, tf.one_hot(y, n), sample_weight=weight[y], epochs=3, batch_size=512, verbose=0)
    return model, head


def top3(head, x):
    return np.argsort(-head.predict(x, batch_size=2048, verbose=0), 1)[:, :3]


def check():
    wanted, (train, _, (x, y)) = data()
    rng, part, best = np.random.default_rng(SEED), np.empty(len(y), int), np.empty((len(y), 3), int)
    for k in sorted(set(y)):
        i = np.flatnonzero(y == k)
        rng.shuffle(i)
        part[i] = np.arange(len(i)) % 3
    for p in range(3):
        m = part == p
        best[m] = top3(last_step(train, (x[~m], y[~m]), len(wanted))[1], x[m])
    result = {wanted[k]: {"photos": int((y == k).sum()), "correct": int((best[y == k, 0] == k).sum()),
                          "in_top3": int((best[y == k] == k).any(1).sum())} for k in sorted(set(y))}
    (OUT / "metrics-real-photos.json").write_text(json.dumps(result, indent=2), encoding="utf-8")
    print(result)


def finish():
    wanted, (train, (x, y), extra) = data()
    model, head = last_step(train, extra, len(wanted))
    best = top3(head, x)
    m = json.loads((OUT / "metrics-efficientnetb0-classes_pk.json").read_text(encoding="utf-8"))
    m["model"] += ", last step with real photos of nihari, karahi and aloo gosht (extra_dishes.py)"
    m["dataset"] += " + SmartFoodAnalyzer (Kaggle, academic use) + Wikimedia Commons (open licences)"
    m["train_images"] += len(extra[1])
    m.pop("val_accuracy")  # measured before the last step
    m["test_accuracy"] = round(float((best[:, 0] == y).mean()), 3)
    m["test_top3_accuracy"] = round(float((best == y[:, None]).any(1).mean()), 3)
    for i, l in enumerate(wanted):
        m["per_class"][l]["photos_train"] += int((extra[1] == i).sum())
        m["per_class"][l]["accuracy"] = round(float((best[y == i, 0] == i).mean()), 3)
    model.save(OUT / "nutrilens.keras")
    (OUT / "labels.txt").write_text("\n".join(wanted) + "\n", encoding="utf-8")
    (OUT / "metrics.json").write_text(json.dumps(m, indent=2), encoding="utf-8")
    print({k: v for k, v in m.items() if k != "per_class"})
    print({l: v["accuracy"] for l, v in m["per_class"].items()})


if __name__ == "__main__":
    {"features": features, "check": check, "finish": finish}[sys.argv[1]]()
