"""Praat met een draaiende bridge (python bridge.py)."""
from __future__ import annotations

import json
import urllib.error
import urllib.request

import cv2
import numpy as np


class BridgeClient:
    def __init__(self, poort: int = 8765):
        self.url = f"http://127.0.0.1:{poort}"

    def _get(self, pad: str, data: bytes | None = None, timeout: float = 30):
        req = urllib.request.Request(self.url + pad, data=data, method="POST" if data is not None else "GET")
        try:
            with urllib.request.urlopen(req, timeout=timeout) as r:
                return r.headers.get_content_type(), r.read()
        except urllib.error.URLError as e:
            raise SystemExit(f"Bridge niet bereikbaar op {self.url}: start eerst `python bridge.py`. ({e})")

    def status(self) -> dict:
        return json.loads(self._get("/status")[1])

    def foto(self, n: int = 1) -> np.ndarray:
        return _decodeer(self._get(f"/foto?n={n}")[1])

    def projecteer(self, beeld: np.ndarray, foto: bool = False, wacht_ms: int | None = None, n: int = 1):
        ok, buf = cv2.imencode(".png", beeld)
        q = f"?foto={int(foto)}&n={n}" + (f"&wacht_ms={wacht_ms}" if wacht_ms is not None else "")
        soort, body = self._get("/beeld" + q, data=buf.tobytes())
        return _decodeer(body) if foto else None


def _decodeer(body: bytes) -> np.ndarray:
    beeld = cv2.imdecode(np.frombuffer(body, np.uint8), cv2.IMREAD_COLOR)
    if beeld is None:
        raise RuntimeError(body.decode(errors="replace"))
    return beeld
