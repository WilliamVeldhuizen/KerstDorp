"""Start de bridge: het beamervenster plus de webcam, bestuurbaar via http://127.0.0.1:8765.

    python bridge.py                  fullscreen op het beamerscherm uit scene.json
    python bridge.py --venster        in een venster, zonder beamer
    python bridge.py --nepcamera      met een gesimuleerde webcam (L-opstelling), zonder hardware
    python bridge.py --schermen       toon welke schermen er zijn en stop

Escape in het beamervenster sluit af. Instellingen staan in scene.json onder "bridge" en "camera".
"""
import argparse
import json
from pathlib import Path

ROOT = Path(__file__).parent


def main():
    scene = json.loads((ROOT / "scene.json").read_text(encoding="utf-8"))
    cfg, cam = scene.get("bridge", {}), scene.get("camera", {})

    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--scherm", type=int, default=cfg.get("scherm", 1), help="schermnummer van de beamer (0 = eerste)")
    p.add_argument("--venster", action="store_true", help="in een venster in plaats van fullscreen")
    p.add_argument("--camera", type=int, default=cam.get("index", 0), help="nummer van de webcam")
    p.add_argument("--nepcamera", action="store_true", help="gesimuleerde webcam, voor testen zonder hardware")
    p.add_argument("--poort", type=int, default=cfg.get("poort", 8765))
    p.add_argument("--schermen", action="store_true", help="lijst de schermen en stop")
    a = p.parse_args()

    from bridge.beamer import Beamer
    from bridge.camera import Camera, NepCamera
    from bridge.server import Bridge, start_server

    if a.schermen:
        import pygame
        pygame.display.init()
        for i, maat in enumerate(pygame.display.get_desktop_sizes()):
            print(f"scherm {i}: {maat[0]}x{maat[1]}")
        return

    resolutie = scene["projectie"].get("beamer_resolutie", [1280, 720])
    # In een venster komt het beeld op het hoofdscherm, tenzij --scherm iets anders zegt.
    scherm = a.scherm if (not a.venster or "--scherm" in __import__("sys").argv) else 0
    beamer = Beamer(scherm, a.venster, resolutie)
    if a.nepcamera:
        camera = NepCamera(beamer)
    else:
        camera = Camera(a.camera, cam.get("breedte", 1920), cam.get("hoogte", 1080),
                        cam.get("belichting"), cam.get("witbalans"), cam.get("focus"))
    bridge = Bridge(beamer, camera, cfg.get("wacht_ms", 300))
    server = start_server(bridge, a.poort)
    print(f"Bridge draait op http://127.0.0.1:{a.poort}  (beamer {beamer.breedte}x{beamer.hoogte}, {camera.naam})")
    print("Escape in het beamervenster sluit af.")
    try:
        beamer.draai()
    except KeyboardInterrupt:
        pass
    finally:
        server.shutdown()
        camera.stop()


if __name__ == "__main__":
    main()
