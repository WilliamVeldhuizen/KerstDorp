"""Geschilderde dorpsbeelden laten maken via OpenRouter, met het vectordorp als bouwtekening.

    python beelden.py maak                      3 varianten met het standaardmodel
    python beelden.py maak --aantal 1 --model google/gemini-nano-banana-3 --extra "meer sneeuw op de daken"
    python beelden.py kies uitvoer/beelden/<bestand>.png   gebruik deze in de Godot-show
    python beelden.py terug                     terug naar het vectordorp

Het model krijgt het vectordorp zonder mensjes en zonder molenwieken mee en schildert
het na in dezelfde compositie. Zo blijven de gebouwen, de lantaarns en de horizon op hun
plek, en kloppen de live lichtjes en de sneeuw in Godot nog. Mensjes en wieken komen
los, zodat ze kunnen bewegen.

Vereist: de omgevingsvariabele OPENROUTER_API_KEY. Er gaat alleen het vectordorp en de
prompt naar OpenRouter, geen foto's van de kamer.
"""
from __future__ import annotations

import argparse
import base64
import datetime as dt
import json
import os
import shutil
import sys
import urllib.error
import urllib.request
from pathlib import Path

ROOT = Path(__file__).parent
UIT = ROOT / "uitvoer" / "beelden"
BEELD = ROOT / "godot" / "beeld"
VECTOR = BEELD / "vector"
W, H, VLOER = 1280, 720, 440
STANDAARD_MODEL = "google/gemini-3.1-flash-image"

PROMPT = """Repaint this reference image as a hand-painted, nostalgic Dutch Christmas village scene, in the style of a
classic vintage Christmas card: warm gouache and oil paint, visible soft brush strokes, rich saturated colours,
cosy golden window light, crisp white snow.

Keep the composition EXACTLY as in the reference: every building, tower, tree, market stall, lamp post, the pond,
the barrel organ, the sleigh and the snowman stay at the same position and the same size. Keep the horizon where
the buildings stand on the ground at exactly 61% of the image height; above it is the back wall with the facades,
below it is the flat snowy village square seen from above.

Rules, because this image is projected by a projector onto white paper:
- The night sky stays very dark navy, almost black, with a few small stars.
- The square stays bright, light snow, so that it reflects a lot of light.
- No people, no animals except the sleigh horse, no text, no letters, no signatures, no frame, no border.
- The windmill has NO sails: only the round hub, the sails are added separately later.
- No falling snowflakes in the image, they are animated separately.
- Old-Dutch architecture: stepped gables, neck gables, bell gables, a brick church with a slate spire,
  a thatched farmhouse, a wooden windmill.
"""


def referentie() -> Path:
    """Het vectordorp zonder mensjes, wieken en gloed, als bouwtekening."""
    os.environ.setdefault("PYGAME_HIDE_SUPPORT_PROMPT", "1")
    import pygame
    import show
    pygame.display.init()
    pad = UIT / "referentie.png"
    UIT.mkdir(parents=True, exist_ok=True)
    pygame.image.save(show.Dorp(mensjes=0, gloed_vast=False).vast, str(pad))
    return pad


def vraag(model: str, prompt: str, beeld: Path, sleutel: str) -> list[bytes]:
    data_url = "data:image/png;base64," + base64.b64encode(beeld.read_bytes()).decode()
    body = {
        "model": model,
        "modalities": ["image", "text"],
        "image_config": {"aspect_ratio": "16:9"},
        "messages": [{"role": "user", "content": [
            {"type": "text", "text": prompt},
            {"type": "image_url", "image_url": {"url": data_url}},
        ]}],
    }
    req = urllib.request.Request(
        "https://openrouter.ai/api/v1/chat/completions", data=json.dumps(body).encode(), method="POST",
        headers={"Authorization": f"Bearer {sleutel}", "Content-Type": "application/json", "X-Title": "Kerstdorp"})
    try:
        with urllib.request.urlopen(req, timeout=300) as r:
            res = json.load(r)
    except urllib.error.HTTPError as e:
        raise SystemExit(f"OpenRouter gaf {e.code}: {e.read().decode(errors='replace')[:500]}")
    beelden = []
    for keuze in res.get("choices", []):
        for b in keuze.get("message", {}).get("images", []) or []:
            url = b.get("image_url", {}).get("url", "")
            if url.startswith("data:"):
                beelden.append(base64.b64decode(url.split(",", 1)[1]))
    if not beelden:
        tekst = res.get("choices", [{}])[0].get("message", {}).get("content")
        print("Geen beeld ontvangen.", tekst or json.dumps(res)[:500], file=sys.stderr)
    kosten = res.get("usage", {}).get("cost")
    if kosten is not None:
        print(f"  kosten: ${kosten:.4f}")
    return beelden


