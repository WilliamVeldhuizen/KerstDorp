"""De show: het oud-Hollandse dorpsplein, live getekend.

    python show.py                     fullscreen op het beamerscherm (scene.json: bridge.scherm)
    python show.py --venster           in een venster van 1280x720
    python show.py --balk 600:60       de kozijnbalk zwart houden (x-positie:breedte in beamerpixels)
    python show.py --foto pad.png      na 2 seconden een schermafdruk opslaan en stoppen
    python show.py --exporteer godot/beeld   lagen als tijdelijke beelden voor de Godot-show

Escape sluit af, F12 bewaart een schermafdruk in uitvoer/.

Fase 1: het dorp staat stil, alleen sneeuw, molen en lichtjes bewegen. Het beeld is
1280x720: de bovenkant is de achterwand (gevels), de onderkant de vloerstrook (plein).
Het gaat nog niet door de kalibratie; dat komt in fase 3.
"""
from __future__ import annotations

import argparse
import json
import math
import os
import random
import sys
import time
from pathlib import Path

os.environ.setdefault("PYGAME_HIDE_SUPPORT_PROMPT", "1")
import pygame  # noqa: E402

ROOT = Path(__file__).parent
W, H = 1280, 720
VOET = 430          # waar de gevels op de grond staan (onderrand achterwand)
VLOER = 440         # bovenrand van het plein
SS = 2              # supersampling voor de vaste laag: zachte randen

# Kleuren
NACHT_BOVEN, NACHT_ONDER = (10, 16, 48), (32, 44, 96)
SNEEUW, SNEEUW_SCHADUW = (246, 248, 255), (214, 224, 242)
RAAM, RAAM_KOZIJN = (255, 214, 120), (70, 45, 30)
WARM = (255, 170, 70)
BAKSTEEN, BAKSTEEN_DONKER = (170, 70, 45), (130, 52, 35)
HOUT, HOUT_DONKER = (125, 85, 50), (90, 60, 35)
LEI = (70, 82, 98)
GROEN, GROEN_DONKER = (40, 110, 70), (25, 75, 50)
JASSEN = [(170, 40, 40), (40, 70, 140), (40, 110, 70), (120, 80, 40), (60, 60, 70), (150, 110, 40), (110, 40, 90)]
LAMPJES = [(255, 80, 80), (255, 210, 80), (90, 200, 255), (120, 255, 120), (255, 140, 220)]


class Doek:
    """Tekent in basiscoördinaten (1280x720) op een groter oppervlak."""

    def __init__(self, s=SS):
        self.s = s
        self.opp = pygame.Surface((W * s, H * s))

    def _p(self, pts):
        return [(x * self.s, y * self.s) for x, y in pts]

    def poly(self, kleur, pts, rand=0):
        pygame.draw.polygon(self.opp, kleur, self._p(pts), int(rand * self.s))

    def rect(self, kleur, x, y, w, h, r=0):
        pygame.draw.rect(self.opp, kleur, (x * self.s, y * self.s, w * self.s, h * self.s), border_radius=int(r * self.s))

    def cirkel(self, kleur, x, y, r, rand=0):
        pygame.draw.circle(self.opp, kleur, (x * self.s, y * self.s), r * self.s, int(rand * self.s))

    def ellips(self, kleur, x, y, w, h):
        pygame.draw.ellipse(self.opp, kleur, (x * self.s, y * self.s, w * self.s, h * self.s))

    def lijn(self, kleur, a, b, d=1):
        pygame.draw.line(self.opp, kleur, (a[0] * self.s, a[1] * self.s), (b[0] * self.s, b[1] * self.s), max(1, round(d * self.s)))

    def lijnen(self, kleur, pts, d=1):
        pygame.draw.lines(self.opp, kleur, False, self._p(pts), max(1, round(d * self.s)))


# --- gloed ---------------------------------------------------------------------------------

_gloed_cache: dict = {}


def gloed_sprite(r: int, kleur, sterkte: float) -> pygame.Surface:
    sleutel = (r, kleur, round(sterkte, 2))
    if sleutel not in _gloed_cache:
        opp = pygame.Surface((r * 2, r * 2))
        for i in range(r, 0, -1):
            f = (1 - i / r) ** 2 * sterkte
            pygame.draw.circle(opp, tuple(min(255, int(c * f)) for c in kleur), (r, r), i)
        _gloed_cache[sleutel] = opp
    return _gloed_cache[sleutel]


