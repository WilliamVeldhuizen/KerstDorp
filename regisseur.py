"""Regisseur van het kerstdorp.

Roept Claude Code in headless-modus aan (claude -p) en schrijft een draaiboek
naar draaiboek.json. Gebruik:  python regisseur.py              (één keer)
                               python regisseur.py --loop       (elke 10 minuten)
                               python regisseur.py --loop 120   (elke 2 minuten, bij de show met --demo)

Voor welke show hij schrijft, staat in huidig_dorp.json (bijgehouden door de show):
- 2D (godot/):   draaiboek.json, volgens schemas/draaiboek.schema.json
- 3D (godot3d/): draaiboek3d/<thema>.json, per dorp een. Het schema volgt uit wat de show zegt dat er kan.
  Met --loop schrijft hij dan een nieuw draaiboek als dat van het huidige dorp te oud is, en alleen zolang de
  show draait. De show start hem zelf met de optie --regisseur (die geeft --show <id> mee: stop als die show weg is).

Vereist: Claude Code geïnstalleerd en ingelogd (start één keer `claude`).
Gebruikt bewust geen --bare, zodat je Claude-abonnement werkt en
regisseur/CLAUDE.md als rolbeschrijving wordt ingelezen.
"""
import datetime as dt
import json
import os
import shutil
import subprocess
import sys
import time
import urllib.request
from pathlib import Path

ROOT = Path(__file__).parent
REG = ROOT / "regisseur"
SCHEMA = (ROOT / "schemas" / "draaiboek.schema.json").read_text(encoding="utf-8")
SESSIE = REG / "sessie.json"
UIT = ROOT / "draaiboek.json"
DORP = ROOT / "huidig_dorp.json"
BOEKEN = ROOT / "draaiboek3d"
SHOW_WEG = 90      # seconden zonder teken van leven: de 3D-show is gestopt
WOONPLAATS = (52.37, 4.90)  # pas aan naar je eigen plaats (breedte, lengte)


def echt_weer():
    """Huidig weer via Open-Meteo (gratis, zonder sleutel). Faalt stil."""
    try:
        url = ("https://api.open-meteo.com/v1/forecast?latitude=%s&longitude=%s"
               "&current=temperature_2m,precipitation,wind_speed_10m" % WOONPLAATS)
        with urllib.request.urlopen(url, timeout=5) as r:
            c = json.load(r)["current"]
        return {"temperatuur": c["temperature_2m"], "neerslag_mm": c["precipitation"],
                "wind_kmh": c["wind_speed_10m"]}
    except Exception:
        return None


def wereld():
    nu = dt.datetime.now()
    kijkers = ROOT / "kijkers.json"  # wordt later door show.py bijgehouden
    vorige = json.loads(UIT.read_text(encoding="utf-8")) if UIT.exists() else None
    return {
        "tijd": nu.strftime("%H:%M"),
        "datum": nu.strftime("%Y-%m-%d"),
        "weer": echt_weer(),
        "kijkers": json.loads(kijkers.read_text())["aantal"] if kijkers.exists() else 0,
        "muziek_vandaag": muziek_vandaag(),
        "dorp": json.loads((ROOT / "huidig_dorp.json").read_text(encoding="utf-8")) if (ROOT / "huidig_dorp.json").exists() else None,
        "vorig_draaiboek": vorige,
    }


def muziek_vandaag():
    """Hoe vaak elk nummer vandaag speelde. gespeeld.json wordt later door geluid.py bijgehouden."""
    pad = ROOT / "gespeeld.json"
    if pad.exists():
        g = json.loads(pad.read_text(encoding="utf-8"))
        if g.get("datum") == dt.date.today().isoformat():
            return g.get("nummers", {})
    return {}


def schema_met_nummers():
    """Het draaiboekschema, met de titels uit scene.json als enige toegestane nummers."""
    schema = json.loads(SCHEMA)
    schema.pop("$schema", None)            # claude --json-schema kent die verwijzing niet
    scene = json.loads((ROOT / "scene.json").read_text(encoding="utf-8"))
    titels = [n["titel"] for n in scene.get("muziek", {}).get("nummers", [])
              if n.get("bron") and (n["bron"].startswith("spotify:") or (ROOT / n["bron"]).exists())]
    if titels:
        schema["properties"]["nummer"]["enum"] = titels
    return json.dumps(schema, ensure_ascii=False)


