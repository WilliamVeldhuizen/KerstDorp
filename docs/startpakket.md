# Kerstdorp: zo ga je verder in Claude Code

## 1. Claude Code installeren (eenmalig)

macOS / Linux:

    curl -fsSL https://claude.ai/install.sh | bash

Windows (PowerShell):

    irm https://claude.ai/install.ps1 | iex

Liever geen terminal? Claude Code zit ook in de Claude desktop-app.
Je hebt een Pro-, Max- of Ultra-abonnement nodig.

## 2. Project openen

Pak deze map uit, open een terminal erin en start:

    cd kerstdorp
    claude

Bij de eerste keer log je in via je browser. Claude Code leest `CLAUDE.md`
automatisch en kent dan alle keuzes die al gemaakt zijn.

## 3. Eerste opdracht (fase 1)

Plak dit in Claude Code:

> Lees CLAUDE.md en bekijk de impressies. Zet een Python-project op met een venv
> en requirements.txt. Maak show.py: een eerste stilstaand oud-Hollands dorpsplein
> in de stijl van impressies/oud_hollands_dorpsplein.jpg, fullscreen op het tweede
> scherm, of in een venster met --venster. Escape sluit af. Laat me zien hoe ik het start.

## 4. Volgende opdrachten

- **Fase 2:** "Maak kalibratie.py: projecteer wit en zwart, vind met de webcam de
  hoeken van de papieren vlakken en de kozijnbalk, en sla ze op in scene.json."
- **Fase 4:** "Laat het dorp leven: personages met een eenvoudige toestandsmachine,
  ramen die aangaan, sneeuw, een draaiende molen."
- **Fase 5:** "Koppel regisseur.py aan show.py: lees draaiboek.json en voer de
  gebeurtenissen uit."
- **Fase 6:** "Maak geluid.py: muziek per sfeer, kerkklok elk uur, stilte na 23:00."

## 5. De regisseur testen

Als Claude Code werkt, kun je de regisseur los proberen:

    python regisseur.py

Hij schrijft een draaiboek naar `draaiboek.json`. Met `--loop` draait hij elke
10 minuten. Pas eerst `WOONPLAATS` in regisseur.py aan voor het echte weer.

## Inhoud

- `CLAUDE.md`: projectgeheugen voor Claude Code
- `regisseur/CLAUDE.md`: de rol van de AI-regisseur
- `schemas/draaiboek.schema.json`: het vaste draaiboekformaat
- `regisseur.py`: roept `claude -p` aan, met terugval als het misgaat
- `scene.json`: instellingen en standaardschema
- `impressies/`: de beoogde look
- `assets/muziek/`: (niet in git) eigen muziekbestanden; de nummerlijst staat in `scene.json`
