"""Het beamervenster: toont beelden fullscreen op een gekozen scherm, of in een venster.

pygame moet in de hoofdthread draaien. Andere threads leveren beelden aan via
`toon()`; de hoofdlus (`draai()`) zet ze op het scherm en noteert wanneer dat gebeurde,
zodat een foto pas genomen wordt als het beeld echt te zien is.
"""
from __future__ import annotations

import os
import threading
import time

import cv2
import numpy as np

os.environ.setdefault("PYGAME_HIDE_SUPPORT_PROMPT", "1")
import pygame  # noqa: E402


class Beamer:
    def __init__(self, scherm: int = 1, venster: bool = False, resolutie=(1280, 720)):
        pygame.display.init()
        schermen = pygame.display.get_desktop_sizes()
        if scherm >= len(schermen):
            raise SystemExit(f"Scherm {scherm} bestaat niet; er zijn {len(schermen)} schermen (0..{len(schermen) - 1}).")
        if venster:
            maat, flags = tuple(resolutie), 0
        else:
            maat, flags = schermen[scherm], pygame.FULLSCREEN | pygame.NOFRAME
        self.oppervlak = pygame.display.set_mode(maat, flags, display=scherm)
        pygame.display.set_caption("Kerstdorp bridge")
        pygame.mouse.set_visible(venster)
        self.breedte, self.hoogte = self.oppervlak.get_size()
        self.scherm, self.venster = scherm, venster

        self._lock = threading.Condition()
        self._nieuw: np.ndarray | None = None
        self._volgnummer = 0      # verhoogd per aangeleverd beeld
        self._getoond = 0         # volgnummer van het beeld dat nu op het scherm staat
        self._getoond_om = 0.0    # time.monotonic() van die flip
        self.huidig = np.zeros((self.hoogte, self.breedte, 3), np.uint8)  # BGR, wat er nu te zien is
        self._stop = False

    # --- vanuit elke thread ---------------------------------------------------------
    def toon(self, beeld: np.ndarray) -> int:
        """Lever een BGR- of grijsbeeld aan. Geeft het volgnummer terug."""
        if beeld.ndim == 2:
            beeld = cv2.cvtColor(beeld, cv2.COLOR_GRAY2BGR)
        if beeld.shape[:2] != (self.hoogte, self.breedte):
            beeld = cv2.resize(beeld, (self.breedte, self.hoogte), interpolation=cv2.INTER_NEAREST)
        with self._lock:
            self._volgnummer += 1
            self._nieuw = np.ascontiguousarray(beeld)
            return self._volgnummer

    def wacht_tot_getoond(self, volgnummer: int, timeout: float = 2.0) -> float:
        """Wacht tot beeld `volgnummer` op het scherm staat; geeft het tijdstip van de flip."""
        with self._lock:
            if not self._lock.wait_for(lambda: self._getoond >= volgnummer or self._stop, timeout):
                raise TimeoutError("beamervenster reageert niet")
            return self._getoond_om

    def stop(self):
        with self._lock:
            self._stop = True
            self._lock.notify_all()

    # --- alleen in de hoofdthread -------------------------------------------------------
    def draai(self):
        klok = pygame.time.Clock()
        self._zet(self.huidig, 0)
        while not self._stop:
            for e in pygame.event.get():
                if e.type == pygame.QUIT or (e.type == pygame.KEYDOWN and e.key == pygame.K_ESCAPE):
                    self.stop()
            with self._lock:
                beeld, nr, self._nieuw = self._nieuw, self._volgnummer, None
            if beeld is not None:
                self._zet(beeld, nr)
            klok.tick(60)
        pygame.display.quit()

    def _zet(self, beeld: np.ndarray, nr: int):
        rgb = cv2.cvtColor(beeld, cv2.COLOR_BGR2RGB)
        self.oppervlak.blit(pygame.image.frombuffer(rgb.tobytes(), (self.breedte, self.hoogte), "RGB"), (0, 0))
        pygame.display.flip()
        with self._lock:
            self.huidig = beeld
            self._getoond, self._getoond_om = nr, time.monotonic()
            self._lock.notify_all()
