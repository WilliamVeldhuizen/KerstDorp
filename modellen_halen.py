"""Haalt de ingescande modellen en sneeuw op waarmee render_dorp.py het dorp doorrekent (eenmalig).

Bron: Poly Haven (polyhaven.com), alles CC0. Komt in gereedschap/polyhaven/<naam>/, dat niet in git staat.
Gebruik:  .venv/Scripts/python modellen_halen.py
"""
import hashlib
import json
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

UIT = Path(__file__).parent / "gereedschap" / "polyhaven"
MODELLEN = {"fir_tree_01": "2k", "fir_sapling_medium": "2k", "wine_barrel_01": "1k", "wooden_crate_01": "1k",
            "wooden_crate_02": "1k", "wicker_basket_01": "1k", "painted_wooden_bench": "1k", "wooden_bucket_01": "1k",
            "food_apple_01": "1k", "tree_small_02": "1k"}
STOFFEN = {"snow_02": "2k", "snow_field_aerial": "2k", "red_bricks_04": "2k", "plastered_wall": "2k", "brown_planks_03": "2k",
           "roof_tiles_14": "2k", "reed_roof_04": "2k", "cobblestone_floor_08": "2k", "bark_brown_02": "2k", "knitted_fleece": "1k",
           "rock_face": "2k"}


def haal(url):
    r = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 (asset downloader)"})
    with urllib.request.urlopen(r, timeout=120) as f:
        return f.read()


def bewaar(bestand, pad):
    if pad.exists() and pad.stat().st_size == bestand["size"]:
        return
    data = haal(bestand["url"])
    if hashlib.md5(data).hexdigest() != bestand["md5"]:
        raise RuntimeError(f"{pad} is niet goed binnengekomen")
    pad.parent.mkdir(parents=True, exist_ok=True)
    pad.write_bytes(data)


def werk():
    for naam, maat in MODELLEN.items():
        b = json.loads(haal(f"https://api.polyhaven.com/files/{naam}"))["blend"][maat]["blend"]
        yield b, UIT / naam / f"{naam}.blend"
        for pad, inhoud in b.get("include", {}).items():
            doel = (UIT / naam / pad).resolve()
            if UIT.resolve() not in doel.parents:
                raise RuntimeError(f"Vreemd pad: {pad}")
            yield inhoud, doel
    for naam, maat in STOFFEN.items():
        try:
            info = json.loads(haal(f"https://api.polyhaven.com/files/{naam}"))
        except OSError as e:
            print("overgeslagen:", naam, e)
            continue
        for soort, kort in [("Diffuse", "kleur"), ("nor_gl", "normaal"), ("Rough", "ruw"), ("Displacement", "hoogte")]:
            if soort in info:
                yield info[soort][maat]["jpg"], UIT / "stoffen" / f"{naam}_{kort}.jpg"


if __name__ == "__main__":
    with ThreadPoolExecutor(6) as p:
        klaar = list(p.map(lambda w: bewaar(*w), list(werk())))
    print(len(klaar), "bestanden in", UIT)
