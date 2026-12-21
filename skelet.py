"""Skeletpoppen: een onderdelenvel (hoofd, romp, armen, benen op magenta) wordt een pop met scharnieren.

    python skelet.py maak bakker uitvoer/beelden/personages/skelet_bakker_2.png
    python skelet.py voorbeeld bakker           voorbeeldplaat met loopstanden naar uitvoer/

Het vel komt van `python beelden.py onderdelen --wie bakker`. De onderdelen staan van links naar rechts:
hoofd, romp, arm voor, arm achter, en dan de benen. Zijn er vier beenstukken (boven- en onderbeen), dan
neemt dit script per been het langste stuk: in de praktijk tekent het model daar het hele been met schoen.

De pop komt in godot/beeld/skelet/<naam>/: een png per onderdeel en rig.json met per onderdeel het
scharnierpunt (anker) en op de romp de gewrichten (hals, schouders, heupen). Die getallen mag je met de
hand bijstellen; `voorbeeld` laat zien hoe de pop er dan uitziet. Godot (dorp.gd, class Pop) animeert hem.
"""
from __future__ import annotations

import json
import math
import sys
from pathlib import Path

import cv2
import numpy as np

import beelden

ROOT = Path(__file__).parent
SKELET = ROOT / "godot" / "beeld" / "skelet"
HOOGTE = 220            # hoogte van de samengestelde pop in pixels (Godot schaalt hem naar de plek op het plein)
TEKENVOLGORDE = ["arm_achter", "been_achter", "been_voor", "romp", "hoofd", "arm_voor"]


def dekking(deel: np.ndarray) -> np.ndarray:
    return deel[..., 3] > 128


def bovenmidden(deel: np.ndarray, rij_deel: float = .04) -> list[float]:
    """Het midden van de bovenkant: waar een arm of been vastzit."""
    d = dekking(deel)
    ys = np.nonzero(d.any(1))[0]
    y = int(ys[0] + (ys[-1] - ys[0]) * rij_deel)
    xs = np.nonzero(d[y])[0]
    return [float(xs.mean()), float(y)]


def ondermidden(deel: np.ndarray) -> list[float]:
    """Het midden van de onderkant: de hals onder het hoofd."""
    d = dekking(deel)
    ys = np.nonzero(d.any(1))[0]
    y = int(ys[-1] - (ys[-1] - ys[0]) * .06)
    xs = np.nonzero(d[y])[0]
    return [float(xs.mean()), float(y)]