def maak(a):
    sleutel = os.environ.get("OPENROUTER_API_KEY")
    if not sleutel:
        raise SystemExit("Zet eerst OPENROUTER_API_KEY, bijvoorbeeld: setx OPENROUTER_API_KEY <sleutel> (daarna een nieuwe terminal).")
    ref = referentie()
    prompt = PROMPT + (f"\nExtra wishes: {a.extra}\n" if a.extra else "")
    stempel = dt.datetime.now().strftime("%Y%m%d_%H%M%S")
    for i in range(a.aantal):
        print(f"Variant {i + 1}/{a.aantal} met {a.model}...")
        for j, data in enumerate(vraag(a.model, prompt, ref, sleutel)):
            pad = UIT / f"{stempel}_{a.model.split('/')[-1]}_{i + 1}{'' if j == 0 else f'_{j}'}.png"
            pad.write_bytes(data)
            print("  opgeslagen:", pad.relative_to(ROOT))
    (UIT / f"{stempel}_prompt.txt").write_text(f"model: {a.model}\n\n{prompt}", encoding="utf-8")
    print("Kies er een met: python beelden.py kies <bestand>")


def kies(a):
    os.environ.setdefault("PYGAME_HIDE_SUPPORT_PROMPT", "1")
    import pygame
    bron = Path(a.bestand)
    beeld = pygame.transform.smoothscale(pygame.image.load(str(bron)), (W, H))
    if not VECTOR.exists():                       # het vectordorp één keer bewaren
        VECTOR.mkdir(parents=True)
        for naam in ("achterwand.png", "vloer.png", "opzet.json"):
            shutil.copy2(BEELD / naam, VECTOR / naam)
    pygame.image.save(beeld.subsurface((0, 0, W, VLOER)), str(BEELD / "achterwand.png"))
    pygame.image.save(beeld.subsurface((0, VLOER, W, H - VLOER)), str(BEELD / "vloer.png"))
    print(f"{bron.name} staat nu in godot/beeld/. Start de show opnieuw: godot --path godot -- --venster")


def terug(a):
    if not VECTOR.exists():
        raise SystemExit("Er is geen bewaard vectordorp.")
    for naam in ("achterwand.png", "vloer.png", "opzet.json"):
        shutil.copy2(VECTOR / naam, BEELD / naam)
    print("Het vectordorp staat weer in godot/beeld/.")


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = p.add_subparsers(dest="opdracht", required=True)
    m = sub.add_parser("maak", help="nieuwe varianten laten schilderen")
    m.add_argument("--model", default=STANDAARD_MODEL)
    m.add_argument("--aantal", type=int, default=3)
    m.add_argument("--extra", default="", help="extra wens, in het Engels werkt het best")
    m.set_defaults(f=maak)
    k = sub.add_parser("kies", help="een variant gebruiken in de show")
    k.add_argument("bestand")
    k.set_defaults(f=kies)
    sub.add_parser("terug", help="terug naar het vectordorp").set_defaults(f=terug)
    sub.add_parser("referentie", help="alleen de bouwtekening maken").set_defaults(f=lambda a: print(referentie()))
    a = p.parse_args()
    a.f(a)


if __name__ == "__main__":
    main()
