"""Writes map/Smooth.model.json: the 100 smooth brainrots with the numbers Roblox gave them when Barath
imported them (meshes.json, read out of the saved place file). Every new game file has them from the start."""
import json
import sys
from pathlib import Path

found = json.loads(Path(sys.argv[1]).read_text())
children = []
for name in sorted(found):
    one = found[name][0]
    children.append({"name": name, "className": "MeshPart", "properties": {
        "MeshId": one["mesh"], "TextureID": one["texture"], "Size": [round(v, 5) for v in one["initial"]], "InitialSize": [round(v, 5) for v in one["initial"]],
        "Anchored": True, "CanCollide": False, "CanTouch": False, "CanQuery": False, "CastShadow": False, "CollisionFidelity": "Box"},
        "attributes": {"Backwards": True}})  # the Importer turns every file around
out = Path(__file__).resolve().parent.parent / "map/Smooth.model.json"
out.write_text(json.dumps({"className": "Folder", "children": children}, separators=(",", ":")))
print(len(children), "brainrots")
