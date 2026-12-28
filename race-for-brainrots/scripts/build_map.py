#!/usr/bin/env python3
"""Writes map/Map.model.json: the plaza, the two shops, and the seven valleys.

The race runs from z = 0 toward -Z, 4 studs to a meter. The ground is at y = 0.
Bases aren't in here: src/server/Bases.luau builds one for each player who joins.
"""
import json
import math
import random
from pathlib import Path

random.seed(7)
DECOR = random.Random(11)  # looks only, so changing them never moves an obstacle
METER, HALF = 4, 38
OUT = Path(__file__).resolve().parent.parent / "map/Map.model.json"


def hexed(text):
    return [round(int(text[i:i + 2], 16) / 255, 4) for i in (0, 2, 4)]


def turned(x, y, z):
    x, y, z = map(math.radians, (x, y, z))
    cx, sx, cy, sy, cz, sz = math.cos(x), math.sin(x), math.cos(y), math.sin(y), math.cos(z), math.sin(z)
    rows = [[cy * cz, -cy * sz, sy], [cx * sz + sx * sy * cz, cx * cz - sx * sy * sz, -sx * cy], [sx * sz - cx * sy * cz, sx * cz + cx * sy * sz, cx * cy]]
    return [[round(v, 5) for v in row] for row in rows]


def folder(name, children, kind="Folder"):
    return {"name": name, "className": kind, "children": children}


def part(name, at, size, color, turn=(0, 0, 0), shape="Block", material="SmoothPlastic", solid=False, clear=0, shadow=None, kind="Part", children=None):
    props = {
        "Anchored": True, "CanCollide": solid, "CanTouch": False, "CanQuery": solid,
        "CFrame": {"CFrame": {"position": [round(v, 3) for v in at], "orientation": turned(*turn)}},
        "Size": [round(max(0.05, v), 3) for v in size], "Color": hexed(color) if isinstance(color, str) else color, "Material": material,
        "TopSurface": "Smooth", "BottomSurface": "Smooth", "CastShadow": (max(size) > 5) if shadow is None else shadow,
    }
    if clear:
        props["Transparency"] = clear
    if shape in ("Cylinder", "Ball") and kind == "Part":
        props["Shape"] = shape
    kids = list(children or [])
    if shape == "Oval":  # a ball that can be stretched
        kids.append({"name": "Mesh", "className": "SpecialMesh", "properties": {"MeshType": "Sphere"}})
    return {"name": name, "className": kind, "properties": props, "children": kids}


def post(name, x, y, z, wide, tall, color, tilt=(0, 0), **more):
    """A round pillar standing on y."""
    return part(name, (x, y + tall / 2, z), (tall, wide, wide), color, (tilt[0], 0, 90 + tilt[1]), "Cylinder", **more)


def oval(name, x, y, z, w, h, d, color, turn=(0, 0, 0), **more):
    return part(name, (x, y, z), (w, h, d), color, turn, "Oval", **more)


def text_face(words, face, color="FFFFFF", scale=30, height=1.0, name="Sign"):
    """Words painted on one side of a part."""
    stroke = {"name": "Line", "className": "UIStroke", "properties": {"Thickness": 5, "Color": [0.05, 0.04, 0.08]}}
    label = {"name": "Words", "className": "TextLabel", "properties": {
        "Size": {"UDim2": [[1, 0], [height, 0]]}, "BackgroundTransparency": 1, "Text": words, "TextScaled": True, "TextColor3": hexed(color),
        "FontFace": {"Font": {"family": "rbxasset://fonts/families/FredokaOne.json", "weight": "Regular", "style": "Normal"}}}, "children": [stroke]}
    return {"name": name, "className": "SurfaceGui", "properties": {"Face": face, "SizingMode": "PixelsPerStud", "PixelsPerStud": scale, "LightInfluence": 0}, "children": [label]}


# SMALL THINGS TO LOOK AT
def lamp(out, x, z):
    out.append(post("LampPost", x, 0, z, 0.6, 8, "3A4258", shadow=False))
    out.append(oval("Lamp", x, 8.6, z, 1.9, 1.9, 1.9, "FFF3C4", material="Neon", shadow=False))


def tuft(out, x, z, colors):
    """Two blades of grass."""
    color = DECOR.choice(colors)
    for k, lean in enumerate((-18, 20)):
        out.append(part("Blade", (x + (k - 0.5) * 0.6, 0.75, z + DECOR.uniform(-0.3, 0.3)), (0.45, DECOR.uniform(1.5, 2.3), 0.14), color, (0, DECOR.uniform(-40, 40), -lean), shadow=False))


def flower(out, x, z, colors):
    out.append(post("Stem", x, 0, z, 0.2, 1.3, "3FA34A", shadow=False))
    out.append(oval("Flower", x, 1.4, z, 1.3, 0.7, 1.3, DECOR.choice(colors), shadow=False))
    out.append(oval("Middle", x, 1.7, z, 0.5, 0.4, 0.5, "FFD84A", shadow=False))


def pebble(out, x, z, colors):
    w = DECOR.uniform(0.9, 2.2)
    out.append(oval("Pebble", x, w * 0.15, z, w, w * 0.6, w * 0.8, DECOR.choice(colors), (0, DECOR.uniform(0, 180), 0), shadow=False))


def shard(out, x, z, colors):
    h = DECOR.uniform(1.2, 3)
    out.append(part("Shard", (x, h * 0.35, z), (0.7, h, 0.7), DECOR.choice(colors), (DECOR.uniform(-16, 16), 45, DECOR.uniform(-16, 16)), material="Neon", shadow=False))


def bit(out, x, z, colors):
    w = DECOR.uniform(0.8, 1.8)
    out.append(part("Bit", (x, w / 2, z), (w, w, w), DECOR.choice(colors), shadow=False))


def lolly(out, x, z, colors):
    out.append(post("Stick", x, 0, z, 0.24, 2.4, "FFFFFF", shadow=False))
    out.append(oval("Candy", x, 2.9, z, 1.7, 1.7, 0.7, DECOR.choice(colors), shadow=False))


def cloud(out, x, y, z, color="FFFFFF"):
    w = DECOR.uniform(26, 44)
    for dx, dy, size in ((0, 0, 1), (-0.5, -0.08, 0.66), (0.52, -0.06, 0.72)):
        out.append(oval("Cloud", x + dx * w, y + dy * w, z + DECOR.uniform(-4, 4), w * size, w * 0.42 * size, w * 0.6 * size, color, shadow=False))


