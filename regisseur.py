"""Regisseur van het kerstdorp.

Roept Claude Code in headless-modus aan (claude -p) en schrijft een draaiboek
naar draaiboek.json. Gebruik:  python regisseur.py              (één keer)
                               python regisseur.py --loop       (elke 10 minuten)
                               python regisseur.py --loop 120   (elke 2 minuten, bij de show met --demo)

Vereist: Claude Code geïnstalleerd en ingelogd (start één keer `claude`).
Gebruikt bewust geen --bare, zodat je Claude-abonnement werkt en
regisseur/CLAUDE.md als rolbeschrijving wordt ingelezen.
"""
import datetime as dt
import json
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


def sessie_van_vandaag():
    if SESSIE.exists():
        s = json.loads(SESSIE.read_text())
        if s.get("datum") == dt.date.today().isoformat():
            return s.get("id")
    return None


def regisseer():
    claude = shutil.which("claude")
    if not claude:
        print("claude niet gevonden: installeer Claude Code eerst.", file=sys.stderr)
        return None
    w = wereld()
    begin = dt.datetime.now()
    eind = begin + dt.timedelta(minutes=10)
    prompt = (f"Schrijf het draaiboek voor {begin:%H:%M}-{eind:%H:%M}.\n"
              f"Wereldtoestand:\n{json.dumps(w, ensure_ascii=False, indent=1)}")
    model = json.loads((ROOT / "scene.json").read_text(encoding="utf-8")).get("show", {}).get("regisseur_model", "sonnet")
    cmd = [claude, "-p", prompt, "--output-format", "json", "--json-schema", schema_met_nummers(),
           "--permission-mode", "dontAsk", "--strict-mcp-config", "--model", model]
    sid = sessie_van_vandaag()
    if sid:
        cmd += ["--resume", sid]
    try:
        out = subprocess.run(cmd, cwd=REG, capture_output=True, text=True, timeout=180, encoding="utf-8")
        res = json.loads(out.stdout)
    except Exception as e:
        print("Regisseur faalde:", e, file=sys.stderr)
        return None
    if res.get("is_error") or "structured_output" not in res:
        print("Geen geldig draaiboek:", res.get("result"), file=sys.stderr)
        return None
    SESSIE.write_text(json.dumps({"datum": dt.date.today().isoformat(), "id": res.get("session_id")}))
    boek = res["structured_output"]
    UIT.write_text(json.dumps(boek, ensure_ascii=False, indent=2), encoding="utf-8")
    print(json.dumps(boek, ensure_ascii=False, indent=2))
    if "total_cost_usd" in res:
        print(f"(geschatte kosten: ${res['total_cost_usd']:.3f})")
    return boek


if __name__ == "__main__":
    if "--loop" in sys.argv:
        # --loop [seconden]: standaard elke 10 minuten; voor het versnelde voorbeeld (--demo) bijvoorbeeld 120.
        i = sys.argv.index("--loop")
        wacht = int(sys.argv[i + 1]) if len(sys.argv) > i + 1 and sys.argv[i + 1].isdigit() else 600
        while True:
            regisseer()
            time.sleep(wacht)
    else:
        regisseer()