def sessie_van_vandaag(pad):
    try:
        s = json.loads(pad.read_text(encoding="utf-8"))
        return s.get("id") if s.get("datum") == dt.date.today().isoformat() else None
    except (OSError, ValueError):
        return None


def vraag_claude(prompt, schema, sessie):
    """Eén vraag aan Claude Code in de sessie van vandaag. Geeft het antwoord volgens het schema, of None."""
    claude = shutil.which("claude")
    if not claude:
        print("claude niet gevonden: installeer Claude Code eerst.", file=sys.stderr)
        return None
    model = json.loads((ROOT / "scene.json").read_text(encoding="utf-8")).get("show", {}).get("regisseur_model", "sonnet")
    cmd = [claude, "-p", prompt, "--output-format", "json", "--json-schema", schema,
           "--permission-mode", "dontAsk", "--strict-mcp-config", "--model", model,
           "--tools", ""]                      # hij schrijft alleen: geen gereedschap, dat scheelt twee derde van de kosten
    sid = sessie_van_vandaag(sessie)
    if sid:
        cmd += ["--resume", sid]
    try:
        out = subprocess.run(cmd, cwd=REG, capture_output=True, text=True, timeout=180, encoding="utf-8",
                             stdin=subprocess.DEVNULL)
        res = json.loads(out.stdout)
    except Exception as e:
        print("Regisseur faalde:", type(e).__name__, str(e)[:300], file=sys.stderr)
        sessie.unlink(missing_ok=True)          # de volgende keer met een nieuwe sessie
        return None
    if res.get("is_error") or not isinstance(res.get("structured_output"), dict):
        print("Geen geldig draaiboek:", res.get("result"), file=sys.stderr)
        sessie.unlink(missing_ok=True)
        return None
    sessie.write_text(json.dumps({"datum": dt.date.today().isoformat(), "id": res.get("session_id")}), encoding="utf-8")
    if "total_cost_usd" in res:
        print(f"(geschatte kosten: ${res['total_cost_usd']:.3f})")
    return res["structured_output"]


def periode():
    begin = dt.datetime.now()
    return f"{begin:%H:%M}-{begin + dt.timedelta(minutes=10):%H:%M}"


def regisseer():
    """Een draaiboek voor de show die nu draait."""
    dorp = dorp_nu()
    if dorp and dorp.get("show") == "3d":
        return regisseer_3d(dorp)
    prompt = (f"Schrijf het draaiboek voor {periode()}.\n"
              f"Wereldtoestand:\n{json.dumps(wereld(), ensure_ascii=False, indent=1)}")
    boek = vraag_claude(prompt, schema_met_nummers(), SESSIE)
    if boek:
        UIT.write_text(json.dumps(boek, ensure_ascii=False, indent=2), encoding="utf-8")
        print(json.dumps(boek, ensure_ascii=False, indent=2))
    return boek


# --- de 3D-show -------------------------------------------------------------------------------------

def dorp_nu():
    try:
        return json.loads(DORP.read_text(encoding="utf-8"))
    except (OSError, ValueError):          # is er niet, of de show schrijft hem net
        return None


def leeftijd(pad):
    try:
        return time.time() - pad.stat().st_mtime
    except OSError:
        return float("inf")


def schema_3d(dorp):
    """Alleen de verhalen, momenten en rollen die in dit dorp bestaan."""
    momenten = sorted({m for v in dorp["verhalen"].values() for m in v["momenten"]})
    tekst = {"type": "string", "maxLength": 60}

    def ding(verplicht, **velden):
        return {"type": "object", "additionalProperties": False, "required": verplicht, "properties": velden}

    schema = ding(
        ["dagverhaal", "verhalen"],
        dagverhaal={"type": "string", "description": "Eén zin: hoe het dagverhaal in deze periode verder gaat"},
        verhalen={"type": "array", "minItems": 5, "maxItems": 8, "items": ding(
            ["verhaal", "titel"],
            verhaal={"type": "string", "enum": list(dorp["verhalen"])},
            titel={"type": "string", "maxLength": 40, "description": "Komt kort in beeld als het verhaal begint"},
            teksten={"type": "array", "description": "Niet bij een praatje. Bij elk moment van dit verhaal een tekst.",
                     "items": ding(["moment", "tekst"], moment={"type": "string", "enum": momenten}, tekst=tekst)},
            gesprek={"type": "array", "maxItems": 7, "description": "Alleen bij een praatje: 3 tot 7 zinnen, 2 tot 4 mensen",
                     "items": ding(["wie", "tekst"], wie={"type": "string", "enum": dorp["rollen"]}, tekst=tekst,
                                   gebaar={"type": "string", "enum": dorp["gebaren"]})})})
    nummer = json.loads(schema_met_nummers())["properties"]["nummer"]
    if "enum" in nummer:
        schema["properties"]["nummer"] = {"type": "string", "enum": nummer["enum"]}
    return json.dumps(schema, ensure_ascii=False)


