"""Maakt de geluiden van het dorp zelf, als WAV in godot/geluid/: geen opnames, geen rechten van anderen.

    python geluid_maken.py

- Muziek: kerstklassiekers waarvan het auteursrecht verlopen is (melodie uit de 19e eeuw of ouder), gespeeld
  als draaiorgel of speeldoos. Moderne nummers (Last Christmas en zo) kunnen later via Spotify of eigen
  bestanden in assets/muziek/; die maken we niet na.
- Kerkklok: één slag; Godot slaat elk heel uur het juiste aantal keer.
- Wind: een zachte lus voor op de achtergrond.
"""
from __future__ import annotations

import wave
from pathlib import Path

import numpy as np

ROOT = Path(__file__).parent
UIT = ROOT / "godot" / "geluid"
RATE = 22050
NOOT = {"C": 0, "C#": 1, "D": 2, "D#": 3, "E": 4, "F": 5, "F#": 6, "G": 7, "G#": 8, "A": 9, "A#": 10, "B": 11}


def freq(n: str) -> float:
    naam, octaaf = n[:-1], int(n[-1])
    return 440.0 * 2 ** ((NOOT[naam] + 12 * (octaaf + 1) - 69) / 12)


def lees(melodie: str) -> list[tuple[str | None, float]]:
    """'E4:1 E4:1 E4:2 -:1' -> [(noot, tellen)]; '-' is een rust."""
    uit = []
    for stuk in melodie.split():
        n, d = stuk.split(":")
        uit.append((None if n == "-" else n, float(d)))
    return uit


# Melodieën (publiek domein). Tellen in kwarten, behalve Stille Nacht (in achtsten, zie tempo).
LIEDJES = {
    "jingle_bells": ("Jingle Bells", "draaiorgel", 168, """
        E4:1 E4:1 E4:2 E4:1 E4:1 E4:2 E4:1 G4:1 C4:1.5 D4:.5 E4:4
        F4:1 F4:1 F4:1.5 F4:.5 F4:1 E4:1 E4:1 E4:.5 E4:.5 E4:1 D4:1 D4:1 E4:1 D4:2 G4:2
        E4:1 E4:1 E4:2 E4:1 E4:1 E4:2 E4:1 G4:1 C4:1.5 D4:.5 E4:4
        F4:1 F4:1 F4:1.5 F4:.5 F4:1 E4:1 E4:1 E4:.5 E4:.5 G4:1 G4:1 F4:1 D4:1 C4:4"""),
    "deck_the_halls": ("Deck the Halls", "draaiorgel", 132, """
        G4:1.5 F4:.5 E4:1 D4:1 C4:1 D4:1 E4:1 C4:1 D4:.5 E4:.5 F4:.5 D4:.5 E4:1.5 D4:.5 C4:1 B3:1 C4:2
        G4:1.5 F4:.5 E4:1 D4:1 C4:1 D4:1 E4:1 C4:1 D4:.5 E4:.5 F4:.5 D4:.5 E4:1.5 D4:.5 C4:1 B3:1 C4:2
        D4:1.5 E4:.5 F4:1 D4:1 E4:1.5 F4:.5 G4:1 D4:1 E4:.5 F#4:.5 G4:1 A4:.5 B4:.5 C5:1 B4:1 A4:1 G4:2
        G4:1.5 F4:.5 E4:1 D4:1 C4:1 D4:1 E4:1 C4:1 A4:.5 A4:.5 A4:.5 A4:.5 G4:1.5 F4:.5 E4:1 D4:1 C4:2"""),
    "we_wish_you": ("We Wish You a Merry Christmas", "draaiorgel", 150, """
        G4:1 C5:1 C5:.5 D5:.5 C5:.5 B4:.5 A4:1 A4:1 A4:1 D5:1 D5:.5 E5:.5 D5:.5 C5:.5 B4:1 G4:1 G4:1
        E5:1 E5:.5 F5:.5 E5:.5 D5:.5 C5:1 A4:1 G4:.5 G4:.5 A4:1 D5:1 B4:1 C5:2 -:1"""),
    "stille_nacht": ("Stille Nacht", "speeldoos", 200, """
        G4:3 A4:1 G4:2 E4:6 G4:3 A4:1 G4:2 E4:6 D5:4 D5:2 B4:6 C5:4 C5:2 G4:6
        A4:4 A4:2 C5:3 B4:1 A4:2 G4:3 A4:1 G4:2 E4:6 A4:4 A4:2 C5:3 B4:1 A4:2 G4:3 A4:1 G4:2 E4:6
        D5:4 D5:2 F5:3 D5:1 B4:2 C5:6 E5:6 C5:3 G4:1 E4:2 G4:3 F4:1 D4:2 C4:12"""),
    "joy_to_the_world": ("Joy to the World", "speeldoos", 110, """
        C5:1 B4:.75 A4:.25 G4:1.5 F4:.5 E4:1 D4:1 C4:1.5 G4:.5 A4:1.5 A4:.5 B4:1.5 B4:.5 C5:3 -:1
        C5:.5 C5:.5 B4:.5 A4:.5 G4:.5 G4:.75 F4:.25 E4:.5 C5:.5 C5:.5 B4:.5 A4:.5 G4:.5 G4:.75 F4:.25 E4:.5
        E4:.5 E4:.5 E4:.5 E4:.5 E4:.25 F4:.25 G4:1.5 F4:.25 E4:.25 D4:.5 D4:.5 D4:.5 D4:.25 E4:.25 F4:1.5
        E4:.25 D4:.25 C4:.5 C5:1 A4:.5 G4:.75 F4:.25 E4:.5 F4:.5 E4:1 D4:1 C4:2"""),
}


