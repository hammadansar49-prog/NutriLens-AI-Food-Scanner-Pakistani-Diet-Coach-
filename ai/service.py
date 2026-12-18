"""NutriLens recognition service (UC-05).

The backend posts the food photo (JPEG or PNG bytes) to POST /recognize.
The service pre-processes it, classifies it with the trained CNN and answers
with the predicted label and confidence score, plus the next best guesses:

    {"label": "biryani", "confidence": 0.93, "top": [{"label": ..., "confidence": ...}, ...]}

Run: python service.py   (listens on 127.0.0.1:5000; only the backend calls it)
"""

import io
import json
import os
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

import numpy as np
import tensorflow as tf
from PIL import Image

ROOT = Path(__file__).resolve().parent
MODEL = tf.keras.models.load_model(ROOT / "model" / "nutrilens.keras")
LABELS = (ROOT / "model" / "labels.txt").read_text(encoding="utf-8").split()
SIZE = 224
MAX_BYTES = 10 * 1024 * 1024


def classify(data):
    img = Image.open(io.BytesIO(data)).convert("RGB").resize((SIZE, SIZE))
    x = np.asarray(img, dtype="float32")[None]
    # On this CPU, TensorFlow takes about 8 s for a batch of one photo but well under
    # a second for two, so the photo is sent twice and the first answer is used.
    probs = MODEL.predict_on_batch(np.concatenate([x, x]))[0]
    order = probs.argsort()[::-1]
    top = [{"label": LABELS[i], "confidence": round(float(probs[i]), 4)} for i in order[:3]]
    return {"label": top[0]["label"], "confidence": top[0]["confidence"], "top": top}


class Handler(BaseHTTPRequestHandler):
    def answer(self, status, body):
        data = json.dumps(body).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        if self.path == "/health":
            return self.answer(200, {"ok": True, "labels": LABELS})
        self.answer(404, {"error": "Not found."})

    def do_POST(self):
        if self.path != "/recognize":
            return self.answer(404, {"error": "Not found."})
        size = int(self.headers.get("Content-Length") or 0)
        if not 0 < size <= MAX_BYTES:
            return self.answer(400, {"error": "Send a JPEG or PNG photo up to 10 MB."})
        try:
            self.answer(200, classify(self.rfile.read(size)))
        except Exception:
            self.answer(400, {"error": "The photo could not be read."})

    def log_message(self, *args):
        pass


if __name__ == "__main__":
    port = int(os.environ.get("AI_PORT", "5000"))
    print(f"NutriLens recognition service on http://127.0.0.1:{port}")
    ThreadingHTTPServer(("127.0.0.1", port), Handler).serve_forever()