def regisseer_3d(dorp):
    nu = dt.datetime.now()
    toestand = {"tijd": f"{nu:%H:%M}", "datum": f"{nu:%Y-%m-%d}", "weer": echt_weer(), "dorp": dorp["naam"],
                "net_gespeeld": dorp.get("gespeeld", []), "verhalen_in_dit_dorp": dorp["verhalen"],
                "rollen_voor_een_praatje": dorp["rollen"]}
    prompt = (f"Schrijf het draaiboek van de 3D-show voor {periode()}, dorp: {dorp['naam']}.\n"
              f"Toestand:\n{json.dumps(toestand, ensure_ascii=False, indent=1)}")
    boek = vraag_claude(prompt, schema_3d(dorp), REG / "sessie3d.json")
    if boek:
        BOEKEN.mkdir(exist_ok=True)
        pad = BOEKEN / f"{Path(dorp['thema']).name}.json"
        tijdelijk = pad.with_suffix(".tmp")
        tijdelijk.write_text(json.dumps(boek, ensure_ascii=False, indent=2), encoding="utf-8")
        os.replace(tijdelijk, pad)         # de show ziet nooit een half bestand
        print(json.dumps(boek, ensure_ascii=False, indent=2))
    return boek


def loop(wacht, show=None):
    """2D: elke `wacht` seconden. 3D: als het draaiboek van het huidige dorp ouder is dan `wacht`."""
    vorig, sinds, pech = None, time.time(), 0
    while True:
        dorp = dorp_nu()
        if show is None and not (dorp and dorp.get("show") == "3d"):
            regisseer()
            time.sleep(wacht)
            continue
        weg = leeftijd(DORP) > SHOW_WEG
        if show is not None and (weg or (dorp and dorp.get("id") != show)):
            print("De show is gestopt.")
            return
        if dorp and not weg:
            if dorp["thema"] != vorig:     # even wachten: misschien bladert er iemand door de dorpen
                sinds = time.time() + (10 if vorig else 0)
                vorig = dorp["thema"]
            if time.time() >= sinds and leeftijd(BOEKEN / f"{vorig}.json") > wacht:
                try:
                    gelukt = regisseer_3d(dorp)
                except Exception as e:     # nooit stoppen door een fout
                    print("Regisseur faalde:", type(e).__name__, e, file=sys.stderr)
                    gelukt = None
                pech = 0 if gelukt else pech + 1
                if pech:
                    sinds = time.time() + min(600, 60 * 2 ** pech)
                sys.stdout.flush()
        time.sleep(3)


def optie(naam):
    i = sys.argv.index(naam) + 1 if naam in sys.argv else len(sys.argv)
    return int(sys.argv[i]) if i < len(sys.argv) and sys.argv[i].isdigit() else None


if __name__ == "__main__":
    if "--loop" in sys.argv:
        # --loop [seconden]: standaard elke 10 minuten; voor het versnelde voorbeeld (--demo) bijvoorbeeld 120.
        if optie("--show"):                # door de show gestart, zonder venster: schrijf mee in een logboek
            (ROOT / "uitvoer").mkdir(exist_ok=True)
            sys.stdout = sys.stderr = open(ROOT / "uitvoer" / "regisseur.log", "a", encoding="utf-8", buffering=1)
            print(f"--- {dt.datetime.now():%Y-%m-%d %H:%M}")
        loop(optie("--loop") or 600, optie("--show"))
    else:
        regisseer()