def mountain(out, x, z, wide, tall, color, cap, material):
    """A rocky peak: slabs that get smaller, each turned a bit, with something on top."""
    steps = 4
    for k in range(steps):
        share = 1 - k / steps
        w = wide * share ** 0.8
        out.append(part("Peak", (x, tall * (k + 0.5) / steps, z), (w, tall / steps + 1, w * 0.9), cap if k == steps - 1 and cap else color, (0, k * 19 + DECOR.uniform(0, 30), 0), shadow=False, material=material))


def fountain(out, x, z):
    out.append(post("Basin", x, 0, z, 15, 1.8, "E8EDF5", solid=True, material="Marble"))
    out.append(post("Water", x, 0.1, z, 13.4, 1.9, "5CCBFF", material="Glass", clear=0.15, shadow=False))
    out.append(post("Column", x, 1, z, 2.2, 5, "FFFFFF", solid=True, material="Marble"))
    out.append(post("Bowl", x, 5.6, z, 7, 0.9, "E8EDF5", material="Marble"))
    out.append(post("Water", x, 5.8, z, 6.2, 0.9, "5CCBFF", material="Glass", clear=0.15, shadow=False))
    out.append(oval("Splash", x, 7.4, z, 2.2, 2.6, 2.2, "BFEBFF", clear=0.25, shadow=False))
    for k in range(6):
        a = k * math.pi / 3
        out.append(post("Drop", x + math.cos(a) * 3.3, 1.8, z + math.sin(a) * 3.3, 0.4, 4.2, "BFEBFF", clear=0.35, shadow=False))


# ONE BIG THING AFTER ANOTHER BESIDE THE TRACK. side is -1 on the left, 1 on the right.
def windmill(out, x, z, side):
    for k in range(5):
        out.append(post("Mill", x, k * 9, z, 20 - k * 2.4, 9.2, ("FFF6E4", "F2E4C8")[k % 2], shadow=False))
    out.append(oval("MillCap", x, 46, z, 13, 12, 13, "E8413C", shadow=False))
    out.append(part("Hub", (x, 44, z + 8), (3, 3, 5), "8A5A34", shadow=False))
    for k in range(4):
        a = math.radians(24 + k * 90)
        out.append(part("Sail", (x - math.sin(a) * 13, 44 + math.cos(a) * 13, z + 9.6), (5, 23, 0.6), ("FFFFFF", "FFD84A")[k % 2], (0, 0, math.degrees(a)), shadow=False))
    out.append(part("Door", (x, 4, z + 9.6), (5, 8, 1.4), "8A5A34", shadow=False, material="WoodPlanks"))


def barn(out, x, z, side):
    out.append(part("Barn", (x, 9, z), (32, 18, 26), "D8443A", material="WoodPlanks"))
    for s in (-1, 1):
        out.append(part("Roof", (x + s * 9.4, 22.4, z), (22, 1.6, 30), "F4F0E6", (0, 0, -s * 32), material="WoodPlanks"))
        out.append(part("Beam", (x, 6.5, z + 13.3), (1, 14, 0.5), "FFFFFF", (0, 0, s * 38), shadow=False))
    out.append(part("Gable", (x, 21, z), (18, 8, 25), "D8443A", material="WoodPlanks"))
    out.append(part("Door", (x, 6.5, z + 13), (11, 13, 0.6), "A8302A", shadow=False, material="WoodPlanks"))
    out.append(post("Silo", x + side * 24, 0, z - 2, 13, 32, "DDE4EE", material="Metal"))
    out.append(oval("SiloTop", x + side * 24, 32, z - 2, 13, 10, 13, "E8413C"))


def pyramid(out, x, z, side):
    for k in range(8):
        w = 62 - k * 7.4
        out.append(part("Step", (x, 3 + k * 6, z), (w, 6.1, w), ("F0C878", "E6B862")[k % 2], shadow=False, material="Sandstone"))
    out.append(part("Tip", (x, 51, z), (7, 5, 7), "FFD93A", shadow=False, material="Foil"))
    out.append(part("Door", (x, 6, z + 31), (9, 12, 1), "6A4A22", shadow=False))


def oasis(out, x, z, side):
    out.append(post("Pond", x - side * 14, -0.6, z, 40, 0.9, "4FC8F0", material="Glass", shadow=False))
    out.append(post("Bank", x - side * 14, -0.7, z, 46, 0.8, "7CC85A", material="Grass", shadow=False))
    for k, (dx, dz) in enumerate(((8, 10), (14, -8), (-6, -21), (2, 22))):
        px, pz, tall = x - side * 14 + dx * side * 1.3, z + dz, 17 + k * 3
        out.append(post("Palm", px, 0, pz, 2, tall, "A8733E", (0, side * 5)))
        for q in range(6):
            a = q * math.pi / 3
            out.append(oval("PalmLeaf", px + math.cos(a) * 5 - side * tall * 0.04, tall, pz + math.sin(a) * 5, 11, 0.8, 3, ("3FB54A", "2F9E48")[q % 2], (0, -math.degrees(a), -18), shadow=False))


def volcano(out, x, z, side):
    for k in range(8):
        w = 88 - k * 8.6
        out.append(post("Volcano", x, k * 10, z, w, 10.4, ("4A343C", "573E46")[k % 2], shadow=False, material="Basalt"))
        for s in (-1, 1):  # lava running down the front
            out.append(part("LavaRun", (x + s * (6 + k % 2 * 2), k * 10 + 5, z + w / 2 - 0.7), (5, 10.6, 2), "FF7A2C", shadow=False, material="Neon"))
    out.append(post("Crater", x, 79.6, z, 20, 1.4, "FFA03C", material="Neon", shadow=False))
    for k in range(4):
        out.append(oval("Smoke", x + k * 7 - 4, 92 + k * 13, z - k * 5, 20 + k * 7, 15 + k * 4, 20 + k * 6, "8A7A84", clear=0.25 + k * 0.12, shadow=False))


