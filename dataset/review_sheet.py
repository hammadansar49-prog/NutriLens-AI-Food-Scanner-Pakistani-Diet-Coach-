"""Contact sheets for checking the photos by eye.

Writes review/<label>_<n>.jpg: numbered grids of the photos in raw/<label>,
so photos that do not show the dish can be found and deleted.

Usage: python review_sheet.py [label ...]
"""

import sys
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent
CELL, COLS, ROWS = 160, 8, 6


def main():
    labels = sys.argv[1:] or [d.name for d in (ROOT / "raw").iterdir() if d.is_dir()]
    out = ROOT / "review"
    out.mkdir(exist_ok=True)
    for label in labels:
        files = sorted(f for f in (ROOT / "raw" / label).iterdir() if not f.name.startswith("."))
        per = COLS * ROWS
        for n in range(0, len(files), per):
            sheet = Image.new("RGB", (COLS * CELL, ROWS * CELL), "white")
            draw = ImageDraw.Draw(sheet)
            for i, f in enumerate(files[n:n + per]):
                try:
                    im = Image.open(f).convert("RGB")
                    im.thumbnail((CELL - 4, CELL - 18))
                except Exception:
                    continue
                x, y = (i % COLS) * CELL, (i // COLS) * CELL
                sheet.paste(im, (x + 2, y + 16))
                draw.rectangle([x, y, x + 30, y + 14], fill="black")
                draw.text((x + 3, y + 2), str(n + i), fill="yellow")
            sheet.save(out / f"{label}_{n // per}.jpg", quality=85)
        print(label, len(files))


if __name__ == "__main__":
    main()
