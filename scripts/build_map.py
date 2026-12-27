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
            "BackgroundTransparency": 0.3, "BackgroundColor3": rgb(24, 20, 38), "BorderSizePixel": 0, "Position": udim2(0, top), "Size": udim2(1, height),
            "Text": value, "TextScaled": True, "TextColor3": tint, "TextStrokeTransparency": 0.5,
            "FontFace": {"Font": {"family": "rbxasset://fonts/families/GothamSSm.json", "weight": "Bold", "style": "Normal"}}}}
    color = [round(0.55 * c + 0.4, 4) for c in color]  # a paler shade, so it reads easily
    gui = {"name": "Sign", "className": "BillboardGui", "properties": {
        "Size": udim2(30, 7), "MaxDistance": 400, "LightInfluence": 0},
        "children": [text("Title", title, 0, 0.6, color), text("Subtitle", subtitle, 0.6, 0.4, [1, 1, 1])]}
    return part("SignAnchor", (x, y, z), (1, 1, 1), color, Transparency=1, CanCollide=False, CanQuery=False, children=[gui])


def zone(name, x, z, width, depth, height=22):
    return part(name, (x, height / 2 - 1, z), (width, height, depth), [1, 1, 1], Transparency=1,
                CanCollide=False, CanQuery=False, CanTouch=False)


# A dark city at night. Colors are low and close together on purpose, so the
# map is restful to look at. Only AMBER lamplight and PALE lettering stand out.
RED, GREEN, PURPLE = rgb(118, 44, 46), rgb(70, 98, 84), rgb(112, 92, 158)
STONE, DARK, WOOD = rgb(104, 107, 116), rgb(32, 34, 42), rgb(58, 46, 40)
BLOOD, STEEL, AMBER = rgb(104, 42, 48), rgb(84, 98, 116), rgb(196, 150, 88)
ASH, PALE = rgb(124, 126, 134), rgb(212, 210, 200)
SLATE, UMBER = rgb(54, 62, 72), rgb(72, 64, 58)
BRICK, BROWN, NAVY = rgb(70, 54, 54), rgb(56, 50, 52), rgb(44, 50, 66)
ASPHALT, WALK = rgb(40, 42, 50), rgb(74, 77, 86)
SIGN_FONT = "rbxasset://fonts/families/GrenzeGotisch.json"
rng = random.Random(7)


def yaw(degrees):
    c, s = math.cos(math.radians(degrees)), math.sin(math.radians(degrees))
    return [c, 0, s, 0, 1, 0, -s, 0, c]


TURNED = [0, 0, 1, 0, 1, 0, -1, 0, 0]  # a quarter turn, for wheels

# Which way each side of a building looks: (SurfaceGui face, x direction, z direction)
SIDES = {"north": ("Front", 0, -1), "south": ("Back", 0, 1), "east": ("Right", 1, 0), "west": ("Left", -1, 0)}


def light(color, reach, brightness=1.2):
    return {"name": "Light", "className": "PointLight",
            "properties": {"Color": color, "Range": reach, "Brightness": brightness}}


def on_side(side, x, z, w, d, along, out, width, depth):
    """Position and footprint of something fixed to one side of a w by d building."""
    _, dx, dz = SIDES[side]
    if dz:
        return x + along, z + dz * (d / 2 + out), width, depth
    return x + dx * (w / 2 + out), z + along, depth, width


def street_sign(side, x, y, z, width, height, text):
    """A dark board with pale gothic lettering. x, z is the board's centre."""
    face, _, dz = SIDES[side]
    size = (width, height, 0.6) if dz else (0.6, height, width)
    trim = (width + 0.8, height + 0.8, 0.4) if dz else (0.4, height + 0.8, width + 0.8)
    gui = {"name": "Lettering", "className": "SurfaceGui", "properties": {
        "Face": face, "SizingMode": "PixelsPerStud", "PixelsPerStud": 30, "LightInfluence": 0, "Brightness": 0.8},
        "children": [{"name": "Text", "className": "TextLabel", "properties": {
            "BackgroundTransparency": 1, "Position": udim2(0.04, 0.06), "Size": udim2(0.92, 0.88), "Text": text,
            "TextScaled": True, "TextColor3": PALE,
            "FontFace": {"Font": {"family": SIGN_FONT, "weight": "Bold", "style": "Normal"}}}}]}
    return [part("SignTrim", (x, y, z), trim, STONE, "Metal"),
            part("SignBoard", (x, y, z), size, rgb(20, 21, 28), children=[gui])]


def spire(x, z, base, width):
    """Stacked, narrowing blocks that end in a needle."""
    return [part("Spire", (x, base + 5, z), (width, 10, width), SLATE, "Slate"),
            part("Spire", (x, base + 14, z), (width * 0.62, 8, width * 0.62), SLATE, "Slate"),
            part("Spire", (x, base + 21, z), (width * 0.34, 6, width * 0.34), SLATE, "Slate"),
            part("Needle", (x, base + 30, z), (0.8, 14, 0.8), DARK, "Metal")]


def gargoyle(x, y, z, facing):
    """A hunched stone figure on a ledge. facing is 1 for south and -1 for north."""
    return [part("Gargoyle", (x, y + 1.4, z), (2, 2.8, 2.4), STONE, "Slate"),
            part("GargoyleHead", (x, y + 3, z + facing * 1.4), (1.5, 1.4, 1.8), STONE, "Slate"),
            part("GargoyleWing", (x - 1.8, y + 2.8, z - facing * 0.6), (1.8, 3.4, 0.4), STONE, "Slate"),
            part("GargoyleWing", (x + 1.8, y + 2.8, z - facing * 0.6), (1.8, 3.4, 0.4), STONE, "Slate")]