def temple(out, x, z, side):
    for k in range(5):
        w = 50 - k * 9
        out.append(part("Temple", (x, 4 + k * 8, z), (w, 8.1, w), ("8A9A7A", "7A8C6C")[k % 2], shadow=False, material="Cobblestone"))
        out.append(part("Moss", (x, 8.2 + k * 8, z), (w + 0.6, 1, w + 0.6), "4CB24A", shadow=False, material="LeafyGrass"))
    out.append(part("Stairs", (x, 15, z + 21), (11, 2, 42), "A8B898", (47, 0, 0), shadow=False, material="Cobblestone"))
    out.append(part("Head", (x, 44, z), (11, 9, 11), "FFC930", shadow=False, material="Foil"))
    for s in (-1, 1):
        out.append(oval("Eye", x + s * 2.6, 45, z + 5.6, 2.6, 2.6, 1, "24222C", shadow=False))


def waterfall(out, x, z, side):
    for k, (dx, w, h) in enumerate(((-20, 26, 48), (0, 24, 42), (20, 26, 54))):
        out.append(part("Cliff", (x + dx, h / 2, z - 6), (w, h, 26), ("6B7A6A", "5E6E60")[k % 2], shadow=False, material="Rock"))
        out.append(part("CliffTop", (x + dx, h, z - 6), (w + 1.5, 3, 27.5), "4CB24A", shadow=False, material="LeafyGrass"))
    out.append(part("Waterfall", (x, 21.6, z + 8), (13, 43.6, 2.4), "7FDCFF", shadow=False, material="Glass", clear=0.15))
    for dx in (-4, 0, 4):
        out.append(part("Foam", (x + dx, 21, z + 9.3), (1, 42, 0.3), "FFFFFF", shadow=False, clear=0.35))
    out.append(post("Pool", x, -0.6, z + 14, 32, 0.9, "4FC8F0", material="Glass", shadow=False))
    for dx in (-6, 0, 6):
        out.append(oval("Foam", x + dx, 0.6, z + 10, 8, 3, 5, "FFFFFF", clear=0.15, shadow=False))


def planet(out, x, z, side):
    color, ring = DECOR.choice((("FF9A5C", "FFE0B0"), ("5CC8FF", "D8F0FF"), ("FF7AC8", "FFD6F0")))
    y = DECOR.uniform(74, 92)
    out.append(oval("Planet", x, y, z, 44, 44, 44, color, shadow=False))
    out.append(oval("Band", x, y + 4, z, 43.8, 9, 43.8, ring, (12, 0, 14), shadow=False))
    out.append(part("Ring", (x, y, z), (0.8, 78, 78), ring, (16, 0, 90 + 14), "Cylinder", shadow=False, clear=0.35))
    out.append(oval("Moon", x - side * 34, y - 18, z + 14, 10, 10, 10, "E8E4F8", shadow=False))


def rocket(out, x, z, side):
    out.append(post("Pad", x, 0, z, 30, 1.2, "8A86A8", shadow=False, material="DiamondPlate"))
    out.append(post("Rocket", x, 7, z, 12, 32, "FFFFFF", shadow=False))
    out.append(post("Stripe", x, 20, z, 12.4, 4, "FF5A8A", shadow=False))
    out.append(oval("Nose", x, 39, z, 12, 24, 12, "FF5A8A", shadow=False))
    out.append(part("Window", (x, 31, z + 5.4), (1.6, 5, 5), "5CC8FF", (0, 90, 0), "Cylinder", shadow=False))
    for k in range(4):
        a = k * math.pi / 2 + math.pi / 4
        out.append(part("Fin", (x + math.cos(a) * 8, 7, z + math.sin(a) * 8), (9, 13, 1.4), "FF5A8A", (0, -math.degrees(a), 0), shadow=False))


def screen(out, x, z, side):
    words = DECOR.choice(("404\nBRAIN NOT FOUND", "ERROR!\nTOO MUCH ROT", "LOADING...\n99%"))
    out.append(part("Screen", (x, 34, z), (50, 30, 3), "1E1E2C", (0, side * -14, 0), shadow=False, children=[text_face(words, "Back", scale=14, height=0.9)]))
    out.append(part("ScreenRim", (x, 34, z - 1), (54, 34, 2), DECOR.choice(("00E5E8", "FF32C8")), (0, side * -14, 0), shadow=False))
    for s in (-1, 1):
        out.append(part("Leg", (x + s * 17, 9, z - 1), (4, 20, 4), "FFFFFF", shadow=False))


def cubes(out, x, z, side):
    for k in range(9):
        w = DECOR.uniform(7, 18)
        out.append(part("Cube", (x + DECOR.uniform(-22, 22), 14 + k * 8, z + DECOR.uniform(-20, 20)), (w, w, w), ("00D6DC", "FF32C8", "1E1E2C", "FFFFFF")[k % 4], (0, k * 15, 0), shadow=False))


def castle(out, x, z, side):
    out.append(part("Keep", (x, 15, z), (42, 30, 26), "FFF6DC", shadow=False, material="Brick"))
    out.append(part("Gate", (x, 8, z + 13.2), (11, 16, 1), "E07AB0", shadow=False, material="WoodPlanks"))
    for k in range(6):
        out.append(part("Tooth", (x - 17.5 + k * 7, 32, z + 11), (4, 4, 4), "FFF6DC", shadow=False))
    for s in (-1, 1):
        out.append(post("Tower", x + s * 23, 0, z + 9, 15, 44, "FFE9F4", shadow=False, material="Brick"))
        for k in range(5):
            out.append(post("Spire", x + s * 23, 44 + k * 4, z + 9, 18 - k * 3.6, 4.1, "FF7AB8", shadow=False))
        out.append(part("Flag", (x + s * 23 + 3, 68, z + 9), (6, 4, 0.3), "FFC930", shadow=False))
        out.append(post("Pole", x + s * 23, 62, z + 9, 0.5, 9, "FFFFFF", shadow=False))


def rainbow(out, x, z, side):
    for k, color in enumerate(("FF6A6A", "FFB04A", "FFE45C", "6ADC78", "5CB8FF", "B07AFF")):
        r = 46 - k * 3.4
        for q in range(12):
            a = math.pi * (q + 0.5) / 12
            out.append(part("Rainbow", (x + math.cos(a) * r, math.sin(a) * r, z), (3.5, r * 0.275, 3), color, (0, 0, math.degrees(a)), shadow=False))
    for s in (-1, 1):
        for dx, w in ((0, 22), (-9, 15), (9, 15)):
            out.append(oval("Cloud", x + s * 37 + dx, 5, z + 2, w, w * 0.7, w * 0.8, "FFFFFF", shadow=False))


