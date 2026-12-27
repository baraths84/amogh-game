#!/usr/bin/env python3
"""Runs the real game scripts against a small fake Roblox. Needs the `luau` CLI on PATH, or in $LUAU."""
import json
import os
import re
import subprocess
import sys
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import routes

ROOT = Path(__file__).resolve().parent.parent
out = [(ROOT / "tests/mock.luau").read_text(), "local SOURCES, MAP, SHOT, SAVED = {}, {}, nil, nil",
       "local NumberRange, NumberSequence, ColorSequence, TweenInfo, warn = pass, pass, pass, pass, function() end"]
for path in sorted((ROOT / "src").rglob("*.luau")):
    name = f"{path.parent.name}/{path.name.split('.')[0]}"
    source = re.sub(r"^export type", "type", path.read_text(), flags=re.M)
    out.append(f'SOURCES["{name}"] = function(script, game, require)\n{source}\nend')
for folder in json.loads((ROOT / "map/Map.model.json").read_text())["children"]:
    if folder["name"] in ("Zones", "Islets", "SpiritTree", "Equipment", "Weights", "Coach", "Cover", "Boards", "Arenas"):
        # A target is a model. One part with its name stands in for it here.
        if folder["name"] == "Arenas":  # the first island is enough to see one get built
            folder = {**folder, "children": [p for group in folder["children"][:1] for p in group["children"]]}
        parts = [{**p["children"][0], "name": p["name"]} if p["name"].startswith("Target") and p["className"] == "Model" else p for p in folder["children"]]
        rows = [(p["name"], *p["properties"]["CFrame"]["CFrame"]["position"], *p["properties"]["Size"]) for p in parts if "CFrame" in p.get("properties", {})]
        out.append(f"MAP.{folder['name']} = {{" + ",".join("{" + ",".join(json.dumps(v) for v in r) + "}" for r in rows) + "}")
# The Under, moved to where its script puts it. Only the parts with a name matter here.
under = [p for p in json.loads((ROOT / "map/Under.model.json").read_text())["children"] if re.match(r"Lantern\d|ChestLid\d", p["name"])]
rows = [(p["name"], *p["properties"]["CFrame"]["CFrame"]["position"], *p["properties"]["Size"]) for p in under]
out.append("MAP.Under = {" + ",".join("{" + ",".join(json.dumps(v) for v in r) + "}" for r in rows) + "}")
# The spec is split at its "-- Title / do" sections, which run at the same time.
# Saving carries on from Training, so those two stay together.
setup, *sections = re.split(r"\n(?=-- [^\n]+\n(?:local [^\n]+\n)*do\n)", (ROOT / "tests/spec.luau").read_text())
training = next(n for n, text in enumerate(sections) if text.startswith("-- Training,"))
saving = next(n for n, text in enumerate(sections) if text.startswith("-- Saving"))
sections[training] += "\n" + sections.pop(saving)
kept = sections.pop(training)
sections = [kept] + [part for text in sections for part in re.split(r"\n(?=do\b)", text) if re.search(r"^do\b", part, re.M)]
out.append(setup)
# The map: solid things are solid, and the ways through are open.
if not os.environ.get("ONLY") and subprocess.run([sys.executable, str(ROOT / "tests/map.py")]).returncode:
    sys.exit("FAILED: the map")
# Kairo's paths must not go through anything solid.
tour = (ROOT / "src/shared/Tour.luau").read_text()
spots = [(float(x), float(z)) for x, z in re.findall(r"\{ (-?[\d.]+), (-?[\d.]+) \}", tour)]
for start, end in zip(spots, spots[1:]):
    if not routes.clear(start, end, 1.5):
        sys.exit(f"FAILED: Kairo would walk into something between {start} and {end}")
if len(sys.argv) > 1:
    sections = [Path(sys.argv[1]).read_text()]

if os.environ.get("ONLY"):  # just the sections that contain one of these, split by |
    sections = [text for text in sections if re.search(os.environ["ONLY"], text)]


def play(section):
    started = time.time()
    with tempfile.NamedTemporaryFile("w", suffix=".luau") as bundle:
        bundle.write("\n".join([*out, section]))
        bundle.flush()
        done = subprocess.run([os.environ.get("LUAU", "luau"), "-O2", "--codegen", bundle.name], capture_output=True, text=True, errors="replace")
    if os.environ.get("TIMES"):
        print(f"{time.time() - started:.0f}s", section[:60].replace("\n", " "), file=sys.stderr)
    return done.returncode, done.stdout + done.stderr


with ThreadPoolExecutor(os.cpu_count()) as pool:
    results = list(pool.map(play, sections))
for _, text in results:
    print(text, end="")
print(sum(len(re.findall(r"^ok ", text, re.M)) for _, text in results), "checks passed,", sum(code != 0 for code, _ in results), "sections failed")
sys.exit(any(code for code, _ in results))