def gloei(opp, x, y, r, kleur=WARM, sterkte=0.5):
    opp.blit(gloed_sprite(int(r), kleur, sterkte), (x - r, y - r), special_flags=pygame.BLEND_RGB_ADD)


# --- gevels ----------------------------------------------------------------------------------

def spiegel(links, x, w):
    return links + [(2 * x + w - px, py) for px, py in reversed(links)]


def trapgevel(x, w, top, hg, n=3):
    sw, sh = w / (2 * n + 1), hg / (n + 1)
    pts, cx, cy = [(x, top)], x, top
    for i in range(n + 1):
        cy -= sh
        pts.append((cx, cy))
        if i < n:
            cx += sw
            pts.append((cx, cy))
    return spiegel(pts, x, w)


def halsgevel(x, w, top, hg):
    return spiegel([(x, top), (x + w * .05, top - hg * .2), (x + w * .22, top - hg * .35), (x + w * .26, top - hg * .45),
                    (x + w * .26, top - hg * .8), (x + w * .5, top - hg)][:-1] + [(x + w * .5, top - hg)], x, w)[:-1]


def klokgevel(x, w, top, hg):
    links = [(x, top), (x + w * .04, top - hg * .18), (x + w * .16, top - hg * .3), (x + w * .24, top - hg * .45),
             (x + w * .26, top - hg * .7), (x + w * .33, top - hg * .88), (x + w * .42, top - hg * .97)]
    return spiegel(links, x, w)


def ramen(d, gloed, x, y, w, h, kol, rij, rw=None, rh=None, aan=1.0):
    rw = rw or min(16, w / kol * .55)
    rh = rh or min(20, h / rij * .6)
    for i in range(kol):
        for j in range(rij):
            cx = x + (i + .5) * w / kol
            cy = y + (j + .5) * h / rij
            d.rect(RAAM_KOZIJN, cx - rw / 2 - 1.5, cy - rh / 2 - 1.5, rw + 3, rh + 3)
            d.rect(RAAM if random.random() < aan else (60, 60, 80), cx - rw / 2, cy - rh / 2, rw, rh)
            d.lijn(RAAM_KOZIJN, (cx, cy - rh / 2), (cx, cy + rh / 2), 1.2)
            d.lijn(RAAM_KOZIJN, (cx - rw / 2, cy), (cx + rw / 2, cy), 1.2)
            gloed.append((cx, cy, 26, WARM, .28))


def deur(d, x, w, kleur=GROEN_DONKER, krans=False):
    d.rect(kleur, x, VOET - 26, w, 26, 3)
    if krans:
        d.cirkel(GROEN, x + w / 2, VOET - 18, 4, 2)


def pand(d, gloed, x, w, hoogte, gevel, kleur, kol=2, rij=3, deurkleur=GROEN_DONKER):
    top = VOET - hoogte
    hg = w * .9
    pts = gevel(x, w, top + 1, hg)
    d.rect(kleur, x, top, w, hoogte)
    d.poly(kleur, pts)
    d.lijnen(SNEEUW, pts, 3.5)              # sneeuw op de gevelrand
    ramen(d, gloed, x + 4, top + 8, w - 8, hoogte - 40, kol, rij)
    ramen(d, gloed, x + w * .35, top - hg * .45, w * .3, hg * .3, 1, 1)
    deur(d, x + w / 2 - 7, 14, deurkleur, krans=True)


def langhuis(d, gloed, x, w, hoogte, kleur, dakhoogte=45, kol=4):
    top = VOET - hoogte
    d.rect(kleur, x, top, w, hoogte)
    d.poly(SNEEUW_SCHADUW, [(x - 6, top + 2), (x + 14, top - dakhoogte), (x + w - 14, top - dakhoogte), (x + w + 6, top + 2)])
    d.poly(SNEEUW, [(x - 6, top - 2), (x + 14, top - dakhoogte), (x + w - 14, top - dakhoogte), (x + w + 6, top - 2)])
    d.rect(BAKSTEEN_DONKER, x + w * .7, top - dakhoogte - 16, 9, 18)   # schoorsteen
    d.rect(SNEEUW, x + w * .7 - 1, top - dakhoogte - 18, 11, 4, 2)
    ramen(d, gloed, x + 6, top + 10, w - 12, hoogte - 40, kol, 1)
    deur(d, x + w * .45, 16)


