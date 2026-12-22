"""De grond van een dorp als hoogtekaart: sneeuw, keien, voetstappen, het spoor van de slee en opgewaaide hopen."""
from pathlib import Path

import cv2
import numpy as np

STOF = Path(__file__).parent.parent / "gereedschap" / "polyhaven" / "stoffen"
STAP = 0.03
X0, X1, Z0, Z1 = -34.0, 34.0, -18.0, 27.0
VLAK = 9.0                                                      # zo ver naar achteren is de grond vlak


def glad(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def heuvel(x, z):
    rand = glad(20, 34, np.abs(x)) * 2.2 + glad(VLAK, VLAK + 15, -z) * 5.0 + glad(18.5, 24, z) * 0.5
    return rand * (0.75 + 0.35 * np.sin(x * 0.17 + 1.0) * np.cos(z * 0.13))


def ruis(rng, vorm, meter, octaven=3):
    """Zachte ruis rond 0 (ongeveer -1 tot 1), met bulten van `meter` groot."""
    uit = np.zeros(vorm, np.float32)
    for o in range(octaven):
        cel = meter / 2 ** o / STAP
        klein = rng.normal(size=(int(vorm[0] / cel) + 4, int(vorm[1] / cel) + 4)).astype(np.float32)
        groot = cv2.resize(klein, None, fx=cel, fy=cel, interpolation=cv2.INTER_CUBIC)
        uit += groot[:vorm[0], :vorm[1]] * 0.55 ** o
    return uit / 1.4


def tegel(naam, vorm, meter):
    b = cv2.imread(str(STOF / f"{naam}_hoogte.jpg"), cv2.IMREAD_GRAYSCALE).astype(np.float32) / 255
    n = int(round(meter / STAP))
    b = cv2.resize(b, (n, n), interpolation=cv2.INTER_AREA)
    b = (b - b.mean()) / (b.std() + 1e-6)
    return np.tile(b, (vorm[0] // n + 1, vorm[1] // n + 1))[:vorm[0], :vorm[1]]


def stempel(h, x, z, hoek, lang, breed, diep, rand=0.35):
    r = int(lang * 2.2 / STAP)
    i, j = int((z - Z0) / STAP), int((x - X0) / STAP)
    if i < r or j < r or i >= h.shape[0] - r or j >= h.shape[1] - r:
        return
    yy, xx = np.mgrid[-r:r + 1, -r:r + 1] * STAP
    u = xx * np.cos(hoek) + yy * np.sin(hoek)
    v = -xx * np.sin(hoek) + yy * np.cos(hoek)
    d = np.sqrt((u / lang) ** 2 + (v / breed) ** 2)
    h[i - r:i + r + 1, j - r:j + r + 1] += -diep * glad(1.25, 0.7, d) + diep * rand * np.exp(-((d - 1.5) / 0.35) ** 2)


def maak(d, uit):
    global VLAK, Z0
    VLAK = d.get("vlak", 9.0)
    Z0 = -9.0 - VLAK
    straat = d.get("straat")                                    # x van, x tot, z van het eind
    rng = np.random.default_rng(24)
    nz, nx = int((Z1 - Z0) / STAP), int((X1 - X0) / STAP)
    vorm = (nz, nx)
    x = (X0 + np.arange(nx) * STAP)[None, :].astype(np.float32)
    z = (Z0 + np.arange(nz) * STAP)[:, None].astype(np.float32)
    eilanden = d.get("eilanden", [])
    water = bool(eilanden)

    sneeuw = 0.02 + 0.055 * ruis(rng, vorm, 5.0) + 0.018 * ruis(rng, vorm, 0.9) + 0.006 * tegel("snow_02", vorm, 2.3)
    plein = glad(23.5, 18.5, np.abs(x)) * glad(-1.6, 0.2, z) * glad(18.0, 12.0, z) * d["keien"]
    if straat:
        plein = np.maximum(plein, glad(straat[0] - 0.4, straat[0] + 0.6, x) * glad(straat[1] + 0.4, straat[1] - 0.6, x) * glad(straat[2], straat[2] + 4, z) * (z < 1))
    slijt = 0.5 + 0.34 * ruis(rng, vorm, 2.6) + 0.10 * ruis(rng, vorm, 0.5)
    for p in d["deuren"]:                                      # voor de deuren is geveegd
        slijt += 0.75 * np.exp(-(((x - p[0]) / 1.0) ** 2 + ((z - p[2] - 0.8) / 1.5) ** 2))
    for hx, hz, hr in d["hindernissen"]:                       # hopen tegen alles wat stilstaat
        a = np.sqrt((x - hx) ** 2 + (z - hz) ** 2)
        sneeuw += 0.09 * np.exp(-((a - hr * 0.85) / 0.45) ** 2)
        slijt += 0.35 * np.exp(-((a - hr - 1.0) / 0.7) ** 2)
    ver = 1 - plein                                             # buiten het plein ligt het dik en ongerept
    sneeuw += ver * (0.10 + 0.10 * np.abs(ruis(rng, vorm, 3.2)))
    sneeuw -= plein * glad(0.5, 1.25, slijt) * 0.125

    bx, bz, rx, rz = d["baan"]
    spoor = np.zeros(vorm, np.float32)
    if rx > 0:
        recht = d.get("baan_recht", 0.0)                        # halve lengte van het rechte stuk
        qx, qz = np.sign(x - bx) * np.maximum(np.abs(x - bx) - recht, 0) / rx, (z - bz) / rz
        l = np.sqrt(qx ** 2 + qz ** 2) + 1e-3
        a = (l - 1) * l / np.sqrt((qx / rx) ** 2 + (qz / rz) ** 2 + 1e-6)
        a = a + 0.10 * ruis(rng, vorm, 3.0)
        spoor = glad(1.3, 0.5, np.abs(a))
        sneeuw -= 0.035 * spoor
        for kant in (-0.55, 0.0, 0.5):
            for s in (-0.6, 0.6):
                sneeuw += 0.6 * (-0.05 * glad(0.09, 0.035, np.abs(a - s - kant * 0.5)) + 0.022 * np.exp(-((np.abs(a - s - kant * 0.5) - 0.12) / 0.05) ** 2))
        for i in range(260):                                    # hoeven
            t = i / 260 * 2 * np.pi
            kant = 0.17 if i % 2 else -0.17
            hx, hz = bx + np.cos(t) * (rx + kant) + np.sign(np.cos(t)) * recht, bz + np.sin(t) * (rz + kant)
            stempel(sneeuw, hx + rng.normal() * 0.05, hz + rng.normal() * 0.05, np.arctan2(np.cos(t) * rz, -np.sin(t) * rx), 0.10, 0.085, 0.05)

        for i in range(int(recht * 2 / 0.34)):                  # en op de rechte stukken
            for s in (-1, 1):
                stempel(sneeuw, bx - recht + i * 0.34 + rng.normal() * 0.05, bz + s * rz + (0.17 if i % 2 else -0.17) + rng.normal() * 0.05, 0.0 if s < 0 else np.pi, 0.10, 0.085, 0.05)

    def droog(px, pz):
        if not water:
            return True
        return any(e[0] + 0.3 < px < e[0] + e[2] - 0.3 and e[1] < pz < e[1] + e[3] - 0.5 for e in eilanden)

    paden = 330 if not water else 150
    for _ in range(paden):                                      # mensen die ergens heen liepen
        if rng.random() < 0.45 and d["deuren"]:
            p = d["deuren"][rng.integers(len(d["deuren"]))]
            px, pz = p[0], p[2] + 0.4
        else:
            px, pz = rng.uniform(-23, 23), rng.uniform(0.5, 24 if not water else 6)
        hoek = rng.uniform(0, 2 * np.pi) if pz > 2 else rng.uniform(0.3, 2.8)
        in_straat = straat is not None and _ % 3 == 0            # een deel loopt door de straat
        if in_straat:
            px, pz = rng.uniform(straat[0] + 0.4, straat[1] - 0.4), rng.uniform(straat[2], 3)
            hoek = np.pi / 2 * (1 if rng.random() < 0.5 else -1) + rng.normal() * 0.12
        kind = rng.random() < 0.3
        for i in range(rng.integers(8, 46)):
            hoek += rng.normal() * 0.09
            pas = 0.24 if kind else 0.34
            px, pz = px + np.cos(hoek) * pas, pz + np.sin(hoek) * pas
            if any((px - q[0]) ** 2 + (pz - q[1]) ** 2 < (q[2] * 0.9) ** 2 for q in d["hindernissen"]) or not droog(px, pz) or (pz < 0.3 and not (in_straat and straat[0] + 0.2 < px < straat[1] - 0.2)):
                break
            s = 0.09 if i % 2 else -0.09
            stempel(sneeuw, px - np.sin(hoek) * s, pz + np.cos(hoek) * s, hoek, 0.10 if kind else 0.14, 0.05 if kind else 0.065, 0.035 + 0.02 * rng.random())

    kei = -0.055 + 0.016 * tegel("cobblestone_floor_08", vorm, 2.6) + 0.012 * ruis(rng, vorm, 4.0)
    kei[:] = np.where(plein > 0.02, kei, -1.0)
    hoogte = np.maximum(sneeuw, kei)
    open_ = glad(-0.004, 0.010, kei - sneeuw)
    vuil = plein * glad(0.3, 0.95, slijt) * 0.8 + spoor * 0.35
    vuil = np.clip(vuil + 0.12 * ruis(rng, vorm, 1.4) * plein, 0, 1)
    hoogte = hoogte + heuvel(x, z)
    for g in d["dingen"]:                                       # vijver: kuil onder het ijs
        if g["soort"] == "ijs" and not water:
            m = np.array(g["xf"]).reshape(3, 4)
            rxv, rzv = m[0, 0], m[2, 2]
            r = np.sqrt(((x - m[0, 3]) / rxv) ** 2 + ((z - m[2, 3]) / rzv) ** 2)
            r = r + 0.05 * ruis(rng, vorm, 1.0)
            hoogte = np.where(r < 1.15, hoogte + (-0.35 - hoogte) * glad(1.0, 0.90, r) + 0.10 * np.exp(-((r - 1.03) / 0.045) ** 2), hoogte)
            open_ *= glad(0.98, 1.1, r)
    if water:
        land = np.zeros(vorm, np.float32)
        kronkel = 0.12 * ruis(rng, vorm, 1.6)
        for ex, ez, eb, ed in eilanden:
            rand = np.minimum(np.minimum(x - ex, ex + eb - x), np.minimum(z - ez, ez + ed - z)) + kronkel
            land = np.maximum(land, glad(-0.05, 0.35, rand))
        hoogte = hoogte * land + (-0.9) * (1 - land)
    np.savez(uit, hoogte=hoogte.astype(np.float32), open=open_.astype(np.float32), vuil=vuil.astype(np.float32), rand=np.array([X0, Z0, STAP]))
    b = np.dstack([np.clip((hoogte - heuvel(x, z)) * 3 + 0.5, 0, 1), open_, vuil])
    cv2.imwrite(str(uit) + ".png", (b * 255).astype(np.uint8)[::2, ::2])