# THE PLAZA
def plaza():
    out = [
        part("Grass", (0, -2, 160), (700, 4, 360), "6FD64F", solid=True, shadow=False, material="Grass"),
        post("Square", 0, -3.8, 66, 116, 4, "F6DDA4", solid=True, shadow=False, material="Pavement"),
        post("SquareRim", 0, -3.9, 66, 124, 4, "E9B65C", shadow=False, material="Brick"),
        post("SquareMiddle", 0, -3.7, 66, 40, 4, "FFEFC4", shadow=False, material="Cobblestone"),
    ]
    # A path from the middle to each of the first eight bases, as in Bases.luau
    for i in range(8):
        a = math.radians(11 + i * 158 / 7)
        x, z = math.cos(a), math.sin(a)
        near, far = 40, 151
        out.append(part("Path", (x * (near + far) / 2, 0.03, 10 + z * (near + far) / 2), (12, 0.1, far - near), "F6DDA4", (0, 90 - math.degrees(a), 0), shadow=False, material="Pavement"))
        # Lamps along both sides of each path
        for r in (108, 128):
            for s in (-1, 1):
                lamp(out, x * r - z * s * 8, 10 + z * r + x * s * 8)
    out.append(part("RaceRoad", (0, 0.06, 24), (44, 0.12, 44), "FFEFC4", shadow=False, material="Cobblestone"))
    for side in (-1, 1):
        out.append(part("ShopPath", (side * 48, 0.05, 40), (56, 0.1, 12), "F6DDA4", (0, side * 30, 0), shadow=False, material="Pavement"))
    # Trees, bushes and flowers where nothing else stands
    def tree(x, z, size):
        out.append(post("Trunk", x, 0, z, 1.8 * size, 8 * size, "9A6236", solid=True, material="Wood"))
        for dx, dy, dz, w in ((0, 11, 0, 9), (-2.6, 9, 1, 6.5), (2.8, 9.4, -1, 6.5)):
            out.append(oval("Leaves", x + dx * size, dy * size, z + dz * size, w * size, w * 0.85 * size, w * size, random.choice(("3FB54A", "55C94F", "2FA25A"))))
    for i in range(9):
        a = math.radians(11 + (i - 0.5) * 158 / 7)
        if 0 < i < 8:
            tree(math.cos(a) * 112, 10 + math.sin(a) * 112, 0.8)  # clear of everybody's stairs
    for x, z in ((-160, -8), (160, -8), (-240, 60), (240, 60), (-250, 140), (250, 140), (-90, 262), (90, 262), (0, 270), (-190, 230), (190, 230)):
        tree(x, z + 4, 1.5)
    for _ in range(46):
        a, r = random.uniform(0.1, 3.04), random.uniform(72, 132)
        x, z = math.cos(a) * r, 10 + math.sin(a) * r
        if min(abs((math.degrees(a) - 11 - i * 158 / 7)) for i in range(8)) * r / 57 < 9 or (abs(x) < 100 and z < 48):
            continue
        out.append(post("Stem", x, 0, z, 0.2, 1.2, "3FA34A"))
        out.append(oval("Flower", x, 1.4, z, 1.1, 0.8, 1.1, random.choice(("FF6FA5", "FFD84A", "FFFFFF", "9A7BFF", "FF8A3C"))))
    # Fountains, hedges, and hills all around, so the bases stand in a valley of their own
    for side in (-1, 1):
        fountain(out, side * 26, 74)
        for k in range(4):
            out.append(part("Hedge", (side * (30 + k * 7), 1.4, 27 - k * 1.2), (6.4, 2.8, 2.6), ("2FA25A", "3FB54A")[k % 2], (0, side * 10, 0), solid=True, material="LeafyGrass"))
        out.append(part("Border", (side * 349, 40, 160), (2, 90, 362), "FFFFFF", solid=True, clear=1, shadow=False))
    out.append(part("Border", (0, 40, 339), (700, 90, 2), "FFFFFF", solid=True, clear=1, shadow=False))
    for k in range(19):
        a = math.radians(4 + k * 9.55)
        w = DECOR.uniform(80, 116)
        out.append(oval("Hill", math.cos(a) * 292, 0, 10 + math.sin(a) * 292, w, DECOR.uniform(44, 84), w, DECOR.choice(("4DB944", "5CC64E", "44AC48")), shadow=False, material="Grass"))
        if k % 2:
            mountain(out, math.cos(a) * 372, 10 + math.sin(a) * 372, 150, DECOR.uniform(120, 170), "7C93B8", "FFFFFF", "Rock")
    for _ in range(150):
        a, r = DECOR.uniform(0.08, 3.06), DECOR.uniform(66, 246)
        x, z = math.cos(a) * r, 10 + math.sin(a) * r
        if abs((math.degrees(a) - 11 + 11.3) % 22.57 - 11.3) * r / 57 > 9 and not (abs(x) < 105 and z < 52) and not 144 < r < 212 and math.hypot(x, z - 66) > 64:
            tuft(out, x, z, ("4DB944", "3FA84A"))
    for _ in range(16):
        cloud(out, DECOR.uniform(-330, 330), DECOR.uniform(120, 175), DECOR.uniform(20, 330))
    for x in (-52, 52):
        for z in (92, 104):
            out.append(part("Bench", (x, 1.4, z), (8, 0.5, 2.4), "B0713C", (0, 90, 0), solid=True))
            out.append(part("BenchBack", (x + (1.2 if x > 0 else -1.2), 2.6, z), (8, 1.6, 0.4), "B0713C", (0, 90, 0)))
    return folder("Plaza", out)


