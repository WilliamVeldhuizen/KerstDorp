"""Maakt de hoofden van de mensen en het paard voor het 3D-dorp (eenmalig; de uitkomst staat in git).

Bron: Poly Haven (polyhaven.com), CC0: marble_bust_01 en horse_head. Het script zet het hoofd recht, snijdt
de sokkel eraf en schrijft per punt een masker: haar, lippen en blos, oog (0.5 wit, 1 iris), baard.
Uitkomst: godot3d/modellen/hoofd.bin en paardenhoofd.bin, gelezen door godot3d/koppen.gd.
Gebruik:  .venv/Scripts/python koppen_maken.py
"""
import json
import urllib.request
from pathlib import Path

import numpy as np

UIT = Path(__file__).parent / "godot3d" / "modellen"


def haal(url):
    r = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 (texture downloader)"})
    with urllib.request.urlopen(r, timeout=60) as f:
        return f.read()


def laad(naam):
    info = json.loads(haal(f"https://api.polyhaven.com/files/{naam}"))["gltf"]["1k"]["gltf"]
    g = json.loads(haal(info["url"]))
    buf = haal(info["include"][g["buffers"][0]["uri"]]["url"])

    def stuk(i, breed):
        a = g["accessors"][i]
        b = g["bufferViews"][a["bufferView"]]
        soort = {5123: np.uint16, 5125: np.uint32, 5126: np.float32}[a["componentType"]]
        begin = b.get("byteOffset", 0) + a.get("byteOffset", 0)
        return np.frombuffer(buf, soort, a["count"] * breed, begin).reshape(-1, breed)

    p = g["meshes"][0]["primitives"][0]
    return stuk(p["attributes"]["POSITION"], 3).astype(float), stuk(p["indices"], 1).reshape(-1, 3).astype(int)


def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def las(v, f):
    """Alleen gebruikte punten; punten op dezelfde plek samen, met een gemiddelde normaal."""
    _, eerste, waar = np.unique(np.round(v, 5), axis=0, return_index=True, return_inverse=True)
    f = waar.ravel()[f]
    f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 0] != f[:, 2])]
    v = v[eerste]
    gebruikt = np.unique(f)
    nieuw = np.full(len(v), -1)
    nieuw[gebruikt] = np.arange(len(gebruikt))
    v, f = v[gebruikt], nieuw[f]
    n = np.zeros_like(v)
    vlak = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    for k in range(3):
        np.add.at(n, f[:, k], vlak)
    return v, n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-9), f


def bewaar(naam, v, n, masker, f):
    f = f[:, [0, 2, 1]]                                  # Godot: met de klok mee is de voorkant
    kop = np.array([len(v), len(f) * 3], np.int32).tobytes()
    data = kop + b"".join(x.astype(np.float32).tobytes() for x in (v, n, masker)) + f.astype(np.int32).tobytes()
    (UIT / naam).write_bytes(data)
    print(naam, len(v), "punten", len(f), "driehoeken", len(data) // 1024, "kB")


def mens():
    v, f = laad("marble_bust_01")
    a, b = np.radians(16.5), np.radians(5.5)             # het beeld kijkt opzij en houdt zijn hoofd schuin
    recht = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]])
    rol = np.array([[np.cos(b), -np.sin(b), 0], [np.sin(b), np.cos(b), 0], [0, 0, 1]])
    v = (v - np.array([-0.005, 0.36, 0.022])) @ recht.T @ rol.T
    hoek = v[f]
    f = f[(hoek[:, :, 1] > -0.142).all(1) & ~((hoek[:, :, 1] < -0.105) & (abs(hoek[:, :, 0]) > 0.062)).any(1)]
    v, n, f = las(v, f)
    neus = v[np.argmax(v[:, 2] * (abs(v[:, 1] + 0.04) < 0.03))]
    v[:, 0] -= neus[0]
    x, y, z = v.T
    ax = abs(x)
    oog_x, mond_y = 0.034, -0.072                        # de ogen staan op y = 0
    oor = ((x > 0.074) | (x < -0.081)) & (z > -0.045) & (z < 0.022) & (y > -0.075) & (y < 0.004)
    lijn = np.where(z > 0.078, 0.060, np.where(z > 0.040, 0.060 - (0.078 - z) / 0.038 * 0.075,
                    np.where(z > -0.02, -0.015, -0.015 - ss(-0.02, -0.075, z) * 0.075)))
    haar = ss(-0.007, 0.007, y - lijn) * ~oor
    wit = (((ax - oog_x) / 0.0145) ** 2 + (y / 0.0068) ** 2 < 1) & (z > 0.07)
    iris = ((ax - oog_x) ** 2 + y ** 2 < 0.0052 ** 2) & wit
    boog = 0.0185 + 0.004 * np.sin((ax - 0.014) / 0.045 * 3.1)
    brauw = ss(0.0045, 0.0015, abs(y - boog)) * ss(0.012, 0.016, ax) * ss(0.062, 0.054, ax) * (z > 0.05)
    lip = ((x / 0.026) ** 2 + ((y - mond_y) / 0.0085) ** 2 < 1) & (z > 0.08)
    blos = ss(0.026, 0.0, np.hypot(ax - 0.043, y + 0.038)) * (z > 0.03)
    baard = ss(0.0, 0.012, mond_y + 0.012 + ss(0.02, 0.065, ax) * 0.055 - y)
    baard = baard * ss(-0.142, -0.12, y + 0.02 * (z < 0)) * ss(-0.01, 0.02, z) * ~lip * ~oor
    snor = ss(0.007, 0.003, abs(y - (mond_y + 0.0125 - ss(0.0, 0.03, ax) * 0.006))) * (ax < 0.034) * (z > 0.08)
    masker = np.stack([np.maximum(haar, brauw * 0.75), np.where(lip, 1.0, blos * 0.45),
                       np.where(iris, 1.0, np.where(wit, 0.5, 0.0)), np.maximum(baard, snor)], 1)
    # mondhoeken iets omhoog, en de maten van poppetje.gd: kin op y = -0.03, schedel met een straal van 0.24
    p = v.copy()
    p[:, 1] += 0.0045 * np.clip(ax / 0.026, 0, 1.3) ** 2 * ss(0.02, 0.004, abs(y - mond_y)) * (z > 0.06)
    p *= 2.02
    p[:, 1] += 0.215
    p[:, 2] = p[:, 2] * 0.98 - 0.012
    bewaar("hoofd.bin", p, n, masker, f)


def paard():
    v, f = laad("horse_head")
    v, n, f = las(v, f[(v[f][:, :, 1] > 0.0605).all(1)])       # zonder sokkel
    x, y, z = v.T
    rand = np.interp(y, [0.18, 0.2, 0.24, 0.31, 0.37, 0.42], [0.085, 0.078, 0.052, 0.004, -0.066, -0.075])
    oor = (y > 0.372) & (abs(abs(x) - 0.026) < 0.017) & (z > 0.075)
    manen = np.maximum(ss(-0.006, 0.006, -z - rand) * (y > 0.185), 1.0 * ((x < -0.047) & (y > 0.215) & (z < 0.05)))
    manen = np.maximum(manen, y > 0.366) * ~oor
    snuit = ss(0.15, 0.20, z)
    oog = (np.hypot(z - 0.14, y - 0.348) < 0.0075) & (abs(x) > 0.02)
    bewaar("paardenhoofd.bin", v, n, np.stack([manen, snuit, 1.0 * oog, y * 0], 1), f)


if __name__ == "__main__":
    mens()
    paard()
