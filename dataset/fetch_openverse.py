"""Collect more openly licensed food photos from Openverse.

For each label in labels.txt, searches Openverse with the queries below and
saves new photos to raw/<label>/openverse_<id>.jpg, adding title, author,
license and source to photo_credits.csv. Only licenses that allow reuse
(CC0, PDM, CC BY, CC BY-SA) are kept. Photos already in photo_credits.csv
are skipped, so the script can be run again.

Every downloaded photo is checked by eye afterwards, and photos that do not
show the dish are deleted before preprocess.py runs (see review_sheet.py).

Usage: python fetch_openverse.py [max_per_label]
"""

import csv
import io
import json
import sys
import threading
import time
from concurrent.futures import ThreadPoolExecutor
import urllib.parse
import urllib.request
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent
API = "https://api.openverse.org/v1/images/"
LICENSES = "cc0,pdm,by,by-sa"
QUERIES = {
    "biryani": ["chicken biryani", "biryani rice", "mutton biryani", "biryani plate", "hyderabadi biryani", "beef biryani"],
    "daal": ["dal tadka", "dal curry", "lentil curry", "dal fry", "chana dal", "masoor dal", "moong dal", "dal makhani"],
    "roti": ["chapati", "phulka", "chapati bread", "tandoori roti", "tawa roti", "whole wheat chapati", "chapatti"],
    "naan": ["naan", "naan bread", "butter naan", "garlic naan"],
    "paratha": ["paratha", "aloo paratha", "lachha paratha", "parantha"],
    "nihari": ["nihari", "nalli nihari", "beef nihari", "nihari pakistan"],
}
HEADERS = {"User-Agent": "NutriLensDataset/1.0 (final year project dataset)"}


def get(url, timeout=30):
    req = urllib.request.Request(url, headers=HEADERS)
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return r.read()


LOCK = threading.Lock()


def save(label, r, credits_path):
    """Downloads one photo and writes its credit at once."""
    try:
        img = Image.open(io.BytesIO(get(r.get("thumbnail") or r["url"], timeout=40))).convert("RGB")
        if min(img.size) < 150:
            return False
        name = f"openverse_{r['id']}.jpg"
        img.save(ROOT / "raw" / label / name, quality=92)
    except Exception:
        return False
    row = {
        "file": f"{label}/{name}",
        "title": r.get("title") or "",
        "author": r.get("creator") or "",
        "license": f"{r.get('license', '')} {r.get('license_version') or ''}".strip(),
        "source": r.get("foreign_landing_url") or r.get("url"),
    }
    with LOCK, credits_path.open("a", encoding="utf-8", newline="") as f:
        csv.DictWriter(f, fieldnames=list(row)).writerow(row)
    return True


def main():
    limit = int(sys.argv[1]) if len(sys.argv) > 1 else 120
    credits_path = ROOT / "photo_credits.csv"
    with credits_path.open(encoding="utf-8", newline="") as f:
        credited = {row["file"] for row in csv.DictReader(f)}
    # A photo without a credit row (from a stopped run) is removed.
    for f in (ROOT / "raw").glob("*/*"):
        if not f.name.startswith(".") and f"{f.parent.name}/{f.name}" not in credited:
            f.unlink()
    seen = {c.split("openverse_")[-1].rsplit(".", 1)[0] for c in credited}
    pool = ThreadPoolExecutor(8)
    for label, queries in QUERIES.items():
        (ROOT / "raw" / label).mkdir(parents=True, exist_ok=True)
        have = len([f for f in (ROOT / "raw" / label).iterdir() if not f.name.startswith(".")])
        for q in queries:
            for page in range(1, 13):
                if have >= limit:
                    break
                params = urllib.parse.urlencode({"q": q, "license": LICENSES, "page_size": 20, "page": page, "mature": "false"})
                try:
                    data = json.loads(get(f"{API}?{params}"))
                except Exception as e:
                    print(f"  search stopped ({q} p{page}): {e}", flush=True)
                    break
                fresh = [r for r in data.get("results", []) if r["id"] not in seen][: limit - have]
                if not data.get("results"):
                    break
                seen.update(r["id"] for r in fresh)
                have += sum(pool.map(lambda r: save(label, r, credits_path), fresh))
        print(f"{label}: {have} photos", flush=True)


if __name__ == "__main__":
    main()