# THE RACE ENTRANCE
def gate():
    out = []
    for side in (-1, 1):
        out.append(part("Tower", (side * 25, 12, 2), (9, 24, 9), "E8413C", solid=True))
        for y in (4, 12, 20):
            out.append(part("Band", (side * 25, y, 2), (9.4, 2.4, 9.4), "FFFFFF"))
        out.append(part("Cap", (side * 25, 25, 2), (11, 2, 11), "FFC930"))
        out.append(oval("Ball", side * 25, 28.6, 2, 6, 6, 6, "FFC930"))
        # From the towers to the hills, so nobody can walk around the entrance
        out.append(part("Wall", (side * 190, 8, 0), (322, 16, 5), "FFB84A", solid=True, material="Brick"))
        out.append(part("WallTop", (side * 190, 16.6, 0), (322, 1.4, 6), "FFFFFF"))
    out.append(part("Beam", (0, 21.5, 2), (42, 8, 6), "2F6BE8", children=[text_face("RACE", "Back"), text_face("EXIT", "Front", name="Back")]))
    out.append(part("BeamTrim", (0, 26, 2), (42, 1, 6.6), "FFC930"))
    for i in range(12):
        for row in range(2):
            out.append(part("Check", (-18.6 + i * 3.4, 0.13, -1 - row * 3), (3.4, 0.12, 3), "FFFFFF" if (i + row) % 2 else "22222A", shadow=False))
    # On the track side: walk back over this to leave a race with what you carry
    out.append(part("ExitMat", (0, 0.2, -7.5), (7, 0.14, 38), "58F08A", (0, 90, 0), material="Neon", shadow=False, children=[text_face("EXIT", "Top", scale=20)]))
    out.append(part("Portal", (0, 9, 3), (41, 17.5, 0.6), "58F08A", material="ForceField", clear=0.2, shadow=False))
    out.append(part("Entry", (0, 6, 6), (40, 12, 7), "58F08A", clear=1, shadow=False))  # stepping in here starts a race
    out.append(part("Barrier", (0, 40, 1.5), (90, 80, 1), "FFFFFF", solid=True, clear=1, shadow=False))
    out.append(part("EntryMat", (0, 0.16, 8), (38, 0.14, 8), "58F08A", material="Neon", shadow=False))
    return folder("Gate", out)


# THE SHOPS
def shop(name, words, side, main, light, icon):
    x, z = side * 64, 14
    out = [
        part("Floor", (x, 0.25, z), (30, 0.5, 18), light, solid=True, material="WoodPlanks"),
        part("Back", (x, 7, z - 8), (30, 14, 1.4), main, solid=True),
        part("Counter", (x, 2, z + 2), (20, 4, 2.4), main, solid=True, material="WoodPlanks"),
        part("CounterTop", (x, 4.2, z + 2), (21, 0.5, 3.4), "FFFFFF"),
        part("Sign", (x, 17.4, z + 7), (30, 6, 1), main, children=[text_face(words, "Back")]),
        part("SignTrim", (x, 20.7, z + 7), (31, 0.7, 1.4), "FFFFFF"),
        part("Keeper", (x, 0.5, z - 3), (1, 0.1, 1), light, clear=1, shadow=False),
    ]
    for s in (-1, 1):
        out.append(post("Pole", x + s * 14, 0, z + 7, 1.2, 15, "FFFFFF", solid=True))
        out.append(post("Pole", x + s * 14, 0, z - 6, 1.2, 15, "FFFFFF", solid=True))
    for i in range(6):  # a striped roof
        out.append(part("Awning", (x - 12.5 + i * 5, 14.6, z + 0.6), (5, 0.7, 17), main if i % 2 else "FFFFFF", (10, 0, 0)))
    out.append(post("Pad", x, 0, z + 19, 15, 0.3, "FFFFFF", shadow=False))
    out.append(post("PadGlow", x, 0.05, z + 19, 13, 0.32, main, material="Neon", shadow=False))
    if icon == "speed":  # a lightning bolt, and running shoes on the wall
        for dx, dy, turn in ((0.9, 25.6, -24), (-0.9, 23.6, -24)):
            out.append(part("Bolt", (x + dx, dy, z + 7), (2, 4.6, 1), "FFD93A", (0, 0, turn)))
        out.append(part("Bolt", (x, 24.6, z + 7), (4.4, 1.3, 1), "FFD93A", (0, 0, 14)))
        for i, color in enumerate(("FF5A5A", "FFD93A", "58F08A")):
            sx = x - 9 + i * 9
            out.append(part("Shelf", (sx, 7.4, z - 6.8), (6, 0.4, 2), "FFFFFF"))
            out.append(oval("Shoe", sx - 0.4, 8.2, z - 6.6, 3.6, 1.2, 1.4, color))
            out.append(part("ShoeBack", (sx + 0.8, 8.8, z - 6.6), (1.3, 1.6, 1.2), color))
            out.append(part("Sole", (sx - 0.2, 7.75, z - 6.6), (3.6, 0.3, 1.4), "FFFFFF"))
    else:  # a big dumbbell, and weights on the wall
        out.append(part("Bar", (x, 24, z + 7), (10, 0.9, 0.9), "D8DEE8", shape="Cylinder"))
        for s in (-1, 1):
            out.append(part("Weight", (x + s * 3.6, 24, z + 7), (1.4, 5, 5), "2C2F3A", shape="Cylinder"))
            out.append(part("Weight", (x + s * 4.9, 24, z + 7), (1.2, 3.6, 3.6), "FFD93A", shape="Cylinder"))
        for i, color in enumerate(("58F08A", "FFD93A", "5AA8FF")):
            sx = x - 9 + i * 9
            out.append(part("Shelf", (sx, 7.4, z - 6.8), (6, 0.4, 2), "FFFFFF"))
            out.append(part("SmallBar", (sx, 8.5, z - 6.6), (3.6, 0.4, 0.4), "D8DEE8", shape="Cylinder"))
            for s in (-1, 1):
                out.append(part("SmallWeight", (sx + s * 1.5, 8.5, z - 6.6), (0.9, 1.7, 1.7), color, shape="Cylinder"))
    out.append(part("Zone", (x, 5, z + 19), (15, 10, 15), "FFFFFF", clear=1, shadow=False))
    return folder(name, out)


def boards():
    out = []
    for name, words, x in (("Money", "RICHEST", -96), ("Distance", "FARTHEST RUN", -124), ("Rebirths", "MOST REBIRTHS", 96), ("Found", "MOST BRAINROTS FOUND", 124)):
        out.append(part("Frame", (x, 9.5, 6), (25, 19, 1.6), "2F6BE8", solid=True))
        rows = {"name": "Rows", "className": "SurfaceGui", "properties": {"Face": "Back", "SizingMode": "PixelsPerStud", "PixelsPerStud": 30, "LightInfluence": 0}}
        out.append(part(name, (x, 8.2, 7), (23, 14.6, 0.4), "1B2140", children=[rows]))
        out.append(part("Title", (x, 17.2, 7), (23, 2.8, 0.4), "FFC930", children=[text_face(words, "Back", scale=40)]))
    return folder("Boards", out)


