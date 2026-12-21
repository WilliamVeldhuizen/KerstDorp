"""Skeletpoppen: een onderdelenvel (hoofd, romp, armen, benen op magenta) wordt een pop met scharnieren.

    python skelet.py maak bakker                kiest zelf het beste vel van deze persoon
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


def kin(hoofd: np.ndarray) -> list[float]:
    """Waar het hoofd op de romp zit. Eindigt het hoofd in een lange smalle hals, dan bij de kin
    (de hals verdwijnt achter de kraag), anders het midden van de onderkant."""
    d = dekking(hoofd)
    breedte = d.sum(1)
    ys = np.nonzero(breedte)[0]
    smal = breedte < .45 * breedte.max()
    y = ys[-1]
    while y > ys[0] and smal[y]:
        y -= 1
    if (ys[-1] - y) > .15 * (ys[-1] - ys[0]):              # lange hals
        xs = np.nonzero(d[ys[-1] - 1])[0]
        return [float(xs.mean()), float(y + 2)]
    return ondermidden(hoofd)


def neus_rechts(deel: np.ndarray) -> bool:
    """Wijst de voet (onderste stuk van een been) naar rechts?"""
    d = dekking(deel)
    ys = np.nonzero(d.any(1))[0]
    onder = d[ys[-1] - max(3, (ys[-1] - ys[0]) // 10): ys[-1] + 1]
    xs = np.nonzero(onder.any(0))[0]
    boven_x = bovenmidden(deel)[0]
    return (xs.mean() - boven_x) > 0


def gezicht_rechts(hoofd: np.ndarray) -> bool:
    """Kijkt het hoofd naar rechts? Het gezicht (huidkleur, neus) zit aan de voorkant, haar en hoed achter."""
    hsv = cv2.cvtColor(hoofd[..., :3], cv2.COLOR_BGR2HSV)
    huid = cv2.inRange(hsv, (0, 35, 90), (25, 180, 255)) > 0
    huid &= dekking(hoofd)
    xs = np.nonzero(dekking(hoofd).any(0))[0]
    if huid.sum() < 20:
        return True
    return np.nonzero(huid)[1].mean() > (xs[0] + xs[-1]) / 2


def kies_vel(naam: str) -> str | None:
    """Het bruikbaarste onderdelenvel: precies 8 (anders 6 of meer) uitgeknipte delen, de meeste dekking."""
    beste, score = None, -1
    for p in sorted((ROOT / "uitvoer" / "beelden" / "personages").glob(f"skelet_{naam}_*.png")):
        delen = beelden.knip_vel(cv2.imread(str(p)), min_deel=.02)
        n = len(delen)
        if n < 6:
            continue
        s = (2 if n == 8 else 1) * 1e9 + sum(int(dekking(d).sum()) for d in delen)
        if s > score:
            beste, score = str(p), s
    return beste


def heeft_voet(deel: np.ndarray) -> bool:
    """Steekt er onderaan een schoen uit? De onderste rijen zijn dan duidelijk breder dan het been erboven."""
    d = dekking(deel)
    ys = np.nonzero(d.any(1))[0]
    h = ys[-1] - ys[0]
    def breedte(a, b):
        xs = np.nonzero(d[ys[0] + int(h * a): ys[0] + int(h * b) + 1].any(0))[0]
        return int(np.ptp(xs)) + 1 if len(xs) else 0
    return breedte(.88, 1.0) > 1.25 * breedte(.45, .65)


def kies_benen(stukken: list[np.ndarray]) -> list[tuple]:
    """Per been (voor, achter): (heel been, None) of (bovenbeen, onderbeen met voet)."""
    langste = max(d.shape[0] for d in stukken)
    paren = [stukken[i:i + 2] for i in range(0, len(stukken) - 1, 2)][:2]
    if len(paren) < 2:                                       # maar drie stukken: twee benen eruit kiezen
        voeten = [d for d in stukken if heeft_voet(d)] or stukken
        voeten = sorted(voeten, key=lambda d: -d.shape[0])
        return [(voeten[0], None), (voeten[min(1, len(voeten) - 1)], None)]
    uit = []
    for a, b in paren:
        va, vb = heeft_voet(a), heeft_voet(b)
        if va and vb:
            uit.append((max(a, b, key=lambda d: d.shape[0]), None))
        elif va or vb:
            voet, ander = (a, b) if va else (b, a)
            if voet.shape[0] >= .8 * langste:                # lang stuk met voet: een heel been
                uit.append((voet, None))
            else:                                            # bovenbeen + onderbeen: een knie
                uit.append((ander, voet))
        else:
            uit.append((max(a, b, key=lambda d: d.shape[0]), None))
    return uit


def maak(naam: str, vel_pad: str, kijkt: str | None = None):
    vel = cv2.imread(vel_pad)
    delen = beelden.knip_vel(vel, min_deel=.02)
    if len(delen) < 6:
        raise SystemExit(f"Maar {len(delen)} onderdelen gevonden; er zijn er minstens 6 nodig.")
    hoofd, romp, arm_voor, arm_achter = delen[:4]
    (been_voor, onder_voor), (been_achter, onder_achter) = kies_benen(delen[4:])
    if kijkt is None:
        kijkt = "rechts" if gezicht_rechts(hoofd) else "links"
    stukken = {"hoofd": hoofd, "romp": romp, "arm_voor": arm_voor, "arm_achter": arm_achter,
               "been_voor": been_voor, "been_achter": been_achter}
    if onder_voor is not None:
        stukken["onderbeen_voor"] = onder_voor
    if onder_achter is not None:
        stukken["onderbeen_achter"] = onder_achter
    for b in ("been_voor", "been_achter", "onderbeen_voor", "onderbeen_achter"):   # voeten naar voren
        if b in stukken and heeft_voet(stukken[b]) and neus_rechts(stukken[b]) != (kijkt == "rechts"):
            stukken[b] = stukken[b][:, ::-1].copy()

    # Schaal: romp tot halverwege plus een been is ongeveer de hele pop zonder hoofd.
    beenlengte = lambda kant: stukken[f"been_{kant}"].shape[0] * (.92 if f"onderbeen_{kant}" in stukken else 1) + \
        (stukken[f"onderbeen_{kant}"].shape[0] if f"onderbeen_{kant}" in stukken else 0)
    hr, hb, hh = romp.shape[0], max(beenlengte("voor"), beenlengte("achter")), hoofd.shape[0]
    schaal = HOOGTE / (hh * .8 + hr * .6 + hb)
    map_ = SKELET / naam
    map_.mkdir(parents=True, exist_ok=True)
    rig = {"kijkt": kijkt, "delen": {}, "gewrichten": {}}
    for n, d in stukken.items():
        klein = beelden.verklein(d, (max(1, round(d.shape[1] * schaal)), max(1, round(d.shape[0] * schaal))))
        cv2.imwrite(str(map_ / f"{n}.png"), klein)
        anker = kin(klein) if n == "hoofd" else (bovenmidden(klein, .06) if n.startswith("arm") else bovenmidden(klein))
        rig["delen"][n] = {"bestand": f"{n}.png", "anker": [round(anker[0], 1), round(anker[1], 1)]}
        if n.startswith("been_") and f"onder{n}" in stukken:  # knie: onderaan het bovenbeen, iets erin
            dk = dekking(klein)
            ys = np.nonzero(dk.any(1))[0]
            y = int(ys[-1] - (ys[-1] - ys[0]) * .08)
            rig["delen"][n]["knie"] = [round(float(np.nonzero(dk[y])[0].mean()), 1), float(y)]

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
    h = cv2.imread(str(map_ / "hoofd.png"), cv2.IMREAD_UNCHANGED)
    rig["hoofd_achter_romp"] = bool(rig["delen"]["hoofd"]["anker"][1] < h.shape[0] * .85)
    rig["animatie"] = {"been_hoek": 22, "arm_hoek": 16, "arm_voor_hoek": 16, "deinen": 2.0, "knie_hoek": 28}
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
    volgorde = list(TEKENVOLGORDE)
    if rig.get("hoofd_achter_romp"):
        volgorde.remove("hoofd")
        volgorde.insert(volgorde.index("romp"), "hoofd")
    for n in volgorde:
        p = plek[n] if n == "romp" else (romp_plek[0] + plek[n][0], romp_plek[1] + plek[n][1])
        if n.startswith("been_") and "knie" in rig["delen"][n]:
            # onderbeen eerst (achter het bovenbeen), gedraaid om de knie
            anker, knie = rig["delen"][n]["anker"], rig["delen"][n]["knie"]
            r = math.radians(hoeken[n])
            dx, dy = knie[0] - anker[0], knie[1] - anker[1]
            kp = (p[0] + dx * math.cos(r) - dy * math.sin(r), p[1] + dx * math.sin(r) + dy * math.cos(r))
            kant = n.split("_")[1]
            buig = an.get("knie_hoek", 28) * max(0.0, math.cos(fase) if kant == "voor" else -math.cos(fase))
            plak(doek, delen["onder" + n], rig["delen"]["onder" + n]["anker"], kp, hoeken[n] + buig)
        plak(doek, delen[n], rig["delen"][n]["anker"], p, hoeken[n])
    return doek


def voorbeeld(naam: str):
    platen = [stand(naam, f) for f in np.linspace(0, 2 * math.pi, 8, endpoint=False)]
    pad = ROOT / "uitvoer" / f"skelet_{naam}.png"
    cv2.imwrite(str(pad), np.hstack(platen))
    print("Voorbeeld:", pad.relative_to(ROOT))


if __name__ == "__main__":
    if len(sys.argv) == 3 and sys.argv[1] == "maak":            # het beste vel zelf kiezen
        vel = kies_vel(sys.argv[2])
        if not vel:
            raise SystemExit(f"Geen bruikbaar onderdelenvel voor {sys.argv[2]}.")
        maak(sys.argv[2], vel)
        voorbeeld(sys.argv[2])
    elif len(sys.argv) >= 4 and sys.argv[1] == "maak":
        maak(sys.argv[2], sys.argv[3], sys.argv[4] if len(sys.argv) > 4 else None)
        voorbeeld(sys.argv[2])
    elif len(sys.argv) == 3 and sys.argv[1] == "voorbeeld":
        voorbeeld(sys.argv[2])
    else:
        print(__doc__)


# --- arrenslee: slee + paardenlijf in één stuk, vier losse benen ---------------------------------------------

SLEE_SCHAAL = .3


def maak_slee(vel_pad: str, buik: int = 405, staart_tot: int = 635, grond: int = 560,
              benen_x: tuple = (860, 838, 685, 662)):
    """Het vel (python beelden.py slee): links de slee met paard (benen worden weggehaald), dan vier benen:
    voor-dichtbij, voor-ver, achter-dichtbij, achter-ver. Getallen zijn vel-coördinaten; bijstellen kan hier."""
    vel = cv2.imread(vel_pad)
    b, g, r = [vel[..., i].astype(np.int16) for i in range(3)]
    magenta = (r > 150) & (b > 150) & (g < 110) & (np.abs(r - b) < 90)
    n, lab, st, _ = cv2.connectedComponentsWithStats((~magenta).astype(np.uint8) * 255)
    delen = sorted([i for i in range(1, n) if st[i, 4] > 2000], key=lambda i: st[i, 0])
    lijf_i, been_i = delen[0], delen[1:5]
    map_ = SKELET / "_slee"
    map_.mkdir(parents=True, exist_ok=True)

    # Lijf: getekende benen onder de buik weg (de staart blijft).
    x0, y0, w0, h0 = st[lijf_i][:4]
    lijf = (lab == lijf_i)
    lijf[buik:, staart_tot:x0 + w0] &= False
    lijf_rgba = beelden.ontmagenta(vel[y0:y0 + h0, x0:x0 + w0], (lijf[y0:y0 + h0, x0:x0 + w0] * 255).astype(np.uint8))
    maat = lambda a: (max(1, round(a.shape[1] * SLEE_SCHAAL)), max(1, round(a.shape[0] * SLEE_SCHAAL)))
    cv2.imwrite(str(map_ / "lijf.png"), beelden.verklein(lijf_rgba, maat(lijf_rgba)))

    rig = {"lijf": "lijf.png", "grond": round((grond - y0) * SLEE_SCHAAL, 1), "benen": []}
    namen = ["voor_dichtbij", "voor_ver", "achter_dichtbij", "achter_ver"]
    fasen = [.25, .75, 0.0, .5]                               # stapgang: achter, voor, achter, voor
    for nr, (i, naam, x) in enumerate(zip(been_i, namen, benen_x)):
        bx, by, bw, bh = st[i][:4]
        m = (lab[by:by + bh, bx:bx + bw] == i).astype(np.uint8) * 255
        rgba = beelden.verklein(beelden.ontmagenta(vel[by:by + bh, bx:bx + bw], m), maat(m))
        cv2.imwrite(str(map_ / f"{naam}.png"), rgba)
        draai = [round(rgba.shape[1] / 2, 1), round(rgba.shape[0] * .22, 1)]   # het gewricht: in de dij
        hoef = grond - bh * .78                                # gewricht zo hoog dat de hoef op de grond staat
        rig["benen"].append({"naam": naam, "bestand": f"{naam}.png", "anker": draai,
                             "plek": [round((x - x0) * SLEE_SCHAAL, 1), round((hoef - y0) * SLEE_SCHAAL, 1)],
                             "fase": fasen[nr], "ver": "ver" in naam})
    rig["animatie"] = {"been_hoek": 20, "deinen": 1.5}
    (map_ / "rig.json").write_text(json.dumps(rig, indent=1) + "\n", encoding="utf-8")
    print("Arrenslee opgeslagen in", map_.relative_to(ROOT))


def stand_slee(fase: float, maat=(380, 200)) -> np.ndarray:
    map_ = SKELET / "_slee"
    rig = json.loads((map_ / "rig.json").read_text(encoding="utf-8"))
    doek = np.full((maat[1], maat[0], 3), 235, np.uint8)
    lijf = cv2.imread(str(map_ / rig["lijf"]), cv2.IMREAD_UNCHANGED)
    ox, oy = 20, maat[1] - 20 - rig["grond"] - abs(math.cos(2 * fase)) * rig["animatie"]["deinen"]
    for ver in (True, False):                                  # verre benen eerst, alle benen achter het lijf
        for b in rig["benen"]:
            if b["ver"] != ver:
                continue
            d = cv2.imread(str(map_ / b["bestand"]), cv2.IMREAD_UNCHANGED)
            hoek = rig["animatie"]["been_hoek"] * math.sin(fase + b["fase"] * 2 * math.pi)
            plak(doek, d, b["anker"], (ox + b["plek"][0], oy + b["plek"][1]), hoek)
    plak(doek, lijf, (0, 0), (ox, oy), 0)
    return doek


def voorbeeld_slee():
    pad = ROOT / "uitvoer" / "skelet_slee.png"
    cv2.imwrite(str(pad), np.vstack([np.hstack([stand_slee(f) for f in np.linspace(0, 2 * math.pi, 4, endpoint=False)])]))
    print("Voorbeeld:", pad.relative_to(ROOT))
