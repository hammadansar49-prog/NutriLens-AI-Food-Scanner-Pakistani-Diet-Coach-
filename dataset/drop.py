"""Deletes photos found wrong in the review sheets, with their credit rows.

Usage: python drop.py <label> <index> [index ...]   (indexes as numbered by review_sheet.py)
"""

import csv
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent
label, idx = sys.argv[1], {int(i) for i in sys.argv[2:]}
files = sorted(f for f in (ROOT / "raw" / label).iterdir() if not f.name.startswith("."))
gone = {f"{label}/{files[i].name}" for i in idx}
for i in idx:
    files[i].unlink()
path = ROOT / "photo_credits.csv"
with path.open(encoding="utf-8", newline="") as f:
    rows = [r for r in csv.DictReader(f) if r["file"] not in gone]
with path.open("w", encoding="utf-8", newline="") as f:
    w = csv.DictWriter(f, fieldnames=["file", "title", "author", "license", "source"])
    w.writeheader()
    w.writerows(rows)
print(f"{label}: removed {len(gone)}, left {len(files) - len(gone)}")