# THE TRACK
def model(kind, x, z, wide, deep, tall, pieces, square=False):
    """Something to run around. Hit is the only solid part, and the racers steer by it."""
    hit = part("Hit", (x, tall / 2, z), (wide, tall, deep), "FFFFFF", solid=True, clear=1, shadow=False)
    return {"name": kind, "className": "Model", "children": [hit, *pieces]}


def fence(x, z):
    out = [part("Rail", (x, y, z), (12, 0.7, 0.5), "C98A4B", material="Wood") for y in (1.6, 3.2)]
    out += [part("Post", (x + dx, 2, z), (0.9, 4.4, 0.9), "A86A34", material="Wood") for dx in (-5, 0, 5)]
    return model("Fence", x, z, 12, 1, 6, out)


def hay(x, z):
    out = [part("Hay", (x, 2.4, z), (5, 4.8, 4.8), "F2CB55", shape="Cylinder"), part("Band", (x - 1.2, 2.4, z), (0.5, 5, 5), "D9A93A", shape="Cylinder"), part("Band", (x + 1.2, 2.4, z), (0.5, 5, 5), "D9A93A", shape="Cylinder")]
    return model("Hay", x, z, 5, 4.4, 5, out)


def cactus(x, z):
    t = random.uniform(8, 13)
    out = [post("Cactus", x, 0, z, 2.6, t, "3FA857"), oval("Top", x, t, z, 2.6, 2.2, 2.6, "3FA857")]
    for s in (-1, 1):
        y = t * random.uniform(0.35, 0.6)
        out += [part("Arm", (x + s * 2, y, z), (3, 1.5, 1.5), "3FA857", shape="Cylinder"), post("Arm", x + s * 3.3, y - 0.5, z, 1.5, 3.6, "3FA857"), oval("Tip", x + s * 3.3, y + 3.1, z, 1.5, 1.4, 1.5, "FF7FB0")]
    return model("Cactus", x, z, 3.4, 3, 12, out)


def rock(x, z, color, top=None):
    w = random.uniform(6, 10)
    out = [oval("Rock", x, w * 0.24, z, w, w * 0.8, w * 0.8, color, (0, random.uniform(0, 180), 8)), oval("Rock", x + w * 0.35, w * 0.14, z + 1, w * 0.6, w * 0.5, w * 0.55, color)]
    if top:
        out.append(oval("Glow", x, w * 0.56, z, w * 0.42, w * 0.24, w * 0.36, top, material="Neon"))
    return model("Rock", x, z, w * 0.8, w * 0.6, 7, out)


def trunk(x, z):
    out = [post("Trunk", x, 0, z, 4, 17, "8A5A34", material="Wood")]
    for i in range(5):
        a = i * 1.257
        out.append(oval("Leaf", x + math.cos(a) * 5, 17.6, z + math.sin(a) * 5, 11, 0.9, 3.6, ("2F9E48", "49BE54")[i % 2], (0, -math.degrees(a), -14)))
        if i < 3:
            out.append(oval("Root", x + math.cos(a * 1.7) * 2, 0.4, z + math.sin(a * 1.7) * 2, 3.6, 1.6, 1.4, "7A4E2C", (0, -math.degrees(a * 1.7), 0)))
    return model("Tree", x, z, 4, 4, 14, out)


def crystal(x, z):
    color = random.choice(("FF7AE0", "7AD8FF", "B48AFF"))
    out = [part("Crystal", (x + dx, h * 0.42, z + dz), (w, h, w), color, (tx, 45, tz), material="Neon", clear=0.12) for dx, dz, w, h, tx, tz in ((0, 0, 3, 10, 0, 0), (2, 0.6, 2, 6, 0, -20), (-2, 0.4, 2, 6.6, 0, 18))]
    return model("Crystal", x, z, 5, 3.6, 9, out)


def glitch(x, z):
    colors = ("00D6DC", "FF32C8", "1E1E2C", "FFFFFF")
    out = [part("Block", (x + random.uniform(-1.6, 1.6), 1.6 + i * 2.7, z + random.uniform(-0.8, 0.8)), (s, 2.8, s), colors[i % 4]) for i, s in enumerate((6, 5, 5.4, 3.6))]
    return model("Glitch", x, z, 6, 5, 11, out)


def pillar(x, z):
    out = [part("Foot", (x, 0.8, z), (6, 1.6, 6), "FFF6DC"), post("Pillar", x, 1.6, z, 3.8, 11, "FFFFFF", material="Marble"), part("Head", (x, 13.2, z), (6, 1.4, 6), "FFC930"),
           part("Mark", (x, 17, z), (4.4, 4.4, 4.4), "FFC930", children=[text_face("?", "Front"), text_face("?", "Back", name="Back")])]
    return model("Pillar", x, z, 5, 5, 13, out)


ZONES = [
    # name, from, to, ground, stripe, side ground, hill colors, sign color, obstacles, slow patch color and name
    ("Starter Valley", 0, 100, "6FD64F", "7FE35E", "5CC443", ("4DB944", "66CC52"), "3FA84A", (fence, hay), ("8A6238", "Mud")),
    ("Desert Valley", 100, 250, "F7D27A", "FFDF92", "EFC264", ("E8A94C", "F0BC62"), "E08A2C", (cactus, lambda x, z: rock(x, z, "D99A54")), ("D9A648", "Quicksand")),
    ("Lava Valley", 250, 500, "5E4650", "6A505A", "4A363F", ("3E2C36", "55404A"), "E8482C", (lambda x, z: rock(x, z, "3A2C34", "FF7A2C"), lambda x, z: rock(x, z, "4A3A42")), ("FF6A24", "Lava")),
    ("Jungle Valley", 500, 750, "3FA657", "4AB562", "2F8C48", ("237A3E", "2F9A4C"), "1F7A3C", (trunk, trunk, lambda x, z: rock(x, z, "6B8A6A")), ("4E6A34", "Swamp")),
    ("Galaxy Valley", 750, 1000, "5A46B4", "6A54C8", "43338E", ("3A2A82", "7A52CC"), "7A3FE0", (crystal, lambda x, z: rock(x, z, "7E74A8")), ("241A5C", "Stardust")),
    ("Glitch Valley", 1000, 1300, "2AB8B4", "36C9C4", "1C8F92", ("146A78", "C83AA8"), "E82CB4", (glitch,), ("1E1E2C", "Static")),
    ("Secret Valley", 1300, 1600, "FFD75E", "FFE384", "F2BE3E", ("FF9ECF", "FFF0B8"), "E0A010", (pillar, crystal), ("FF9ECF", "Bubblegum")),
]


