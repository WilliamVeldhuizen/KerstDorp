# KerstDorp

Een oud-Hollands dorpsplein, met een beamer op de vensterbank geprojecteerd, dat leeft:
mensjes lopen, ramen gaan aan, het sneeuwt en er klinken kerstnummers. Een AI-regisseur bedenkt
elke tien minuten wat er gebeurt. Zie `CLAUDE.md` voor de keuzes en het bouwplan.

## Opzetten

    py -3 -m venv .venv
    .venv\Scripts\python -m pip install -r requirements.txt

## De show (Godot 4)

    winget install GodotEngine.GodotEngine           eenmalig
    .venv\Scripts\python geluid_maken.py              eenmalig: muziek, kerkklok en wind maken
    .venv\Scripts\python regisseur.py --loop          de AI-regisseur (elke 10 minuten een draaiboek)
    godot --path godot -- --venster --demo           het verhaal versneld bekijken (met: regisseur.py --loop 120)
    godot --path godot -- --venster                  in een venster
    godot --path godot                               fullscreen op het beamerscherm

De 3D-versie, met de regisseur er meteen bij:

    godot --path godot3d -- --venster --regisseur
    godot --path godot3d -- --venster --scherm rechts      op het meest rechtse scherm

Vijftien dorpen: oud-Hollands, Giethoorn, de Alpen, de Breestraat, een kerstmarkt, Lapland, Victoriaans Engeland, peperkoekdorp,
de Noordpool, een Noors vissersdorp, het ijs van Avercamp en twee keer Jaarsveld (de Kerkstraat en de slotgracht) en twee keer Utrecht (het Domplein en de Neude). Pijl omlaag en omhoog wisselt van dorp, spatie begint een nieuw verhaal.

Het stilstaande dorp is vooraf doorgerekend met Blender (`godot3d/platen/`). Iets aan een dorp veranderd? Reken het opnieuw door:

    .venv/Scripts/python modellen_halen.py                 eenmalig; en pak Blender uit in gereedschap/
    .venv/Scripts/python render_dorp.py hollands           of --proef voor een snelle, korrelige versie

Is er een `kalibratie.json`, dan trekt de show het beeld per vlak papier recht; `-- --zonder-kalibratie`
slaat dat over. Escape sluit af, F12 bewaart een schermafdruk. De beelden staan in `godot/beeld/`;
`python show.py --venster` is de eenvoudige testversie in pygame.

## Bridge: beamer en webcam

De bridge zet beelden op de beamer en maakt webcamfoto's, via een lokale API op
`http://127.0.0.1:8765` (alleen bereikbaar vanaf de computer zelf).

    .venv\Scripts\python bridge.py --schermen          welke schermen zijn er?
    .venv\Scripts\python bridge.py                     fullscreen op het beamerscherm (scene.json: bridge.scherm)
    .venv\Scripts\python bridge.py --venster           in een venster, zonder beamer
    .venv\Scripts\python bridge.py --venster --nepcamera   alles gesimuleerd, geen hardware nodig

Escape in het beamervenster sluit af. Uitproberen in een tweede terminal:

    curl -o foto.png "http://127.0.0.1:8765/patroon/raster?foto=1"
    curl http://127.0.0.1:8765/status

## Kalibratie

Met de bridge draaiend:

    .venv\Scripts\python kalibratie.py

Dit projecteert wit, zwart en een reeks strepen, zoekt de vlakken papier en schrijft hun hoeken
naar `kalibratie.json`. Tussenbeelden staan in `uitvoer/kalibratie/`. Doe het in het donker en
zet in `scene.json` onder `camera` een vaste belichting, witbalans en focus.
