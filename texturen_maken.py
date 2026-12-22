"""Haalt de materiaalfoto's voor het 3D-dorp op en pakt ze in voor de shaders (eenmalig; de uitkomst staat in git).

Bron: Poly Haven (polyhaven.com), alles CC0. Per laag twee beelden in godot3d/texturen/:
  <nr>_kleur.jpg   kleur, gedeeld door zijn eigen gemiddelde: de shader vermenigvuldigt met de kleur van het gebouw
  <nr>_detail.jpg  rood en groen: de normaal (OpenGL), blauw: hoe ruw
En tak.png: een dennentak (rood = helderheid, groen = waar sneeuw blijft liggen, alfa), hier zelf getekend.
Gebruik:  .venv/Scripts/python texturen_maken.py
"""
import json
import urllib.request
from pathlib import Path

import cv2
import numpy as np

UIT = Path(__file__).parent / "godot3d" / "texturen"
MAAT = 1024
LAGEN = [                       # volgorde = laagnummer in shaders/materiaal.gdshaderinc
    ("plastered_wall", 0), ("red_bricks_04", 0), ("brown_planks_03", 1), ("roof_tiles_14", 0), ("reed_roof_04", 0),
    ("snow_02", 0), ("cobblestone_floor_08", 0), ("knitted_fleece", 0), ("bark_brown_02", 0),
]


def haal(url):
    r = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 (texture downloader)"})
    with urllib.request.urlopen(r, timeout=60) as f:
        return f.read()


def beeld(info, soort):
    url = info[soort]["1k"]["jpg"]["url"]
    b = cv2.imdecode(np.frombuffer(haal(url), np.uint8), cv2.IMREAD_COLOR)
    return cv2.resize(b, (MAAT, MAAT), interpolation=cv2.INTER_AREA).astype(np.float32) / 255


def materiaal(nr, naam, kwart):
    info = json.loads(haal(f"https://api.polyhaven.com/files/{naam}"))
    kleur, normaal, arm = beeld(info, "Diffuse"), beeld(info, "nor_gl"), beeld(info, "arm")
    lin = kleur ** 2.2 * (0.35 + 0.65 * arm[:, :, 2:3])          # rood van arm = schaduw in de kieren
    lin = np.clip(lin / lin.mean(axis=(0, 1)) * 0.25, 0, 1)
    nx, ny = normaal[:, :, 2] * 2 - 1, normaal[:, :, 1] * 2 - 1
    ruw = arm[:, :, 1]
    if naam.startswith("reed"):                                  # zonder de nokrand bovenaan
        lin, nx, ny, ruw = (cv2.resize(np.ascontiguousarray(x[int(MAAT * 0.1):]), (MAAT, MAAT)) for x in (lin, nx, ny, ruw))
    if kwart:                                                    # planken liggen: een kwartslag gedraaid
        lin, ruw = np.rot90(lin), np.rot90(ruw)
        nx, ny = -np.rot90(ny), np.rot90(nx)
    detail = np.dstack([ruw, ny * 0.5 + 0.5, nx * 0.5 + 0.5])
    cv2.imwrite(str(UIT / f"{nr}_kleur.jpg"), (lin ** (1 / 2.2) * 255).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 90])
    cv2.imwrite(str(UIT / f"{nr}_detail.jpg"), (np.clip(detail, 0, 1) * 255).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 93])
    print(nr, naam, "breed", json.loads(haal(f"https://api.polyhaven.com/info/{naam}")).get("dimensions"), "mm")


def tak():
    """Een platte sparrentak van bovenaf: steel onderaan het beeld, twijgen naar de punt toe, overal naalden."""
    s = 2
    b, h = 512 * s, 1024 * s
    helder, alfa, sneeuw = (np.zeros((h, b), np.uint8) for _ in range(3))
    rng = np.random.default_rng(5)

    def naalden(p, q, lang):
        p, q = np.array(p, float), np.array(q, float)
        d = q - p
        l = np.hypot(*d)
        d /= l
        n = np.array([-d[1], d[0]])
        cv2.line(alfa, tuple(int(v) for v in p), tuple(int(v) for v in q), 255, 5 * s)
        cv2.line(helder, tuple(int(v) for v in p), tuple(int(v) for v in q), 70, 5 * s)
        for t in np.arange(0, l, 2.6 * s):
            m = p + d * t
            for kant in (-1, 1):
                r = d * rng.uniform(0.5, 1.0) + n * kant * rng.uniform(0.6, 1.0)
                r /= np.hypot(*r)
                e = m + r * lang * rng.uniform(0.7, 1.1) * (1 - 0.35 * t / l)
                pt = (tuple(int(v) for v in m), tuple(int(v) for v in e))
                cv2.line(alfa, *pt, 255, 2 * s, cv2.LINE_AA)
                cv2.line(helder, *pt, int(rng.uniform(95, 255)), 2 * s, cv2.LINE_AA)
        cv2.line(sneeuw, tuple(int(v) for v in p), tuple(int(v) for v in q), 255, int(lang * 1.15))

    midden, top, voet = b / 2, 40 * s, h - 6
    for i in range(17):
        t = i / 16
        y = voet - (voet - top) * (0.05 + 0.88 * t)
        for kant in (-1, 1):
            l = (235 * (1 - t) ** 0.75 * min(1, 0.55 + t * 2.2) + 22) * s * rng.uniform(0.82, 1.05)
            hoek = np.radians(rng.uniform(40, 54))
            p = (midden, y + rng.uniform(-8, 8) * s)
            q = (np.clip(midden + kant * np.sin(hoek) * l, 14 * s, b - 14 * s), max(12 * s, p[1] - np.cos(hoek) * l))
            naalden(p, q, 25 * s)
            for u in (0.4, 0.68):                               # zijtwijgjes
                if l > 90 * s:
                    v = (p[0] + (q[0] - p[0]) * u, p[1] + (q[1] - p[1]) * u)
                    naalden(v, (v[0] + kant * 8 * s, v[1] - l * 0.3), 20 * s)
    naalden((midden, voet), (midden, top), 28 * s)
    ruis = cv2.resize(rng.random((40, 20)).astype(np.float32), (b, h), interpolation=cv2.INTER_CUBIC)
    zacht = cv2.GaussianBlur(sneeuw, (0, 0), 7 * s).astype(np.float32) / 255 * (0.45 + 0.75 * ruis)
    helder = cv2.dilate(helder, np.ones((3, 3), np.uint8), iterations=6) * (helder == 0) + helder   # geen zwarte randjes
    rgba = np.dstack([np.zeros_like(helder), (np.clip(zacht, 0, 1) * 255).astype(np.uint8), helder, alfa])
    cv2.imwrite(str(UIT / "tak.png"), cv2.resize(rgba, (512, 1024), interpolation=cv2.INTER_AREA))


if __name__ == "__main__":
    UIT.mkdir(exist_ok=True)
    (UIT / ".gdignore").write_text("")
    tak()
    from concurrent.futures import ThreadPoolExecutor
    with ThreadPoolExecutor(5) as pool:
        list(pool.map(lambda x: materiaal(x[0], *x[1]), enumerate(LAGEN)))