# What each valley is made of: ground, sides, hills, peaks and their tops, what grows there, and its big sights
STYLE = [
    ("Grass", "Grass", "Grass", ("6E8FB4", "FFFFFF", "Rock"), ((tuft, ("4DB944", "3FA84A")), (tuft, ("5CC64E", "3FA84A")), (flower, ("FF6FA5", "FFFFFF", "9A7BFF", "FF8A3C"))), (windmill, barn)),
    ("Sand", "Sand", "Sand", ("D98A4A", "E8A45C", "Sandstone"), ((pebble, ("D99A54", "C98A48")), (tuft, ("C9A83E", "A8B04A")), (pebble, ("E8C07A",))), (pyramid, oasis)),
    ("Basalt", "Basalt", "Basalt", ("3A2A32", "FF8A3C", "Basalt"), ((pebble, ("3A2C34", "7A5A64")), (shard, ("FF8A3C", "FFB04A")), (pebble, ("8A6A72",))), (volcano,)),
    ("LeafyGrass", "LeafyGrass", "LeafyGrass", ("2C6A48", "3FA657", "Rock"), ((tuft, ("2F8C48", "5CC64E")), (tuft, ("237A3E",)), (flower, ("FF6FA5", "FFB04A", "FF5A5A"))), (temple, waterfall)),
    ("Slate", "Slate", "Slate", ("4A3A9A", "B48AFF", "Slate"), ((shard, ("FF7AE0", "7AD8FF", "B48AFF")), (pebble, ("7E74A8", "4A3A9A")), (pebble, ("9A90C8",))), (planet, rocket)),
    ("SmoothPlastic", "SmoothPlastic", "SmoothPlastic", ("14506A", "FF32C8", "SmoothPlastic"), ((bit, ("00E5E8", "FF32C8", "1E1E2C", "FFFFFF")), (bit, ("146A78", "FFFFFF"))), (screen, cubes)),
    ("Sand", "Sand", "Fabric", ("FFB0D8", "FFFFFF", "Sandstone"), ((lolly, ("FF7AB8", "7AD8FF", "8AE07A")), (flower, ("FF9ECF", "FFFFFF")), (tuft, ("FF9ECF", "F2BE3E"))), (castle, rainbow)),
]