def neus_rechts(deel: np.ndarray) -> bool:
    """Wijst de voet (onderste stuk van een been) naar rechts?"""
    d = dekking(deel)
    ys = np.nonzero(d.any(1))[0]
    onder = d[ys[-1] - max(3, (ys[-1] - ys[0]) // 10): ys[-1] + 1]
    xs = np.nonzero(onder.any(0))[0]
    boven_x = bovenmidden(deel)[0]
    return (xs.mean() - boven_x) > 0


def maak(naam: str, vel_pad: str, kijkt: str = "rechts"):
    vel = cv2.imread(vel_pad)
    delen = beelden.knip_vel(vel, min_deel=.02)
    if len(delen) < 6:
        raise SystemExit(f"Maar {len(delen)} onderdelen gevonden; er zijn er minstens 6 nodig.")
    hoofd, romp, arm_voor, arm_achter = delen[:4]
    benen = delen[4:]
    if len(benen) >= 4:                                    # per been het langste stuk
        been_voor = max(benen[0:2], key=lambda d: d.shape[0])
        been_achter = max(benen[2:4], key=lambda d: d.shape[0])
    else:
        been_voor, been_achter = benen[0], benen[1]
    stukken = {"hoofd": hoofd, "romp": romp, "arm_voor": arm_voor, "arm_achter": arm_achter,
               "been_voor": been_voor, "been_achter": been_achter}
    for b in ("been_voor", "been_achter"):                 # voeten dezelfde kant op als het gezicht
        if neus_rechts(stukken[b]) != (kijkt == "rechts"):
            stukken[b] = stukken[b][:, ::-1].copy()

    # Schaal: romp tot halverwege plus een been is ongeveer de hele pop zonder hoofd.
    hr, hb, hh = romp.shape[0], max(been_voor.shape[0], been_achter.shape[0]), hoofd.shape[0]
    schaal = HOOGTE / (hh * .8 + hr * .6 + hb)
    map_ = SKELET / naam
    map_.mkdir(parents=True, exist_ok=True)
    rig = {"kijkt": kijkt, "delen": {}, "gewrichten": {}}
    for n, d in stukken.items():
        klein = beelden.verklein(d, (max(1, round(d.shape[1] * schaal)), max(1, round(d.shape[0] * schaal))))
        cv2.imwrite(str(map_ / f"{n}.png"), klein)
        anker = ondermidden(klein) if n == "hoofd" else (bovenmidden(klein, .06) if n.startswith("arm") else bovenmidden(klein))
        rig["delen"][n] = {"bestand": f"{n}.png", "anker": [round(anker[0], 1), round(anker[1], 1)]}

    # Gewrichten op de romp (in rompcoördinaten, linksboven = 0,0).
    r = cv2.imread(str(map_ / "romp.png"), cv2.IMREAD_UNCHANGED)
    d = dekking(r)
    ys = np.nonzero(d.any(1))[0]
    top, onder = ys[0], ys[-1]

    def midden_op(frac, voor=0.0):
        y = int(top + (onder - top) * frac)
        xs = np.nonzero(d[y])[0]
        x = xs.mean() + voor * (xs.max() - xs.min()) * (1 if kijkt == "rechts" else -1)
        return [round(float(x), 1), float(y)]

    rig["gewrichten"] = {
        "hals": midden_op(.04),
        "schouder_voor": midden_op(.12, .08),
        "schouder_achter": midden_op(.12, -.08),
        "heup_voor": midden_op(.55, .06),
        "heup_achter": midden_op(.55, -.06),
    }
    rig["animatie"] = {"been_hoek": 22, "arm_hoek": 16, "arm_voor_hoek": 16, "deinen": 2.0}
    (map_ / "rig.json").write_text(json.dumps(rig, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(f"Pop {naam}: {len(delen)} onderdelen gevonden, opgeslagen in {map_.relative_to(ROOT)}")


# --- voorbeeld (dezelfde opbouw als class Pop in godot/dorp.gd) ---------------------------------------------

def plak(doek, deel, anker, plek, hoek_graden):
    """Plak een onderdeel zo dat zijn anker op `plek` komt, gedraaid om dat anker."""
    h, w = deel.shape[:2]
    M = cv2.getRotationMatrix2D((anker[0], anker[1]), -hoek_graden, 1.0)
    M[0, 2] += plek[0] - anker[0]
    M[1, 2] += plek[1] - anker[1]
    laag = cv2.warpAffine(deel, M, (doek.shape[1], doek.shape[0]), flags=cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0))
    a = laag[..., 3:] / 255.0
    doek[..., :3] = (doek[..., :3] * (1 - a) + laag[..., :3] * a).astype(np.uint8)


def stand(naam: str, fase: float, maat=(200, 330)):
    map_ = SKELET / naam
    rig = json.loads((map_ / "rig.json").read_text(encoding="utf-8"))
    delen = {n: cv2.imread(str(map_ / v["bestand"]), cv2.IMREAD_UNCHANGED) for n, v in rig["delen"].items()}
    an = rig["animatie"]
    g = rig["gewrichten"]
    s = math.sin(fase)
    hoeken = {"been_voor": an["been_hoek"] * s, "been_achter": -an["been_hoek"] * s,
              "arm_voor": -an["arm_voor_hoek"] * s, "arm_achter": an["arm_hoek"] * s,
              "hoofd": 2 * math.sin(2 * fase), "romp": 0}
    deinen = -abs(math.cos(fase)) * an["deinen"]
    doek = np.full((maat[1], maat[0], 3), 235, np.uint8)
    romp_plek = (maat[0] / 2 - delen["romp"].shape[1] / 2, 90 + deinen)   # linksboven van de romp
    plek = {"romp": (romp_plek[0] + rig["delen"]["romp"]["anker"][0], romp_plek[1] + rig["delen"]["romp"]["anker"][1]),
            "hoofd": g["hals"], "arm_voor": g["schouder_voor"], "arm_achter": g["schouder_achter"],
            "been_voor": g["heup_voor"], "been_achter": g["heup_achter"]}
    for n in TEKENVOLGORDE:
        p = plek[n] if n == "romp" else (romp_plek[0] + plek[n][0], romp_plek[1] + plek[n][1])
        plak(doek, delen[n], rig["delen"][n]["anker"], p, hoeken[n])
    return doek


def voorbeeld(naam: str):
    platen = [stand(naam, f) for f in np.linspace(0, 2 * math.pi, 8, endpoint=False)]
    pad = ROOT / "uitvoer" / f"skelet_{naam}.png"
    cv2.imwrite(str(pad), np.hstack(platen))
    print("Voorbeeld:", pad.relative_to(ROOT))


if __name__ == "__main__":
    if len(sys.argv) >= 4 and sys.argv[1] == "maak":
        maak(sys.argv[2], sys.argv[3], sys.argv[4] if len(sys.argv) > 4 else "rechts")
        voorbeeld(sys.argv[2])
    elif len(sys.argv) == 3 and sys.argv[1] == "voorbeeld":
        voorbeeld(sys.argv[2])
    else:
        print(__doc__)
