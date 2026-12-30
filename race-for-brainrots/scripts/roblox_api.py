#!/usr/bin/env python3
"""Writes tests/api.luau: what Roblox really has, so the fake Roblox in tests/mock.luau can refuse the rest.
python3 scripts/roblox_api.py <globalTypes.d.luau of luau-lsp>"""
import re, sys
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent
types, name = {}, None
for line in open(sys.argv[1]):
    m = re.match(r"declare (?:extern type|class) (\w+)(?: extends (\w+))?", line)
    if m:
        name = m[1]; types[name] = (m[2], {})
        if line.rstrip().endswith(" end"): name = None
    elif line.startswith("end"): name = None
    elif name:
        p = re.match(r"\t(\w+): (.+)", line); f = re.match(r"\s*function (\w+)\(", line)
        if p: types[name][1][p[1]] = "Signal" if p[2].startswith("RBXScriptSignal") else p[2].strip()
        elif f: types[name][1].setdefault(f[1], "()")
code = "\n".join(p.read_text() for d in ("src", "tests") for p in (ROOT / d).rglob("*.luau") if p.name != "api.luau")
used = set(re.findall(r'\b(?:Instance\.new|GetService)\("(\w+)"', code)) | {"DataModel", "Player", "PlayerGui", "Humanoid", "SurfaceAppearance", "Folder", "Model", "Part", "WedgePart", "MeshPart", "SpawnLocation", "SurfaceGui", "SpecialMesh", "RemoteEvent", "UnreliableRemoteEvent", "ModuleScript", "Workspace", "Camera", "Tween", "ScreenGui"}
todo, rows = list(used), {}
while todo:
    c = todo.pop()
    if c in rows or c not in types: continue
    rows[c] = types[c]
    if types[c][0]: todo.append(types[c][0])
    todo += [t for t in types[c][1].values() if t in ("Camera",)]
out = ["-- Written by scripts/roblox_api.py: the classes and enums that the game uses, with their members.", "local API, ENUMS = {}, {}"]
for c, (up, members) in sorted(rows.items()):
    body = ",".join(f"{k}={v!r}".replace("'", '"') for k, v in sorted(members.items()) if re.fullmatch(r"[\w()]+\??", v))
    rest = ",".join(f'{k}="any"' for k, v in sorted(members.items()) if not re.fullmatch(r"[\w()]+\??", v))
    out.append(f'API.{c}={{up={chr(34)+up+chr(34) if up else "nil"},has={{{",".join(x for x in (body, rest) if x)}}}}}')
for e in sorted(set(re.findall(r"\bEnum\.(\w+)", code))):
    t = types.get(f"Enum{e}_INTERNAL")
    if t: out.append(f'ENUMS.{e}={{{",".join(k+"=true" for k, v in t[1].items() if v != "()")}}}')
(ROOT / "tests/api.luau").write_text("\n".join(out) + "\n")
print(len(rows), "classes", (ROOT / "tests/api.luau").stat().st_size)