def omhulling(n: int, aan: float, af: float) -> np.ndarray:
    e = np.ones(n)
    a, r = max(1, int(aan * RATE)), max(1, int(af * RATE))
    e[:a] = np.linspace(0, 1, a)
    e[-r:] *= np.linspace(1, 0, r)
    return e


def draaiorgel(f: float, duur: float) -> np.ndarray:
    n = int(duur * RATE)
    t = np.arange(n) / RATE
    vib = 1 + .004 * np.sin(2 * np.pi * 5.5 * t)                 # het lichte beven van een orgelpijp
    toon = sum(a * np.sin(2 * np.pi * f * k * vib * t) for k, a in ((1, 1), (2, .45), (3, .3), (4, .15), (6, .08)))
    toon += .25 * np.sin(2 * np.pi * f * 2.003 * t)               # fluitregister een octaaf hoger
    return toon * omhulling(n, .012, .05) * .22


def speeldoos(f: float, duur: float) -> np.ndarray:
    n = int(max(duur, 1.6) * RATE)                                 # de tand klinkt na, ook na de noot
    t = np.arange(n) / RATE
    toon = np.sin(2 * np.pi * f * t) + .35 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t * 6)
    toon += .12 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t * 12)
    return toon * np.exp(-t * 2.2) * omhulling(n, .002, .02) * .35


def galm(x: np.ndarray) -> np.ndarray:
    """Een eenvoudige galm, alsof het over het plein klinkt."""
    y = x.copy()
    for vertraging, sterkte in ((.037, .35), (.061, .28), (.089, .2), (.137, .14), (.21, .09)):
        d = int(vertraging * RATE)
        y[d:] += sterkte * x[:-d]
    return y


def speel(melodie: str, instrument: str, bpm: float, herhaal: int = 2) -> np.ndarray:
    tel = 60.0 / bpm
    noten = lees(melodie)
    lengte = sum(d for _, d in noten) * tel * herhaal + 3
    uit = np.zeros(int(lengte * RATE))
    pos = 0.0
    maak = draaiorgel if instrument == "draaiorgel" else speeldoos
    for _ in range(herhaal):
        for n, d in noten:
            if n:
                toon = maak(freq(n), d * tel * .92)
                if instrument == "draaiorgel":                    # bas: een octaaf lager, zacht
                    toon = toon + .35 * maak(freq(n) / 2, d * tel * .92)
                i = int(pos * RATE)
                uit[i:i + len(toon)] += toon[:len(uit) - i]
            pos += d * tel
        pos += tel                                                # adempauze tussen de herhalingen
    return galm(uit)


def klok() -> np.ndarray:
    """Eén slag van een kerkklok: een grondtoon met onharmonische boventonen die lang uitklinken."""
    t = np.arange(int(6 * RATE)) / RATE
    f = 196.0
    x = sum(a * np.sin(2 * np.pi * f * r * t) * np.exp(-t * k)
            for r, a, k in ((.5, .6, .35), (1, 1, .5), (1.19, .5, .7), (1.5, .4, .9), (2, .35, 1.1), (2.51, .2, 1.6), (3.0, .12, 2.2)))
    return galm(x * omhulling(len(t), .003, .3) * .35)


def wind(seconden: float = 20.0) -> np.ndarray:
    """Zachte wind: gefilterde ruis die langzaam aanzwelt en weer afneemt, naadloos herhaalbaar."""
    rng = np.random.default_rng(7)
    n = int(seconden * RATE)
    ruis = rng.normal(0, 1, n)
    spectrum = np.fft.rfft(ruis)
    f = np.fft.rfftfreq(n, 1 / RATE)
    spectrum *= 1 / (1 + (f / 400) ** 2)                          # alleen het lage geruis
    x = np.fft.irfft(spectrum, n)                                 # periodiek: de lus heeft geen naad
    t = np.arange(n) / n
    x *= .6 + .4 * np.sin(2 * np.pi * 3 * t) ** 2
    return x / np.abs(x).max() * .25


def belletjes(seconden: float = 4.0) -> np.ndarray:
    """Sleebelletjes: korte heldere tingels in het ritme van de stapgang, naadloos herhaalbaar."""
    rng = np.random.default_rng(3)
    n = int(seconden * RATE)
    uit = np.zeros(n)
    t = np.arange(int(.35 * RATE)) / RATE
    for tel in np.arange(0, seconden, .25):                  # vier stappen per seconde, een paar belletjes per stap
        for _ in range(rng.integers(2, 5)):
            f = rng.uniform(2400, 3600)
            tingel = sum(a * np.sin(2 * np.pi * f * k * t) for k, a in ((1, 1), (2.32, .5), (4.25, .25)))
            tingel *= np.exp(-t * rng.uniform(14, 22)) * rng.uniform(.15, .35)
            i = int((tel + rng.uniform(0, .06)) * RATE)
            einde = min(n, i + len(tingel))
            uit[i:einde] += tingel[:einde - i]
            if i + len(tingel) > n:                           # wat over de rand valt, komt vooraan terug
                uit[:i + len(tingel) - n] += tingel[einde - i:]
    return uit


def schrijf(pad: Path, x: np.ndarray):
    pad.parent.mkdir(parents=True, exist_ok=True)
    x = x / max(1.0, np.abs(x).max() / .9)
    with wave.open(str(pad), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    print(f"  {pad.relative_to(ROOT)}  ({len(x) / RATE:.0f} s)")


def main():
    for slug, (titel, instrument, bpm, melodie) in LIEDJES.items():
        schrijf(UIT / "muziek" / f"{slug}.wav", speel(melodie, instrument, bpm))
    schrijf(UIT / "klok.wav", klok())
    schrijf(UIT / "wind.wav", wind())
    schrijf(UIT / "belletjes.wav", belletjes())


if __name__ == "__main__":
    main()
