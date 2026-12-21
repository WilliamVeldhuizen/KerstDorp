"""Geschilderde dorpsbeelden en personages laten maken via OpenRouter.

Dorpen
    python beelden.py thema's                          welke thema's er zijn
    python beelden.py maak                             3 varianten van het Hollandse dorp (volgt de bouwtekening)
    python beelden.py maak --thema alpen --aantal 2    een heel ander dorp, vrije compositie
    python beelden.py maak --thema alles               van elk thema één variant
    python beelden.py maak --extra "meer sneeuw op de daken" --model google/gemini-nano-banana-3
    python beelden.py galerij                          overzichtsplaat van alle varianten
    python beelden.py kies <bestand>                   gebruik deze variant in de Godot-show
    python beelden.py terug                            terug naar het vectordorp

Personages
    python beelden.py personages                       alle personages, in de stijl van het gekozen dorp
    python beelden.py personages --wie bakker,smid
    python beelden.py knip                             vellen opnieuw uitknippen (zonder OpenRouter)

Het Hollandse thema krijgt het vectordorp mee als bouwtekening, zodat molen, lantaarns en
kerstboom op hun plek blijven. De andere thema's zijn vrij; bij `kies` zoekt het script dan zelf
de verlichte ramen en lantaarns op, zodat Godot daar de gloed neerzet.

Vereist: een OpenRouter-sleutel in de omgevingsvariabele die SLEUTEL_VAR noemt. Naar OpenRouter
gaan alleen de prompt en eigen beelden (vectordorp of gekozen dorp), nooit foto's van de kamer.
"""
from __future__ import annotations

import argparse
import base64
import datetime as dt
import json
import math
import os
import shutil
import sys
import urllib.error
import urllib.request
from pathlib import Path

import cv2
import numpy as np

ROOT = Path(__file__).parent
UIT = ROOT / "uitvoer" / "beelden"
VELLEN = UIT / "personages"
BEELD = ROOT / "godot" / "beeld"
VECTOR = BEELD / "vector"
FIGUREN = BEELD / "personages"
W, H, VLOER = 1280, 720, 440
STANDAARD_MODEL = "google/gemini-3.1-flash-image"
SLEUTEL_VAR = "OPENROUTER_API_KEY"

STIJL = """Hand-painted, nostalgic Christmas scene in the style of a classic vintage Christmas card: warm gouache and
oil paint, visible soft brush strokes, rich saturated colours, cosy golden window light, crisp white snow."""

REGELS = """Rules, because this image is projected by a projector onto white paper on a window sill:
- Wide 16:9 view. The upper 61% of the image is the back wall: a row of buildings standing on a straight, horizontal
  ground line at exactly 61% of the image height, with the night sky above them. The lower 39% is a flat, open snowy
  village square seen from slightly above, with a few objects spread out on it.
- The night sky stays very dark, almost black, with a few small stars.
- The square stays bright: light snow that reflects a lot of light.
- No people, no text, no letters, no signatures, no frame, no border, no falling snowflakes (all added separately).
"""

HOLLANDS_REF = """Repaint this reference image as a nostalgic Dutch Christmas village. Keep the composition EXACTLY as in
the reference: every building, tower, tree, market stall, lamp post, the pond, the barrel organ, the sleigh and the
snowman stay at the same position and the same size. The windmill has NO sails, only the round hub (the sails are
added separately). Old-Dutch architecture: stepped, neck and bell gables, a brick church with a slate spire, a
thatched farmhouse, a wooden windmill."""

THEMAS = {
    "hollands": ("Hollands dorpsplein (volgt de bouwtekening)", None),
    "avercamp": ("Hollandse Gouden Eeuw, bevroren gracht",
                 "A Dutch Golden Age winter town: brick canal houses with stepped gables, a frozen canal across the square "
                 "with a wooden drawbridge, small frozen-in sailing barges, a koek-en-zopie tent, bare willow trees."),
    "giethoorn": ("Waterdorp met rieten daken",
                  "A Dutch water village: thatched-roof farmhouses with green shutters, arched wooden footbridges over "
                  "frozen canals, small wooden punts frozen in the ice, lanterns on the bridges."),
    "alpen": ("Alpendorp",
              "An Alpine village: wooden chalets with deep balconies full of snow, carved shutters, a white church with an "
              "onion dome, snowy mountains far behind, a horse-drawn sleigh, a big decorated fir tree, mulled-wine hut."),
    "scandinavisch": ("Noors vissersdorp met noorderlicht",
                      "A Norwegian fishing village: red, yellow and white wooden houses, a stave church, a small frozen "
                      "harbour with fishing boats, drying racks, green and violet northern lights in the dark sky."),
    "kerstmarkt": ("Duitse kerstmarkt met vakwerkhuizen",
                   "A German Christmas market town: half-timbered houses, a Gothic cathedral with twin spires, rows of "
                   "wooden market huts with garlands and red roofs, a carousel, a large Christmas pyramid."),
    "victoriaans": ("Victoriaans Engeland",
                    "A Victorian English town: brick and white townhouses with bay windows, a bookshop and a toy shop with "
                    "glowing shop windows, gas street lamps, a red post box, a chestnut seller's cart, a bandstand."),
    "noordpool": ("Werkplaats van de kerstman",
                  "Santa's village at the North Pole: a big red-roofed toy workshop, small crooked elf houses, a reindeer "
                  "stable, candy-cane posts, a post office for wish lists, green northern lights in the sky."),
    "peperkoek": ("Peperkoekdorp",
                  "A gingerbread village: gingerbread houses with thick white icing on the roofs, gumdrop and peppermint "
                  "decorations, lollipop lamp posts, a candy-cane bridge over a frozen chocolate-coloured pond."),
    "breestraat": ("De Breestraat in Beverwijk",
                   "The Breestraat in Beverwijk, a Dutch town: a lively pedestrian shopping street lined with a row of narrow "
                   "brick shop buildings from different eras (19th-century merchant houses with cornices, some stepped and "
                   "neck gables, early 20th-century shopfronts with large glowing display windows and awnings). Rising high "
                   "above the shops: the Sint-Agathakerk, a large brick church from 1924 in Byzantine-inspired style with a "
                   "dominant octagonal dome on a drum with arched windows and a ring of small round chapels. Strings of "
                   "Christmas lights across the street, decorated shop windows, a big Christmas tree and a few market stalls "
                   "on the snowy square in front."),
    "lapland": ("Lapland in het bos",
                "A Lapland forest village: snow-covered log cabins with smoking chimneys, a wooden church, tall snowy "
                "pine trees, a reindeer pen, an igloo with a warm glow, green northern lights in the sky."),
}

