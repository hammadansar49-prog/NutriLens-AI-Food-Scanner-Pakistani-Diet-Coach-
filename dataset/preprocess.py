"""Pre-process the labeled food photos.

Input:  raw/<label>/*.jpg|jpeg|png   (one folder per label in labels.txt)
Output: processed/<label>/*.jpg      (224 x 224 RGB, the MobileNetV2 input size)
        manifest.csv                 (file, label, source)
"""

import csv
import sys
from pathlib import Path

import tensorflow as tf

ROOT = Path(__file__).resolve().parent
SIZE = 224
EXTENSIONS = {".jpg", ".jpeg", ".png"}


def main():
    labels = [l.strip() for l in (ROOT / "labels.txt").read_text(encoding="utf-8").splitlines() if l.strip()]
    raw = ROOT / "raw"
    unknown = sorted(d.name for d in raw.iterdir() if d.is_dir() and d.name not in labels) if raw.is_dir() else []
    if unknown:
        sys.exit(f"Folders that are not in labels.txt: {', '.join(unknown)}")

    rows, rejected = [], []
    for label in labels:
        out = ROOT / "processed" / label
        out.mkdir(parents=True, exist_ok=True)
        folder = raw / label
        photos = sorted(p for p in folder.iterdir() if p.suffix.lower() in EXTENSIONS) if folder.is_dir() else []
        count = 0
        for photo in photos:
            try:
                image = tf.io.decode_image(photo.read_bytes(), channels=3, expand_animations=False)
            except tf.errors.InvalidArgumentError:
                rejected.append(photo)
                continue
            # Center crop to a square, then resize.
            side = min(image.shape[0], image.shape[1])
            image = tf.image.resize_with_crop_or_pad(image, side, side)
            image = tf.image.resize(image, (SIZE, SIZE), method="area")
            target = out / f"{label}_{count:05d}.jpg"
            target.write_bytes(tf.io.encode_jpeg(tf.cast(tf.round(image), tf.uint8), quality=95).numpy())
            rows.append((target.relative_to(ROOT).as_posix(), label, photo.relative_to(ROOT).as_posix()))
            count += 1
        print(f"{label}: {count} photos")

    with open(ROOT / "manifest.csv", "w", newline="", encoding="utf-8") as f:
        csv.writer(f).writerows([("file", "label", "source"), *rows])
    for photo in rejected:
        print(f"rejected (not a readable image): {photo.relative_to(ROOT)}")
    print(f"total: {len(rows)}, rejected: {len(rejected)}")


if __name__ == "__main__":
    main()