def track():
    ground, obstacles, slow, boost, scenery, arches, small = [], [], [], [], [], [], []
    for n, (name, start, end, main, stripe, side_color, hills, sign, kinds, (patch, patch_name)) in enumerate(ZONES):
        z0, z1 = -start * METER, -end * METER
        long, middle = z0 - z1, (z0 + z1) / 2
        ground_look, side_look, hill_look, (peak, cap, peak_look), growing, sights = STYLE[n]
        # The big sights take turns left and right, and hills make room for them
        taken = []
        z, k = z0 - 130, 0
        while z > z1 + 70:
            side = -1 if (k + n) % 2 else 1
            sights[k % len(sights)](scenery, side * (HALF + 66), z, side)
            taken.append((side, z))
            z, k = z - DECOR.uniform(190, 240), k + 1
        ground.append(part("Ground", (0, -2, middle), (HALF * 2 + 4, 4, long), main, solid=True, shadow=False, material=ground_look))
        for k in range(int((end - start) / 25)):
            z = z0 - (k * 25 + 6.25) * METER
            ground.append(part("Stripe", (0, 0.02, z), (HALF * 2 + 4, 0.08, 12.5 * METER), stripe, shadow=False, material=ground_look))
        for side in (-1, 1):
            ground.append(part("Side", (side * (HALF + 62), -2.2, middle), (120, 4, long), side_color, solid=True, shadow=False, material=side_look))
            ground.append(part("Kerb", (side * (HALF + 2.4), 0.8, middle), (1.6, 1.8, long), "FFFFFF", shadow=False))
            for k in range(int(long / 40)):
                ground.append(part("KerbStripe", (side * (HALF + 2.4), 0.85, z0 - 20 - k * 40), (1.7, 1.85, 18), sign, shadow=False))
            ground.append(part("Edge", (side * (HALF + 2.6), 40, middle), (2, 80, long), "FFFFFF", solid=True, clear=1, shadow=False))
            # Rolling hills
            z = z0 - 20
            while z > z1 + 10:
                w, h = random.uniform(56, 96), random.uniform(34, 78)
                hill = oval("Hill", side * (HALF + 58 + random.uniform(0, 34)), 0, z, w, h, w * 1.1, random.choice(hills), shadow=False, material=hill_look)
                if all(s != side or abs(z - spot) > 66 for s, spot in taken):
                    scenery.append(hill)
                    if n in (0, 3):  # trees on top
                        x, top = hill["properties"]["CFrame"]["CFrame"]["position"][0], h / 2
                        for dx, dz in ((-9, 4), (7, -5)):
                            y = top * 0.9 - 1
                            scenery.append(post("HillTrunk", x + dx, y, z + dz, 1.8, 9, "8A5A34", shadow=False))
                            scenery.append(oval("HillTree", x + dx, y + 13, z + dz, 12, 14, 12, DECOR.choice(("2FA25A", "3FB54A")), shadow=False, material="LeafyGrass"))
                z -= random.uniform(44, 70)
            # Peaks far behind, so the sky never starts at the edge of the ground
            z = z0 - 40
            while z > z1:
                mountain(scenery, side * (HALF + DECOR.uniform(146, 176)), z, DECOR.uniform(96, 130), DECOR.uniform(80, 150), peak, cap, peak_look)
                z -= DECOR.uniform(84, 108)
            # Flags along the kerb
            for k in range(int(long / 80)):
                z = z0 - 40 - k * 80
                scenery.append(post("FlagPole", side * (HALF + 5.4), 0, z, 0.6, 13, "FFFFFF", shadow=False))
                scenery.append(part("Flag", (side * (HALF + 5.4) + side * 2.9, 11, z), (5.4, 3.4, 0.3), sign if k % 2 else "FFC930", shadow=False))
            # Small things growing beside the track, and flat ones on it near the kerb
            z = z0 - 8
            while z > z1 + 6:
                what, colors = DECOR.choice(growing)
                what(small, side * (HALF + DECOR.uniform(5, 24)), z, colors)
                if DECOR.random() < 0.5:
                    what, colors = DECOR.choice(growing[:2])
                    what(small, side * DECOR.uniform(HALF - 8, HALF - 1), z - 4, colors)
                z -= DECOR.uniform(16, 26)
            # Things beside the track
            z = z0 - 24
            while z > z1 + 16:
                x = side * (HALF + random.uniform(9, 20))
                thing = random.choice(kinds)(x, z)
                thing["children"] = thing["children"][1:]  # out of reach, so nothing solid
                if all(s != side or abs(z - spot) > 30 for s, spot in taken):
                    scenery.append(thing)
                z -= random.uniform(38, 64)
        # Clouds, or stars where it's night
        for _ in range(int(long / 90)):
            x, z = DECOR.uniform(-190, 190), DECOR.uniform(z1, z0)
            if n in (4, 5):
                for _ in range(5):
                    w = DECOR.uniform(1, 2.6)
                    scenery.append(oval("Star", x + DECOR.uniform(-90, 90), DECOR.uniform(85, 170), z + DECOR.uniform(-40, 40), w, w, w, ("FFF6C8", "7AF0F0")[n - 4], material="Neon", shadow=False))
            else:
                cloud(scenery, x, DECOR.uniform(120, 170), z, ("FFFFFF", "FFF4E0", "9A8A92", "FFFFFF", "", "", "FFE4F2")[n])
        if n == 2:  # glowing cracks in the ground
            for _ in range(int(long / 16)):
                x, z, a = DECOR.uniform(-HALF + 3, HALF - 3), DECOR.uniform(z1 + 10, z0 - 10), DECOR.uniform(0, 180)
                for k in range(3):
                    ground.append(part("Crack", (x, 0.07, z), (0.5, 0.08, 7), "E8702C", (0, a, 0), material="Neon", shadow=False))
                    x, z, a = x + math.sin(math.radians(a)) * 5.6, z + math.cos(math.radians(a)) * 5.6, a + DECOR.uniform(-50, 50)
        # Obstacles: never two in the same spot, and always room to pass
        z = z0 - (100 if n == 0 else 56)
        while z > z1 + 40:
            lanes = random.sample((-28, -14, 0, 14, 28), 2 if n < 2 else random.choice((2, 2, 3)))
            for x in lanes:
                obstacles.append(random.choice(kinds)(x + random.uniform(-2, 2), z + random.uniform(-6, 6)))
            z -= random.uniform(62, 84) - n * 2.5
        z = z0 - 130
        while z > z1 + 50:
            x, w = random.choice((-1, 1)) * random.uniform(8, 24), random.uniform(17, 24)
            slow.append(post(patch_name, x, -0.14, z, w, 0.3, patch, material="Neon" if patch_name == "Lava" else "SmoothPlastic", shadow=False))
            z -= random.uniform(150, 220)
        z = z0 - 190
        while z > z1 + 60:
            x = random.choice((-20, 0, 20))
            pad = part("Boost", (x, 0.12, z), (10, 0.24, 14), "2FD8FF", shadow=False)
            boost.append(pad)
            for k in range(3):
                for s in (-1, 1):
                    scenery.append(part("Arrow", (x + s * 1.6, 0.28, z + 4 - k * 4), (4.6, 0.1, 1.3), "FFFFFF", (0, s * -45 + (0 if s > 0 else 0), 0), shadow=False))
            z -= random.uniform(260, 360)
        # The sign over the start of each valley
        if n:
            for side in (-1, 1):
                arches.append(part("Leg", (side * (HALF + 5), 15, z0), (6, 30, 6), sign))
                arches.append(oval("Knob", side * (HALF + 5), 33, z0, 8, 8, 8, "FFFFFF"))
            arches.append(part("Board", (0, 29, z0), (HALF * 2 + 6, 9, 3), sign, children=[text_face(name.upper(), "Back", scale=16)]))
            arches.append(part("BoardTrim", (0, 34, z0), (HALF * 2 + 6, 1, 4), "FFFFFF"))
    for m in range(50, 1600, 50):
        z = -m * METER
        ground.append(part("Line", (0, 0.1, z), (HALF * 2 + 3, 0.1, 1), "FFFFFF", shadow=False))
        # Text on the ground reads the right way up for someone running at it
        # Words on top of a part have their heads toward its -X side, so it is turned to read right for runners
        mark = part("Meters", (-HALF + 9, 0.12, z + 5), (7, 0.1, 15), "FFFFFF", (0, -90, 0), clear=1, shadow=False, children=[text_face(f"{m}m", "Top", scale=20)])
        ground.append(mark)
    end = -1600 * METER
    arches.append(part("EndWall", (0, 24, end - 4), (HALF * 2 + 12, 48, 8), "FFC930", solid=True, children=[text_face("YOU MADE IT!", "Back", scale=14, height=0.6)]))
    ground.append(part("StartSide", (-100, -2.2, -2), (120, 4, 8), "5CC443", solid=True, shadow=False))
    ground.append(part("StartSide", (100, -2.2, -2), (120, 4, 8), "5CC443", solid=True, shadow=False))
    return folder("Track", [folder("Ground", ground), folder("Obstacles", obstacles), folder("Slow", slow), folder("Boost", boost), folder("Scenery", [folder("Small", small), *scenery]), folder("Arches", arches)])


spawn = part("Spawn", (0, 0.4, 84), (14, 0.6, 14), "FFFFFF", solid=True, clear=1, kind="SpawnLocation", shadow=False)
spawn["properties"].update(Neutral=True, Duration=0, Enabled=True)
everything = {"className": "Folder", "children": [
    plaza(), gate(), shop("SpeedShop", "SPEED SHOP", -1, "2F8BF0", "BFE2FF", "speed"), shop("StrengthShop", "STRENGTH SHOP", 1, "E8413C", "FFD2C4", "strength"),
    boards(), track(), spawn]}


def count(item):
    return int("Size" in item.get("properties", {}) and item["className"] != "TextLabel") + sum(map(count, item.get("children", [])))


OUT.parent.mkdir(exist_ok=True)
OUT.write_text(json.dumps(everything, separators=(",", ":")))
print(count(everything), "parts,", OUT.stat().st_size // 1024, "KB")
