#!/usr/bin/env python3
"""Writes map/Map.model.json. Ground level is y = 0. Run: python3 scripts/build_map.py"""
import json
import math
import random
from pathlib import Path

FLAT = [1, 0, 0, 0, 1, 0, 0, 0, 1]
UPRIGHT = [0, -1, 0, 1, 0, 0, 0, 0, 1]  # stands a cylinder on its end


def rgb(r, g, b):
    return [round(c / 255, 4) for c in (r, g, b)]


def udim2(x, y):
    return {"UDim2": [[x, 0], [y, 0]]}


def part(name, pos, size, color, material="SmoothPlastic", shape="Block", rot=FLAT, cls="Part", children=(), **props):
    p = {"CFrame": {"CFrame": {"position": list(pos), "orientation": [rot[0:3], rot[3:6], rot[6:9]]}},
         "Size": list(size), "Color": color, "Material": material, "Anchored": True,
         "TopSurface": "Smooth", "BottomSurface": "Smooth", **props}
    if cls == "Part":
        p["Shape"] = shape
    return {"name": name, "className": cls, "properties": p, "children": list(children)}


def disc(name, x, z, top, radius, thickness, color, material="SmoothPlastic", **props):
    return part(name, (x, top - thickness / 2, z), (thickness, radius * 2, radius * 2), color, material,
                "Cylinder", UPRIGHT, **props)


def column(name, x, z, bottom, height, radius, color, material="SmoothPlastic", **props):
    return disc(name, x, z, bottom + height, radius, height, color, material, **props)


def folder(name, children):
    return {"name": name, "className": "Folder", "children": children}


def sign(x, y, z, title, subtitle, color):
    def text(name, value, top, height, tint):
        return {"name": name, "className": "TextLabel", "properties": {
            "BackgroundTransparency": 1, "Position": udim2(0, top), "Size": udim2(1, height),
            "Text": value, "TextScaled": True, "TextColor3": tint, "TextStrokeTransparency": 0.3,
            "FontFace": {"Font": {"family": "rbxasset://fonts/families/GothamSSm.json", "weight": "Bold", "style": "Normal"}}}}
    gui = {"name": "Sign", "className": "BillboardGui", "properties": {
        "Size": udim2(30, 7), "MaxDistance": 400, "LightInfluence": 0},
        "children": [text("Title", title, 0, 0.6, color), text("Subtitle", subtitle, 0.62, 0.38, [1, 1, 1])]}
    return part("SignAnchor", (x, y, z), (1, 1, 1), color, Transparency=1, CanCollide=False, CanQuery=False, children=[gui])


def zone(name, x, z, width, depth):
    return part(name, (x, 10, z), (width, 22, depth), [1, 1, 1], Transparency=1,
                CanCollide=False, CanQuery=False, CanTouch=False)


RED, GREEN, PURPLE = rgb(240, 80, 75), rgb(60, 200, 110), rgb(170, 110, 255)
STONE, DARK, WOOD = rgb(205, 205, 212), rgb(55, 58, 72), rgb(120, 82, 52)

HALF = 180
ground = [part("Grass", (0, -4, 0), (HALF * 2, 8, HALF * 2), rgb(96, 165, 82), "Grass")]
for i, (x, z, w, d) in enumerate([(0, -HALF, HALF * 2, 4), (0, HALF, HALF * 2, 4), (-HALF, 0, 4, HALF * 2), (HALF, 0, 4, HALF * 2)]):
    ground.append(part(f"Hedge{i}", (x, 4, z), (w, 8, d), rgb(52, 110, 58), "Grass"))
    ground.append(part(f"Border{i}", (x, 60, z), (w, 120, d), [1, 1, 1], Transparency=1))
ground += [
    part("PathWest", (-40, 0.05, 0), (32, 0.3, 12), STONE, "Concrete"),
    part("PathEast", (43, 0.05, 0), (38, 0.3, 12), STONE, "Concrete"),
    part("PathNorth", (0, 0.05, -42), (12, 0.3, 36), STONE, "Concrete"),
    disc("Plaza", 0, 0, 0.4, 26, 0.6, STONE, "Concrete"),
    disc("PlazaRing", 0, 0, 0.5, 12, 0.6, rgb(255, 200, 70)),
    disc("PlazaCenter", 0, 0, 0.6, 10.5, 0.6, DARK),
    part("Spawn", (0, 0.7, 0), (10, 0.4, 10), rgb(90, 170, 255), "Neon", cls="SpawnLocation",
         Neutral=True, Duration=0, Transparency=0.4),
]

# Strength Yard (west)
SX = -86
strength = [part("Floor", (SX, 0.1, 0), (60, 0.6, 50), DARK, "Rubber")]
for x, z, w, d in [(SX, -25, 61, 1), (SX, 25, 61, 1), (SX - 30, 0, 1, 50)]:
    strength.append(part("Edge", (x, 0.8, z), (w, 1.6, d), RED))
bags = []
for x in (SX - 16, SX, SX + 16):
    for z in (-12, 12):
        strength.append(part("Post", (x, 7, z + math.copysign(4, z)), (1, 13.4, 1), STONE, "Metal"))
        strength.append(part("Beam", (x, 13.2, z + math.copysign(1.8, z)), (1, 1, 5.4), STONE, "Metal"))
        strength.append(part("Chain", (x, 11, z), (0.3, 3.6, 0.3), DARK, "Metal", CanCollide=False))
        bags.append(column("Bag", x, z, 3, 6.4, 1.6, RED, "Leather"))
