# Kerstdorp: AI-aangedreven projectie

Een oud-Hollands dorpsplein dat met een beamer wordt geprojecteerd en "leeft": mensjes lopen, ramen gaan aan, het sneeuwt, er klinken kerstnummers. Een AI-regisseur (Claude Code in headless-modus) bedenkt elke 10 minuten wat er gebeurt.

Volledig ontwerp: https://claude.ai/artifact/2KbVNcSUWLqGXipQDzbbBi
Impressies van de beoogde look: `impressies/`

## Besluiten tot nu toe

- **Hardware:** de laptop stuurt de beamer direct aan via HDMI als tweede scherm. Geen Raspberry Pi. Mini-beamer (HY300-type, ca. 720p), USB-webcam op een vaste plek, losse speaker.
- **Projectievlak:** plat, nog te kiezen tussen
  - A. de vensterbank in een L-vorm: een vloerstrook plat (plein) en een achterwand rechtop (gevels). De verticale kozijnbalk splitst de achterwand in twee delen. De balk wordt zwart gehouden en krijgt in het verhaal een rol (steegje of stadspoort). Zie `impressies/vensterbank_foto.jpg` (alleen lokaal, niet in git).
  - B. een matte witte muur, eventueel met een plankje ervoor als plein.
  Materiaal: wit papier, een witte PVC-schuimplaat of een wit melamine meubelpaneel. Altijd mat.
- **Stijl:** oud-Hollands dorpsplein met molen, kerk, herberg, bakker, smederij, boerderij met rieten dak, Zaanse huisjes, grachtenpanden met trap-, klok- en halsgevels, kerstboom, marktkraampjes met een luidruchtige marktkoopman, dorpspomp, arrenslee, draaiorgel, kerstkoor, sneeuwpop en schaatsvijver. Een Van Gogh-variant als alternatieve stijl.
- **Beeldstijl:** geschilderd en nostalgisch (warme olieverf/gouache, zoals ouderwetse kerstkaarten), geen fotorealisme: dat verdraagt het lage contrast van een mini-beamer op papier. De beelden maakt een beeldgenerator vooraf; licht, sneeuw en beweging komen live uit de engine.
- **Show-engine:** Godot 4 (GDScript, renderer GL Compatibility) in `godot/`. Python blijft voor webcam, kalibratie, regisseur en geluid. `show.py` (pygame) blijft als snelle testversie en levert tijdelijke beelden voor Godot.
- **Muziek:** bekende kerstnummers, de lijst staat in `scene.json` onder `muziek.nummers` (titel, sfeer, bron). De regisseur kiest per periode een nummer. Draait er vaak hetzelfde, dan mogen personages daarover klagen; `gespeeld.json` houdt per dag bij wat er speelde. Bronnen: eigen bestanden in `assets/muziek/` (staan niet in git, de repo is openbaar) of Spotify via de Web API (spotipy, vereist Premium). Nummers worden niet nagemaakt of gearrangeerd, en personages citeren geen songteksten.

## Architectuur

Alles draait op de laptop: de show in Godot 4, de rest in Python.

| Bestand | Taak |
|---|---|
| `godot/` | De show. `show.gd` rendert het dorp in een eigen laag van 1280x720 en trekt die met `warp.gdshader` per vlak recht volgens `kalibratie.json`. `dorp.gd` bouwt het dorp op uit `godot/beeld/` (lagen, molen, lichtjes volgens `opzet.json`) plus live sneeuw en licht. Start: `godot --path godot -- --venster`. |
| `beelden.py` | Geschilderde beelden via OpenRouter (standaard `google/gemini-3.1-flash-image`): het vectordorp zonder mensjes en wieken gaat mee als bouwtekening, zodat de compositie gelijk blijft. `maak`, `kies <bestand>`, `terug`. De API-sleutel komt uit een omgevingsvariabele (zie het script). |
| `show.py` | Testversie in pygame. `--exporteer godot/beeld` schrijft het vectordorp als tijdelijke beelden voor Godot. |
| `bridge.py` | Beamervenster plus webcam achter een lokale HTTP-API (127.0.0.1:8765), voor kalibratie en lus. |
| `geluid.py` | Sfeerloop plus gebeurtenisgeluiden (pygame.mixer). |
| `kalibratie.py` | Webcam en OpenCV: hoeken van de projectievlakken vinden, de kozijnbalk uitsparen, perspectief rechttrekken. |
| `lus.py` | Webcamfoto beoordelen en `scene.json` bijsturen (alleen tijdens het afstellen). |
| `regisseur.py` | Roept elke 10 minuten `claude -p` aan met de wereldtoestand en ontvangt een draaiboek volgens `schemas/draaiboek.schema.json`. |
| `scene.json` | Alle instellingen: welk deel van het dorp op welk vlak komt (`projectie.inhoud`), camera, personages, tijdschema, muziek. |
| `kalibratie.json` | Uitkomst van de kalibratie: per vlak de hoeken in beamerpixels. Hoort bij één opstelling, staat niet in git. |

Drie lagen:

1. **Simulatie** (60 fps, geen AI): elk personage heeft een eenvoudige toestandsmachine.
2. **Regisseur** (AI, elke 10 minuten): schrijft het draaiboek. De rol staat in `regisseur/CLAUDE.md`.
3. **Dagverhaal** (AI, één keer per dag): de rode draad tot Kerstmis. De regisseur gebruikt dezelfde sessie van de dag via `--resume`.

Het dorp reageert op de klok, op het echte weer (Open-Meteo) en op het aantal kijkers (lokaal geteld via de webcam).

## Werkafspraken

- Python 3.11+ in een venv, dependencies in `requirements.txt`. Godot 4.8 (winget: `GodotEngine.GodotEngine`).
- Godot laadt beelden bij het starten van schijf (`Image.load_from_file`), zonder import-stap: een png vervangen en de show herstarten is genoeg.
- Werk in kleine stappen. Elke fase levert iets op dat al draait.
- Alles moet ook zonder beamer te testen zijn, in een venster.
- Valt de regisseur uit of klopt het antwoord niet met het schema, dan speelt het dorp het standaardschema uit `scene.json` af. De show mag nooit stoppen door een AI-fout.
- Tijdens de show gaan er geen webcambeelden of geluidsopnames het internet op. De webcam telt alleen kijkers.
- Huisregels: een maximaal volume en stilte na 23:00.

## Bouwplan

1. Beeld: `show.py` toont een stilstaand dorpsbeeld fullscreen op scherm 2.
2. Webcam en kalibratie: vlakken vinden, balk uitsparen, rechttrekken.
3. Projectievlak neerzetten en de 3D-illusie afstellen voor de kijkplek.
4. Leven in het dorp: lagen, licht, sneeuw, molen en personages live.
5. Regisseur: `regisseur.py`, het draaiboek en de koppeling met de simulatie.
6. Geluid en tijdschema: muziek, kerkklok, dag-en-nachtritme.

**Stand:** de Godot-show draait met tijdelijke vectorbeelden, sneeuw, molen en lichtjes, en past `kalibratie.json` toe (getest met de nepcamera). Volgende: geschilderde beelden en de bridge laten projecteren via Godot in plaats van pygame. De bridge is nog niet met echte hardware getest.
