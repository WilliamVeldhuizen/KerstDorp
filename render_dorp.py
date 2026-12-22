"""Rekent een dorp van de 3D-show vooraf door met Blender Cycles; de uitkomst komt in godot3d/platen/<thema>/.

De show (godot3d/plaat.gd) legt dat beeld met zijn diepte achter de mensen: gevels, bomen en sneeuw zijn dan zo mooi als
in een film en kosten de videokaart bijna niets. Het licht zit in vier lagen, zodat lampen nog aan en uit kunnen.

Eenmalig nodig: Blender uitgepakt in gereedschap/, en `python modellen_halen.py`.
Gebruik:  .venv/Scripts/python render_dorp.py hollands [giethoorn alpen breestraat] [--proef] [--draden 24]
"""
import argparse
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

import cv2
import numpy as np
import OpenEXR

HIER = Path(__file__).resolve().parent
sys.path.insert(0, str(HIER / "render"))
import grond  # noqa: E402

WERK = HIER / "uitvoer" / "render"
LICHT = {"maan": (2.0, 2.2), "ramen": (16.0, 3.0), "lantaarns": (16.0, 3.0), "lampjes": (16.0, 3.0)}     # hoogste waarde en macht, zie plaat.gdshader
LAAG = subprocess.BELOW_NORMAL_PRIORITY_CLASS if os.name == "nt" else 0


def lees_exr(pad):
    uit = {}
    for deel in OpenEXR.File(str(pad)).parts:
        for naam, k in deel.channels.items():
            uit[naam] = k.pixels
    lagen = {n.split(".")[0]: b for n, b in uit.items()}
    lagen["normaal"] = np.dstack([uit[f"normaal.{as_}"] for as_ in "XYZ"])
    return lagen


def verpak(thema):
    doel = HIER / "godot3d" / "platen" / thema
    doel.mkdir(parents=True, exist_ok=True)
    e = lees_exr(WERK / f"{thema}_1_ruw.exr")
    rng = np.random.default_rng(1)

    def jpg(naam, b, kwaliteit=93):
        b = np.clip(b * 255 + rng.uniform(-0.5, 0.5, b.shape) + 0.5, 0, 255).astype(np.uint8)
        cv2.imwrite(str(doel / f"{naam}.jpg"), b[..., ::-1], [cv2.IMWRITE_JPEG_QUALITY, kwaliteit, cv2.IMWRITE_JPEG_SAMPLING_FACTOR, cv2.IMWRITE_JPEG_SAMPLING_FACTOR_444])

    for naam, (hoogste, macht) in LICHT.items():
        jpg(naam, np.clip(np.nan_to_num(e[naam][..., :3]) / hoogste, 0, 1) ** (1 / macht))
    n = e["normaal"][..., :3]
    jpg("normaal", np.dstack([n[..., 0], n[..., 2], -n[..., 1]]) * 0.5 + 0.5, 88)
    d = e["diepte"].squeeze().astype(np.float64)
    alfa = np.clip(e["alfa"].squeeze(), 0, 1)
    d = np.where((alfa < 0.5) | (d > 5000), 5000, d)
    code = np.round(np.clip(4.0 / d, 0, 1) * 65535).astype(np.uint16)
    cv2.imwrite(str(doel / "diepte.png"), np.dstack([(alfa * 255).round(), code & 255, code >> 8]).astype(np.uint8), [cv2.IMWRITE_PNG_COMPRESSION, 9])
    shutil.copy(WERK / f"{thema}_lampjes.json", doel / "lampjes.json")
    print(thema, sum(f.stat().st_size for f in doel.iterdir()) // 1024, "kB in", doel)


def main():
    p = argparse.ArgumentParser()
    p.add_argument("thema", nargs="+")
    p.add_argument("--proef", action="store_true", help="snel en korrelig")
    p.add_argument("--draden", default="24")
    p.add_argument("--alleen-inpakken", action="store_true")
    a = p.parse_args()
    WERK.mkdir(parents=True, exist_ok=True)
    blender = next(iter(sorted((HIER / "gereedschap").glob("blender-*/blender.exe"), reverse=True)), None) or shutil.which("blender")
    godot = shutil.which("godot_console") or shutil.which("godot")
    for t in a.thema:
        if not a.alleen_inpakken:
            subprocess.run([godot, "--position", "7780,200", "--resolution", "320x180", "--path", str(HIER / "godot3d"), "-s", "uitlezen.gd", "--", t, (WERK / t).as_posix()],
                           check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=120)
            grond.maak(json.loads((WERK / f"{t}.json").read_text()), WERK / f"{t}_grond.npz")
            maat = ["--maat", "1280", "--stralen", "48"] if a.proef else ["--maat", "1920", "--stralen", "160"]
            r = subprocess.run([str(blender), "-b", "--factory-startup", "--python-exit-code", "3", "-P", str(HIER / "render" / "scene.py"), "--", t, str(WERK), "--draden", a.draden, *maat],
                               capture_output=True, text=True, errors="replace", creationflags=LAAG)
            if r.returncode or "KLAAR" not in r.stdout:
                sys.exit(r.stdout[-3000:] + r.stderr[-3000:])
        verpak(t)


if __name__ == "__main__":
    main()
