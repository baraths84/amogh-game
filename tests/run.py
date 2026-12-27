#!/usr/bin/env python3
"""Runs the real game scripts against a small fake Roblox. Needs the `luau` CLI on PATH, or in $LUAU."""
import json
import os
import re
import subprocess
import sys
import tempfile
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
    if folder["name"] in ("Zones", "Equipment", "Weights", "Coach", "Cover", "Boards"):
        rows = [(p["name"], *p["properties"]["CFrame"]["CFrame"]["position"], *p["properties"]["Size"]) for p in folder["children"]]
        out.append(f"MAP.{folder['name']} = {{" + ",".join("{" + ",".join(json.dumps(v) for v in r) + "}" for r in rows) + "}")
out.append((ROOT / "tests/spec.luau").read_text())
# Josh's paths must not go through anything solid.
tour = (ROOT / "src/shared/Tour.luau").read_text()
spots = [(float(x), float(z)) for x, z in re.findall(r"\{ (-?[\d.]+), (-?[\d.]+) \}", tour)]
for start, end in zip(spots, spots[1:]):
    if not routes.clear(start, end, 1.5):
        sys.exit(f"FAILED: Josh would walk into something between {start} and {end}")
if len(sys.argv) > 1:
    out.append(Path(sys.argv[1]).read_text())
with tempfile.TemporaryDirectory() as tmp:
    bundle = Path(tmp) / "bundle.luau"
    bundle.write_text("\n".join(out))
    sys.exit(subprocess.run([os.environ.get("LUAU", "luau"), str(bundle)]).returncode)