PERSONAGES = {
    "bakker": "a jolly round baker with a white apron and baker's hat, carrying a tray of Dutch oliebollen",
    "marktkoopman": "a loud, cheerful market vendor with a flat cap and striped apron, one hand at his mouth shouting",
    "smid": "a burly blacksmith with a leather apron, rolled-up sleeves and a hammer",
    "herbergier": "a friendly innkeeper with a moustache, waistcoat and a lantern",
    "koorzanger": "a carol singer in a long coat and red scarf, holding a songbook",
    "draaiorgelman": "an old barrel-organ man with a top hat, long coat and a small brass collection tin",
    "kind": "a small child in a knitted hat and mittens, pulling a little wooden sled",
    "schaatser": "an ice skater in old-fashioned winter clothes with a long knitted scarf, arms behind the back",
    "molenaar": "a miller in flour-dusted clothes and a cap",
    "koster": "a sexton in a dark coat with a big iron key",
    "dorpeling_man": "a villager man in a 19th-century winter coat and hat",
    "dorpeling_vrouw": "a villager woman in a 19th-century winter dress, shawl and bonnet, carrying a basket",
}

VEL = """Character sprite sheet for an animated Christmas village, painted in exactly the same hand-painted vintage
Christmas card style as the reference image. The character: {wie}.
Draw the SAME character 4 times in one horizontal row, full body, same size and same clothes, clearly separated with
generous empty space between them:
1. standing, facing the viewer; 2. walking to the left, left leg forward; 3. walking to the left, right leg forward;
4. standing, facing the viewer, waving with one hand.
Background: one plain, flat, pure magenta colour (#FF00FF) everywhere, no shadows, no ground, no snow, no scenery.
No text, no numbers, no frames."""


# --- OpenRouter --------------------------------------------------------------------------------------

def sleutel() -> str:
    s = os.environ.get(SLEUTEL_VAR)
    if not s:
        raise SystemExit(f"Zet eerst {SLEUTEL_VAR} (setx {SLEUTEL_VAR} <sleutel>, daarna een nieuwe terminal).")
    return s


def vraag(model: str, prompt: str, beelden: list[Path], sl: str, verhouding: str = "16:9") -> list[bytes]:
    inhoud = [{"type": "text", "text": prompt}]
    for b in beelden:
        inhoud.append({"type": "image_url",
                       "image_url": {"url": "data:image/png;base64," + base64.b64encode(b.read_bytes()).decode()}})
    body = {"model": model, "modalities": ["image", "text"], "image_config": {"aspect_ratio": verhouding},
            "messages": [{"role": "user", "content": inhoud}]}
    req = urllib.request.Request(
        "https://openrouter.ai/api/v1/chat/completions", data=json.dumps(body).encode(), method="POST",
        headers={"Authorization": f"Bearer {sl}", "Content-Type": "application/json", "X-Title": "Kerstdorp"})
    try:
        with urllib.request.urlopen(req, timeout=300) as r:
            res = json.load(r)
    except urllib.error.HTTPError as e:
        print(f"  OpenRouter gaf {e.code}: {e.read().decode(errors='replace')[:300]}", file=sys.stderr)
        return []
    except Exception as e:
        print(f"  mislukt: {e}", file=sys.stderr)
        return []
    uit = []
    for keuze in res.get("choices", []):
        for b in keuze.get("message", {}).get("images", []) or []:
            url = b.get("image_url", {}).get("url", "")
            if url.startswith("data:"):
                uit.append(base64.b64decode(url.split(",", 1)[1]))
    if not uit:
        tekst = (res.get("choices") or [{}])[0].get("message", {}).get("content")
        print("  geen beeld ontvangen:", (tekst or json.dumps(res))[:300], file=sys.stderr)
    kosten = res.get("usage", {}).get("cost")
    if kosten is not None:
        print(f"  kosten: ${kosten:.4f}")
    return uit


# --- dorpen --------------------------------------------------------------------------------------------

def referentie() -> Path:
    """Het vectordorp zonder mensjes, wieken en gloed, als bouwtekening."""
    os.environ.setdefault("PYGAME_HIDE_SUPPORT_PROMPT", "1")
    import pygame
    import show
    pygame.display.init()
    UIT.mkdir(parents=True, exist_ok=True)
    pad = UIT / "referentie.png"
    pygame.image.save(show.Dorp(mensjes=0, gloed_vast=False).vast, str(pad))
    return pad