for z in (-14, 0, 14):
    strength.append(part("Rack", (SX - 26, 1.4, z), (3, 2, 9), WOOD, "Wood"))
    strength.append(part("Barbell", (SX - 26, 3.2, z), (0.4, 0.4, 9), STONE, "Metal"))
    for dz in (-3.6, 3.6):
        strength.append(part("Plate", (SX - 26, 3.2, z + dz), (2.4, 2.4, 0.8), rgb(35, 36, 44), "Metal"))
strength.append(sign(SX, 21, 0, "STRENGTH YARD", "Hold click to train", RED))

# Stamina Track (north)
TZ, OX, OZ, LANE = -105, 140, 90, 16
rims = [(0, TZ - OZ / 2 + LANE / 2, OX, LANE), (0, TZ + OZ / 2 - LANE / 2, OX, LANE),
        (-OX / 2 + LANE / 2, TZ, LANE, OZ - 2 * LANE), (OX / 2 - LANE / 2, TZ, LANE, OZ - 2 * LANE)]
track = [part("Lane", (x, 0.1, z), (w, 0.5, d), rgb(196, 88, 62), "Concrete") for x, z, w, d in rims]
for inset in (0.5, LANE / 2, LANE - 0.5):
    w, d = OX - 2 * inset, OZ - 2 * inset
    for x, z, sx, sz in [(0, TZ - d / 2, w, 0.4), (0, TZ + d / 2, w, 0.4), (-w / 2, TZ, 0.4, d), (w / 2, TZ, 0.4, d)]:
        track.append(part("Line", (x, 0.25, z), (sx, 0.3, sz), [1, 1, 1], CanCollide=False))
track.append(part("Infield", (0, 0.05, TZ), (OX - 2 * LANE, 0.3, OZ - 2 * LANE), rgb(120, 190, 95), "Grass"))
for x in (-9, 9):
    track.append(part("ArchPost", (x, 7, TZ + OZ / 2 + 1), (1.5, 14, 1.5), GREEN))
track.append(part("ArchTop", (0, 14.5, TZ + OZ / 2 + 1), (19.5, 2, 1.5), GREEN))
track.append(sign(0, 22, TZ + OZ / 2, "STAMINA TRACK", "Keep running to train", GREEN))

# Aura Temple (east)
AX = 86
aura = [disc("Base", AX, 0, 0.6, 26, 1, STONE, "Marble"), disc("Step", AX, 0, 1.2, 22, 1, rgb(225, 225, 235), "Marble"),
        disc("Glow", AX, 0, 1.35, 14, 1, PURPLE, "Neon"), disc("Inner", AX, 0, 1.45, 12.5, 1, rgb(60, 45, 95), "Marble")]
for i in range(8):
    a = math.radians(22.5 + 45 * i)
    x, z = AX + 19 * math.cos(a), 19 * math.sin(a)
    aura += [column("Pillar", x, z, 1.2, 13, 1.3, rgb(235, 235, 245), "Marble"),
             part("Cap", (x, 14.7, z), (4, 1, 4), STONE, "Marble"),
             part("Orb", (x, 16.4, z), (2.4, 2.4, 2.4), PURPLE, "Neon", "Ball")]
aura.append(sign(AX, 23, 0, "AURA TEMPLE", "Stand still to train", PURPLE))

# Trees, kept clear of every training area
rng = random.Random(7)
trees, spots = [], []
while len(spots) < 38:
    x, z = rng.uniform(-168, 168), rng.uniform(-168, 168)
    blocked = (math.hypot(x, z) < 40 or (abs(x - SX) < 42 and abs(z) < 36) or math.hypot(x - AX, z) < 38
               or (abs(x) < OX / 2 + 10 and abs(z - TZ) < OZ / 2 + 10) or (abs(z) < 14 and abs(x) < 70)
               or (abs(x) < 14 and -70 < z < 0))
    if blocked or any(math.hypot(x - a, z - b) < 16 for a, b in spots):
        continue
    spots.append((x, z))
    h, r = rng.uniform(8, 13), rng.uniform(9, 13)
    x, z, h, r = (round(v, 2) for v in (x, z, h, r))
    trees += [column("Trunk", x, z, 0, h, 1.1, WOOD, "Wood"),
              part("Leaves", (x, h + r * 0.3, z), (r, r, r), rgb(60, rng.randint(130, 165), 70), "Grass", "Ball")]

zones = [zone("Strength", SX, 0, 60, 50), zone("Aura", AX, 0, 25, 25)]
zones += [zone("Stamina", x, z, w, d) for x, z, w, d in rims]

model = {"className": "Folder", "children": [
    folder("Ground", ground), folder("StrengthYard", strength), folder("Bags", bags), folder("StaminaTrack", track),
    folder("AuraTemple", aura), folder("Trees", trees), folder("Zones", zones)]}
out = Path(__file__).resolve().parent.parent / "map" / "Map.model.json"
out.write_text(json.dumps(model, indent=1) + "\n")
print(f"Wrote {out.name}")