def building(x, z, w, d, h, color, sides, sign_text=None, material="Brick", roof=None, pitch=8, shop=True):
    """A city building. Windows go on `sides`; the first one is the shop front."""
    parts = [part("Walls", (x, h / 2, z), (w, h, d), color, material),
             part("Cornice", (x, h + 0.6, z), (w + 1.6, 1.2, d + 1.6), STONE, "Slate")]
    for side in sides:
        length = w if SIDES[side][2] else d
        columns = max(1, int((length - 3) // pitch))
        floors = max(0, int((h - 11.5) // 9))
        if not shop and floors:  # far away, so one tall window per column is enough
            for c in range(columns):
                px, pz, sx, sz = on_side(side, x, z, w, d, (c - (columns - 1) / 2) * pitch, 0.1, pitch / 3, 0.4)
                parts.append(part("Window", (px, 12.5 + floors * 4.5, pz), (sx, floors * 9 - 3, sz), rgb(24, 27, 38), "Glass", CanCollide=False, CastShadow=False))
                if rng.random() < 0.3:
                    parts.append(part("Window", (px, 17 + rng.randrange(floors) * 9, pz), (sx + (0.1 if sx > sz else 0.2), 5, sz + (0.2 if sx > sz else 0.1)),
                                      rgb(150, 116, 70), "Neon", CanCollide=False, CastShadow=False))
            floors = 0
        for floor in range(floors):
            for c in range(columns):
                px, pz, sx, sz = on_side(side, x, z, w, d, (c - (columns - 1) / 2) * pitch, 0.1, pitch / 3, 0.4)
                lit = rng.random() < 0.05
                parts.append(part("Window", (px, 17 + floor * 9, pz), (sx, 6, sz), rgb(150, 116, 70) if lit else rgb(24, 27, 38),
                                  "Neon" if lit else "Glass", CanCollide=False, CastShadow=False))
        # Stone piers up the corners, taller than the roof
        for along in (-length / 2, length / 2):
            px, pz, sx, sz = on_side(side, x, z, w, d, along, 0.3, 2, 1.8)
            parts.append(part("Pier", (px, (h + 5) / 2, pz), (sx, h + 5, sz), STONE, "Slate"))
    front = sides[0]
    length = w if SIDES[front][2] else d
    if not shop:
        return parts + (spire(x, z, h + 1.2, min(w, d) * 0.7) if roof == "tower" else [])
    for along, width, y, tall, tint, mat in [(0, 4.5, 4, 8, rgb(60, 38, 34), "Wood"),
                                             (-length / 4 - 1, length / 2 - 6, 4.6, 5.6, rgb(92, 76, 54), "Glass"),
                                             (length / 4 + 1, length / 2 - 6, 4.6, 5.6, rgb(92, 76, 54), "Glass")]:
        px, pz, sx, sz = on_side(front, x, z, w, d, along, 0.1, width, 0.4)
        parts.append(part("ShopFront", (px, y, pz), (sx, tall, sz), tint, mat, CanCollide=False, CastShadow=False))
    px, pz, sx, sz = on_side(front, x, z, w, d, 0, 1.4, length - 4, 2.8)
    parts.append(part("Ledge", (px, 8.8, pz), (sx, 0.5, sz), DARK, "Slate", CanCollide=False))
    if sign_text:
        px, pz, _, _ = on_side(front, x, z, w, d, 0, 0.7, 1, 1)
        parts += street_sign(front, px, 11.4, pz, min(length - 6, 26), 3.6, sign_text)
    if roof == "tower":
        for dx in (-2.5, 2.5):
            for dz in (-2.5, 2.5):
                parts.append(part("TowerLeg", (x + dx, h + 4, z + dz), (0.6, 6, 0.6), DARK, "Metal"))
        parts += [column("WaterTank", x, z, h + 7, 8, 4.5, WOOD, "WoodPlanks"), column("TankLid", x, z, h + 15, 1, 5, DARK, "Metal")]
    elif roof == "vents":
        parts += [part("Vent", (x - w / 5, h + 2.7, z), (5, 3, 5), STONE, "Metal"), part("Vent", (x + w / 5, h + 2.2, z + 2), (4, 2, 6), STONE, "Metal")]
    return parts


def lamp(x, z):
    """An old iron street lamp with one soft, steady light."""
    return [column("LampBase", x, z, 0, 1.4, 0.9, DARK, "Metal"), column("LampPost", x, z, 0, 12, 0.3, DARK, "Metal"),
            part("Lantern", (x, 12.8, z), (1.3, 1.8, 1.3), rgb(178, 134, 78), "Neon", CanCollide=False, children=[light(AMBER, 30, 0.7)]),
            part("LanternCap", (x, 14, z), (2, 0.5, 2), DARK, "Metal", CanCollide=False)]


def car(x, z, color, along_x=False):
    """A boxy old sedan with tail fins and whitewall tyres."""
    def put(name, dx, y, dz, sx, sy, sz, tint, mat="SmoothPlastic", shape="Block"):
        px, pz = (x + dz, z + dx) if along_x else (x + dx, z + dz)
        if shape == "Cylinder":
            return part(name, (px, y, pz), (sx, sy, sz), tint, mat, shape, TURNED if along_x else FLAT)
        return part(name, (px, y, pz), (sz, sy, sx) if along_x else (sx, sy, sz), tint, mat)
    parts = [put("Body", 0, 2.1, 0, 6.4, 1.8, 16, color), put("Trim", 0, 1.8, 0, 6.6, 0.3, 16.2, STONE, "Metal"),
             put("Cabin", 0, 3.9, 0.6, 5.4, 1.9, 7, rgb(40, 50, 70), "Glass"), put("Roof", 0, 5, 0.6, 5.7, 0.4, 7.2, ASH)]
    for dx in (-2.8, 2.8):
        parts += [put("Fin", dx, 3.3, 6.3, 0.5, 1, 3.4, color), put("TailLight", dx, 3, 8.1, 0.6, 0.6, 0.3, rgb(255, 50, 50), "SmoothPlastic"),
                  put("HeadLight", dx * 0.8, 2.3, -8.1, 1, 1, 0.3, rgb(255, 240, 200), "SmoothPlastic")]
        for dz in (-4.8, 4.8):
            side = 1 if dx > 0 else -1
            parts += [put("Tyre", dx, 1.3, dz, 1, 2.6, 2.6, rgb(28, 28, 32), shape="Cylinder"),
                      put("Whitewall", dx + side * 0.1, 1.3, dz, 1, 1.7, 1.7, ASH, shape="Cylinder")]
    return parts


class Spot:
    """Adds parts around a point, turned to face a direction. At 0 degrees, dz points south.
    Small details don't block players, shots or light unless solid is True."""

    def __init__(self, items, x, z, degrees=0):
        self.items, self.x, self.z, self.degrees = items, x, z, degrees

    def where(self, dx, dz):
        c, s = math.cos(math.radians(self.degrees)), math.sin(math.radians(self.degrees))
        return round(self.x + dx * c + dz * s, 3), round(self.z - dx * s + dz * c, 3)

    def add(self, name, dx, y, dz, w, h, d, color, material="SmoothPlastic", shape="Block", solid=False, turn=0, rot=None, **props):
        x, z = self.where(dx, dz)
        extra = {} if solid else {"CanCollide": False, "CanQuery": False, "CastShadow": False}
        self.items.append(part(name, (x, y, z), (w, h, d), color, material, shape,
                               rot or (yaw(self.degrees + turn) if self.degrees + turn else FLAT), **{**extra, **props}))

    def post(self, name, dx, dz, bottom, height, radius, color, material="SmoothPlastic", solid=False, **props):
        x, z = self.where(dx, dz)
        extra = {} if solid else {"CanCollide": False, "CanQuery": False, "CastShadow": False}
        self.items.append(column(name, x, z, bottom, height, radius, color, material, **{**extra, **props}))


def tilt(degrees, turn=0):
    """Leans a part over sideways, then turns it."""
    c, s = math.cos(math.radians(degrees)), math.sin(math.radians(degrees))
    a, _, b, _, _, _, e, _, f = yaw(turn)
    return [a * c, -a * s, b, s, c, 0, e * c, -e * s, f]


def railing(items, x1, z1, x2, z2, gap=8):
    """An iron fence with spiked posts."""
    length = math.dist((x1, z1), (x2, z2))
    along_x = abs(x2 - x1) > abs(z2 - z1)
    mid = ((x1 + x2) / 2, (z1 + z2) / 2)
    items.append(part("FenceStop", (mid[0], 2, mid[1]), (length, 4, 0.4) if along_x else (0.4, 4, length), DARK, Transparency=1, CanQuery=False))
    for y in (1, 3.2):
        items.append(part("Rail", (mid[0], y, mid[1]), (length, 0.25, 0.25) if along_x else (0.25, 0.25, length), DARK, "Metal", CanCollide=False))
    n = max(1, round(length / gap))
    for i in range(n + 1):
        spot = Spot(items, x1 + (x2 - x1) * i / n, z1 + (z2 - z1) * i / n)
        spot.add("FencePost", 0, 2, 0, 0.5, 4, 0.5, DARK, "Metal")
        spot.add("FenceSpike", 0, 4.4, 0, 0.5, 0.5, 0.5, STONE, "Metal", rot=tilt(45))


def bench(items, x, z, degrees=0):
    spot = Spot(items, x, z, degrees)
    spot.add("Bench", 0, 1.5, 0, 6, 0.3, 1.8, WOOD, "Wood", solid=True)
    spot.add("BenchBack", 0, 2.6, -0.8, 6, 1.3, 0.25, WOOD, "Wood")
    for dx in (-2.5, 2.5):
        spot.add("BenchLeg", dx, 0.8, 0, 0.35, 1.4, 1.8, DARK, "Metal")


def barrel(items, x, z, color, height=3.4, bottom=0.4):
    spot = Spot(items, x, z)
    spot.post("Barrel", 0, 0, bottom, height, 1.2, color, "Metal", solid=True)
    for y in (0.7, height - 0.8):
        spot.post("BarrelBand", 0, 0, bottom + y, 0.2, 1.28, DARK, "Metal")


def banner(items, x, y, z, degrees, width, height, color):
    """A hanging cloth with a pointed end and a plain diamond crest."""
    spot = Spot(items, x, z, degrees)
    spot.add("BannerRod", 0, y + 0.2, 0, width + 1, 0.3, 0.3, DARK, "Metal")
    spot.add("Banner", 0, y - height / 2, 0, width, height, 0.15, color, "Fabric")
    spot.add("BannerTip", 0, y - height, 0, width * 0.707, width * 0.707, 0.14, color, "Fabric", rot=tilt(45, degrees))
    spot.add("Crest", 0, y - height * 0.45, 0, width * 0.36, width * 0.36, 0.2, PALE, "Fabric", rot=tilt(45, degrees))


def statue(items, x, z, degrees, base, color, sitting=True, height=2.4):
    """A robed stone figure on a plinth, facing dz."""
    spot = Spot(items, x, z, degrees)
    spot.add("Plinth", 0, base + height / 2, 0, 4, height, 4, STONE, "Slate", solid=True)
    spot.add("PlinthTop", 0, base + height + 0.2, 0, 4.6, 0.4, 4.6, ASH, "Slate")
    y = base + height + 0.4
    if sitting:
        spot.add("Legs", 0, y + 0.5, 0.3, 3.6, 1, 2.6, color, "Slate")
        y += 0.9
    else:
        spot.add("Robe", 0, y + 1.6, 0, 2.2, 3.2, 1.6, color, "Slate")
        y += 3
    spot.add("Chest", 0, y + 1.1, 0, 2, 2.2, 1.2, color, "Slate")
    for dx in (-1.25, 1.25):
        spot.add("Arm", dx, y + 0.9, 0.3, 0.6, 2, 1, color, "Slate")
    spot.add("Head", 0, y + 2.9, 0, 1.2, 1.3, 1.2, color, "Slate")
    spot.add("Hood", 0, y + 3.2, -0.2, 1.6, 1.4, 1.5, STONE, "Slate")


def crack(items, x, y, z, degrees, length, color):
    """Three short lines that make a crooked crack in the ground."""
    spot = Spot(items, x, z, degrees)
    for dx, dz, turn in [(-length / 3, 0.3, 14), (0, 0, -18), (length / 3, 0.2, 22)]:
        spot.add("Crack", dx, y, dz, length / 2.6, 0.06, 0.25, color, turn=turn)


def road(x, z, w, d):
    parts = [part("Road", (x, -0.4, z), (w, 1, d), ASPHALT, "Asphalt")]
    along_x = w > d
    length = max(w, d)
    for i in range(int(length // 12)):
        offset = (i + 0.5) * 12 - (length // 12) * 6
        pos = (x + offset, 0.12, z) if along_x else (x, 0.12, z + offset)
        parts.append(part("Dash", pos, (6, 0.1, 0.5) if along_x else (0.5, 0.1, 6), AMBER, CanCollide=False))
    return parts


HALF = 360
ground = [part("Pavement", (0, -4, 0), (HALF * 2, 8, HALF * 2), WALK, "Pavement")]
for i, (x, z, w, d) in enumerate([(0, -HALF, HALF * 2, 4), (0, HALF, HALF * 2, 4), (-HALF, 0, 4, HALF * 2), (HALF, 0, 4, HALF * 2)]):
    ground.append(part(f"Border{i}", (x, 60, z), (w, 120, d), [1, 1, 1], Transparency=1))
ground += [part("PathWest", (-36, 0.02, 0), (40, 0.3, 12), rgb(112, 112, 120), "Cobblestone"),
           part("PathEast", (38, 0.02, 0), (44, 0.3, 12), rgb(112, 112, 120), "Cobblestone"),
           part("PathNorth", (0, 0.02, -38), (12, 0.3, 44), rgb(112, 112, 120), "Cobblestone"),
           part("PlazaTrim", (0, 0.05, 0), (38, 0.5, 38), STONE, "Slate"),
           part("Plaza", (0, 0.12, 0), (36, 0.6, 36), rgb(58, 61, 70), "Slate")]
ground.append(part("Spawn", (0, 0.5, 0), (10, 0.4, 10), STONE, "Slate", cls="SpawnLocation", Neutral=True, Duration=0))

CROSS_X, CROSS_Z = (-138, 138), (-200, 62, 200)
streets = []
for x in CROSS_X:
    streets += road(x, 0, 24, 672)
for z in CROSS_Z:
    streets += road(0, z, 672, 24)
    for x in CROSS_X:
        streets.append(part("Junction", (x, -0.3, z), (24, 1, 24), ASPHALT, "Asphalt"))
for a in (-215, 0, 215):
    streets += lamp(a, -184) + lamp(a, 184)
for x in (-122, 122):
    for z in (-240, 130, 240):
        streets += lamp(x, z)
for x in (-240, 240):
    streets += lamp(x, 46)
for x in (-24, 24):
    for i in range(6):
        streets.append(part("Crosswalk", (x, 0.13, 52 + i * 4), (8, 0.1, 2), ASH, CanCollide=False))
for x in (-66, 0, 66):
    streets += lamp(x, 46)
for x in (-122, 122):
    for z in (-95, 36):
        streets += lamp(x, z)
for x, z in [(-22.5, -31), (22.5, -31), (-26, 24), (26, 24)]:
    streets += lamp(x, z)
for x, z, tint, along_x in [(-70, 55, SLATE, True), (-2, 69, BRICK, True), (62, 55, UMBER, True), (104, 69, SLATE, True),
                            (-145, -60, ASH, False), (-131, 10, NAVY, False), (145, -20, SLATE, False), (131, -110, BRICK, False),
                            (-240, 55, UMBER, True), (250, 69, NAVY, True), (-70, -207, RED, True), (80, -193, ASH, True),
                            (-90, 193, SLATE, True), (60, 207, UMBER, True), (-145, 280, BLOOD, False), (131, -290, SLATE, False)]:
    streets += car(x, z, tint, along_x)
for x, z in [(-48, 45), (48, 45), (-122, -20), (122, -20)]:
    streets += [column("Hydrant", x, z, 0, 2.4, 0.7, RED), part("HydrantCap", (x, 2.5, z), (1.3, 1.3, 1.3), RED, shape="Ball")]
for x in (-60, 60):
    streets += [part("PhoneBooth", (x, 4.4, 43), (3.6, 8.8, 3.6), rgb(150, 200, 220), "Glass", Transparency=0.45),
                part("BoothTop", (x, 9.2, 43), (4.2, 1, 4.2), RED), part("Phone", (x, 4.8, 44), (1, 1.8, 0.8), DARK)]

# Shops across the street, facing the spawn plaza, with a taller skyline behind them
city = []
shops = [("Station", SLATE, 20), ("Bookshop", BRICK, 30), ("Clockmaker", NAVY, 26), ("Opera House", BROWN, 38),
         ("Tailor", UMBER, 22), ("Bank", SLATE, 32), ("Barber", BRICK, 24)]
for i, (name, tint, h) in enumerate(shops):
    if i in (0, 6):
        continue  # the side streets run through here
    x = (i - 3) * 44
    city += building(x, 104, 42, 38, h, tint, ["north"], name, roof="vents" if i % 2 else None)
    city += building(x + 6, 154, 42, 44, 62 + (i * 29) % 45, [BROWN, NAVY, BRICK, SLATE][i % 4], ["north", "south"], roof="tower" if i % 3 == 1 else None)
for i, x in ((0, -190), (6, 190)):
    name, tint, h = shops[i]
    city += building(x, 104, 56, 38, h, tint, ["north"], name, roof="vents")
# City blocks around the training areas
for i, z in enumerate((-134, -91, -48, -5)):
    for x, side, back in ((-168, "east", "west"), (168, "west", "east")):
        if x > 0 and z == -5:
            continue  # leaves the view from Aura Plaza to the arenas open
        n = i + (3 if x > 0 else 0)
        city += building(x, z, 24, 41, 40 + (n * 23) % 42, [BRICK, SLATE, BROWN, UMBER, NAVY][n % 5], [side, back], roof="tower" if n % 3 == 0 else "vents")
for i in range(1, 6):
    city += building((i - 3) * 44, -168, 42, 22, 46 + (i * 31) % 44, [NAVY, BRICK, UMBER, BROWN][i % 4], ["south", "north"], roof="tower" if i % 3 == 0 else None)
# Corner blocks, with shops facing the outer streets
corners = ["Inn", "Courthouse", "Toymaker", "Bakery", "Printworks", "Market", "Pawnbroker", "Music Hall"]
for i, name in enumerate(corners):
    x = (-1 if i % 4 < 2 else 1) * (184 if i % 2 else 266)
    z, side = (-242, "south") if i < 4 else (242, "north")
    city += building(x, z, 62, 44, 28 + (i * 17) % 30, [SLATE, BRICK, UMBER, NAVY, BROWN][i % 5], [side], name,
                     roof="tower" if i % 3 == 0 else "vents")
# The far skyline
for i in range(9):
    a, h = (i - 4) * 78, 70 + (i * 37) % 60
    tint = [NAVY, BROWN, SLATE, BRICK][i % 4]
    for x, z, w, d, side in [(a, -346, 76, 24, "south"), (a, 346, 76, 24, "north"), (-346, a, 24, 76, "east"), (346, a, 24, 76, "west")]:
        if abs(a) > 300 and side in ("east", "west"):
            continue  # the north and south rows already fill the corners
        city += building(x, z, w, d, h, tint, [side], pitch=14, shop=False, roof="tower" if i % 4 == 1 else None)

# Open lots, saved for new ideas
lots = []
for name, x, z, w, d in [("SouthLot", 0, 272, 220, 100)]:
    items = [part("Ground", (x, 0.05, z), (w, 0.4, d), rgb(104, 100, 112), "Concrete")]
    for px, pz, sx, sz in [(x, z - d / 2, w, 0.6), (x, z + d / 2, w, 0.6), (x - w / 2, z, 0.6, d), (x + w / 2, z, 0.6, d)]:
        items.append(part("Outline", (px, 0.3, pz), (sx, 0.3, sz), AMBER, "SmoothPlastic", CanCollide=False))
    side = "south" if z < -200 else "north" if z > 200 else "east" if x < 0 else "west"
    _, dx, dz = SIDES[side]
    bx, bz = x - dx * (w / 2 - 8), z - dz * (d / 2 - 8)
    for offset in (-14, 14):
        items.append(part("BillboardPost", (bx + offset * abs(dz), 7, bz + offset * abs(dx)), (1.4, 14, 1.4), DARK, "Metal"))
    items += street_sign(side, bx, 19, bz, 40, 11, "Coming Soon")
    lots.append(folder(name, items))

# Blocks beside the running street
for x, side in ((-98, "east"), (98, "west")):
    city += building(x, -58, 36, 40, 34, BRICK if x < 0 else NAVY, ["south", side], "Hotel" if x < 0 else "Library", roof="tower")
    city += building(x, -118, 36, 56, 48, SLATE if x < 0 else BROWN, [side], roof="vents")

# Iron Gym (west): a building you walk into. The door faces spawn, and the
# middle of the room stays clear so the tutorial line leads straight in.
SX, GW, GD, GH = -86, 60, 50, 20
IRON, RUBBER, PLANK = rgb(62, 65, 74), rgb(34, 36, 42), rgb(92, 70, 54)
CONCRETE, LEATHER, CHROME = rgb(88, 88, 94), rgb(84, 32, 34), rgb(142, 146, 156)
gym = []
equipment = []  # the mats you stand on, named by exercise. They face the way you will.
weights = []  # named after the mat they belong to


def box(name, u, y, z, w, h, d, color, material="SmoothPlastic", **props):
    """Adds a gym part. u is measured from the middle of the room."""
    gym.append(part(name, (SX + u, y, z), (w, h, d), color, material, **props))


def rod(name, u, y, z, length, radius, color, along="x", material="Metal", **props):
    gym.append(part(name, (SX + u, y, z), (length, radius * 2, radius * 2), color, material, "Cylinder",
                    yaw(90) if along == "z" else FLAT, **props))


def mat(name, u, z, facing):
    box("Mat", u, 0.52, z, 6, 0.16, 6, RUBBER, "Rubber")
    for du, dz, w, d in [(0, -2.9, 6, 0.2), (0, 2.9, 6, 0.2), (-2.9, 0, 0.2, 5.6), (2.9, 0, 0.2, 5.6)]:
        box("MatEdge", u + du, 0.54, z + dz, w, 0.18, d, AMBER, CanCollide=False)
    equipment.append(part(name, (SX + u, 0.5, z), (4, 1, 4), RUBBER, rot=facing, Transparency=1,
                          CanCollide=False, CanQuery=False, CanTouch=False))


def barbell(owner, u, y, z):
    for du, length, radius, tint in [(0, 7, 0.11, CHROME), (-2.7, 0.5, 1, DARK), (2.7, 0.5, 1, DARK),
                                     (-3.1, 0.3, 0.8, LEATHER), (3.1, 0.3, 0.8, LEATHER)]:
        weights.append(part(owner, (SX + u + du, y, z), (length, radius * 2, radius * 2), tint, "Metal", "Cylinder", CanCollide=False))


def dumbbell(u, y, z, radius):
    rod("Dumbbell", u, y, z, 1.1, 0.12, CHROME, "z", CanCollide=False)
    for dz in (-0.5, 0.5):
        rod("Dumbbell", u, y, z + dz, 0.4, radius, DARK, "z", CanCollide=False)


# The room: floor, brick walls, a glass front and a beamed ceiling
box("Floor", 0, 0.1, 0, GW + 2, 0.6, GD + 2, PLANK, "WoodPlanks")
box("Runner", 4, 0.42, 0, 50, 0.1, 9, rgb(66, 34, 38), "Fabric")
box("WallWest", -30.5, GH / 2, 0, 1, GH, GD + 2, BRICK, "Brick")
for z in (-25.5, 25.5):
    box("Wall", 0, GH / 2, z, GW + 2, GH, 1, BRICK, "Brick")
    box("Skirting", 0, 1, z - math.copysign(0.7, z), GW, 1.2, 0.4, DARK, "Wood")
    box("Rail", 0, 6.4, z - math.copysign(0.7, z), GW, 0.4, 0.4, DARK, "Wood")
for z in (-16, 16):
    box("FrontLow", 30.5, 1.6, z, 1, 3.2, 18, BRICK, "Brick")
    box("FrontGlass", 30.5, 7.6, z, 0.3, 8.8, 18, STEEL, "Glass", Transparency=0.6)
    for dz in (-9, -3, 3, 9):
        box("Mullion", 30.5, 7.6, z + dz, 0.8, 8.8, 0.5, DARK, "Metal")
    box("Mullion", 30.5, 7.6, z, 0.6, 0.4, 18, DARK, "Metal")
box("FrontHigh", 30.5, 16, 0, 1, 8, GD + 2, BRICK, "Brick")
for z in (-25.4, -7.4, 7.4, 25.4):
    box("Pier", 31.2, 12.5, z, 2.4, 25, 2, STONE, "Slate")
for z in (-6, 6):  # a stepped arch over the door
    box("ArchStep", 30.8, 11, z, 1.6, 2, 1.6, STONE, "Slate")
    box("DoorOpen", 33.4, 5, z * 1.15, 5, 9.6, 0.4, WOOD, "Wood")
    box("DoorPane", 33.4, 6.6, z * 1.15, 3, 4, 0.5, STEEL, "Glass", Transparency=0.5)
box("Doorstep", 33, 0.2, 0, 4, 0.5, 14, STONE, "Slate")
box("Roof", 0, GH + 0.5, 0, GW + 3, 1, GD + 3, SLATE, "Slate")
box("Cornice", 31, GH + 1.6, 0, 3, 1.4, GD + 4, STONE, "Slate")
for z in (-21, -14, -7, 0, 7, 14, 21):
    box("Battlement", 31.2, GH + 3.3, z, 1.6, 2, 3, STONE, "Slate")
for u in (-20, -7, 7, 20):
    box("Truss", u, GH - 0.6, 0, 1, 1.2, GD, IRON, "Metal", CastShadow=False)
for z in (-19, 19):
    rod("Duct", 0, GH - 2.4, z, GW - 2, 0.9, IRON, CastShadow=False)
    for u in (-20, 0, 20):
        box("DuctHanger", u, GH - 1.2, z, 0.2, 1.8, 2.2, DARK, "Metal", CanCollide=False)
gym += street_sign("east", SX + 31.4, 15.6, 0, 30, 5, "Iron Gym")
for u, z in [(-15, -10), (-15, 10), (3, -10), (3, 10), (20, 0)]:
    box("LampCord", u, 17, z, 0.15, 5, 0.15, DARK, CanCollide=False)
    gym.append(column("LampShade", SX + u, z, 13.7, 1, 1.5, DARK, "Metal", CanCollide=False))
    gym.append(column("LampBulb", SX + u, z, 13.4, 0.3, 1, rgb(188, 156, 108), "Neon", CanCollide=False,
                      children=[light(rgb(255, 214, 160), 30, 0.9)]))

# Squat racks
for i, u in enumerate((-14, -2)):
    name = f"Squat{i + 1}"
    mat(name, u, -15, yaw(180))
    for du in (-2.1, 2.1):
        box("RackPost", u + du, 4.6, -12.6, 0.5, 8.6, 0.5, IRON, "Metal")
        box("RackPost", u + du, 4.6, -19, 0.5, 8.6, 0.5, IRON, "Metal")
        box("RackTop", u + du, 8.9, -15.8, 0.5, 0.4, 6.9, IRON, "Metal")
        box("RackFoot", u + du, 0.5, -15.8, 0.7, 0.4, 6.9, DARK, "Metal")
        box("RackHook", u + du, 4.3, -13.2, 0.4, 0.5, 0.9, LEATHER, "Metal", CanCollide=False)
    box("RackBrace", u, 8.9, -19, 4.6, 0.4, 0.5, IRON, "Metal")
    barbell(name, u, 4.7, -13.3)

# Pull-up rig
for u in (6, 14, 22):
    box("RigPost", u, 4, -15, 0.6, 7.6, 0.6, IRON, "Metal")
    box("RigFoot", u, 0.5, -15, 0.9, 0.4, 5, DARK, "Metal")
for i, u in enumerate((10, 18)):
    mat(f"Pullup{i + 1}", u, -15, yaw(180))
    rod("RigBar", u, 6.3, -15, 8, 0.13, CHROME, CanCollide=False)
rod("RigTop", 14, 7.8, -15, 16.6, 0.2, IRON, CanCollide=False)

# Bench presses. You start at the foot of the bench and lie back.
for i, u in enumerate((-14, -2)):
    name = f"Bench{i + 1}"
    mat(name, u, 9, FLAT)
    box("BenchPad", u, 1.7, 12.6, 1.8, 0.5, 5, LEATHER, "Leather")
    for z in (10.6, 14.6):
        box("BenchLeg", u, 0.9, z, 1.4, 1.2, 0.4, IRON, "Metal")
    for du in (-2, 2):
        box("BenchPost", u + du, 2.5, 13.6, 0.4, 4.6, 0.4, IRON, "Metal")
        box("BenchFoot", u + du, 0.5, 13.6, 0.6, 0.4, 3, DARK, "Metal")
    barbell(name, u, 4.6, 13.2)

# Dumbbells, in front of the mirror
for i, z in enumerate((-4.5, 4.5)):
    mat(f"Curl{i + 1}", -21, z, yaw(90))
box("Mirror", -29.9, 6.6, 0, 0.2, 9, 24, rgb(120, 130, 146), "Glass", Reflectance=0.35)
for z in (-12.2, 0, 12.2):
    box("MirrorFrame", -29.8, 6.6, z, 0.4, 9.4, 0.4, DARK, "Metal")
for y in (2, 11.2):
    box("MirrorFrame", -29.8, y, 0, 0.4, 0.4, 24.6, DARK, "Metal")
for z in (-16, 16):
    for y, du in ((1.4, 1), (2.8, 0.3), (4.2, -0.4)):
        box("Shelf", -27.6 + du, y, z, 2, 0.25, 9, IRON, "Metal")
        for n in range(5):
            dumbbell(-27.6 + du, y + 0.55, z - 3.5 + n * 1.75, 0.3 + 0.04 * n + (0.1 if y < 2 else 0))
    for dz in (-4.4, 4.4):
        box("ShelfSide", -27.6, 2.4, z + dz, 3, 4.6, 0.3, DARK, "Metal")

# Heavy bags
for i, u in enumerate((5, 12.4)):
    name = f"Bag{i + 1}"
    mat(name, u, 14, yaw(180))
    box("BagPost", u, 6, 21.6, 0.8, 11.6, 0.8, IRON, "Metal")
    box("BagArm", u, 11.6, 19.2, 0.6, 0.6, 5.6, IRON, "Metal", CanCollide=False)
    box("BagBase", u, 0.7, 21.6, 4, 0.7, 3, DARK, "Metal")
    rod("Chain", u, 11, 16.8, 0.6, 0.3, CHROME, CanCollide=False)
    box("Chain", u, 9.4, 16.8, 0.15, 3.2, 0.15, CHROME, "Metal", CanCollide=False)
    weights.append(column(name, SX + u, 16.8, 2.6, 5.4, 1.1, LEATHER, "Leather", CanCollide=False))

# Things that make it feel used
for u in (-8, 4):
    box("PlateTree", u, 2.4, -22.4, 0.5, 4.4, 0.5, IRON, "Metal")
    box("PlateTreeFoot", u, 0.6, -22.4, 2.6, 0.5, 2.6, DARK, "Metal")
    for y, radius in ((1.9, 1.1), (3.6, 0.8)):
        for du in (-0.7, 0.7):
            rod("Plate", u + du, y, -22.4, 0.5, radius, DARK if du < 0 else LEATHER)
for n in range(7):  # lockers
    u = 11 + n * 2.4
    box("Locker", u, 4.4, -23.8, 2.3, 7.8, 2.2, SLATE if n % 2 else STEEL, "Metal")
    box("LockerDoor", u, 4.4, -22.6, 2, 7.2, 0.2, STEEL if n % 2 else SLATE, "Metal")
    box("LockerHandle", u + 0.7, 4.4, -22.4, 0.15, 0.9, 0.2, CHROME, "Metal", CanCollide=False)
    for y in (6.6, 7, 7.4):
        box("LockerVent", u, y, -22.45, 1.2, 0.12, 0.1, DARK, CanCollide=False)
for n in range(5):
    gym.append(part("Kettlebell", (SX - 20 + n * 1.7, 0.95, 22.8), (1.1, 1.1, 1.1), DARK, "Metal", "Ball"))
    box("KettlebellHandle", -20 + n * 1.7, 1.7, 22.8, 0.7, 0.25, 0.25, CHROME, "Metal", CanCollide=False)
for n, tint in enumerate((LEATHER, SLATE, UMBER)):
    gym.append(part("MedicineBall", (SX - 8 + n * 2.4, 1.3, 22.8), (1.8, 1.8, 1.8), tint, "Leather", "Ball"))
box("CoolerBase", 28, 2.2, -10, 1.8, 3.6, 1.8, ASH, "SmoothPlastic")
gym.append(column("CoolerBottle", SX + 28, -10, 4, 2.2, 0.8, STEEL, "Glass", Transparency=0.4))
box("Speaker", -28, 13.4, -23.6, 2.4, 3.6, 2, DARK, "Wood")
box("Speaker", -28, 13.4, 23.6, 2.4, 3.6, 2, DARK, "Wood")
gym.append(part("ChalkBowl", (SX - 8, 2.6, -11), (0.6, 2, 2), IRON, "Metal", "Cylinder", UPRIGHT))
gym.append(part("Chalk", (SX - 8, 2.95, -11), (0.2, 1.7, 1.7), PALE, "Sand", "Cylinder", UPRIGHT, CanCollide=False))
box("ChalkStand", -8, 1.3, -11, 0.4, 2.2, 0.4, IRON, "Metal")
for u, z in ((-26.5, -20.8), (16.2, 9.4)):
    box("TowelBin", u, 1.4, z, 1.8, 2, 1.8, WOOD, "Wood")
    box("Towel", u, 2.5, z, 1.5, 0.4, 1.5, ASH, "Fabric", CanCollide=False)
for u, side, text in [(-14, "north", "Earn it"), (-2, "north", "One more rep"), (-14, "south", "Lift heavy"), (14, "south", "No shortcuts")]:
    gym += street_sign(side, SX + u, 11.6, 24.7 if side == "north" else -24.7, 9, 3, text)

# The front desk and the coach
box("Desk", 22, 1.9, 13.5, 9, 3, 2.6, WOOD, "Wood")
box("DeskTop", 22, 3.5, 13.5, 9.6, 0.3, 3.2, DARK, "Wood")
box("Till", 24.6, 4.2, 13.5, 1.6, 1.1, 1.4, IRON, "Metal")
box("Ledger", 21, 3.75, 13.3, 1.6, 0.2, 1.2, UMBER, "Fabric", rot=yaw(12))
for n in range(3):
    gym.append(column("Bottle", SX + 18.6 + n * 0.8, 13.8, 3.65, 1, 0.25, [LEATHER, STEEL, GREEN][n], "Glass", CanCollide=False))
coach = []
SKIN, SHIRT = rgb(176, 128, 98), rgb(38, 40, 50)
CX, CZ = SX + 22, 17
for name, dx, y, dz, w, h, d, tint in [
        ("Legs", -0.55, 1.5, 0, 1, 2.2, 1, DARK), ("Legs", 0.55, 1.5, 0, 1, 2.2, 1, DARK),
        ("Torso", 0, 3.7, 0, 2.6, 2.3, 1.3, SHIRT), ("Arm", -1.8, 3.9, -0.3, 1, 1.4, 1.1, SKIN), ("Arm", 1.8, 3.9, -0.3, 1, 1.4, 1.1, SKIN),
        ("Forearm", -0.7, 3.5, -1, 2, 0.8, 0.8, SKIN), ("Forearm", 0.7, 3.9, -1.1, 2, 0.8, 0.8, SKIN),
        ("Head", 0, 5.6, 0, 1.3, 1.4, 1.3, SKIN), ("Cap", 0, 6.35, 0, 1.4, 0.4, 1.4, LEATHER), ("Brim", 0, 6.2, -0.9, 1.3, 0.15, 0.7, LEATHER),
        ("Eye", -0.3, 5.75, -0.67, 0.18, 0.28, 0.05, DARK), ("Eye", 0.3, 5.75, -0.67, 0.18, 0.28, 0.05, DARK),
        ("Moustache", 0, 5.3, -0.68, 0.9, 0.22, 0.12, UMBER), ("Whistle", 0, 4.3, -0.72, 0.3, 0.3, 0.2, CHROME)]:
    coach.append(part(name, (CX + dx, y + 0.2, CZ + dz), (w, h, d), tint))
gym.append(sign(SX + 32, 29, 0, "IRON GYM", "Pop the bubbles for 3x", RED))

# Stamina Track (north): a street that loops around a downtown block
TZ, OX, OZ, LANE = -105, 140, 90, 16
rims = [(0, TZ - OZ / 2 + LANE / 2, OX, LANE), (0, TZ + OZ / 2 - LANE / 2, OX, LANE),
        (-OX / 2 + LANE / 2, TZ, LANE, OZ - 2 * LANE), (OX / 2 - LANE / 2, TZ, LANE, OZ - 2 * LANE)]
track = [part("Lane", (x, -0.15, z), (w, 0.8, d), ASPHALT, "Asphalt") for x, z, w, d in rims]
for inset, tint, mat in ((0.5, PALE, "SmoothPlastic"), (LANE / 2, STONE, "SmoothPlastic"), (LANE - 0.5, PALE, "SmoothPlastic")):
    w, d = OX - 2 * inset, OZ - 2 * inset
    for x, z, sx, sz in [(0, TZ - d / 2, w, 0.4), (0, TZ + d / 2, w, 0.4), (-w / 2, TZ, 0.4, d), (w / 2, TZ, 0.4, d)]:
        track.append(part("Line", (x, 0.25, z), (sx, 0.3, sz), tint, mat, CanCollide=False))
track.append(part("Kerb", (0, 0.2, TZ), (OX - 2 * LANE - 1, 0.6, OZ - 2 * LANE - 1), WALK, "Pavement"))
track += building(-35, TZ, 32, 44, 24, ASH, ["south", "west", "north"], "Cafe", roof="vents")
track += building(0, TZ, 34, 44, 52, BRICK, ["south", "north"], "Theatre", roof="tower")
track += building(35, TZ, 32, 44, 30, SLATE, ["south", "east", "north"], "Museum", roof="vents")
# The clock tower, which you can see from spawn
track += spire(0, TZ, 68, 20)
track += [part("ClockTower", (0, 60, TZ + 8), (22, 18, 28), BRICK, "Slate"),
          part("ClockFace", (0, 60, TZ + 22.2), (0.6, 14, 14), rgb(150, 142, 116), "Neon", "Cylinder", yaw(90)),
          part("ClockHand", (0, 62.4, TZ + 22.7), (0.7, 5.4, 0.3), DARK), part("ClockHand", (1.7, 60, TZ + 22.7), (4, 0.7, 0.3), DARK)]
for gx in (-46, -24, 24, 46):
    track += gargoyle(gx, 25.2 if gx < 0 else 31.2, TZ + 21, 1)
for x in (-9, 9):
    track.append(part("ArchPost", (x, 7, TZ + OZ / 2 + 1), (1.5, 14, 1.5), GREEN, "SmoothPlastic"))
track += street_sign("south", 0, 15.5, TZ + OZ / 2 + 1, 20, 3, "Run the Block")
track.append(sign(0, 24, TZ + OZ / 2, "STAMINA TRACK", "Dodge the runners for 3x", GREEN))

# The lap start, worn paint, and things to run past
paint = Spot(track, 0, TZ)
for row in range(2):
    for n in range(8):
        paint.add("StartLine", -1 + row * 2, 0.29, OZ / 2 - 1 - n * 2, 2, 0.08, 2, ASH if (row + n) % 2 else rgb(56, 58, 66))
for x, z, degrees in [(-35, OZ / 2 - 8, 90), (35, OZ / 2 - 8, 90), (-35, 8 - OZ / 2, 90), (35, 8 - OZ / 2, 90), (62, 0, 0), (-62, 0, 0)]:
    for side in (-1, 1):  # arrows point both ways, because runners can go either way round
        mark = Spot(track, x, TZ + z, degrees)
        for dx in (-1, 1):
            mark.add("LaneArrow", dx * 1.1, 0.29, side * 3.4, 0.5, 0.08, 3, rgb(92, 95, 104), turn=dx * side * -45)
for x, z in [(-20, 40), (24, 33), (-58, 14), (65, -18), (18, -39), (-44, -34)]:
    spot = Spot(track, x, TZ + z)
    spot.post("Manhole", 0, 0, 0.22, 0.1, 1.5, IRON, "DiamondPlate")
for x, z, degrees in [(-48, 36, 20), (48, 40, -30), (60, 22, 80), (-64, -22, 100), (8, -35, 10), (-30, -41, 160)]:
    crack(track, x, 0.28, TZ + z, degrees, 7, rgb(24, 25, 31))
railing(track, -71.5, TZ - 46.5, 71.5, TZ - 46.5, 9)
for x in (-71.5, 71.5):
    railing(track, x, TZ - 46.5, x, TZ + 38, 9)

# Along the shop fronts, inside the loop
front = TZ + 26
for x in (-45, -35, -25):  # the cafe's tables
    spot = Spot(track, x, front)
    spot.post("Table", 0, 0, 0.5, 2.3, 0.25, DARK, "Metal")
    spot.post("TableTop", 0, 0, 2.8, 0.2, 1.4, ASH, "Marble", solid=True)
    spot.post("Cup", 0.5, 0.2, 3, 0.4, 0.22, PALE)
    spot.post("Pole", 0, 0, 3, 4.6, 0.1, DARK, "Metal")
    for n, wide in enumerate((3.2, 2.2, 1.1)):
        spot.post("Parasol", 0, 0, 7 + n * 0.45, 0.45, wide * 0.8, BLOOD if n % 2 == 0 else UMBER, "Fabric")
    for dx in (-2.1, 2.1):
        spot.add("Chair", dx, 1.6, 0, 1.1, 0.2, 1.1, WOOD, "Wood")
        spot.add("ChairBack", dx * 1.24, 2.5, 0, 0.15, 1.7, 1.1, WOOD, "Wood")
        spot.add("ChairLeg", dx, 1, 0, 0.8, 1.1, 0.8, DARK, "Metal")
for x in (-13, 13):  # theatre posters and a rope line
    spot = Spot(track, x, TZ + 23)
    spot.add("PosterFrame", 0, 5, 0, 4.4, 6, 0.4, AMBER, "Metal")
    spot.add("Poster", 0, 5, 0.15, 3.8, 5.4, 0.3, BLOOD if x < 0 else NAVY, "Fabric")
    spot.add("PosterArt", 0, 5.6, 0.3, 1.8, 1.8, 0.2, PALE, rot=tilt(45))
    spot.add("PosterText", 0, 3.4, 0.3, 2.8, 0.4, 0.2, PALE)
for x in (-9, -3, 3, 9):
    spot = Spot(track, x, front + 1)
    spot.post("RopePost", 0, 0, 0.5, 2.8, 0.18, AMBER, "Metal")
    spot.post("RopeBase", 0, 0, 0.5, 0.2, 0.6, AMBER, "Metal")
    if x not in (-3, 9):
        spot.add("Rope", 3, 2.8, 0, 6, 0.2, 0.2, BLOOD, "Fabric")
for x in (25, 45):  # museum columns
    spot = Spot(track, x, TZ + 24.5)
    spot.post("Column", 0, 0, 0.5, 13, 1.1, ASH, "Marble", solid=True)
    spot.add("ColumnFoot", 0, 0.9, 0, 3, 0.9, 3, STONE, "Slate")
    spot.add("ColumnTop", 0, 13.8, 0, 3, 0.8, 3, STONE, "Slate")
track.append(part("Pediment", (35, 14.8, TZ + 24.5), (25, 1.4, 3.4), STONE, "Slate", CanCollide=False))
statue(track, 51, TZ + 25.5, 0, 0.5, ASH, sitting=False, height=2)
for x, z, color in [(-52, 0, SLATE), (52, 8, RED), (-18, 26, UMBER)]:
    spot = Spot(track, x, TZ + z)
    spot.add("PostBox", 0, 2.4, 0, 1.6, 3.8, 1.6, color, "Metal", solid=True)
    spot.add("PostSlot", 0, 3.4, 0.82, 1, 0.2, 0.1, DARK)
for x, z, degrees in [(52, -10, 90), (-52, 12, -90), (-30, -26, 180), (30, -26, 180)]:
    bench(track, x, TZ + z, degrees)

# Outside the loop: spectator benches and a water stand
for x, degrees in ((-75, 90), (75, -90)):
    for z in (-6, 22):
        bench(track, x, TZ + z, degrees)
    track += lamp(x, TZ + 8)
    banner(track, x + math.copysign(4.6, x), 17, TZ + 8, degrees, 3.4, 9, GREEN)
spot = Spot(track, 24, -54)
spot.add("StandTable", 0, 1.8, 0, 7, 2.8, 2.4, WOOD, "WoodPlanks", solid=True)
spot.add("StandRoof", 0, 8, 0, 8, 0.4, 4, GREEN, "Fabric")
for dx in (-3.7, 3.7):
    spot.add("StandPole", dx, 4.4, -1.6, 0.3, 7.6, 0.3, DARK, "Metal")
for n in range(6):
    spot.post("Cup", -2.6 + n * 0.7, 0.4 if n % 2 else -0.3, 3.2, 0.5, 0.22, PALE)
spot.post("WaterTank", 2.4, 0, 3.2, 2, 0.8, STEEL, "Glass", Transparency=0.3)

# Aura Plaza (east): a ring of old stone pillars
AX = 86
aura = [disc("Base", AX, 0, 0.6, 26, 1, NAVY, "Concrete"), disc("Step", AX, 0, 1.2, 22, 1, rgb(46, 44, 64), "Slate"),
        disc("Glow", AX, 0, 1.35, 14, 1, PURPLE, "SmoothPlastic"), disc("Inner", AX, 0, 1.45, 12.5, 1, rgb(60, 45, 95), "Marble"),
        disc("Ring", AX, 0, 1.5, 7, 1, BLOOD, "SmoothPlastic"), disc("Middle", AX, 0, 1.55, 6.2, 1, rgb(60, 45, 95), "Marble")]
for i in range(8):
    a = math.radians(22.5 + 45 * i)
    x, z = AX + 19 * math.cos(a), 19 * math.sin(a)
    aura += [column("Pillar", x, z, 1.2, 13, 1.1, STONE, "Slate"), part("PillarCap", (x, 14.5, z), (3.2, 0.9, 3.2), STONE, "Slate"),
             column("PillarBase", x, z, 1.2, 1.2, 1.7, STONE, "Slate")]
    if i % 4 == 0:
        aura.append(part("Lantern", (x, 15.8, z), (1.3, 1.8, 1.3), rgb(120, 104, 170), "Neon", children=[light(PURPLE, 26, 0.8)]))
for i in range(8):  # stone beams join the pillars in pairs, like a broken ring
    a = math.radians(45 * i)
    spot = Spot(aura, AX + 17.6 * math.cos(a), 17.6 * math.sin(a), 90 - 45 * i)
    if i % 2:
        spot.add("Lintel", 0, 15.6, 0, 16, 1.4, 2, STONE, "Slate")
        spot.add("LintelTrim", 0, 16.5, 0, 16.8, 0.4, 2.6, ASH, "Slate")
        banner(aura, spot.x, 14.8, spot.z, 90 - 45 * i, 2.6, 5.4, rgb(66, 54, 98))
        statue(aura, round(AX + 23.6 * math.cos(a), 2), round(23.6 * math.sin(a), 2), 270 - 45 * i, 0.6, ASH, height=1.4)
    # A rune set into the floor at each compass point
    rune = Spot(aura, AX + 10 * math.cos(a), 10 * math.sin(a), 90 - 45 * i)
    rune.add("Rune", 0, 1.48, 0, 1.6, 0.08, 1.6, PURPLE, turn=45)
    rune.add("RuneCore", 0, 1.5, 0, 0.8, 0.08, 0.8, NAVY, turn=45)
    rune.add("RuneLine", 0, 1.48, 2, 0.25, 0.08, 1.8, PURPLE)
for i in range(16):
    a = math.radians(22.5 * i + 11.25)
    spot = Spot(aura, AX + 24 * math.cos(a), 24 * math.sin(a), 90 - math.degrees(a))
    spot.add("Paving", 0, 0.63, 0, 0.3, 0.06, 4, rgb(30, 33, 48))
for i in range(8):  # candles at the foot of each pillar, two of them lit
    a = math.radians(22.5 + 45 * i)
    spot = Spot(aura, AX + 16.6 * math.cos(a), 16.6 * math.sin(a), 90 - math.degrees(a))
    for n, dx in enumerate((-0.8, 0, 0.7)):
        spot.post("Candle", dx, (n % 2) * 0.5, 1.2, 0.7 + n * 0.35, 0.2, PALE)
        if n == 1:
            spot.post("Flame", dx, 0.5, 2.25, 0.35, 0.1, rgb(188, 146, 84), "Neon")
aura.append(sign(AX, 23, 0, "AURA PLAZA", "2x aura", PURPLE))

# Street trees in planters
trees = []
for x, z in [(-48, -30), (48, -30), (-44, 32), (44, 32), (-20, 44), (20, 44), (-100, 36), (100, 36)]:
    trees += [part("Planter", (x, 0.8, z), (5, 1.6, 5), BROWN, "Brick"), column("Trunk", x, z, 1, 8, 0.6, WOOD, "Wood"),
              part("Leaves", (x, 11, z), (8, 8, 8), rgb(46, 58, 52), "Grass", "Ball")]

# Meditation arenas (east lot): a row of them, each next to the one before
aura += [part("ArenaPath", (119, 0.02, 0), (14, 0.3, 12), rgb(112, 112, 120), "Cobblestone"),
         part("ArenaPath", (175, 0.02, 0), (50, 0.3, 12), rgb(112, 112, 120), "Cobblestone")]
for i in range(6):
    aura.append(part("Crosswalk", (128 + i * 4, 0.19, 0), (2, 0.1, 10), ASH, CanCollide=False))
ARX, ARR = 224, 21
arenas, gates = [], []


def petal_tree(x, z, h, color):
    return [column("Trunk", x, z, 0.6, h, 0.6, WOOD, "Wood"),
            part("Blossom", (x, h + 2, z), (8, 6, 8), color, "Grass", "Ball", CanCollide=False),
            part("Blossom", (x + 2.5, h + 0.6, z + 1.5), (5, 4, 5), color, "Grass", "Ball", CanCollide=False)]


def arena(index, z, title, bonus, base, glow, middle):
    items = [disc("Base", ARX, z, 0.8, ARR, 0.9, base, "Slate"), disc("Glow", ARX, z, 0.95, 13, 0.9, glow, "SmoothPlastic"),
             disc("Middle", ARX, z, 1.05, 12, 0.9, middle, "Slate"), disc("Heart", ARX, z, 1.15, 4, 0.9, glow, "Neon", children=[light(glow, 30, 0.8)]),
             sign(ARX, 31, z, title, f"{bonus}x aura", glow)]
    # The gate is see-through, so everyone can see what they are working for.
    walls = []
    for i in range(16):
        angle = 360 / 16 * i
        a = math.radians(angle)
        x2, z2 = ARX + (ARR + 1) * math.cos(a), z + (ARR + 1) * math.sin(a)
        walls.append(part("Gate", (x2, 9, z2), (0.5, 18, 8.8), glow, rot=yaw(-angle), Transparency=0.82, CanQuery=False))
    walls.append(sign(ARX, 22, z, "LOCKED", f"Rebirth {index} to unlock", [1, 1, 1]))
    gates.append(folder(f"Arena{index}", walls))
    return items


def around(count, radius, z, start=0):
    for i in range(count):
        a = math.radians(start + 360 / count * i)
        yield i, round(ARX + radius * math.cos(a), 2), round(z + radius * math.sin(a), 2)


BLOSSOM, LAVA, ICE, COSMIC = rgb(142, 98, 116), rgb(150, 68, 40), rgb(104, 134, 152), rgb(92, 76, 140)
items = arena(1, 0, "SAKURA GARDEN", 3, rgb(62, 74, 64), BLOSSOM, rgb(50, 62, 54))
for i, x, z in around(6, 17, 0, 30):
    items += petal_tree(x, z, 8 + i % 3, BLOSSOM)
for dz in (-6, 6):
    items.append(column("ToriiPost", ARX + 16, dz, 0.8, 13, 0.7, RED, "Wood"))
items += [part("ToriiTop", (ARX + 16, 14, 0), (1.6, 1.2, 18), RED, "Wood"), part("ToriiBar", (ARX + 16, 11.4, 0), (1, 0.8, 14), RED, "Wood")]
for i, x, z in around(6, 14.6, 0, 0):  # stone lanterns between the trees
    if 40 < i * 60 < 320 and i != 3:
        spot = Spot(items, x, z, 90 - i * 60)
        spot.post("LanternFoot", 0, 0, 0.8, 1.6, 0.45, STONE, "Slate", solid=True)
        spot.add("LanternTray", 0, 2.6, 0, 1.8, 0.3, 1.8, STONE, "Slate")
        spot.add("LanternBox", 0, 3.3, 0, 1.1, 1.1, 1.1, rgb(150, 118, 78), "Neon")
        spot.add("LanternRoof", 0, 4.1, 0, 2.4, 0.4, 2.4, SLATE, "Slate")
        spot.add("LanternCap", 0, 4.5, 0, 1.1, 0.5, 1.1, SLATE, "Slate")
pond = Spot(items, ARX, 0)
pond.post("PondEdge", 7.5, -8, 0.98, 0.14, 5, STONE, "Slate")
pond.post("Pond", 7.5, -8, 1, 0.16, 4.4, rgb(48, 74, 86), "Glass")
for dx, dz, wide in [(6, -9.6, 0.9), (8.8, -6.6, 1.1), (9.4, -9.4, 0.7)]:
    pond.post("LilyPad", dx, dz, 1.1, 0.12, wide, rgb(64, 88, 66), "Grass")
pond.post("Lotus", 8.8, -6.6, 1.2, 0.35, 0.4, BLOSSOM)
for n in range(5):  # stepping stones from the entrance
    pond.post("SteppingStone", -19 + n * 2.8, (n % 2) * 1.2 - 0.6, 0.94, 0.14, 1.1, STONE, "Slate")
for n in range(22):  # fallen petals
    a, far = rng.uniform(0, math.tau), rng.uniform(5, 19)
    pond.add("Petal", far * math.cos(a), 1.1, far * math.sin(a), 0.5, 0.05, 0.35, rgb(168, 120, 138), turn=rng.randrange(180))
for n in range(9):  # a bamboo screen at the back
    a = math.radians(-32 + n * 8)
    pond.post("Bamboo", 20 * math.cos(a), 20 * math.sin(a), 0.6, 9 + n % 3, 0.3, rgb(88, 104, 72), "Wood")
pond.add("TeaTable", 8, 1.6, 8, 3.4, 0.3, 2.2, WOOD, "Wood")
pond.add("TeaTableLegs", 8, 1.2, 8, 2.8, 0.6, 1.6, DARK, "Wood")
pond.post("Teapot", 8, 8, 1.75, 0.7, 0.45, SLATE)
pond.post("TeaCup", 9.1, 8.4, 1.75, 0.35, 0.2, PALE)
arenas.append(folder("Arena1", items))

items = arena(2, -48, "LAVA FORGE", 4, rgb(50, 42, 44), LAVA, rgb(35, 30, 34))
for i, x, z in around(10, 18, -48):
    h = 6 + (i * 7) % 9
    items += [part("Basalt", (x, h / 2, z), (4, h, 4), rgb(45, 38, 42), "Basalt", rot=yaw(i * 31)),
              part("Ember", (x, h + 0.2, z), (2.6, 0.5, 2.6), LAVA, "SmoothPlastic", rot=yaw(i * 31))]
for i in range(6):
    items.append(part("Crack", (ARX, 1.1, -48), (24, 0.2, 0.5), LAVA, "SmoothPlastic", rot=yaw(i * 30), CanCollide=False))
forge = Spot(items, ARX, -48)
forge.add("Furnace", 15.4, 4.6, 0, 5, 8, 7, BRICK, "Brick", solid=True)
forge.add("FurnaceMouth", 12.8, 3.4, 0, 0.4, 3.4, 3.6, rgb(176, 84, 44), "Neon")
forge.add("FurnaceArch", 12.7, 5.5, 0, 0.6, 0.8, 5, STONE, "Slate")
for dz in (-2.2, 2.2):
    forge.add("FurnaceArch", 12.7, 3, dz, 0.6, 4.4, 0.8, STONE, "Slate")
forge.add("Chimney", 16, 13, 0, 3, 9, 3, BRICK, "Brick")
forge.add("ChimneyCap", 16, 17.7, 0, 4, 0.7, 4, STONE, "Slate")
forge.post("AnvilBlock", 9.5, -6.5, 0.9, 1.6, 1.1, WOOD, "Wood", solid=True)
forge.add("Anvil", 9.5, 3, -6.5, 2.8, 0.9, 1.1, IRON, "Metal")
forge.add("AnvilHorn", 7.8, 3.1, -6.5, 1, 0.5, 0.6, IRON, "Metal")
forge.add("HammerHandle", 9.6, 3.6, -6.5, 1.8, 0.2, 0.2, WOOD, "Wood", turn=30)
forge.add("HammerHead", 10.4, 3.7, -6.95, 0.7, 0.6, 1.1, CHROME, "Metal", turn=30)
for n in range(4):
    forge.add("Sword", 8 + n * 1.3, 3.4, 9.6, 0.25, 4, 0.1, CHROME, "Metal")
    forge.add("SwordGuard", 8 + n * 1.3, 4.9, 9.6, 0.9, 0.2, 0.25, UMBER, "Metal")
forge.add("SwordRack", 10, 3.6, 10, 6.4, 0.3, 0.4, WOOD, "Wood")
for dx in (7, 13):
    forge.add("RackLeg", dx, 2.4, 10, 0.4, 3, 0.4, WOOD, "Wood")
for n in range(7):
    forge.post("Coal", 11 + n % 3 * 0.9, 5 + n // 3 * 0.8, 0.9, 0.5 + n % 2 * 0.4, 0.55, rgb(26, 24, 28), "Slate")
for dz, degrees in ((-14, 0), (14, 0)):  # chains hung between tall posts
    for dx in (-7, 7):
        forge.add("ChainPost", dx, 6, dz * 1.32, 0.9, 11, 0.9, IRON, "Metal")
    for n in range(7):
        sag = 1.6 * (1 - ((n - 3) / 3.5) ** 2)
        forge.add("ChainLink", -6 + n * 2, 10.6 - sag, dz * 1.32, 1.5, 0.35, 0.35, CHROME, "Metal")
arenas.append(folder("Arena2", items))

items = arena(3, -96, "ICE TEMPLE", 5, rgb(94, 108, 120), ICE, rgb(70, 86, 100))
for i, x, z in around(12, 18, -96):
    h = 7 + (i * 5) % 12
    items += [part("Crystal", (x, h / 2, z), (2.6, h, 2.6), ICE, "Glass", rot=yaw(i * 25), Transparency=0.25),
              part("CrystalTip", (x, h + 0.8, z), (1.4, 1.6, 1.4), [1, 1, 1], "SmoothPlastic", rot=yaw(i * 25 + 45))]
temple = Spot(items, ARX, -96)
for dz in (-6, -2, 2, 6):  # a frozen temple front at the back
    temple.post("TempleColumn", 15.6, dz * 1.15, 0.8, 10, 0.75, rgb(126, 142, 156), "Marble", solid=True)
    temple.add("TempleColumnTop", 15.6, 11, dz * 1.15, 2, 0.5, 2, ASH, "Marble")
temple.add("TempleBeam", 15.6, 11.9, 0, 2.6, 1.4, 18, rgb(112, 128, 142), "Marble")
for n in range(4):
    temple.add("TempleRoof", 15.6, 13 + n * 0.9, 0, 2.8, 0.9, 16 - n * 4.4, rgb(98, 114, 130), "Marble")
for n in range(9):
    temple.add("Icicle", 14.3, 11 - (n * 3 % 4) * 0.3, -8 + n * 2, 0.3, 1.4 + (n * 3 % 4) * 0.6, 0.3, rgb(150, 176, 190), "Glass", Transparency=0.2, rot=yaw(45))
for dx, dz, size in [(9, 12, 3.4), (-6, 16, 2.6), (4, -16, 3), (11, -10.5, 2.4), (-13, -11, 2.2)]:
    temple.add("Snow", dx, 0.9, dz, size * 1.5, size * 0.55, size * 1.2, rgb(150, 162, 174), "Snow", "Ball")
x, z = temple.where(9.6, 8.6)
statue(items, x, z, 225, 0.9, rgb(122, 144, 160), height=1.2)
temple.post("BrokenColumn", 6, -13.6, 0.8, 3.4, 0.75, rgb(126, 142, 156), "Marble")
temple.add("FallenColumn", 0, 1.7, -15.4, 6, 1.5, 1.5, rgb(126, 142, 156), "Marble", "Cylinder", turn=12)
for i in range(6):  # a snowflake carved into the floor
    arm = Spot(items, ARX, -96, i * 60)
    arm.add("Snowflake", 0, 1.08, 7.4, 0.35, 0.08, 6.4, rgb(130, 152, 166))
    for side in (-1, 1):
        arm.add("SnowflakeArm", side * 0.9, 1.08, 8.6, 0.3, 0.08, 2.4, rgb(130, 152, 166), turn=side * 45)
arenas.append(folder("Arena3", items))

items = arena(4, -144, "COSMIC VOID", 7, rgb(22, 18, 40), COSMIC, rgb(16, 12, 32))
for i, x, z in around(5, 17, -144, 10):
    tint = [BLOOD, STEEL, AMBER, PURPLE, GREEN][i]
    y, r = 13 + (i * 5) % 9, 3 + i % 3  # above head height, so none block the way in
    items += [part("Planet", (x, y, z), (r, r, r), tint, "SmoothPlastic", "Ball", CanCollide=False),
              disc("PlanetRing", x, z, y + 0.1, r, 0.2, ASH, "SmoothPlastic", Transparency=0.5, CanCollide=False)]
for i in range(16):
    a, rad = rng.uniform(0, math.tau), rng.uniform(4, 19)
    items.append(part("Star", (round(ARX + rad * math.cos(a), 2), round(rng.uniform(7, 22), 2), round(-144 + rad * math.sin(a), 2)),
                      (0.5, 0.5, 0.5), [1, 1, 1], "SmoothPlastic", "Ball", CanCollide=False, CastShadow=False))
void = Spot(items, ARX, -144)
for n in range(14):  # a broken ring portal at the back
    a = math.radians(-22 + n * 17)
    if n in (4, 9):
        continue
    void.add("Portal", 16, 9 + 7 * math.sin(a), 7 * math.cos(a), 1.6, 1.9, 1.7, rgb(54, 48, 78), "Slate",
             rot=[1, 0, 0, 0, math.cos(a), math.sin(a), 0, -math.sin(a), math.cos(a)])
void.items.append(part("PortalVeil", (ARX + 16, 9, -144), (0.2, 12.4, 12.4), COSMIC, "Glass", "Cylinder", Transparency=0.72, CanCollide=False, CanQuery=False, CastShadow=False))
for dx, dz, y, size in [(-10, 14, 5, 2.6), (-14, -9, 7.5, 2), (4, -17, 10, 3), (6, 17, 12, 2.4), (12, 11, 6, 1.8), (-4, 18, 9, 1.6)]:
    void.add("FloatingRock", dx, y, dz, size * 1.4, size * 0.7, size, rgb(48, 44, 64), "Slate", turn=dx * 9)
    void.add("FloatingRockTip", dx, y - size * 0.55, dz, size * 0.7, size * 0.7, size * 0.5, rgb(40, 36, 56), "Slate", turn=dx * 9)
for dx, dz in ((13, -12.6), (13, 12.6)):
    void.add("Obelisk", dx, 4.8, dz, 1.8, 8, 1.8, rgb(38, 34, 58), "Slate", solid=True)
    void.add("ObeliskTop", dx, 9.4, dz, 1.2, 1.2, 1.2, rgb(38, 34, 58), "Slate")
    for n in range(3):
        void.add("ObeliskRune", dx - 0.9, 3 + n * 2, dz, 0.1, 0.8, 0.8, COSMIC)
points = [(-9, -3), (-6, 5), (-1, 9), (5, 7.5), (9, 1), (6, -6), (-1, -9.5)]
for i, (dx, dz) in enumerate(points):  # a star map on the floor
    void.post("MapStar", dx, dz, 1.06, 0.08, 0.45, PALE)
    if i:
        px, pz = points[i - 1]
        void.add("MapLine", (dx + px) / 2, 1.08, (dz + pz) / 2, 0.15, 0.06, math.dist((dx, dz), (px, pz)), rgb(116, 104, 160),
                 turn=math.degrees(math.atan2(dx - px, dz - pz)))
arenas.append(folder("Arena4", items))

# Bot Battle (west lot)
BX, BZ, BW, BD = -256, -60, 124, 180
brawl = [part("Floor", (BX, 0.1, BZ), (BW, 0.6, BD), rgb(56, 58, 66), "Cobblestone")]
for x, z, w, d in [(BX, BZ - BD / 2, BW, 1), (BX - BW / 2, BZ, 1, BD), (BX + BW / 2, BZ, 1, BD),
                   (BX - 38, BZ + BD / 2, 48, 1), (BX + 38, BZ + BD / 2, 48, 1)]:
    brawl += [part("Wall", (x, 4, z), (w, 8, d), BRICK, "Brick"), part("WallTop", (x, 8.2, z), (w + 0.8, 0.6, d + 0.8), STONE, "Slate")]
# The gatehouse
GZ = BZ + BD / 2
for side in (-1, 1):
    x = BX + side * 17
    brawl += [part("GateTower", (x, 12, GZ), (7, 24, 7), BRICK, "Brick"), part("GateBand", (x, 15, GZ), (7.8, 1, 7.8), STONE, "Slate")]
    brawl += spire(x, GZ, 24, 7)
    for dx in (-3.6, 3.6):
        for dz in (-3.6, 3.6):
            brawl.append(part("GatePier", (x + dx, 7, GZ + dz), (1.2, 14, 1.2), STONE, "Slate", CanCollide=False))
    brawl.append(part("GateSlit", (x, 19.5, GZ + 3.6), (1.2, 4, 0.2), rgb(150, 116, 70), "Neon", CanCollide=False, CastShadow=False))
    banner(brawl, x, 13.6, GZ + 3.9, 0, 3.6, 7.5, RED)
    brawl += gargoyle(x, 24, GZ + 3.6, 1)
brawl.append(part("GateArch", (BX, 21.4, GZ), (28, 2.4, 4), STONE, "Slate"))
for side in (-1, 1):
    brawl += [part("ArchStep", (BX + side * 12, 13.6, GZ), (3, 3, 3), STONE, "Slate"), part("ArchStep", (BX + side * 10, 15.2, GZ), (3, 2, 3), STONE, "Slate")]
for n in range(9):  # the raised portcullis
    brawl.append(part("Portcullis", (BX - 10 + n * 2.5, 13.6, GZ - 1.6), (0.4, 3.4, 0.4), DARK, "Metal", CanCollide=False, CanQuery=False, CastShadow=False))
brawl.append(part("Portcullis", (BX, 14.4, GZ - 1.6), (22, 0.4, 0.4), DARK, "Metal", CanCollide=False, CanQuery=False, CastShadow=False))

# Corner towers, wall piers and spikes
for sx in (-1, 1):
    for sz in (-1, 1):
        x, z = BX + sx * BW / 2, BZ + sz * BD / 2
        brawl += [part("Tower", (x, 9, z), (9, 18, 9), BRICK, "Brick"), part("TowerTop", (x, 18.6, z), (11, 1.2, 11), STONE, "Slate")]
        for dx, dz in [(-4.4, -4.4), (4.4, -4.4), (-4.4, 4.4), (4.4, 4.4)]:
            brawl.append(part("Battlement", (x + dx, 20.3, z + dz), (2.2, 2.2, 2.2), STONE, "Slate", CanCollide=False, CastShadow=False))
    for n in range(8):
        z = BZ - 70 + n * 20
        brawl.append(part("WallPier", (BX + sx * (BW / 2 - 0.8), 4.8, z), (1.4, 9.6, 2.4), STONE, "Slate"))
        if n % 2:
            banner(brawl, BX + sx * (BW / 2 - 1.7), 8.4, z, -90 * sx, 2.4, 4.4, RED)

# A ruined hall along the back wall
for n in range(7):
    x, tall = BX - 48 + n * 16, [15, 19, 11, 21, 16, 8, 14][n]
    brawl += [part("RuinPier", (x, tall / 2, BZ - 86), (3, tall, 3), STONE, "Slate"),
              part("RuinCap", (x + 0.4, tall + 0.4, BZ - 86), (3.6, 1, 3.4), ASH, "Slate", CanCollide=False, rot=tilt(5))]
    if n in (0, 3):
        brawl += [part("RuinArch", (x + 8, 13.4, BZ - 86), (14, 2, 2.4), STONE, "Slate"), part("RuinArch", (x + 3, 11.6, BZ - 86), (3.4, 2, 2.2), STONE, "Slate"),
                  part("RuinArch", (x + 13, 11.6, BZ - 86), (3.4, 2, 2.2), STONE, "Slate")]
    elif n != 6:
        brawl.append(part("RuinWall", (x + 8, 2.2 + n % 3, BZ - 86.4), (13, 4.4 + n % 3 * 2, 1.6), BRICK, "Brick"))

# Rubble, practice dummies and marks on the ground
for n in range(34):
    side, along = n % 4, rng.uniform(-0.88, 0.88)
    x = BX + (BW / 2 - rng.uniform(2.2, 4.6)) * (1 if side == 0 else -1) if side < 2 else BX + along * BW / 2
    z = BZ + along * BD / 2 if side < 2 else BZ - BD / 2 + rng.uniform(5.5, 8)
    size = rng.uniform(0.8, 2.2)
    Spot(brawl, x, z, rng.randrange(180)).add("Rubble", 0, 0.4 + size * 0.3, 0, size * 1.3, size * 0.8, size, STONE if n % 3 else BRICK, "Slate" if n % 3 else "Brick")
for n in range(16):
    x, z = BX + rng.uniform(-54, 54), BZ + rng.uniform(-74, 78)
    crack(brawl, x, 0.43, z, rng.randrange(180), rng.uniform(6, 11), rgb(36, 37, 44))
for dx, dz, wide in [(-20, -46, 5), (18, 6, 6), (-26, 22, 4), (26, -34, 5), (4, 56, 4), (-14, -8, 3.4)]:
    Spot(brawl, BX + dx, BZ + dz).post("Scorch", 0, 0, 0.34, 0.1, wide, rgb(42, 42, 48), "Slate")
for dx, dz, degrees in [(-55, -30, 80), (55, 14, -70), (-54, 60, 100), (54, -72, -100), (22, -80, 10)]:  # practice dummies
    dummy = Spot(brawl, BX + dx, BZ + dz, degrees)
    dummy.post("DummyBase", 0, 0, 0.4, 0.5, 1.5, WOOD, "Wood")
    dummy.post("DummyPole", 0, 0, 0.4, 3, 0.3, DARK, "Wood")
    dummy.post("DummyBody", 0, 0, 3, 2.6, 0.95, UMBER, "Fabric")
    dummy.add("DummyArms", 0, 4.7, 0, 4.4, 0.5, 0.5, WOOD, "Wood")
    dummy.add("DummyHead", 0, 6.4, 0, 1.4, 1.4, 1.4, UMBER, "Fabric", "Ball")
    dummy.add("DummyBelt", 0, 4, 0, 2, 0.3, 2, DARK, "Fabric", turn=45)
for n in range(12):  # a ring in the middle, where the fighting starts
    a = math.radians(n * 30)
    Spot(brawl, BX + 17 * math.cos(a), BZ + 4 + 17 * math.sin(a), 90 - n * 30).add("RingStone", 0, 0.42, 0, 6, 0.14, 1.1, STONE, "Slate")
for n, (dx, dz) in enumerate([(-57, -4), (-57, -1), (-54.6, -2.6), (57, 38), (57, 41), (36, 85), (39, 85), (-37, 85)]):
    barrel(brawl, BX + dx, BZ + dz, [RED, SLATE, UMBER][n % 3])
brawl += street_sign("south", BX, 19, GZ + 2.6, 24, 4.4, "Bot Battle")
for dx, dz in [(-40, -70), (40, -70), (-40, 20), (40, 20)]:
    brawl += lamp(BX + dx, BZ + dz)
brawl.append(sign(BX, 31, GZ, "BOT BATTLE", "Train all 3 stats at once", RED))
cover = []


def cover_block(x, z, w, d, color, material, **props):
    """The solid middle of a piece of cover. Bots steer around these."""
    cover.append(part("Cover", (x, 2.9, z), (w, 5.2, d), color, material, **props))
    return Spot(brawl if z > -200 and x < -190 else arena_lot, x, z)


def crates(x, z):
    spot = cover_block(x, z, 7.6, 7.6, WOOD, "Wood")
    for dx, dz in [(-1.95, -1.95), (1.95, -1.95), (-1.95, 1.95), (1.95, 1.95)]:
        spot.add("Crate", dx, 2.9, dz, 3.86, 5.3, 3.86, UMBER if dx * dz > 0 else WOOD, "WoodPlanks")
    for y in (0.7, 2.9, 5.2):
        spot.add("CrateBand", 0, y, 0, 8, 0.35, 8, DARK, "Metal")
    spot.add("Crate", 0.6, 7, -0.5, 3, 3, 3, WOOD, "WoodPlanks", solid=True, turn=18)


def container(x, z, color):
    spot = cover_block(x, z, 8, 8, color, "CorrodedMetal")
    for n in range(5):
        for side in (-1, 1):
            spot.add("Rib", -3.2 + n * 1.6, 2.9, side * 4.05, 0.4, 4.9, 0.3, color, "Metal")
            spot.add("Rib", side * 4.05, 2.9, -3.2 + n * 1.6, 0.3, 4.9, 0.4, color, "Metal")
    for dx in (-4, 4):
        for dz in (-4, 4):
            spot.add("Frame", dx, 2.9, dz, 0.6, 5.4, 0.6, DARK, "Metal")
    spot.add("Lid", 0, 5.6, 0, 8.6, 0.3, 8.6, DARK, "Metal")


def broken_wall(x, z):
    spot = cover_block(x, z, 8, 8, BRICK, "Brick")
    for dx, dz, w, h, d, turn in [(-2.4, -2.4, 3, 3, 3, 0), (2.2, -2.6, 3.2, 1.6, 2.6, 0), (-2.8, 1.8, 2.2, 1.4, 3.6, 0), (1.6, 1.8, 2.4, 0.8, 2.4, 20)]:
        spot.add("BrokenTop", dx, 5.5 + h / 2, dz, w, h, d, BRICK, "Brick", turn=turn)
    for dx in (-4, 4):
        spot.add("Quoin", dx, 2.9, -4, 1.2, 5.4, 1.2, STONE, "Slate")
    for dx, dz, size, turn in [(4.8, 2.4, 1.6, 25), (3.4, 4.8, 1.2, 50), (-4.9, 3.4, 1.4, 10)]:
        spot.add("Brick", dx, 0.8, dz, size * 1.4, size * 0.7, size, BRICK, "Brick", turn=turn)


def fallen_hero(x, z):
    spot = cover_block(x, z, 8, 8, STONE, "Slate")
    spot.add("PlinthFoot", 0, 0.9, 0, 9.2, 1, 9.2, SLATE, "Slate")
    spot.add("PlinthTop", 0, 5.6, 0, 9, 0.6, 9, ASH, "Slate")
    for dx in (-1, 1):
        spot.add("StoneLeg", dx, 8.2, 0, 1.5, 4.8, 1.6, STONE, "Slate")
    spot.add("StoneWaist", 0, 11.2, 0, 3.8, 1.6, 2, STONE, "Slate", rot=tilt(8))
    spot.add("StoneChest", 5.2, 1.7, 4.4, 4, 2.6, 2.4, STONE, "Slate", rot=tilt(20, 30))
    spot.add("StoneHead", 7, 1.3, 1.4, 1.8, 1.8, 1.8, STONE, "Slate", turn=40)


def wrecked_van(x, z):
    spot = cover_block(x, z, 8, 7, SLATE, "CorrodedMetal")
    spot.add("Bonnet", 5.2, 1.9, 0, 2.6, 2.6, 6.4, SLATE, "CorrodedMetal", solid=True)
    spot.add("Windscreen", 4.1, 4.4, 0, 0.3, 1.8, 5.6, DARK, "Glass")
    spot.add("RoofRack", -0.4, 5.8, 0, 6.6, 0.4, 5.6, DARK, "Metal")
    for dx in (-2.6, 4.6):
        for dz in (-3.4, 3.4):
            spot.add("Tyre", dx, 1.4, dz, 2.6, 2.6, 0.9, rgb(28, 28, 32), "Rubber", rot=tilt(45))
    for dz in (-3.55, 3.55):
        spot.add("VanStripe", 0, 3.6, dz, 7.8, 0.5, 0.1, UMBER)


for build, dx, dz, extra in [(crates, -38, -58, ()), (container, 30, -60, (UMBER,)), (fallen_hero, 0, -32, ()), (broken_wall, -40, -10, ()),
                             (wrecked_van, 38, -6, ()), (crates, -4, 18, ()), (container, -36, 44, (SLATE,)), (broken_wall, 34, 42, ())]:
    build(BX + dx, BZ + dz, *extra)

# Aura Arena (north lot): three courts, so three matches can run at once
arena_lot = [part("Ground", (0, 0.05, -272), (226, 0.4, 104), rgb(60, 62, 72), "Slate")]
for i, x in enumerate((-73, 0, 73)):
    z, tint = -284, [STEEL, UMBER, RED][i]
    arena_lot.append(part("CourtFloor", (x, 0.15, z), (68, 0.5, 74), rgb(50, 53, 63), "Slate"))
    arena_lot.append(part("HalfWay", (x, 0.45, z), (66, 0.1, 0.6), tint, "SmoothPlastic", CanCollide=False))
    arena_lot.append(disc("CourtCircle", x, z, 0.46, 8, 0.1, tint, "SmoothPlastic", CanCollide=False))
    arena_lot.append(disc("CourtCircleIn", x, z, 0.48, 7.3, 0.1, rgb(50, 53, 63), CanCollide=False))
    for wx, wz, w, d in [(x, z - 37, 69, 1), (x, z + 37, 69, 1), (x - 34, z, 1, 74), (x + 34, z, 1, 74)]:
        arena_lot += [part("CourtWall", (wx, 25, wz), (w, 50, d), STEEL, Transparency=0.86),
                      part("CourtEdge", (wx, 0.8, wz), (w + 0.3, 1.2, d + 0.3), tint, "SmoothPlastic")]
    court = Spot(arena_lot, x, z)
    for n in range(4):  # worn slabs, and a ring of marks round the middle
        court.add("Slab", 0, 0.41, -27 + n * 18, 66, 0.05, 0.25, rgb(40, 43, 52))
        court.add("Slab", -24 + n * 16, 0.41, 0, 0.25, 0.05, 72, rgb(40, 43, 52))
    for n in range(8):
        mark = Spot(arena_lot, x, z, n * 45)
        mark.add("CourtMark", 0, 0.47, 9.6, 0.5, 0.06, 2.4, tint)
    for end in (-1, 1):  # where each team starts
        court.post("TeamPad", 0, end * 28, 0.42, 0.06, 5, tint)
        court.post("TeamPadIn", 0, end * 28, 0.44, 0.06, 4.4, rgb(50, 53, 63), "Slate")
        court.add("TeamMark", 0, 0.5, end * 28, 2.2, 0.06, 2.2, tint, turn=45)
    for dx, dz in [(-18, -12), (18, 12), (18, -12), (-18, 12)]:
        stone = cover_block(x + dx, z + dz, 7, 4, STONE, "Slate")
        stone.add("CoverFoot", 0, 0.8, 0, 7.8, 0.8, 4.8, SLATE, "Slate")
        stone.add("CoverCap", 0, 5.7, 0, 7.6, 0.5, 4.6, ASH, "Slate")
        stone.add("CoverStripe", 0, 4.4, 0, 7.1, 0.4, 4.1, tint)
        for side in (-2.4, 2.4):
            stone.add("CoverSpike", side, 6.4, 0, 0.9, 0.9, 0.9, STONE, "Slate", rot=tilt(45))
    # Pillars at the outside corners, with banners in the court's color
    for dx in (-35.6, 35.6):
        for dz in (-38, 38):
            court.add("CourtPillar", dx, 8, dz, 2, 16, 2, STONE, "Slate", solid=True)
            court.add("PillarCap", dx, 16.4, dz, 2.8, 0.8, 2.8, ASH, "Slate")
            court.add("PillarSpike", dx, 17.6, dz, 1.2, 1.8, 1.2, SLATE, "Slate")
            if dz > 0:
                banner(arena_lot, x + dx, 15, z + dz + 1.3, 0, 1.8, 6, tint)
    # Stands facing the court, with a few people's things left on the seats
    for row in range(4):
        court.add("Stand", 0, 0.9 + row * 0.8, 41.4 + row * 2.4, 52, 1.6 + row * 1.6, 2.4, rgb(62, 64, 74), "Concrete", solid=True)
        court.add("Seat", 0, 1.9 + row * 1.6, 41.2 + row * 2.4, 51, 0.3, 1.4, WOOD, "Wood")
    court.add("StandRail", 0, 9.4, 50, 52, 0.3, 0.3, DARK, "Metal")
    for n in range(7):
        court.add("StandPost", -25.8 + n * 8.6, 8, 50, 0.3, 3, 0.3, DARK, "Metal")
    for n in range(5):
        row = n % 4
        court.add("Cushion", -20 + n * 9.6, 2.2 + row * 1.6, 41.2 + row * 2.4, 1.6, 0.3, 1.2, [tint, SLATE, UMBER][n % 3], "Fabric")
# The entrance: a stone arch with two champions, and ticket booths beside it
for side in (-1, 1):
    x = side * 38
    arena_lot += [part("ArenaTower", (x, 13, -221), (6, 26, 6), BRICK, "Brick"), part("ArenaBand", (x, 17, -221), (6.8, 1, 6.8), STONE, "Slate")]
    arena_lot += spire(x, -221, 26, 6) + gargoyle(x, 26, -217.8, 1)
    for dx in (-3, 3):
        arena_lot.append(part("ArenaPier", (x + dx, 9, -217.8), (1.2, 18, 1.2), STONE, "Slate", CanCollide=False))
    banner(arena_lot, x, 15.6, -217.6, 0, 3, 8, PURPLE)
    statue(arena_lot, side * 28, -218, 0, 0.2, ASH, sitting=False, height=3)
    arena_lot.append(part("StatueOrb", (side * 28, 13.6, -217.4), (1.5, 1.5, 1.5), rgb(120, 104, 170), "Neon", "Ball", CanCollide=False,
                          CastShadow=False, children=[light(PURPLE, 22, 0.7)]))
    booth = Spot(arena_lot, side * 54, -219)
    booth.add("Booth", 0, 2, 0, 9, 3.6, 5, WOOD, "WoodPlanks", solid=True)
    booth.add("BoothBack", 0, 6, -2.2, 9, 4.6, 0.4, WOOD, "WoodPlanks", solid=True)
    booth.add("BoothRoof", 0, 8.6, 0.3, 10.4, 0.6, 6.4, SLATE, "Slate", solid=True)
    booth.add("BoothSign", 0, 7.6, 3, 7, 1.2, 0.3, DARK, "Wood")
    booth.add("Till", 2, 4.4, 0.8, 1.4, 1.1, 1.2, IRON, "Metal")
    for dx in (-4.2, 4.2):
        booth.add("BoothPost", dx, 6, 2.2, 0.4, 4.8, 0.4, DARK, "Metal")
arena_lot += street_sign("south", 0, 22, -221, 68, 7, "Aura Arena")
arena_lot += street_sign("south", 0, 16.4, -221, 56, 2.6, "1v1   2v2   3v3   Win Cash")

# Leaderboards beside the path. The server fills in the names.
boards = []
for name, title, x, tint in [("AuraBoard", "Most Aura", -14, PURPLE), ("CashBoard", "Most Cash Won", 14, AMBER),
                             ("TimeBoard", "Most Time Played", -31, STEEL), ("RobuxBoard", "Top Robux", 31, GREEN)]:
    def text(label, value, top, height, color, align="Center", size=None):
        props = {"BackgroundTransparency": 1, "Position": udim2(0.04, top), "Size": udim2(0.92, height), "Text": value,
                 "TextColor3": color, "TextXAlignment": align, "TextYAlignment": "Top",
                 "FontFace": {"Font": {"family": SIGN_FONT if not size else "rbxasset://fonts/families/GothamSSm.json",
                                       "weight": "Regular" if not size else "Bold", "style": "Normal"}}}
        props.update({"TextSize": size} if size else {"TextScaled": True})
        return {"name": label, "className": "TextLabel", "properties": props}
    gui = {"name": "Board", "className": "SurfaceGui", "properties": {
        "Face": "Back", "SizingMode": "PixelsPerStud", "PixelsPerStud": 30, "LightInfluence": 0, "Brightness": 0.8},
        "children": [text("Title", title, 0.02, 0.12, PALE), text("List", "Loading...", 0.17, 0.8, PALE, "Left", 27)]}
    boards.append(part(name, (x, 8, -31), (15, 13, 0.6), rgb(24, 20, 38), children=[gui]))
    ground += [part("BoardTrim", (x, 8, -31.1), (15.8, 13.8, 0.4), tint, "SmoothPlastic"),
               part("BoardPost", (x - 5, 0.8, -31.1), (1, 1.6, 0.6), DARK, "Metal"), part("BoardPost", (x + 5, 0.8, -31.1), (1, 1.6, 0.6), DARK, "Metal")]

zones = [zone("Strength", SX, 0, 60, 50), zone("Aura", AX, 0, 25, 25)]
zones += [zone(f"Arena{i + 1}", ARX, -48 * i, 28, 28) for i in range(4)]
zones.append(zone("Brawl", BX, BZ, BW - 2, BD - 2, 60))
zones += [zone("Stamina", x, z, w, d) for x, z, w, d in rims]

model = {"className": "Folder", "children": [
    folder("Ground", ground), folder("Streets", streets), folder("City", city), folder("IronGym", gym),
    folder("Equipment", equipment), folder("Weights", weights), folder("Coach", coach), folder("StaminaTrack", track), folder("AuraTemple", aura), folder("Trees", trees), folder("OpenLots", lots),
    folder("Arenas", arenas), folder("Gates", gates), folder("BotBattle", brawl), folder("Cover", cover),
    folder("AuraArena", arena_lot), folder("Boards", boards),
    folder("Zones", zones)]}
out = Path(__file__).resolve().parent.parent / "map" / "Map.model.json"
out.write_text(json.dumps(model, separators=(",", ":")) + "\n")


def count(node):
    return ("Size" in node.get("properties", {}) and "CFrame" in node["properties"]) + sum(map(count, node["children"] if "children" in node else []))


print(f"Wrote {out.name}: {count(model)} parts")
