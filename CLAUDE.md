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
| `godot/show.gd` | De show (2D). Rendert het dorp in een eigen laag van 1280x720 en trekt die met `warp.gdshader` per vlak recht volgens `kalibratie.json`. Spatie/backspace wisselt van dorp, `--demo` = 5x versneld, `--dorp N`, `--foto x.png --reeks N --elke S` voor schermafdrukken. |
| `godot/dorp.gd` | Eén dorp uit `godot/beeld/dorpen/<nr>_<thema>/`: beeldlagen, ramen die aan/uit gaan, lichtjes, molen, sneeuw, voorwerpen (kraam, boom) die met personages op hun voeten gesorteerd worden, grondvlakken (`ligt_vrij`, `pad_vrij`, `rijroute`). |
| `godot/pop.gd`, `slee.gd` | Skeletpoppen (12 personages, knieën waar het vel dat toelaat) en de arrenslee met een paard in stapgang; lopen om grondvlakken heen. |
| `godot/verhaal.gd` | De regisseur in de show: speelt `draaiboek.json` af (lopen, roepen, zwaaien, klappen, dansen, zingen, naar huis, klok, arrenslee) met tekstballonnen, verhaalregel en nummer; zonder draaiboek eigen scènes plus tussendoortjes. |
| `godot/geluid.gd` | Muziek per periode, kerkklok elk heel uur, wind, sleebelletjes; huisregels (max. volume, stilte na 23:00). |
| `beelden.py` | Beelden via OpenRouter (`google/gemini-3.1-flash-image`, ca. $0,07 per beeld): dorpen (`maak --thema`, `galerij`, `kies`, `alle-dorpen`), personagevellen, onderdelenvellen voor skeletten (`onderdelen`, `slee`), molenwieken. Sleutel uit de omgevingsvariabele (zie het script). |
| `skelet.py` | Van een onderdelenvel een pop met scharnieren (`maak <naam>`), en `maak_slee` voor de arrenslee. |
| `geluid_maken.py` | Maakt de geluiden zelf (publiek-domein kerstklassiekers als draaiorgel/speeldoos, kerkklok, wind, belletjes) in `godot/geluid/` (niet in git). |
| `show.py` | Oude testversie in pygame; levert het vectordorp als bouwtekening. |
| `godot3d/` | De 3D-versie (Forward+), realistisch met een lichte olieverftoets (`--verf 0` tot `1`). `show.gd` (start hier: argumenten, toetsen, dorpen wisselen, ballonnen, geluid; tekent het dorp in een eigen laag en schildert die na via `richting`, `vervaag` en `schilder.gdshader`), `dorp.gd` (een dorp per thema in `DORPEN`: Hollands, Giethoorn, Alpen, Breestraat, kerstmarkt, Lapland, Victoriaans, peperkoek, Noordpool, Scandinavisch, Avercamp, Jaarsveld (Kerkstraat en slotgracht), Utrecht (Domplein en Neude); elk een functie `_bouw_<thema>`; het plein komt uit `_plein(huisjes, anders)`: elk dorp geeft in `anders` zijn eigen plekken op voor boom, kramen, lantaarns, koor, vijver en verhalen; `BANEN` is de sleebaan per dorp, dorpen aan het water staan in `EILANDEN`, open water in `OPEN_WATER`, `HELLING` is de sleehelling van het Alpendorp en `STRATEN` een straat de diepte in, met `Plein.vlak` tot waar de grond vlak blijft), `verhaal.gd` (scènes, één tegelijk: sneeuwpop, sneeuwballen, slee, koor, valpartij, lantaarns, hond, kat, oliebollen, praatje, kampvuur, helling; teksten staan per moment in `TEKSTEN`, zeggen met `_zeg`; `stop()` ruimt op als een verhaal wordt afgebroken, losse spullen maken met `_ding`), `regie.gd` (lijn met de AI-regisseur: schrijft `huidig_dorp.json`, leest `draaiboek3d/<thema>.json`; zonder bruikbaar draaiboek kiest het dorp zelf), `poppetje.gd` (figuurtjes; rol `speel` wordt door `verhaal.gd` gestuurd), `koppen.gd` (gezichten van mensen en het paard uit `modellen/*.bin`, CC0; opnieuw maken met `koppen_maken.py`), `bouwer.gd` (mesh per gebouw, één materiaal; `sneeuwdek` legt een ongelijk pak sneeuw op een dak), `huis.gd`, `gebouwen.gd` (boerderij, chalet, uien- en koepelkerk, winkelpand, hut, brug, punter), `streken.gd` (alles voor de zeven verdere dorpen, plus kampvuur, sleehelling, haven, parkhek en de slee van de Kerstman; wat beweegt, zoals draaimolen, kerstpiramide en rendierkoppen, gaat in `uit["draai"]` of `uit["knik"]` en blijft live), `jaarsveld.gd` (de Kerkstraat in Jaarsveld naar foto's: dorpshuizen, verenigingsgebouw met zaal, kerk, school en de Lekdijk met trap; en voor de slotgracht het jachthuis, de schuur, Huis te Jaarsveld, de boogbrug en de theekoepel), `utrecht.gd` (Domtoren, Domkerk, Academiegebouw, Jan van Nassau, cafés, postkantoor en de haas, naar foto's), `plein.gd` (`spar` bouwt bomen van losse takken), `modellen/paard.glb` (CC0), `texturen/` (materiaalfoto's, CC0; opnieuw maken met `texturen_maken.py`, gebruikt via `shaders/materiaal.gdshaderinc`; de kleur komt van het gebouw, de foto geeft het oppervlak). Toetsen: pijl omlaag/omhoog wisselt van dorp, spatie begint een nieuw verhaal. Opties: `--regisseur` (start `regisseur.py` erbij), `--dorp N`, `--wissel minuten`, `--scene naam`, `--camera 1-6`, `--demo`, `--licht`, `--geen-plaat`, `--stil`, `--foto`, `--scherm N` of `--scherm rechts`. Geluid komt uit `godot/geluid.gd`. |
| `render_dorp.py`, `render/`, `modellen_halen.py` | Rekent elk 3D-dorp vooraf door met Blender Cycles: `godot3d/uitlezen.gd` leest de stilstaande vormen, ramen en lampen uit Godot, `render/grond.py` maakt de sneeuw als hoogtekaart (keien, voetstappen, sleespoor), `render/scene.py` (draait in Blender) bouwt sparren uit ingescande twijgen, kamers achter de ramen en ingescande tonnen, kisten en banken, en rekent alles door. Uitkomst: `godot3d/platen/<thema>/` (licht in vier lagen: maan, ramen, lantaarns, lampjes; plus diepte en normalen). `godot3d/plaat.gd` zet dat achter de mensen: die lopen ervoor en erachter, geven schaduw en spiegelen in het ijs, en lantaarns en ramen kunnen nog uit. Klopt alleen vanaf standpunt 1; draai je weg, dan staat het live gebouwde dorp er. Eenmalig nodig: Blender uitgepakt in `gereedschap/` (niet in git) en `python modellen_halen.py`. **Verander je iets aan een gebouw, het plein of een lamp, draai dan `.venv/Scripts/python render_dorp.py <thema>`** (`--proef` is snel en korrelig). |
| `bridge.py`, `kalibratie.py` | Beamervenster plus webcam achter een lokale HTTP-API, en de kalibratie (wit/zwart, Gray-code, vlakken met RANSAC). Getest met de nepcamera, nog niet met echte hardware. |
| `regisseur.py` | Roept `claude -p` aan (Sonnet, zonder MCP) met wereldtoestand en huidig dorp (`huidig_dorp.json`, geschreven door de show) en schrijft `draaiboek.json`. `--loop [seconden]`. Draait de 3D-show, dan schrijft hij per dorp `draaiboek3d/<thema>.json`: volgorde van de verhalen, titels, teksten en eigen praatjes; het schema volgt uit wat de show in `huidig_dorp.json` zegt dat er kan. Een nieuw verhaal in `verhaal.gd` met `TITELS` en `TEKSTEN` kent hij dus vanzelf. Logboek: `uitvoer/regisseur.log`. |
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

**Stand (21 december 2026):** fase 4, 5 en 6 draaien in 2D: twintig geschilderde dorpen (de Breestraat in Beverwijk op 1 en 2, Giethoorn op 3 en 4), twaalf skeletpoppen, arrenslee, verhaal met AI-regisseur, ramen aan/uit, zelfgemaakte muziek en geluid. Alles staat in git op `main`.

**3D-versie (22 december 2026):** opnieuw opgebouwd naar `impressies/oud_hollands_dorpsplein.jpg`: licht en druk miniatuurdorp in plaats van een donkere straat. Alles is in code gebouwd, alleen het paard is een los model. Olieverffilter, rustiger beweging, vier dorpen en tien verhaaltjes, met de AI-regisseur aangesloten. Daarna realistischer gemaakt: materiaalfoto's, sparren van takken, mensen met normale verhoudingen, knieën en ellebogen, nevel en teruggekaatst licht. Daarna het licht omgegooid (maan van opzij, warm licht uit ramen en lantaarns), echte kamers achter de ramen, sneeuwpakken op de daken, spiegelend ijs, een bergketen en ingescande gezichten. Daarna de grootste sprong: het stilstaande dorp wordt vooraf doorgerekend met Blender Cycles (`render_dorp.py`), de mensen blijven live. Daarna zeven dorpen erbij: alle elf thema's uit de 2D-reeks zijn er nu in 3D. Daarna elk dorp een eigen indeling van het plein (acht dorpen staan er nog als proefversie in `platen/`; op volle kwaliteit rekenen na de vensterbankstap). Daarna een twaalfde dorp: de Kerkstraat in Jaarsveld, vanaf de Lekdijk, met een straat die de diepte in loopt (ook nog proefversie), en een dertiende: de slotgracht van Jaarsveld met schaatsers (proefversie). Nummer veertien en vijftien: het Domplein en de Neude in Utrecht (proefversie). Volgende stap: renderen vanuit het oog van de kijker op de L-vorm (vloer + achterwand, balk zwart). De 2D-versie blijft bestaan tot de 3D-versie dat ook kan.

Nog open: de beamer aansluiten (USB-C-naar-HDMI-kabel, Goobay 3 m op bol.com, of Miracast proberen), echte muziek (eigen MP3's of Spotify), de bridge via Godot laten projecteren.
