"""Lokale HTTP-API van de bridge. Luistert alleen op 127.0.0.1: er gaat niets het netwerk op.

    GET  /status                         beamer, camera en instellingen als JSON
    GET  /foto?n=1&formaat=png           webcamfoto (gemiddelde van n frames)
    POST /beeld?foto=1&wacht_ms=300&n=1  body = PNG/JPG; projecteert het beeld en geeft,
                                         met foto=1, de webcamfoto terug zodra het te zien is
    GET  /patroon/<naam>?foto=1          wit, zwart, grijs of raster projecteren

Projecteren plus fotograferen gebeurt onder één slot, zodat twee aanroepen elkaars
patroon niet in beeld krijgen.
"""
from __future__ import annotations

import json
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlparse

import cv2
import numpy as np

from .beamer import Beamer
from .camera import Camera


def patroon(naam: str, b: int, h: int) -> np.ndarray:
    if naam == "wit":
        return np.full((h, b, 3), 255, np.uint8)
    if naam == "zwart":
        return np.zeros((h, b, 3), np.uint8)
    if naam == "grijs":
        return np.full((h, b, 3), 128, np.uint8)
    if naam == "raster":
        beeld = np.zeros((h, b, 3), np.uint8)
        for x in range(0, b, 80):
            cv2.line(beeld, (x, 0), (x, h - 1), (255, 255, 255), 1)
        for y in range(0, h, 80):
            cv2.line(beeld, (0, y), (b - 1, y), (255, 255, 255), 1)
        cv2.rectangle(beeld, (0, 0), (b - 1, h - 1), (0, 0, 255), 3)
        cv2.putText(beeld, f"{b}x{h}", (20, 60), cv2.FONT_HERSHEY_SIMPLEX, 1.5, (0, 255, 255), 3)
        return beeld
    raise KeyError(naam)


class Bridge:
    def __init__(self, beamer: Beamer, camera: Camera, wacht_ms: int = 300):
        self.beamer, self.camera, self.wacht_ms = beamer, camera, wacht_ms
        self.slot = threading.Lock()

    def projecteer(self, beeld: np.ndarray, foto: bool, wacht_ms: int | None, n: int):
        with self.slot:
            nr = self.beamer.toon(beeld)
            getoond = self.beamer.wacht_tot_getoond(nr)
            if not foto:
                return None
            wacht = (self.wacht_ms if wacht_ms is None else wacht_ms) / 1000
            return self.camera.foto(na=getoond + wacht, n=n)

    def status(self) -> dict:
        return {
            "beamer": {"breedte": self.beamer.breedte, "hoogte": self.beamer.hoogte,
                       "scherm": self.beamer.scherm, "venster": self.beamer.venster},
            "camera": self.camera.instellingen(),
            "wacht_ms": self.wacht_ms,
        }


def maak_handler(bridge: Bridge):
    class Handler(BaseHTTPRequestHandler):
        def log_message(self, fmt, *args):
            pass

        def _q(self):
            u = urlparse(self.path)
            return u.path.rstrip("/") or "/", {k: v[-1] for k, v in parse_qs(u.query).items()}

        def _json(self, data, code=200):
            body = json.dumps(data, ensure_ascii=False).encode()
            self.send_response(code)
            self.send_header("Content-Type", "application/json; charset=utf-8")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)

        def _beeld(self, beeld, formaat="png"):
            ok, buf = cv2.imencode("." + formaat, beeld)
            body = buf.tobytes()
            self.send_response(200)
            self.send_header("Content-Type", "image/png" if formaat == "png" else "image/jpeg")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)

        def _na_projectie(self, beeld, q):
            foto = q.get("foto", "0") == "1"
            wacht = int(q["wacht_ms"]) if "wacht_ms" in q else None
            resultaat = bridge.projecteer(beeld, foto, wacht, int(q.get("n", 1)))
            if foto:
                self._beeld(resultaat, q.get("formaat", "png"))
            else:
                self._json({"ok": True})

        def do_GET(self):
            pad, q = self._q()
            try:
                if pad == "/status":
                    return self._json(bridge.status())
                if pad == "/foto":
                    with bridge.slot:
                        beeld = bridge.camera.foto(n=int(q.get("n", 1)))
                    return self._beeld(beeld, q.get("formaat", "png"))
                if pad.startswith("/patroon/"):
                    b = patroon(pad.split("/")[-1], bridge.beamer.breedte, bridge.beamer.hoogte)
                    return self._na_projectie(b, q)
                self._json({"fout": "onbekend pad"}, 404)
            except KeyError as e:
                self._json({"fout": f"onbekend patroon {e}"}, 404)
            except Exception as e:  # de bridge moet blijven draaien
                self._json({"fout": str(e)}, 500)

        def do_POST(self):
            pad, q = self._q()
            try:
                if pad != "/beeld":
                    return self._json({"fout": "onbekend pad"}, 404)
                data = self.rfile.read(int(self.headers.get("Content-Length", 0)))
                beeld = cv2.imdecode(np.frombuffer(data, np.uint8), cv2.IMREAD_COLOR)
                if beeld is None:
                    return self._json({"fout": "body is geen PNG of JPG"}, 400)
                self._na_projectie(beeld, q)
            except Exception as e:
                self._json({"fout": str(e)}, 500)

    return Handler


def start_server(bridge: Bridge, poort: int) -> ThreadingHTTPServer:
    server = ThreadingHTTPServer(("127.0.0.1", poort), maak_handler(bridge))
    threading.Thread(target=server.serve_forever, daemon=True).start()
    return server