# --- achterwand ----------------------------------------------------------------------------------

def teken_wand(d: Doek, gloed: list):
    # lucht
    for y in range(VOET + 10):
        t = y / (VOET + 10)
        d.rect(tuple(int(a + (b - a) * t) for a, b in zip(NACHT_BOVEN, NACHT_ONDER)), 0, y, W, 1.2)
    rnd = random.Random(7)
    for _ in range(140):
        d.cirkel((200, 210, 255), rnd.uniform(0, W), rnd.uniform(0, 300), rnd.choice([.6, .8, 1.2]))
    d.cirkel((250, 244, 210), 300, 70, 26)
    gloed.append((300, 70, 80, (120, 120, 90), .5))

    # molen (de wieken draaien live)
    d.poly(HOUT, [(40, VOET), (70, 225), (140, 225), (170, VOET)])
    for i in range(7):
        x0 = 52 + i * 18
        d.lijn(HOUT_DONKER, (x0, VOET), (75 + i * 10, 230), 1.2)
    d.rect(HOUT_DONKER, 30, 330, 150, 5)                    # stelling
    d.poly(LEI, [(62, 230), (105, 200), (148, 230)])
    d.lijnen(SNEEUW, [(62, 230), (105, 200), (148, 230)], 3)
    d.rect(RAAM, 98, 260, 14, 18)
    d.rect(RAAM, 112, 360, 14, 18)
    gloed.extend([(105, 269, 30, WARM, .35), (119, 369, 30, WARM, .35)])
    d.rect(GROEN_DONKER, 95, VOET - 30, 22, 30, 4)

    # boerderij met rieten dak
    x, w = 175, 150
    d.rect(BAKSTEEN, x, VOET - 70, w, 70)
    d.poly((190, 150, 80), [(x - 8, VOET - 68), (x + 25, VOET - 150), (x + w - 10, VOET - 150), (x + w + 6, VOET - 68)])
    d.poly(SNEEUW, [(x - 8, VOET - 72), (x + 25, VOET - 152), (x + w - 10, VOET - 152), (x + w + 6, VOET - 72), (x + w - 20, VOET - 100), (x + 30, VOET - 110)])
    d.rect(GROEN, x + 95, VOET - 45, 40, 45)
    d.lijn(SNEEUW, (x + 95, VOET - 45), (x + 135, VOET), 2)
    d.lijn(SNEEUW, (x + 135, VOET - 45), (x + 95, VOET), 2)
    ramen(d, gloed, x + 8, VOET - 60, 80, 30, 2, 1)

    pand(d, gloed, 330, 75, 150, trapgevel, BAKSTEEN, 2, 3)

    # kerk
    tx = 415
    d.rect(BAKSTEEN_DONKER, tx, 170, 62, VOET - 170)
    d.poly(LEI, [(tx - 4, 172), (tx + 31, 55), (tx + 66, 172)])
    d.lijnen(SNEEUW, [(tx - 4, 172), (tx + 31, 55), (tx + 66, 172)], 2.5)
    d.lijn((220, 180, 60), (tx + 31, 55), (tx + 31, 38), 2)
    d.poly((220, 180, 60), [(tx + 31, 38), (tx + 44, 42), (tx + 31, 47)])
    d.cirkel(SNEEUW, tx + 31, 215, 13)
    d.cirkel((40, 40, 50), tx + 31, 215, 13, 2)
    d.lijn((40, 40, 50), (tx + 31, 215), (tx + 31, 206), 2)
    d.lijn((40, 40, 50), (tx + 31, 215), (tx + 38, 215), 2)
    for yy in (260, 320):
        d.rect(RAAM, tx + 22, yy, 18, 34, 9)
        gloed.append((tx + 31, yy + 17, 40, WARM, .4))
    d.rect((60, 35, 25), tx + 18, VOET - 40, 26, 40, 12)
    langhuis(d, gloed, tx + 62, 130, 120, BAKSTEEN, 60, 3)

    pand(d, gloed, 610, 68, 140, halsgevel, (60, 120, 90), 2, 3)
    pand(d, gloed, 680, 72, 160, klokgevel, (200, 110, 60), 2, 4)
    pand(d, gloed, 754, 70, 130, trapgevel, BAKSTEEN, 2, 3)

    # herberg
    x, w = 830, 140
    langhuis(d, gloed, x, w, 95, (235, 215, 150), 50, 4)
    d.lijn(HOUT_DONKER, (x + w - 8, VOET - 70), (x + w + 18, VOET - 70), 2)
    d.rect(HOUT, x + w + 4, VOET - 68, 26, 16, 3)
    for i in range(12):                                     # lichtsnoer
        lx = x + 6 + i * (w - 12) / 11
        ly = VOET - 92 + 6 * math.sin(i / 11 * math.pi)
        kleur = LAMPJES[i % len(LAMPJES)]
        d.cirkel(kleur, lx, ly, 2.2)
        gloed.append((lx, ly, 12, kleur, .5))

    pand(d, gloed, 985, 66, 150, halsgevel, (80, 100, 130), 2, 3)
    pand(d, gloed, 1053, 72, 135, trapgevel, (200, 110, 60), 2, 3)
    pand(d, gloed, 1127, 64, 120, klokgevel, BAKSTEEN_DONKER, 2, 3)

    boom(d, gloed, 1235, VOET, 70, lampjes=False)

    # grond voor de gevels en lantaarns
    d.rect(SNEEUW, 0, VOET, W, VLOER - VOET)
    for lx in (190, 400, 600, 820, 1110):
        lantaarn(d, gloed, lx, VOET + 4, 60)


