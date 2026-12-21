"""Basiskalibratie via de bridge: welk beamerpixel valt op welk stuk papier?

    python kalibratie.py              tegen een draaiende bridge (python bridge.py)
    python kalibratie.py --poort 8765

Stappen:
 1. Zwart en wit projecteren: waar licht iets op? Dat is papier (of iets anders lichts).
 2. Gray-code-strepen projecteren (horizontaal en verticaal, elk met het negatief):
    zo weet elk camerapixel bij welke beamerkolom en -rij het hoort.
 3. Vlakken zoeken: elk plat stuk papier heeft zijn eigen homografie camera -> beamer.
    Met RANSAC pakken we telkens het grootste vlak en zoeken daarna in de rest verder.
    Zo valt de L-vorm (vloerstrook + achterwand) vanzelf uiteen in losse vlakken.
 4. Per vlak de vier hoeken, in camera- en in beamerpixels, naar kalibratie.json
    (hoort bij deze opstelling, niet in git) plus een masker: alles buiten de vlakken blijft zwart.

Tussenbeelden komen in uitvoer/kalibratie/ (niet in git).
"""
from __future__ import annotations

import argparse
import datetime as dt
import json
import math
from pathlib import Path

import cv2
import numpy as np

from bridge.client import BridgeClient

ROOT = Path(__file__).parent
UIT = ROOT / "uitvoer" / "kalibratie"


def gray_patronen(lengte: int, fijnste_bit: int):
    """(bit, patroon) per bit, grof naar fijn. patroon[i] = 1 als gray(i) die bit heeft."""
    bits = math.ceil(math.log2(lengte))
    idx = np.arange(lengte)
    gray = idx ^ (idx >> 1)
    return [(b, ((gray >> b) & 1).astype(np.uint8)) for b in range(bits - 1, fijnste_bit - 1, -1)]


def decodeer(bits: list[np.ndarray], fijnste_bit: int) -> np.ndarray:
    """Gray-bits (grof naar fijn) -> positie, het midden van het blokje dat de fijnste bit nog onderscheidt."""
    g = np.zeros(bits[0].shape, np.int32)
    for bit in bits:
        g = (g << 1) | bit
    b = g.copy()
    shift = g >> 1
    while shift.any():
        b ^= shift
        shift >>= 1
    return (b << fijnste_bit) + (1 << fijnste_bit) // 2 if fijnste_bit else b


def scan_as(client, bw, bh, as_, fijnste_bit, wacht_ms, n, drempel, log):
    lengte = bw if as_ == "x" else bh
    bits, geldig = [], None
    for b, rij in gray_patronen(lengte, fijnste_bit):
        p = np.repeat(rij[None, :], bh, 0) if as_ == "x" else np.repeat(rij[:, None], bw, 1)
        p = (p * 255).astype(np.uint8)
        pos = grijs(client.projecteer(p, foto=True, wacht_ms=wacht_ms, n=n))
        neg = grijs(client.projecteer(255 - p, foto=True, wacht_ms=wacht_ms, n=n))
        verschil = pos - neg
        bits.append((verschil > 0).astype(np.int32))
        ok = np.abs(verschil) > drempel
        geldig = ok if geldig is None else geldig & ok
        log(f"  {as_}-bit {b}: {ok.mean() * 100:4.0f}% duidelijk")
    return decodeer(bits, fijnste_bit), geldig


def grijs(beeld):
    return cv2.cvtColor(beeld, cv2.COLOR_BGR2GRAY).astype(np.float32)


def zoek_homografieen(cam_pts, proj_pts, min_punten, max_vlakken=4, fout=3.0):
    """Herhaalde RANSAC op een steekproef: telkens het vlak met de meeste punten, dan verder in de rest."""
    hs, over = [], np.arange(len(cam_pts))
    for _ in range(max_vlakken):
        if len(over) < min_punten:
            break
        H, inl = cv2.findHomography(cam_pts[over], proj_pts[over], cv2.RANSAC, fout, maxIters=4000)
        if H is None or inl.sum() < min_punten:
            break
        inl = inl.ravel().astype(bool)
        H, _ = cv2.findHomography(cam_pts[over][inl], proj_pts[over][inl], 0)  # kleinste kwadraten op de inliers
        hs.append(H)
        over = over[~inl]
    return hs


