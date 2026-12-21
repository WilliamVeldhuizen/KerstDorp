"""De webcam: een thread leest steeds het nieuwste frame, zodat een foto nooit uit een oude buffer komt.

Automatische belichting, witbalans en scherpstelling gaan uit zodra er een vaste waarde in
scene.json staat (null = automatisch laten). Anders past de camera zich aan elk patroon aan
en meet de kalibratie onzin.
"""
from __future__ import annotations

import threading
import time

import cv2
import numpy as np


class Camera:
    def __init__(self, index=0, breedte=1920, hoogte=1080, belichting=None, witbalans=None, focus=None):
        self.cap = cv2.VideoCapture(index, cv2.CAP_DSHOW) if hasattr(cv2, "CAP_DSHOW") else cv2.VideoCapture(index)
        if not self.cap.isOpened():
            raise SystemExit(f"Webcam {index} niet gevonden.")
        self.cap.set(cv2.CAP_PROP_FRAME_WIDTH, breedte)
        self.cap.set(cv2.CAP_PROP_FRAME_HEIGHT, hoogte)
        self.cap.set(cv2.CAP_PROP_BUFFERSIZE, 1)
        if belichting is not None:
            self.cap.set(cv2.CAP_PROP_AUTO_EXPOSURE, 0.25)  # DirectShow: 0.25 = handmatig
            self.cap.set(cv2.CAP_PROP_EXPOSURE, belichting)
        if witbalans is not None:
            self.cap.set(cv2.CAP_PROP_AUTO_WB, 0)
            self.cap.set(cv2.CAP_PROP_WB_TEMPERATURE, witbalans)
        if focus is not None:
            self.cap.set(cv2.CAP_PROP_AUTOFOCUS, 0)
            self.cap.set(cv2.CAP_PROP_FOCUS, focus)
        self.naam = f"webcam {index}"
        self._init_thread()

    def _init_thread(self):
        self._cond = threading.Condition()
        self._frame: np.ndarray | None = None
        self._ts = 0.0
        self._stop = False
        self._thread = threading.Thread(target=self._lees, daemon=True)
        self._thread.start()

    def _grab(self) -> np.ndarray | None:
        ok, frame = self.cap.read()
        return frame if ok else None

    def _lees(self):
        while not self._stop:
            frame = self._grab()
            if frame is None:
                time.sleep(0.05)
                continue
            with self._cond:
                self._frame, self._ts = frame, time.monotonic()
                self._cond.notify_all()

    def foto(self, na: float = 0.0, n: int = 1, timeout: float = 5.0) -> np.ndarray:
        """Het gemiddelde van `n` frames die binnenkwamen na tijdstip `na` (time.monotonic)."""
        frames, grens = [], na
        eind = time.monotonic() + timeout
        with self._cond:
            while len(frames) < n:
                if not self._cond.wait_for(lambda: self._ts > grens, max(0.0, eind - time.monotonic())):
                    raise TimeoutError("geen frames van de webcam")
                frames.append(self._frame)
                grens = self._ts
        if n == 1:
            return frames[0].copy()
        return np.mean(frames, axis=0).round().astype(np.uint8)

    def instellingen(self) -> dict:
        c = self.cap
        return {
            "naam": self.naam,
            "breedte": int(c.get(cv2.CAP_PROP_FRAME_WIDTH)), "hoogte": int(c.get(cv2.CAP_PROP_FRAME_HEIGHT)),
            "auto_belichting": c.get(cv2.CAP_PROP_AUTO_EXPOSURE), "belichting": c.get(cv2.CAP_PROP_EXPOSURE),
            "auto_witbalans": c.get(cv2.CAP_PROP_AUTO_WB), "witbalans": c.get(cv2.CAP_PROP_WB_TEMPERATURE),
            "autofocus": c.get(cv2.CAP_PROP_AUTOFOCUS), "focus": c.get(cv2.CAP_PROP_FOCUS),
        }

    def stop(self):
        self._stop = True
        self._thread.join(timeout=2)
        self.cap.release()


class NepCamera(Camera):
    """Doet alsof een webcam naar een L-vormige opstelling kijkt, voor testen zonder beamer.

    Het beamerbeeld valt op drie vlakken papier (vloerstrook, achterwand links en rechts van
    de kozijnbalk), elk met een eigen perspectief. Op de balk en naast het papier valt
    nauwelijks licht terug. Zo is de hele kalibratie op elke pc te testen.
    """

    def __init__(self, beamer, breedte=1920, hoogte=1080):
        self.beamer, self.maat = beamer, (breedte, hoogte)
        bw, bh = beamer.breedte, beamer.hoogte
        sx, sy = bw / 1280, bh / 720
        # (vlak in beamerpixels) -> (dezelfde hoeken zoals de webcam ze ziet), voor 1280x720
        vlakken = [
            ([(40, 60), (590, 60), (590, 430), (40, 430)], [(330, 140), (900, 170), (895, 560), (320, 575)]),
            ([(690, 60), (1240, 60), (1240, 430), (690, 430)], [(990, 172), (1560, 150), (1575, 585), (985, 562)]),
            ([(20, 450), (1260, 450), (1260, 700), (20, 700)], [(300, 600), (1600, 600), (1820, 960), (110, 975)]),
        ]
        self.vlakken = []
        for bron, doel in vlakken:
            bron = np.float32([(x * sx, y * sy) for x, y in bron])
            masker = np.zeros((bh, bw), np.uint8)
            cv2.fillConvexPoly(masker, bron.astype(np.int32), 255)
            self.vlakken.append((masker, cv2.getPerspectiveTransform(bron, np.float32(doel))))
        self.naam = "nepcamera"
        self.rng = np.random.default_rng(1)
        self._init_thread()

    def _grab(self):
        time.sleep(1 / 30)
        beeld = self.beamer.huidig.astype(np.float32)
        uit = np.full((self.maat[1], self.maat[0], 3), 12, np.float32)  # kamerlicht
        for masker, H in self.vlakken:
            deel = cv2.bitwise_and(beeld, beeld, mask=masker) * 0.85
            uit += cv2.warpPerspective(deel, H, self.maat, flags=cv2.INTER_LINEAR)
        uit = cv2.GaussianBlur(uit, (5, 5), 1.2) + self.rng.normal(0, 3, uit.shape)
        return np.clip(uit, 0, 255).astype(np.uint8)

    def instellingen(self):
        return {"naam": self.naam, "breedte": self.maat[0], "hoogte": self.maat[1]}

    def stop(self):
        self._stop = True
        self._thread.join(timeout=2)