# --- vloer ---------------------------------------------------------------------------------------

def boom(d, gloed, x, voet, hoogte, lampjes=True, rnd=None):
    rnd = rnd or random.Random(int(x))
    d.rect(HOUT_DONKER, x - 4, voet - hoogte * .12, 8, hoogte * .12)
    for i, (b, t) in enumerate([(1.0, .55), (.8, .35), (.6, .15)]):
        y0, y1 = voet - hoogte * .1 - hoogte * (1 - b) * .9, voet - hoogte * (1 - t * .3) * (1 - i * .05)
        top = voet - hoogte * (.45 + i * .27)
        breed = hoogte * (.42 - i * .1)
        d.poly(GROEN, [(x - breed, voet - hoogte * (.1 + i * .25)), (x, top - hoogte * .15), (x + breed, voet - hoogte * (.1 + i * .25))])
        d.lijn(SNEEUW, (x - breed, voet - hoogte * (.1 + i * .25)), (x + breed, voet - hoogte * (.1 + i * .25)), 2)
    if lampjes:
        d.poly((255, 220, 90), ster(x, voet - hoogte * 1.02, hoogte * .07))
        gloed.append((x, voet - hoogte * 1.02, 30, (255, 200, 80), .6))


def ster(x, y, r):
    return [(x + (r if i % 2 == 0 else r * .45) * math.sin(i * math.pi / 5),
             y - (r if i % 2 == 0 else r * .45) * math.cos(i * math.pi / 5)) for i in range(10)]


def boomlampjes(x, voet, hoogte, n=40):
    rnd = random.Random(3)
    uit = []
    for _ in range(n):
        t = rnd.uniform(.12, .95)
        breed = hoogte * .42 * (1 - t) * .95
        uit.append((x + rnd.uniform(-breed, breed), voet - hoogte * t, rnd.choice(LAMPJES), rnd.uniform(0, 6.28)))
    return uit


def lantaarn(d, gloed, x, voet, hoogte):
    d.lijn((30, 30, 35), (x, voet), (x, voet - hoogte), 2.5)
    d.rect((30, 30, 35), x - 5, voet - hoogte - 12, 10, 4)
    d.rect((255, 225, 140), x - 4, voet - hoogte - 9, 8, 10)
    gloed.append((x, voet - hoogte - 4, 34, (255, 190, 90), .55))