def wijs_pixels_toe(hs, cam_pts, proj_pts, maat, fout=4.0, min_oppervlak=0.002):
    """Elk geldig camerapixel naar het vlak waarvan de homografie het best klopt.

    Per vlak blijft het grootste samenhangende stuk over, met de gaten dicht. Dat masker
    is dicht en scherp, zodat de hoeken nauwkeurig te vinden zijn.
    """
    fouten = np.stack([np.linalg.norm(cv2.perspectiveTransform(cam_pts[None], H)[0] - proj_pts, axis=1) for H in hs])
    beste = np.argmin(fouten, 0)
    goed = fouten[beste, np.arange(len(beste))] < fout
    vlakken = []
    for i, H in enumerate(hs):
        sel = goed & (beste == i)
        masker = np.zeros((maat[1], maat[0]), np.uint8)
        pts = cam_pts[sel].astype(np.int32)
        masker[pts[:, 1], pts[:, 0]] = 255
        masker = cv2.morphologyEx(masker, cv2.MORPH_CLOSE, np.ones((7, 7), np.uint8))
        masker = cv2.morphologyEx(masker, cv2.MORPH_OPEN, np.ones((7, 7), np.uint8))
        contouren, _ = cv2.findContours(masker, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
        if not contouren:
            continue
        c = max(contouren, key=cv2.contourArea)
        if cv2.contourArea(c) < min_oppervlak * maat[0] * maat[1]:
            continue
        vol = np.zeros_like(masker)
        cv2.drawContours(vol, [c], -1, 255, cv2.FILLED)
        binnen = vol[cam_pts[:, 1].astype(int), cam_pts[:, 0].astype(int)] > 0
        sel = sel & binnen
        H, _ = cv2.findHomography(cam_pts[sel], proj_pts[sel], cv2.RANSAC, 2.0)  # opnieuw, met alle punten van dit vlak
        vlakken.append({"H": H, "masker": vol, "punten": int(sel.sum())})
    return sorted(vlakken, key=lambda v: -v["punten"])


def hoeken(masker: np.ndarray) -> np.ndarray:
    """Vier hoeken van een (ongeveer) vierhoekig masker, linksboven met de klok mee."""
    contouren, _ = cv2.findContours(masker, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    c = max(contouren, key=cv2.contourArea)
    hull = cv2.convexHull(c)
    for eps in np.linspace(0.01, 0.1, 19):
        benadering = cv2.approxPolyDP(hull, eps * cv2.arcLength(hull, True), True)
        if len(benadering) == 4:
            break
    else:
        benadering = cv2.boxPoints(cv2.minAreaRect(c))
    p = benadering.reshape(-1, 2).astype(np.float32)
    midden = p.mean(0)
    p = p[np.argsort(np.arctan2(p[:, 1] - midden[1], p[:, 0] - midden[0]))]  # met de klok mee (y omlaag)
    start = int(np.argmin(p.sum(1)))                                      # linksboven
    return np.roll(p, -start, 0)


def main():
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument("--poort", type=int, default=8765)
    a.add_argument("--wacht-ms", type=int, default=None, help="wachttijd na elk patroon (standaard die van de bridge)")
    a.add_argument("--frames", type=int, default=2, help="frames per foto middelen")
    a.add_argument("--fijnste-bit", type=int, default=2, help="fijnere strepen overslaan; de homografie middelt het weg")
    a.add_argument("--drempel", type=float, default=12, help="minimaal verschil patroon/negatief (grijswaarde)")
    args = a.parse_args()

    UIT.mkdir(parents=True, exist_ok=True)
    regels = []

    def log(s):
        print(s)
        regels.append(s)

    client = BridgeClient(args.poort)
    st = client.status()
    bw, bh = st["beamer"]["breedte"], st["beamer"]["hoogte"]
    log(f"Beamer {bw}x{bh}, camera {st['camera']['naam']} {st['camera']['breedte']}x{st['camera']['hoogte']}")

    # 1. Zwart en wit
    zwart = client.projecteer(np.zeros((bh, bw, 3), np.uint8), foto=True, wacht_ms=args.wacht_ms, n=args.frames)
    wit = client.projecteer(np.full((bh, bw, 3), 255, np.uint8), foto=True, wacht_ms=args.wacht_ms, n=args.frames)
    cv2.imwrite(str(UIT / "1_zwart.png"), zwart)
    cv2.imwrite(str(UIT / "1_wit.png"), wit)
    licht = cv2.GaussianBlur(grijs(wit) - grijs(zwart), (5, 5), 0)
    contrast = float(np.percentile(licht, 99))
    log(f"Contrast wit-zwart: {contrast:.0f} (onder ~40 is te weinig: lampen uit, belichting omhoog)")
    _, verlicht = cv2.threshold(np.clip(licht, 0, 255).astype(np.uint8), 0, 255, cv2.THRESH_BINARY + cv2.THRESH_OTSU)
    cv2.imwrite(str(UIT / "1_verlicht.png"), verlicht)

    # 2. Gray code
    log("Gray-code scannen...")
    px, gx = scan_as(client, bw, bh, "x", args.fijnste_bit, args.wacht_ms, args.frames, args.drempel, log)
    py, gy = scan_as(client, bw, bh, "y", args.fijnste_bit, args.wacht_ms, args.frames, args.drempel, log)
    client.projecteer(np.zeros((bh, bw, 3), np.uint8))
    geldig = gx & gy & (verlicht > 0) & (px < bw) & (py < bh)
    ys, xs = np.nonzero(geldig)
    log(f"Gedecodeerde pixels: {len(xs)} ({geldig.mean() * 100:.1f}% van het camerabeeld)")
    if len(xs) < 2000:
        raise SystemExit("Te weinig bruikbare pixels. Kijk naar uitvoer/kalibratie/1_*.png: ziet de camera het beamerbeeld?")
    kaart = np.zeros((*geldig.shape, 3), np.uint8)
    kaart[..., 2] = np.where(geldig, px * 255 // bw, 0)
    kaart[..., 1] = np.where(geldig, py * 255 // bh, 0)
    cv2.imwrite(str(UIT / "2_kaart.png"), kaart)

    # 3. Vlakken
    cam_pts = np.stack([xs, ys], 1).astype(np.float32)
    proj_pts = np.stack([px[ys, xs], py[ys, xs]], 1).astype(np.float32)
    cam_maat = (geldig.shape[1], geldig.shape[0])
    stap = max(1, len(xs) // 60000)  # steekproef: genoeg voor RANSAC, niet te traag
    hs = zoek_homografieen(cam_pts[::stap], proj_pts[::stap], min_punten=max(500, len(xs) // stap // 50))
    vlakken = wijs_pixels_toe(hs, cam_pts, proj_pts, cam_maat)
    if not vlakken:
        raise SystemExit("Geen vlakken gevonden.")

    # 4. Hoeken en masker
    overzicht = wit.copy()
    masker_beamer = np.zeros((bh, bw), np.uint8)
    uit = []
    for i, v in enumerate(vlakken):
        cam_hoeken = hoeken(v["masker"])
        beamer_hoeken = cv2.perspectiveTransform(cam_hoeken[None], v["H"])[0]
        cv2.fillConvexPoly(masker_beamer, beamer_hoeken.round().astype(np.int32), 255)
        cv2.polylines(overzicht, [cam_hoeken.astype(np.int32)], True, (0, 0, 255), 3)
        cv2.putText(overzicht, f"vlak {i}", tuple(cam_hoeken.mean(0).astype(int)), cv2.FONT_HERSHEY_SIMPLEX, 1.5, (0, 0, 255), 3)
        uit.append({
            "naam": None,
            "punten": v["punten"],
            "hoeken_camera": cam_hoeken.round(1).tolist(),
            "hoeken_beamer": beamer_hoeken.round(1).tolist(),
            "homografie_camera_naar_beamer": v["H"].tolist(),
        })
        log(f"Vlak {i}: {v['punten']} punten, beamerhoeken {beamer_hoeken.round().astype(int).tolist()}")
    cv2.imwrite(str(UIT / "3_vlakken.png"), overzicht)
    cv2.imwrite(str(UIT / "4_masker_beamer.png"), masker_beamer)

    # Controle: alleen de vlakken wit, de rest zwart. Valt er licht naast het papier, dan zie je dat hier.
    controle = client.projecteer(cv2.cvtColor(masker_beamer, cv2.COLOR_GRAY2BGR), foto=True, wacht_ms=args.wacht_ms, n=args.frames)
    cv2.imwrite(str(UIT / "5_controle.png"), controle)
    client.projecteer(np.zeros((bh, bw, 3), np.uint8))

    resultaat = {
        "wanneer": dt.datetime.now().isoformat(timespec="seconds"),
        "beamer": [bw, bh],
        "camera": list(cam_maat),
        "vlakken": uit,
        "masker": "uitvoer/kalibratie/4_masker_beamer.png",
    }
    (ROOT / "kalibratie.json").write_text(json.dumps(resultaat, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    log(f"{len(uit)} vlakken opgeslagen in kalibratie.json. Bekijk uitvoer/kalibratie/3_vlakken.png en 5_controle.png.")
    (UIT / "log.txt").write_text("\n".join(regels) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