SJABLOON_TEKST = """The attached image is ONLY a layout guide, not a picture to copy: the dark top area is the night sky, the
grey band is where the row of buildings stands (their roofs and towers may rise up into the sky), the sharp line at
61% of the height is the ground line on which every building stands, and the white lower part is the flat village
square. Paint the described village in that layout, filling the whole image edge to edge: no frame, no border,
no window frame, no white margin around the picture."""


def sjabloon() -> Path:
    """Compositiegids voor vrije thema's: lucht, gevelstrook, grondlijn op 61%, wit plein."""
    UIT.mkdir(parents=True, exist_ok=True)
    pad = UIT / "sjabloon.png"
    b = np.zeros((H, W, 3), np.uint8)
    for y in range(VLOER):                                  # donkere lucht, iets lichter naar de horizon
        b[y] = (40 + 20 * y // VLOER, 18 + 10 * y // VLOER, 10 + 6 * y // VLOER)
    b[190:VLOER] = (120, 120, 120)                          # strook waar de gevels staan
    b[VLOER:] = (250, 250, 250)                             # wit plein
    b[VLOER - 2:VLOER + 2] = (200, 200, 200)                 # grondlijn, zacht (anders schildert het model hem mee)
    cv2.imwrite(str(pad), b)
    return pad


def maak(a):
    sl = sleutel()
    themas = [t for t in THEMAS if t != "hollands"] if a.thema == "alles" else [a.thema]
    for t in themas:
        if t not in THEMAS:
            raise SystemExit(f"Onbekend thema {t}. Kies uit: {', '.join(THEMAS)} of alles.")
    UIT.mkdir(parents=True, exist_ok=True)
    stempel = dt.datetime.now().strftime("%Y%m%d_%H%M%S")
    for t in themas:
        if t == "hollands":
            prompt, refs = f"{HOLLANDS_REF}\n\n{STIJL}\n\n{REGELS}", [referentie()]
        else:
            prompt, refs = f"{THEMAS[t][1]}\n\n{SJABLOON_TEKST}\n\n{STIJL}\n\n{REGELS}", [sjabloon()]
        if a.extra:
            prompt += f"\nExtra wishes: {a.extra}\n"
        for i in range(a.aantal):
            print(f"{t} {i + 1}/{a.aantal} met {a.model}...")
            for j, data in enumerate(vraag(a.model, prompt, refs, sl)):
                pad = UIT / f"{stempel}_{t}_{a.model.split('/')[-1]}_{i + 1}{'' if j == 0 else f'_{j}'}.png"
                pad.write_bytes(data)
                pad.with_suffix(".json").write_text(json.dumps(
                    {"thema": t, "model": a.model, "bouwtekening": t == "hollands", "prompt": prompt},
                    ensure_ascii=False, indent=1), encoding="utf-8")
                print("  opgeslagen:", pad.relative_to(ROOT))
    print("Bekijk ze met: python beelden.py galerij")


def galerij(a):
    paden = sorted(p for p in UIT.glob("*.png") if p.name not in ("referentie.png", "galerij.png", "sjabloon.png"))
    if not paden:
        raise SystemExit("Nog geen varianten.")
    kol, tw, th = 4, 480, 270
    rijen = math.ceil(len(paden) / kol)
    plaat = np.full((rijen * (th + 34), kol * tw, 3), 30, np.uint8)
    for i, p in enumerate(paden):
        b = cv2.resize(cv2.imread(str(p)), (tw - 8, th - 8), interpolation=cv2.INTER_AREA)
        y, x = (i // kol) * (th + 34), (i % kol) * tw
        plaat[y + 4:y + th - 4, x + 4:x + tw - 4] = b
        meta = p.with_suffix(".json")
        thema = json.loads(meta.read_text(encoding="utf-8")).get("thema", "?") if meta.exists() else "?"
        cv2.putText(plaat, f"{i + 1}. {thema}", (x + 8, y + th + 22), cv2.FONT_HERSHEY_SIMPLEX, .6, (255, 255, 255), 1)
    pad = UIT / "galerij.png"
    cv2.imwrite(str(pad), plaat)
    for i, p in enumerate(paden):
        print(f"{i + 1:3}. {p.name}")
    print("Galerij:", pad)


def vind_lichten(beeld: np.ndarray) -> tuple[list, list]:
    """Verlichte ramen (rechthoekjes, op de achterwand) en overige lichtpunten in het geschilderde beeld."""
    hsv = cv2.cvtColor(beeld, cv2.COLOR_BGR2HSV)
    warm = cv2.inRange(hsv, (8, 70, 190), (40, 255, 255))
    warm = cv2.morphologyEx(warm, cv2.MORPH_OPEN, np.ones((2, 2), np.uint8))
    lichten, ramen = [], []
    n, _, stats, midden = cv2.connectedComponentsWithStats(warm)
    for i in range(1, n):
        opp = stats[i, cv2.CC_STAT_AREA]
        if 6 <= opp <= 2500:
            lichten.append([round(midden[i][0]), round(midden[i][1]), int(min(70, 14 + 2.2 * math.sqrt(opp)))])
    # Ramen: de ruitjes van één raam samenvoegen (het kozijn ertussen dichtsmeren).
    dicht = cv2.morphologyEx(warm[:VLOER], cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8))
    n, _, stats, _ = cv2.connectedComponentsWithStats(dicht)
    for i in range(1, n):
        x, y, w, h, opp = stats[i]
        if opp / float(w * h) > .5 and 6 <= w <= 45 and 8 <= h <= 60:
            ramen.append([int(x), int(y), int(w), int(h)])
    return ramen, lichten


def zonder_rand(beeld: np.ndarray, max_deel=0.15) -> np.ndarray:
    """Een egale rand (wit kader, passe-partout) wegsnijden: buitenste rijen en kolommen met bijna één kleur."""
    grijs = cv2.cvtColor(beeld, cv2.COLOR_BGR2GRAY).astype(np.float32)
    h, w = grijs.shape

    def egaal(lijn):
        return lijn.std() < 10 and lijn.mean() > 170       # licht en vlak: een kader, geen nachtlucht

    boven, onder, links, rechts = 0, h, 0, w
    while boven < h * max_deel and egaal(grijs[boven, links:rechts]):
        boven += 1
    while h - onder < h * max_deel and egaal(grijs[onder - 1, links:rechts]):
        onder -= 1
    while links < w * max_deel and egaal(grijs[boven:onder, links]):
        links += 1
    while w - rechts < w * max_deel and egaal(grijs[boven:onder, rechts - 1]):
        rechts -= 1
    if sum(d >= 4 for d in (boven, h - onder, links, w - rechts)) < 3:
        return beeld                                        # geen kader rondom (een sneeuwvlakte zit maar aan één kant)
    marge = 3                                               # ook de zachte overgang van het kader mee
    return beeld[min(boven + marge, h - 1):max(onder - marge, 1), min(links + marge, w - 1):max(rechts - marge, 1)]


def vind_voorgrond(beeld: np.ndarray, doel: Path = BEELD) -> list[dict]:
    """Rechtopstaande dingen op het plein (kraam, boom, lantaarn, ...) als losse plaatjes, zodat personages er
    achterlangs kunnen lopen. Platte dingen (vijver, lichtplassen, voetsporen) blijven in de vloer."""
    map_ = doel / "voorgrond"
    if map_.exists():
        shutil.rmtree(map_)
    map_.mkdir(parents=True)
    vloer = beeld[VLOER:]
    hsv = cv2.cvtColor(vloer, cv2.COLOR_BGR2HSV)
    _, sat, val = cv2.split(hsv)
    sneeuw = ((val > 175) & (sat < 70)) | ((val > 200) & (sat < 110))
    iets = (~sneeuw).astype(np.uint8) * 255
    iets = cv2.morphologyEx(iets, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
    iets = cv2.morphologyEx(iets, cv2.MORPH_CLOSE, np.ones((7, 7), np.uint8))
    n, lab, st, _ = cv2.connectedComponentsWithStats(iets)
    stukken = []                                              # [masker over de hele vloer, links, rechts, boven, voet]
    for i in range(1, n):
        x, y, w, h, opp = st[i]
        if opp < 60 or (h < .45 * w and h < 60):           # te klein of plat
            continue
        if val[lab == i].mean() > 185:                        # licht ijs of glans, geen voorwerp
            continue
        comp = lab == i
        # Per kolom: waar is de onderkant, en hoe hoog is het daar? Splitsen waar de onderkant verspringt
        # (kraam naast een boom), platte kolommen weglaten (een vijver waar een lantaarn aan vastzit).
        kol = comp[:, x:x + w]
        heeft = kol.any(0)
        onder = np.where(heeft, kol.shape[0] - 1 - np.argmax(kol[::-1], 0), -1)
        boven_ = np.where(heeft, np.argmax(kol, 0), -1)
        hoog = onder - boven_
        glad = onder.copy()
        for c in range(w):                                    # onderkant gladstrijken (mediaan over 7 kolommen)
            v = onder[max(0, c - 3):c + 4]
            v = v[v >= 0]
            glad[c] = int(np.median(v)) if len(v) else -1
        runs, begin = [], None
        for c in range(w + 1):
            ok = c < w and heeft[c] and hoog[c] >= 22
            if ok and begin is not None and abs(int(glad[c]) - int(glad[c - 1])) > 14:
                runs.append((begin, c))
                begin = c
            elif ok and begin is None:
                begin = c
            elif not ok and begin is not None:
                runs.append((begin, c))
                begin = None
        for a, b in runs:
            if b - a < 4:
                continue
            m = np.zeros_like(comp)
            m[:, x + a:x + b] = comp[:, x + a:x + b]
            ys = np.nonzero(m.any(1))[0]
            voet = int(np.percentile(onder[a:b][onder[a:b] >= 0], 90))
            stukken.append([m, x + a, x + b, int(ys[0]), voet])
    # Losse delen die boven een ander stuk hangen (luifelbanen boven een toonbank) horen daarbij:
    # ze krijgen de voetlijn van wat eronder staat.
    for _ in range(3):
        for s_ in stukken:
            for t in stukken:
                if t is s_ or t[4] <= s_[4]:
                    continue
                overlap = min(s_[2], t[2]) - max(s_[1], t[1])
                if overlap > .5 * (s_[2] - s_[1]) and t[3] - s_[4] < 45:
                    s_[4] = t[4]
    uit = []
    for m, links, rechts, boven_, voet in stukken:
        x, y, w = links, boven_, rechts - links
        h = voet - boven_
        mm = 8                                                # marge om het stuk heen
        x0, y0, x1, y1 = max(0, x - mm), max(0, y - mm), min(W, x + w + mm), min(H - VLOER, voet + mm)
        masker = m[y0:y1, x0:x1].astype(np.uint8) * 255
        masker = cv2.morphologyEx(masker, cv2.MORPH_CLOSE, np.ones((15, 15), np.uint8))  # luifelbanen dicht
        vul = masker.copy()                                   # gaten binnenin dicht
        cv2.floodFill(vul, np.zeros((vul.shape[0] + 2, vul.shape[1] + 2), np.uint8), (0, 0), 255)
        masker = masker | cv2.bitwise_not(vul)
        masker = cv2.GaussianBlur(cv2.dilate(masker, np.ones((3, 3), np.uint8)), (3, 3), 0)
        naam = f"voorgrond/object_{len(uit) + 1}.png"
        cv2.imwrite(str(doel / naam), np.dstack([vloer[y0:y1, x0:x1], masker]))
        pix = vloer[m].astype(np.int16)                      # B, G, R van het stuk zelf
        groen = (pix[:, 1] - np.maximum(pix[:, 0], pix[:, 2])).mean()
        soort = "boom" if groen > 8 and h > 50 else ("paal" if w < 18 else "kraam")
        uit.append({"bestand": naam, "pos": [int(x0), int(VLOER + y0)], "voet": int(VLOER + voet),
                    "soort": soort, "midden": int(x + w / 2)})
    return uit


def vind_naaf(beeld: np.ndarray, rond: list) -> list | None:
    """De geschilderde ronde molennaaf in de buurt van `rond` (x, y), zodat de wieken er precies op draaien."""
    x0, y0 = max(0, rond[0] - 70), max(0, rond[1] - 70)
    stuk = cv2.medianBlur(cv2.cvtColor(beeld[y0:rond[1] + 70, x0:rond[0] + 70], cv2.COLOR_BGR2GRAY), 3)
    cirkels = cv2.HoughCircles(stuk, cv2.HOUGH_GRADIENT, dp=1, minDist=10, param1=80, param2=16, minRadius=15, maxRadius=26)
    if cirkels is None:
        return None
    beste = min(cirkels[0], key=lambda c: (c[0] + x0 - rond[0]) ** 2 + (c[1] + y0 - rond[1]) ** 2)
    return [int(beste[0] + x0), int(beste[1] + y0)]


def bereid(bron: Path, doel: Path) -> dict:
    """Een geschilderd dorp klaarzetten voor Godot in `doel`: lagen, ramen, lichtjes en voorwerpen."""
    doel.mkdir(parents=True, exist_ok=True)
    beeld = cv2.resize(zonder_rand(cv2.imread(str(bron))), (W, H), interpolation=cv2.INTER_AREA)
    cv2.imwrite(str(doel / "achterwand.png"), beeld[:VLOER])
    cv2.imwrite(str(doel / "vloer.png"), beeld[VLOER:])
    cv2.imwrite(str(doel / "dorp.png"), beeld)
    meta_pad = bron.with_suffix(".json")
    meta = json.loads(meta_pad.read_text(encoding="utf-8")) if meta_pad.exists() else {"bouwtekening": True}
    opzet = json.loads((VECTOR / "opzet.json").read_text(encoding="utf-8"))
    opzet.pop("personages", None)
    ramen, lichten = vind_lichten(beeld)
    if not meta.get("bouwtekening"):
        # Vrije compositie: geen vectormolen of -boomlampjes, wel de lichtjes uit het schilderij zelf.
        for sleutel_ in ("molen", "lantaarns", "boomlampjes"):
            opzet.pop(sleutel_, None)
        opzet["lichten"] = lichten
    elif "molen" in opzet:
        naaf = vind_naaf(beeld, opzet["molen"]["as"])
        if naaf:
            opzet["molen"]["as"] = naaf
        if (BEELD / "wieken_geschilderd.png").exists():
            opzet["molen"]["bestand"] = "../" * len(doel.relative_to(BEELD).parts) + "wieken_geschilderd.png"
    opzet["ramen"] = ramen
    opzet["voorgrond"] = vind_voorgrond(beeld, doel)
    # Personages zo groot als de ramen hier: in een dorp dat van dichtbij geschilderd is, zijn ze groter.
    if len(ramen) >= 5:
        opzet["personage_schaal"] = round(float(np.clip(np.median([r[3] for r in ramen]) / 20.0, .8, 1.8)), 2)
    opzet["bron"] = bron.name
    opzet["thema"] = meta.get("thema", "hollands")
    return opzet


def kies(a):
    bron = Path(a.bestand)
    if not VECTOR.exists():                       # het vectordorp één keer bewaren
        VECTOR.mkdir(parents=True)
        for naam in ("achterwand.png", "vloer.png", "opzet.json"):
            shutil.copy2(BEELD / naam, VECTOR / naam)
    oud = json.loads((BEELD / "opzet.json").read_text(encoding="utf-8")) if (BEELD / "opzet.json").exists() else {}
    opzet = bereid(bron, BEELD)
    if "personages" in oud:
        opzet["personages"] = oud["personages"]
    (BEELD / "opzet.json").write_text(json.dumps(opzet, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(f"{bron.name} ({opzet['thema']}) staat nu in godot/beeld/: {len(opzet['ramen'])} ramen, "
          f"{len(opzet['voorgrond'])} voorwerpen. Start de show opnieuw: godot --path godot -- --venster")


def alle_dorpen(a):
    """Elk gemaakt dorp in godot/beeld/dorpen/<nr>_<thema>/, om in de show met spatie langs te lopen."""
    doelmap = BEELD / "dorpen"
    if doelmap.exists():
        shutil.rmtree(doelmap)
    paden = sorted(p for p in UIT.glob("*.png") if p.name not in ("referentie.png", "galerij.png", "sjabloon.png"))
    # Eerst de favorieten uit scene.json (show.dorpen_voorrang), in die volgorde; daarna de rest.
    scene = json.loads((ROOT / "scene.json").read_text(encoding="utf-8"))
    voorrang = scene.get("show", {}).get("dorpen_voorrang", [])
    paden.sort(key=lambda p: voorrang.index(p.name) if p.name in voorrang else len(voorrang))
    for i, p in enumerate(paden):
        meta = json.loads(p.with_suffix(".json").read_text(encoding="utf-8")) if p.with_suffix(".json").exists() else {}
        doel = doelmap / f"{i + 1:02d}_{meta.get('thema', 'hollands')}"
        opzet = bereid(p, doel)
        (doel / "opzet.json").write_text(json.dumps(opzet, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
        print(f"  {doel.name}: {len(opzet['voorgrond'])} voorwerpen")
    print(f"{len(paden)} dorpen klaar in godot/beeld/dorpen/. In de show: spatie = volgend dorp.")


def terug(a):
    if not VECTOR.exists():
        raise SystemExit("Er is geen bewaard vectordorp.")
    for naam in ("achterwand.png", "vloer.png", "opzet.json"):
        shutil.copy2(VECTOR / naam, BEELD / naam)
    print("Het vectordorp staat weer in godot/beeld/.")


# --- molenwieken ----------------------------------------------------------------------------------------

WIEKEN = """Painted windmill sails for an animated Dutch windmill, in exactly the same hand-painted vintage Christmas card
style as the reference image. Four sails in a perfect plus-shaped cross around one round wooden hub, seen exactly
from the front, symmetric, every sail the same length. Each sail is a long wooden lattice frame like a ladder, with a
little furled canvas and a little snow on it, in warm weathered wood colours. The hub is exactly in the centre of the
image and the sails nearly reach the edges. Background: one plain, flat, pure magenta colour (#FF00FF) everywhere.
Nothing else: no mill body, no tower, no sky, no ground, no shadow, no text."""


def wieken(a):
    sl = sleutel()
    stijl = BEELD / "dorp.png"
    if not stijl.exists():
        raise SystemExit("Kies eerst een geschilderd dorp: dat is het stijlvoorbeeld.")
    VELLEN.mkdir(parents=True, exist_ok=True)
    print(f"molenwieken met {a.model}...")
    for data in vraag(a.model, WIEKEN, [stijl], sl, "1:1")[:1]:
        (VELLEN / "_wieken.png").write_bytes(data)
    knip_wieken()


def knip_wieken(diameter: int = 300):
    vel = cv2.imread(str(VELLEN / "_wieken.png"))
    figuren = knip_vel(vel)
    if not figuren:
        raise SystemExit("Geen wieken gevonden in het vel.")
    f = max(figuren, key=lambda x: x.shape[0] * x.shape[1])      # de wieken hangen aan de naaf aan elkaar
    h, w = f.shape[:2]
    zijde = max(h, w)
    vierkant = np.zeros((zijde, zijde, 4), np.uint8)              # midden van het vierkant = de naaf
    vierkant[(zijde - h) // 2:(zijde - h) // 2 + h, (zijde - w) // 2:(zijde - w) // 2 + w] = f
    vierkant = ontmagenta(verklein(vierkant, (diameter, diameter))[..., :3], verklein(vierkant, (diameter, diameter))[..., 3])
    cv2.imwrite(str(BEELD / "wieken_geschilderd.png"), vierkant)
    opzet_pad = BEELD / "opzet.json"
    opzet = json.loads(opzet_pad.read_text(encoding="utf-8"))
    if "molen" in opzet:
        opzet["molen"]["bestand"] = "wieken_geschilderd.png"
        opzet_pad.write_text(json.dumps(opzet, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print("Geschilderde wieken staan in godot/beeld/wieken_geschilderd.png.")


# --- onderdelen voor skeletanimatie -------------------------------------------------------------------------

ONDERDELEN = ["hoofd", "romp", "arm_voor", "arm_achter", "bovenbeen_voor", "onderbeen_voor", "bovenbeen_achter",
              "onderbeen_achter"]

ONDERDELEN_VEL = """Cut-out animation parts sheet for a 2D side-view walking animation, painted in exactly the same hand-painted
vintage Christmas card style as the reference image. The character: {wie}, seen exactly from the SIDE, facing LEFT.

Draw the body as SEPARATE parts, like a paper puppet that will be put together with pins, all at the SAME scale as if
assembled, each part complete (also the parts that would normally be hidden behind the body), in ONE horizontal row,
left to right in EXACTLY this order, with wide empty space between the parts so that no part touches another:
1. the head (with hat or hair, side view, facing left, including the neck);
2. the torso (shoulders to hips, with the clothing, WITHOUT arms, WITHOUT legs, WITHOUT head);
3. the front arm, hanging straight down (upper arm, lower arm and hand in one piece, with sleeve);
4. the back arm, hanging straight down, slightly darker;
5. the front upper leg (thigh), straight, vertical;
6. the front lower leg with the shoe, straight, vertical, shoe pointing left;
7. the back upper leg (thigh), straight, vertical, slightly darker;
8. the back lower leg with the shoe, straight, vertical, shoe pointing left, slightly darker.
Every part is vertical and upright. Background: one plain, flat, pure magenta colour (#FF00FF) everywhere,
no shadows, no ground. No text, no numbers, no labels, no lines connecting the parts."""


SLEE_VEL = """Cut-out animation parts sheet for a 2D side-view animation of a horse pulling a Christmas sleigh, painted in
exactly the same hand-painted vintage Christmas card style as the reference image. Everything seen exactly from the
SIDE, the horse facing RIGHT. Draw SEPARATE parts, all at the SAME scale as if assembled, in ONE horizontal row, left
to right in EXACTLY this order, with wide empty space between the parts so that no part touches another:
1. the sleigh: a red and gold wooden Christmas sleigh with curled runners, with a cheerful driver in a winter coat,
   hat and scarf sitting in it holding the reins; two wooden shafts stick out to the right, towards where the horse goes;
2. the horse's body WITHOUT legs: head, neck, mane, body and tail, with a red harness and small golden bells,
   facing right;
3. the front near leg, straight and vertical, with hoof;
4. the front far leg, straight and vertical, with hoof, slightly darker;
5. the hind near leg, straight and vertical, with hoof;
6. the hind far leg, straight and vertical, with hoof, slightly darker.
Background: one plain, flat, pure magenta colour (#FF00FF) everywhere, no shadows, no ground, no snow.
No text, no numbers, no labels."""


def slee(a):
    sl = sleutel()
    stijl = BEELD / "dorp.png"
    VELLEN.mkdir(parents=True, exist_ok=True)
    for poging in range(a.aantal):
        print(f"arrenslee ({poging + 1}/{a.aantal}) met {a.model}...")
        for data in vraag(a.model, SLEE_VEL, [stijl], sl, "21:9")[:1]:
            pad = VELLEN / f"slee_{poging + 1}.png"
            pad.write_bytes(data)
            print("  opgeslagen:", pad.relative_to(ROOT), "->", len(knip_vel(cv2.imread(str(pad)), min_deel=.02)), "delen gevonden")


def onderdelen(a):
    sl = sleutel()
    stijl = BEELD / "dorp.png"
    if not stijl.exists():
        raise SystemExit("Kies eerst een geschilderd dorp: dat is het stijlvoorbeeld.")
    w = a.wie
    voorbeeld = FIGUREN / f"{w}_1.png"
    refs = [stijl] + ([voorbeeld] if voorbeeld.exists() else [])
    omschrijving = PERSONAGES.get(w, w) + (" (the second reference image shows this exact character)" if voorbeeld.exists() else "")
    VELLEN.mkdir(parents=True, exist_ok=True)
    for poging in range(a.aantal):
        print(f"onderdelen {w} ({poging + 1}/{a.aantal}) met {a.model}...")
        for data in vraag(a.model, ONDERDELEN_VEL.format(wie=omschrijving), refs, sl, "21:9")[:1]:
            pad = VELLEN / f"skelet_{w}_{poging + 1}.png"
            pad.write_bytes(data)
            print("  opgeslagen:", pad.relative_to(ROOT), "->", len(knip_vel(cv2.imread(str(pad)), min_deel=.02)), "delen gevonden")


# --- personages ----------------------------------------------------------------------------------------

def personages(a):
    sl = sleutel()
    stijl = BEELD / "dorp.png"
    if not stijl.exists():
        raise SystemExit("Kies eerst een geschilderd dorp (python beelden.py kies <bestand>): dat is het stijlvoorbeeld.")
    wie = [w.strip() for w in a.wie.split(",")] if a.wie else list(PERSONAGES)
    VELLEN.mkdir(parents=True, exist_ok=True)
    for w in wie:
        omschrijving = PERSONAGES.get(w, w)
        naam = w if w in PERSONAGES else w.split()[0].lower()
        print(f"{naam} met {a.model}...")
        for data in vraag(a.model, VEL.format(wie=omschrijving), [stijl], sl)[:1]:
            pad = VELLEN / f"{naam}.png"
            pad.write_bytes(data)
            print("  opgeslagen:", pad.relative_to(ROOT))
    knip(a)


def knip_vel(vel: np.ndarray, min_deel: float = .25) -> list[np.ndarray]:
    """Magenta weg, losse figuren uitknippen (van links naar rechts) als BGRA."""
    b, g, r = [vel[..., i].astype(np.int16) for i in range(3)]
    magenta = (r > 150) & (b > 150) & (g < 110) & (np.abs(r - b) < 90)
    masker = (~magenta).astype(np.uint8) * 255
    masker = cv2.morphologyEx(masker, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
    n, labels, stats, _ = cv2.connectedComponentsWithStats(masker)
    grootste = max((stats[i, cv2.CC_STAT_AREA] for i in range(1, n)), default=0)
    figuren = []
    for i in sorted(range(1, n), key=lambda i: stats[i, cv2.CC_STAT_LEFT]):
        x, y, w, h, opp = stats[i]
        if opp < grootste * min_deel:
            continue
        stuk = (labels[y:y + h, x:x + w] == i).astype(np.uint8) * 255
        stuk = cv2.erode(stuk, np.ones((2, 2), np.uint8))
        figuren.append(ontmagenta(vel[y:y + h, x:x + w], cv2.GaussianBlur(stuk, (3, 3), 0)))
    return figuren


def ontmagenta(rgb: np.ndarray, alfa: np.ndarray) -> np.ndarray:
    """Magenta uit de randen halen en de doorzichtige pixels een kleur van hun buren geven,
    zodat verkleinen en filteren (ook in Godot) geen roze waas geeft."""
    rgb = rgb.astype(np.float32)
    b, g, r = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    teveel = np.clip(np.minimum(r, b) - g, 0, None)           # hoeveel magenta erin zit
    rgb[..., 0] -= teveel
    rgb[..., 2] -= teveel
    a = alfa.astype(np.float32) / 255
    a = a * (1 - np.clip(teveel / 255 * 1.5, 0, 1))           # sterk magenta randpixels doorzichtiger
    teller = cv2.GaussianBlur(rgb * a[..., None], (0, 0), 4)
    noemer = cv2.GaussianBlur(a, (0, 0), 4)[..., None]
    buren = teller / np.maximum(noemer, 1e-4)
    rgb = np.where(a[..., None] < 0.05, buren, rgb)
    return np.dstack([np.clip(rgb, 0, 255), np.clip(a * 255, 0, 255)]).astype(np.uint8)


def verklein(rgba: np.ndarray, maat: tuple[int, int]) -> np.ndarray:
    """Verkleinen met voorvermenigvuldigde alfa: geen gekleurde randen."""
    f = rgba.astype(np.float32)
    a = f[..., 3:] / 255
    klein = cv2.resize(np.dstack([f[..., :3] * a, a * 255]), maat, interpolation=cv2.INTER_AREA)
    ka = klein[..., 3:] / 255
    rgb = klein[..., :3] / np.maximum(ka, 1e-4)
    return np.dstack([np.clip(rgb, 0, 255), klein[..., 3:]]).astype(np.uint8)


def knip(a=None):
    FIGUREN.mkdir(parents=True, exist_ok=True)
    overzicht = {}
    for vel_pad in sorted(VELLEN.glob("*.png")):
        figuren = knip_vel(cv2.imread(str(vel_pad)))
        if len(figuren) < 2:
            print(f"  {vel_pad.stem}: maar {len(figuren)} figuur gevonden, overgeslagen")
            continue
        for oud in FIGUREN.glob(f"{vel_pad.stem}_*.png"):
            oud.unlink()
        for i, f in enumerate(figuren[:4]):
            cv2.imwrite(str(FIGUREN / f"{vel_pad.stem}_{i + 1}.png"), f)
        overzicht[vel_pad.stem] = len(figuren[:4])
        print(f"  {vel_pad.stem}: {len(figuren[:4])} poses")
    opzet_pad = BEELD / "opzet.json"
    opzet = json.loads(opzet_pad.read_text(encoding="utf-8"))
    opzet.setdefault("personages", {"aantal": 14, "hoogte": [34, 54]})
    opzet["personages"]["figuren"] = overzicht
    opzet_pad.write_text(json.dumps(opzet, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(f"{len(overzicht)} personages klaar in godot/beeld/personages/.")


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = p.add_subparsers(dest="opdracht", required=True)
    m = sub.add_parser("maak", help="dorpsvarianten laten schilderen")
    m.add_argument("--thema", default="hollands", help="zie: python beelden.py thema's; 'alles' = elk thema één keer")
    m.add_argument("--model", default=STANDAARD_MODEL)
    m.add_argument("--aantal", type=int, default=None)
    m.add_argument("--extra", default="", help="extra wens, in het Engels werkt het best")
    m.set_defaults(f=lambda a: maak(argparse.Namespace(**{**vars(a), "aantal": a.aantal or (1 if a.thema == "alles" else 3)})))
    sub.add_parser("thema's", help="lijst van thema's").set_defaults(
        f=lambda a: [print(f"  {k:14} {v[0]}") for k, v in THEMAS.items()])
    sub.add_parser("galerij", help="overzichtsplaat van alle varianten").set_defaults(f=galerij)
    k = sub.add_parser("kies", help="een variant gebruiken in de show")
    k.add_argument("bestand")
    k.set_defaults(f=kies)
    sub.add_parser("terug", help="terug naar het vectordorp").set_defaults(f=terug)
    sub.add_parser("alle-dorpen", help="alle dorpen klaarzetten om in de show met spatie te wisselen").set_defaults(f=alle_dorpen)
    pe = sub.add_parser("personages", help="personagevellen laten schilderen en uitknippen")
    pe.add_argument("--wie", default="", help=f"komma's; bekend: {', '.join(PERSONAGES)}; of een eigen omschrijving")
    pe.add_argument("--model", default=STANDAARD_MODEL)
    pe.set_defaults(f=personages)
    sub.add_parser("knip", help="vellen opnieuw uitknippen").set_defaults(f=knip)
    sl_ = sub.add_parser("slee", help="onderdelen van paard en arrenslee laten schilderen")
    sl_.add_argument("--aantal", type=int, default=1)
    sl_.add_argument("--model", default=STANDAARD_MODEL)
    sl_.set_defaults(f=slee)
    od = sub.add_parser("onderdelen", help="losse lichaamsdelen voor skeletanimatie laten schilderen")
    od.add_argument("--wie", default="bakker")
    od.add_argument("--aantal", type=int, default=2)
    od.add_argument("--model", default=STANDAARD_MODEL)
    od.set_defaults(f=onderdelen)
    wi = sub.add_parser("wieken", help="geschilderde molenwieken laten maken")
    wi.add_argument("--model", default=STANDAARD_MODEL)
    wi.set_defaults(f=wieken)
    sub.add_parser("referentie", help="alleen de bouwtekening maken").set_defaults(f=lambda a: print(referentie()))
    a = p.parse_args()
    a.f(a)


if __name__ == "__main__":
    main()