def kraam(d, gloed, x, y, kleur, w=90):
    d.rect(HOUT, x - w / 2, y - 32, w, 32)
    for i in range(4):
        d.lijn(HOUT_DONKER, (x - w / 2, y - 32 + i * 8), (x + w / 2, y - 32 + i * 8), 1)
    d.lijn(HOUT_DONKER, (x - w / 2 + 3, y - 32), (x - w / 2 + 3, y - 78), 2.5)
    d.lijn(HOUT_DONKER, (x + w / 2 - 3, y - 32), (x + w / 2 - 3, y - 78), 2.5)
    banen, bw = 7, (w + 12) / 7
    creme = (255, 238, 205)
    for i in range(banen):                                   # gestreepte luifel met geschulpte rand
        bx = x - w / 2 - 6 + i * bw
        k = kleur if i % 2 == 0 else creme
        d.poly(k, [(bx, y - 84), (bx + bw, y - 84), (bx + bw, y - 66), (bx, y - 66)])
        d.cirkel(k, bx + bw / 2, y - 66, bw / 2)
    d.lijn(tuple(c * 3 // 4 for c in kleur), (x - w / 2 - 6, y - 84), (x + w / 2 + 6, y - 84), 2)
    d.rect(SNEEUW, x - w / 2 - 7, y - 89, w + 14, 6, 3)
    for i in range(7):                                       # waar op de toonbank
        lx = x - w / 2 + 8 + i * (w - 16) / 6
        kleur_l = LAMPJES[i % len(LAMPJES)]
        d.cirkel((255, 230, 150), lx, y - 36, 3.2)
        gloed.append((lx, y - 36, 14, kleur_l, .35))


def mensje(d, x, y, schaal, rnd):
    jas = rnd.choice(JASSEN)
    h = 22 * schaal
    d.poly(jas, [(x - 5 * schaal, y), (x - 3.5 * schaal, y - h * .7), (x + 3.5 * schaal, y - h * .7), (x + 5 * schaal, y)])
    d.cirkel((240, 205, 175), x, y - h * .82, 3.6 * schaal)
    d.poly(rnd.choice([(40, 40, 60), (170, 40, 40), (40, 70, 140)]),
           [(x - 4 * schaal, y - h * .86), (x, y - h * 1.05), (x + 4 * schaal, y - h * .86)])
    d.rect((200, 40, 40), x - 4 * schaal, y - h * .72, 8 * schaal, 2 * schaal)


def sneeuwpop(d, x, y):
    d.cirkel(SNEEUW_SCHADUW, x, y - 12, 13)
    d.cirkel(SNEEUW, x, y - 13, 12)
    d.cirkel(SNEEUW_SCHADUW, x, y - 32, 9)
    d.cirkel(SNEEUW, x, y - 33, 8.5)
    d.rect((25, 25, 30), x - 8, y - 43, 16, 3)
    d.rect((25, 25, 30), x - 5, y - 54, 10, 12)
    d.poly((240, 130, 40), [(x, y - 34), (x + 9, y - 32), (x, y - 31)])
    d.lijn(HOUT_DONKER, (x - 9, y - 30), (x - 22, y - 40), 1.5)
    d.lijn(HOUT_DONKER, (x + 9, y - 30), (x + 22, y - 38), 1.5)


def arrenslee(d, x, y):
    # paard
    d.ellips((120, 70, 40), x - 40, y - 34, 40, 18)
    d.poly((120, 70, 40), [(x - 40, y - 28), (x - 52, y - 50), (x - 44, y - 54), (x - 32, y - 30)])
    d.ellips((120, 70, 40), x - 58, y - 56, 18, 9)
    for lx in (-36, -30, -10, -4):
        d.lijn((95, 55, 30), (x + lx, y - 20), (x + lx, y), 2.5)
    d.rect((200, 40, 40), x - 30, y - 34, 16, 10, 2)
    d.lijn((60, 40, 30), (x - 4, y - 26), (x + 18, y - 22), 1.5)
    # slee
    d.poly((190, 30, 35), [(x + 15, y - 28), (x + 70, y - 28), (x + 78, y - 42), (x + 70, y - 8), (x + 20, y - 8)])
    d.lijnen((230, 190, 60), [(x + 10, y - 2), (x + 72, y - 2), (x + 80, y - 10)], 2.5)
    rnd = random.Random(5)
    mensje(d, x + 35, y - 22, .9, rnd)
    mensje(d, x + 55, y - 22, .9, rnd)


def draaiorgel(d, gloed, x, y):
    d.rect((190, 30, 35), x - 32, y - 50, 64, 40, 4)
    d.poly((190, 30, 35), [(x - 32, y - 50), (x, y - 70), (x + 32, y - 50)])
    for i in range(9):
        px = x - 22 + i * 5.5
        d.lijn((240, 200, 80), (px, y - 18), (px, y - 46 + abs(i - 4) * 2), 2.5)
    d.lijnen((240, 200, 80), [(x - 32, y - 50), (x, y - 70), (x + 32, y - 50)], 2)
    for wx in (-20, 20):
        d.cirkel((240, 200, 80), x + wx, y - 6, 7, 2)
    for i in range(9):
        a = math.pi * (i / 8)
        lx, ly = x - 30 * math.cos(a), y - 50 - 18 * math.sin(a)
        gloed.append((lx, ly, 12, LAMPJES[i % len(LAMPJES)], .5))
        d.cirkel((255, 240, 180), lx, ly, 2)


def vijver(d, x, y):
    d.ellips((150, 195, 235), x - 120, y - 32, 240, 64)
    d.ellips((185, 220, 245), x - 100, y - 24, 190, 44)
    d.lijn(SNEEUW, (x - 60, y - 10), (x + 10, y - 14), 1.2)
    d.lijn(SNEEUW, (x + 20, y + 6), (x + 80, y + 2), 1.2)


def koek_en_zopie(d, gloed, x, y):
    d.rect(SNEEUW, x - 26, y - 34, 52, 34)
    for i in range(5):
        d.rect((210, 40, 40), x - 26 + i * 11, y - 34, 6, 34)
    d.poly((210, 40, 40), [(x - 34, y - 32), (x, y - 62), (x + 34, y - 32)])
    d.lijn((40, 40, 40), (x, y - 62), (x, y - 86), 1.5)
    for i, k in enumerate([(174, 28, 40), (255, 255, 255), (33, 70, 139)]):
        d.rect(k, x, y - 86 + i * 4, 16, 4)
    d.rect((255, 220, 140), x - 9, y - 22, 18, 22)
    gloed.append((x, y - 11, 34, WARM, .5))


def pomp(d, x, y):
    d.rect((40, 110, 80), x - 4, y - 44, 8, 44)
    d.rect((40, 110, 80), x - 7, y - 48, 14, 6, 2)
    d.lijn((40, 110, 80), (x + 3, y - 40), (x + 18, y - 52), 3)
    d.lijn((40, 110, 80), (x - 4, y - 30), (x - 12, y - 30), 3)
    d.rect((150, 150, 160), x - 12, y - 2, 24, 4)


def teken_vloer(d: Doek, gloed: list, boomplek, mensjes=46):
    d.rect(SNEEUW, 0, VLOER, W, H - VLOER)
    rnd = random.Random(11)
    for _ in range(26):                                      # zachte schaduwen in de sneeuw
        d.ellips(SNEEUW_SCHADUW, rnd.uniform(-40, W), rnd.uniform(VLOER + 10, H), rnd.uniform(80, 200), rnd.uniform(6, 14))
    d.rect(SNEEUW_SCHADUW, 0, VLOER, W, 3)

    dingen = []                                              # (y, tekenfunctie): van achter naar voor tekenen
    dingen.append((560, lambda: kraam(d, gloed, 150, 530, (200, 40, 40))))
    dingen.append((520, lambda: kraam(d, gloed, 360, 520, (40, 120, 70))))
    dingen.append((545, lambda: kraam(d, gloed, 900, 545, (40, 70, 160))))
    dingen.append((600, lambda: kraam(d, gloed, 1060, 600, (200, 40, 40))))
    dingen.append((640, lambda: arrenslee(d, 300, 650)))
    dingen.append((610, lambda: sneeuwpop(d, 60, 612)))
    dingen.append((540, lambda: pomp(d, 500, 540)))
    dingen.append((690, lambda: draaiorgel(d, gloed, 780, 690)))
    dingen.append((665, lambda: vijver(d, 1130, 665)))
    dingen.append((575, lambda: koek_en_zopie(d, gloed, 1220, 575)))
    bx, by, bh = boomplek
    dingen.append((by, lambda: boom(d, gloed, bx, by, bh)))
    for lx, ly in ((240, 600), (470, 690), (700, 520), (980, 700), (1180, 690)):
        dingen.append((ly, lambda lx=lx, ly=ly: lantaarn(d, gloed, lx, ly, 55)))

    vrij = [(150, 530, 60), (360, 520, 60), (900, 545, 60), (1060, 600, 60), (300, 650, 60), (60, 612, 30),
            (780, 690, 45), (1220, 575, 40), (bx, by, 70), (500, 540, 20)]
    mensen = 0
    while mensen < mensjes:
        x, y = rnd.uniform(20, W - 20), rnd.uniform(VLOER + 25, H - 8)
        if any(abs(x - vx) < r and -20 < vy - y < 70 for vx, vy, r in vrij):
            continue
        if (x - 1130) ** 2 / 110 ** 2 + (y - 665) ** 2 / 28 ** 2 < 1 and rnd.random() < .5:
            pass                                             # schaatsers mogen op de vijver
        schaal = .85 + (y - VLOER) / (H - VLOER) * .45
        dingen.append((y, lambda x=x, y=y, s=schaal, r=random.Random(mensen): mensje(d, x, y, s, r)))
        mensen += 1
    for _, f in sorted(dingen, key=lambda t: t[0]):
        f()


# --- de show -------------------------------------------------------------------------------------

class Dorp:
    def __init__(self, balk=None, mensjes=46, gloed_vast=True):
        random.seed(1)
        d = Doek()
        gloed: list = []
        self.boom = (620, 640, 170)
        teken_wand(d, gloed)
        teken_vloer(d, gloed, self.boom, mensjes)
        self.vast = pygame.transform.smoothscale(d.opp, (W, H))
        for x, y, r, k, s in (gloed if gloed_vast else []):  # ramen en lampjes gloeien vast mee
            gloei(self.vast, x, y, r, k, s)
        self.balk = balk
        self.lampjes = boomlampjes(self.boom[0], self.boom[1], self.boom[2])
        self.lantaarns = [(lx, VOET + 4 - 64) for lx in (190, 400, 600, 820, 1110)] + \
                         [(lx, ly - 59) for lx, ly in ((240, 600), (470, 690), (700, 520), (980, 700), (1180, 690))]
        rnd = random.Random(2)
        self.vlokken = [[rnd.uniform(0, W), rnd.uniform(0, H), rnd.uniform(18, 55), rnd.choice([1, 1, 1.5, 2, 2.5]),
                         rnd.uniform(0, 6.28)] for _ in range(320)]

    def teken(self, scherm: pygame.Surface, t: float, dt: float):
        scherm.blit(self.vast, (0, 0))
        self._molen(scherm, t)
        for x, y, kleur, fase in self.lampjes:              # kerstboom twinkelt
            f = .55 + .45 * math.sin(t * 2.3 + fase)
            pygame.draw.circle(scherm, tuple(int(c * (.5 + .5 * f)) for c in kleur), (x, y), 2.6)
            gloei(scherm, x, y, 14, kleur, round(.25 + .35 * f, 1))
        for i, (x, y) in enumerate(self.lantaarns):         # lantaarns flakkeren zacht
            f = .85 + .15 * math.sin(t * 7 + i * 1.7) * math.sin(t * 3.1 + i)
            gloei(scherm, x, y, 40, (255, 170, 70), round(.22 * f, 2))
        for v in self.vlokken:                              # sneeuw
            v[1] += v[2] * dt
            v[0] += math.sin(t * .8 + v[4]) * 12 * dt
            if v[1] > H:
                v[0], v[1] = random.uniform(0, W), -4
            pygame.draw.circle(scherm, (235, 240, 255) if v[3] > 1.4 else (190, 200, 225), (v[0], v[1]), v[3])
        if self.balk:
            x, b = self.balk
            pygame.draw.rect(scherm, (0, 0, 0), (x, 0, b, VLOER))

    def _molen(self, scherm, t, as_=(105, 222)):
        hx, hy = as_
        hoek = t * .6
        for k in range(4):
            a = hoek + k * math.pi / 2
            ux, uy = math.cos(a), math.sin(a)
            px, py = -uy, ux
            eind = (hx + ux * 150, hy + uy * 150)
            pygame.draw.line(scherm, HOUT_DONKER, (hx, hy), eind, 4)
            r0, r1, b = 28, 148, 20
            hoeken = [(hx + ux * r0, hy + uy * r0), (hx + ux * r1, hy + uy * r1),
                      (hx + ux * r1 + px * b, hy + uy * r1 + py * b), (hx + ux * r0 + px * b, hy + uy * r0 + py * b)]
            pygame.draw.polygon(scherm, (225, 205, 160), hoeken, 2)
            for i in range(1, 10):
                r = r0 + (r1 - r0) * i / 10
                pygame.draw.aaline(scherm, (225, 205, 160), (hx + ux * r, hy + uy * r), (hx + ux * r + px * b, hy + uy * r + py * b))
        pygame.draw.circle(scherm, HOUT_DONKER, (hx, hy), 7)

    def exporteer(self, map_: Path):
        """Vaste lagen, molenwieken en de plek van de lichtjes, als tijdelijke beelden voor Godot."""
        map_.mkdir(parents=True, exist_ok=True)
        pygame.image.save(self.vast.subsurface((0, 0, W, VLOER)), str(map_ / "achterwand.png"))
        pygame.image.save(self.vast.subsurface((0, VLOER, W, H - VLOER)), str(map_ / "vloer.png"))
        wieken = pygame.Surface((320, 320), pygame.SRCALPHA)
        self._molen(wieken, 0, (160, 160))
        pygame.image.save(wieken, str(map_ / "wieken.png"))
        opzet = {
            "uitleg": "Beeldlagen van het dorp in inhoudspixels (1280x720). Vervang de png's door geschilderde "
                      "versies met dezelfde maat; pas de coördinaten aan als dingen op een andere plek staan.",
            "lagen": [{"bestand": "achterwand.png", "pos": [0, 0]}, {"bestand": "vloer.png", "pos": [0, VLOER]}],
            "molen": {"bestand": "wieken.png", "as": [105, 222], "snelheid": 0.6},
            "lantaarns": [[round(x), round(y)] for x, y in self.lantaarns],
            "boomlampjes": [[round(x, 1), round(y, 1), "#%02x%02x%02x" % k, round(f, 2)] for x, y, k, f in self.lampjes],
        }
        (map_ / "opzet.json").write_text(json.dumps(opzet, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
        print("geëxporteerd naar", map_)


def main():
    scene = json.loads((ROOT / "scene.json").read_text(encoding="utf-8"))
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--venster", action="store_true")
    p.add_argument("--scherm", type=int, default=None)
    p.add_argument("--balk", default=None, help="x:breedte van de kozijnbalk in beamerpixels, bv. 600:60")
    p.add_argument("--foto", default=None, help="sla na 2 seconden een schermafdruk op en stop")
    p.add_argument("--exporteer", default=None, help="schrijf de lagen als tijdelijke beelden voor Godot naar deze map")
    a = p.parse_args()

    if a.exporteer:
        Dorp().exporteer(Path(a.exporteer))
        return

    pygame.display.init()
    schermen = pygame.display.get_desktop_sizes()
    scherm_nr = a.scherm if a.scherm is not None else (0 if a.venster else scene.get("bridge", {}).get("scherm", 1))
    if scherm_nr >= len(schermen):
        sys.exit(f"Scherm {scherm_nr} bestaat niet; er zijn {len(schermen)} schermen. Gebruik --venster.")
    if a.venster:
        scherm = pygame.display.set_mode((W, H), 0, display=scherm_nr)
    else:
        scherm = pygame.display.set_mode(schermen[scherm_nr], pygame.FULLSCREEN | pygame.NOFRAME, display=scherm_nr)
        pygame.mouse.set_visible(False)
    pygame.display.set_caption("Kerstdorp")

    balk = tuple(int(v) for v in a.balk.split(":")) if a.balk else None
    dorp = Dorp(balk)
    doek = pygame.Surface((W, H))
    klok = pygame.time.Clock()
    begin = time.monotonic()
    vorige = begin
    while True:
        for e in pygame.event.get():
            if e.type == pygame.QUIT or (e.type == pygame.KEYDOWN and e.key == pygame.K_ESCAPE):
                return
            if e.type == pygame.KEYDOWN and e.key == pygame.K_F12:
                bewaar(doek, ROOT / "uitvoer" / f"show_{time.strftime('%H%M%S')}.png")
        nu = time.monotonic()
        dorp.teken(doek, nu - begin, min(nu - vorige, .1))
        vorige = nu
        if scherm.get_size() == (W, H):
            scherm.blit(doek, (0, 0))
        else:
            scherm.blit(pygame.transform.smoothscale(doek, scherm.get_size()), (0, 0))
        pygame.display.flip()
        if a.foto and nu - begin > 2:
            bewaar(doek, Path(a.foto))
            return
        klok.tick(60)


def bewaar(opp, pad: Path):
    pad.parent.mkdir(parents=True, exist_ok=True)
    pygame.image.save(opp, str(pad))
    print("opgeslagen:", pad)


if __name__ == "__main__":
    main()
