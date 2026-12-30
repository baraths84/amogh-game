#!/usr/bin/env python3
"""Plays the real game scripts against a small fake Roblox. Needs the `luau` CLI on PATH, or in $LUAU."""
import json
import os
import re
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SKIP = ("Scenery", "Ground", "Arches", "Rail", "Post", "Tile", "Bit", "Patch", "Drip", "Cap", "Wall", "Frame", "Shell", "Rim", "Light", "Snow", "Coin")
KINDS = ("Folder", "Model", "Part", "SurfaceGui", "BillboardGui", "TextLabel")
out = [(ROOT / "tests/api.luau").read_text(), (ROOT / "tests/mock.luau").read_text(), "local SOURCES, MAP = {}, nil",
       "local NumberRange, TweenInfo = pass, pass",
       'local NumberSequence, ColorSequence = sequence("NumberSequence", function() return false end), sequence("ColorSequence", function(v) return getmetatable(v) == color end)']
for path in sorted((ROOT / "src").rglob("*.luau")):
    name = f"{path.parent.name}/{path.name.split('.')[0]}"
    source = re.sub(r"^export type", "type", path.read_text(), flags=re.M)
    out.append(f'SOURCES["{name}"] = function(script, game, require, workspace)\n{source}\nend')


def lua(item):
    """The parts of the map that scripts look at, with where they are."""
    props = item.get("properties", {})
    text = "{n=" + json.dumps(item.get("name", "Map")) + ",c=" + json.dumps(item["className"])
    if "CFrame" in props:
        place = props["CFrame"]["CFrame"]
        text += ",p={%s},r={%s},s={%s}" % tuple(
            ",".join(map(str, v)) for v in (place["position"], sum(place["orientation"], []), props["Size"]))
    if "Text" in props:
        text += ",t=" + json.dumps(props["Text"])
    kids = [lua(k) for k in item.get("children", []) if k["className"] in KINDS and k.get("name") not in SKIP]
    return text + ",k={" + ",".join(kids) + "}}"


out.append("MAP = " + lua(json.loads((ROOT / "map/Map.model.json").read_text())))
out.append((ROOT / "tests/world.luau").read_text())
GAME = "\n".join(out)


def play(path):
    """Runs one spec in its own fake server."""
    with tempfile.NamedTemporaryFile("w", suffix=".luau") as bundle:
        bundle.write(GAME + "\n" + path.read_text())
        bundle.flush()
        if os.environ.get("KEEP"):
            Path(os.environ["KEEP"]).write_text(GAME + "\n" + path.read_text())
        done = subprocess.run([os.environ.get("LUAU", "luau"), "-O2", "--codegen", bundle.name], capture_output=True, text=True, errors="replace")
    return path, done


specs = [Path(name) for name in sys.argv[1:]] or sorted((ROOT / "tests/specs").glob("*.luau"))
passed, failed = 0, []
with ThreadPoolExecutor(os.cpu_count()) as pool:
    for path, done in pool.map(play, specs):
        print(f"--- {path.stem}\n{done.stdout}{done.stderr}", end="")
        passed += len(re.findall(r"^ok ", done.stdout, re.M))
        if done.returncode:
            failed.append(path.stem)
print(passed, "checks passed" + (f", but these FAILED: {', '.join(failed)}" if failed else ""))
sys.exit(1 if failed else 0)
