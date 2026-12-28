#!/usr/bin/env python3
"""Works out the walk from the start to every place on the ground, for the arrows that
point at your goal. Writes src/shared/Ways.luau. Run it after moving anything on the map:
python3 scripts/build_ways.py"""
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tests"))
import routes  # noqa: E402

START = (0, -20)
# Each walk goes on from another one, so they all share the same bridges.
PLACES = [
    ("Rift", None, (0, -34)),
    ("Plaza", None, (2, 104)), ("Grove", "Plaza", (-58, 197)), ("Afk", None, (-90, 90)), ("Stone", "Afk", (-192, 98)), ("Fire", "Stone", (-212, -12)), ("Wind", "Fire", (-228, -134)),
    ("Track", None, (88, 6)), ("Arena", None, (110, -96)), ("Storm", "Arena", (280, -120)), ("Water", "Storm", (296, -28)), ("Gym", None, (-91, 0)), ("Brawl", None, (-110, -100)),
]

walks = {}
for name, after, at in PLACES:
    before = walks[after] if after else [START]
    corners = routes.route(before[-1], at)
    if not corners:
        sys.exit(f"No way to walk to {name}")
    walks[name] = before + corners

lines = ["--!strict", "-- Made by scripts/build_ways.py. The corners of the walk from the start to each place.", "local Ways: { [string]: { { number } } } = {"]
for name, walk in walks.items():
    lines.append(f"\t{name} = {{ " + ", ".join("{ %g, %g }" % p for p in walk) + " },")
lines += ["}", "", "return Ways", ""]
(ROOT / "src/shared/Ways.luau").write_text("\n".join(lines))
