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
            "Text": value, "TextScaled": True, "TextColor3": tint, "TextStrokeTransparency": 0.3,
            "FontFace": {"Font": {"family": "rbxasset://fonts/families/GothamSSm.json", "weight": "Bold", "style": "Normal"}}}}
    gui = {"name": "Sign", "className": "BillboardGui", "properties": {
        "Size": udim2(30, 7), "MaxDistance": 400, "LightInfluence": 0},
        "children": [text("Title", title, 0, 0.6, color), text("Subtitle", subtitle, 0.6, 0.4, [1, 1, 1])]}
    return part("SignAnchor", (x, y, z), (1, 1, 1), color, Transparency=1, CanCollide=False, CanQuery=False, children=[gui])


def zone(name, x, z, width, depth):
    return part(name, (x, 10, z), (width, 22, depth), [1, 1, 1], Transparency=1,
                CanCollide=False, CanQuery=False, CanTouch=False)


RED, GREEN, PURPLE = rgb(240, 80, 75), rgb(60, 200, 110), rgb(170, 110, 255)
STONE, DARK, WOOD = rgb(205, 205, 212), rgb(55, 58, 72), rgb(120, 82, 52)

PINK, CYAN, GOLD = rgb(255, 70, 160), rgb(60, 225, 235), rgb(255, 200, 70)
CREAM, TEAL, MUSTARD = rgb(240, 225, 190), rgb(45, 135, 140), rgb(214, 158, 52)
BRICK, BROWN, NAVY = rgb(158, 72, 56), rgb(112, 70, 56), rgb(48, 56, 92)
ASPHALT, WALK = rgb(58, 58, 68), rgb(150, 145, 150)
TURNED = [0, 0, 1, 0, 1, 0, -1, 0, 0]  # a quarter turn, for wheels
RETRO_FONT = "rbxasset://fonts/families/PressStart2P.json"
rng = random.Random(7)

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


def neon_sign(side, x, y, z, width, height, text, color):
    """A dark board with glowing retro lettering. x, z is the board's centre."""
    face, _, dz = SIDES[side]
    size = (width, height, 0.6) if dz else (0.6, height, width)
    trim = (width + 0.8, height + 0.8, 0.4) if dz else (0.4, height + 0.8, width + 0.8)
    gui = {"name": "Lettering", "className": "SurfaceGui", "properties": {
        "Face": face, "SizingMode": "PixelsPerStud", "PixelsPerStud": 30, "LightInfluence": 0, "Brightness": 2},
        "children": [{"name": "Text", "className": "TextLabel", "properties": {
            "BackgroundTransparency": 1, "Position": udim2(0.04, 0.14), "Size": udim2(0.92, 0.72), "Text": text,
            "TextScaled": True, "TextColor3": color,
            "FontFace": {"Font": {"family": RETRO_FONT, "weight": "Regular", "style": "Normal"}}}}]}
    return [part("SignTrim", (x, y, z), trim, color, "Neon"),
            part("SignBoard", (x, y, z), size, rgb(24, 20, 38), children=[gui])]


def building(x, z, w, d, h, color, sides, sign_text=None, accent=PINK, material="Brick", roof=None, pitch=8, shop=True):
    """A city building. Windows go on `sides`; the first one is the shop front."""
    parts = [part("Walls", (x, h / 2, z), (w, h, d), color, material),
             part("Cornice", (x, h + 0.6, z), (w + 1.6, 1.2, d + 1.6), CREAM, "Concrete")]
    for side in sides:
        length = w if SIDES[side][2] else d
        columns = max(1, int((length - 3) // pitch))
        for floor in range(max(0, int((h - 11.5) // 9))):
            for c in range(columns):
                px, pz, sx, sz = on_side(side, x, z, w, d, (c - (columns - 1) / 2) * pitch, 0.1, pitch / 2, 0.4)
                glow = rng.random()
                tint = rgb(255, 214, 130) if glow < 0.4 else CYAN if glow < 0.45 else PINK if glow < 0.5 else rgb(46, 54, 84)
                parts.append(part("Window", (px, 17 + floor * 9, pz), (sx, 5, sz), tint, "Neon" if glow < 0.5 else "Glass",
                                  CanCollide=False, CastShadow=False))
    front = sides[0]
    length = w if SIDES[front][2] else d
    if not shop:
        return parts
    for along, width, y, tall, tint, mat in [(0, 4.5, 4, 8, rgb(60, 38, 34), "Wood"),
                                             (-length / 4 - 1, length / 2 - 6, 4.6, 5.6, rgb(255, 224, 160), "Neon"),
                                             (length / 4 + 1, length / 2 - 6, 4.6, 5.6, rgb(255, 224, 160), "Neon")]:
        px, pz, sx, sz = on_side(front, x, z, w, d, along, 0.1, width, 0.4)
        parts.append(part("ShopFront", (px, y, pz), (sx, tall, sz), tint, mat, CanCollide=False, CastShadow=False))
    stripes = max(4, int(length // 3))
    for i in range(stripes):
        px, pz, sx, sz = on_side(front, x, z, w, d, (i + 0.5) * length / stripes - length / 2, 1.6, length / stripes, 3.2)
        parts.append(part("Awning", (px, 8.8, pz), (sx, 0.5, sz), accent if i % 2 else CREAM, "Fabric", CanCollide=False))
    if sign_text:
        px, pz, _, _ = on_side(front, x, z, w, d, 0, 0.7, 1, 1)
        parts += neon_sign(front, px, 11.4, pz, min(length - 4, 30), 3.6, sign_text, accent)
    if roof == "tower":
        for dx in (-2.5, 2.5):
            for dz in (-2.5, 2.5):
                parts.append(part("TowerLeg", (x + dx, h + 4, z + dz), (0.6, 6, 0.6), DARK, "Metal"))
        parts += [column("WaterTank", x, z, h + 7, 8, 4.5, WOOD, "WoodPlanks"), column("TankLid", x, z, h + 15, 1, 5, DARK, "Metal")]
    elif roof == "vents":
        parts += [part("Vent", (x - w / 5, h + 2.7, z), (5, 3, 5), STONE, "Metal"), part("Vent", (x + w / 5, h + 2.2, z + 2), (4, 2, 6), STONE, "Metal")]
    return parts


def lamp(x, z, tint=rgb(255, 205, 130)):
    return [column("LampBase", x, z, 0, 1.4, 0.9, DARK, "Metal"), column("LampPost", x, z, 0, 14, 0.3, DARK, "Metal"),
            part("LampArm", (x, 14, z), (5, 0.4, 0.4), DARK, "Metal", CanCollide=False),
            part("Bulb", (x - 2.3, 13, z), (1.6, 1.6, 1.6), tint, "Neon", "Ball", CanCollide=False, children=[light(tint, 26)]),
            part("Bulb", (x + 2.3, 13, z), (1.6, 1.6, 1.6), tint, "Neon", "Ball", CanCollide=False)]


def car(x, z, color, along_x=False):
    """A boxy old sedan with tail fins and whitewall tyres."""
    def put(name, dx, y, dz, sx, sy, sz, tint, mat="SmoothPlastic", shape="Block"):
        px, pz = (x + dz, z + dx) if along_x else (x + dx, z + dz)
        if shape == "Cylinder":
            return part(name, (px, y, pz), (sx, sy, sz), tint, mat, shape, TURNED if along_x else FLAT)
        return part(name, (px, y, pz), (sz, sy, sx) if along_x else (sx, sy, sz), tint, mat)
    parts = [put("Body", 0, 2.1, 0, 6.4, 1.8, 16, color), put("Trim", 0, 1.8, 0, 6.6, 0.3, 16.2, STONE, "Metal"),
             put("Cabin", 0, 3.9, 0.6, 5.4, 1.9, 7, rgb(40, 50, 70), "Glass"), put("Roof", 0, 5, 0.6, 5.7, 0.4, 7.2, CREAM)]
    for dx in (-2.8, 2.8):
        parts += [put("Fin", dx, 3.3, 6.3, 0.5, 1, 3.4, color), put("TailLight", dx, 3, 8.1, 0.6, 0.6, 0.3, rgb(255, 50, 50), "Neon"),
                  put("HeadLight", dx * 0.8, 2.3, -8.1, 1, 1, 0.3, rgb(255, 240, 200), "Neon")]
        for dz in (-4.8, 4.8):
            side = 1 if dx > 0 else -1
            parts += [put("Tyre", dx, 1.3, dz, 1, 2.6, 2.6, rgb(28, 28, 32), shape="Cylinder"),
                      put("Whitewall", dx + side * 0.1, 1.3, dz, 1, 1.7, 1.7, CREAM, shape="Cylinder")]
    return parts


def road(x, z, w, d):
    parts = [part("Road", (x, -0.4, z), (w, 1, d), ASPHALT, "Asphalt")]
    along_x = w > d
    length = max(w, d)
    for i in range(int(length // 12)):
        offset = (i + 0.5) * 12 - (length // 12) * 6
        pos = (x + offset, 0.12, z) if along_x else (x, 0.12, z + offset)
        parts.append(part("Dash", pos, (6, 0.1, 0.5) if along_x else (0.5, 0.1, 6), GOLD, CanCollide=False))
    return parts


HALF = 360
ground = [part("Pavement", (0, -4, 0), (HALF * 2, 8, HALF * 2), WALK, "Pavement")]
for i, (x, z, w, d) in enumerate([(0, -HALF, HALF * 2, 4), (0, HALF, HALF * 2, 4), (-HALF, 0, 4, HALF * 2), (HALF, 0, 4, HALF * 2)]):
    ground.append(part(f"Border{i}", (x, 60, z), (w, 120, d), [1, 1, 1], Transparency=1))
ground += [part("PathWest", (-36, 0.02, 0), (40, 0.3, 12), rgb(178, 98, 76), "Brick"),
           part("PathEast", (38, 0.02, 0), (44, 0.3, 12), rgb(178, 98, 76), "Brick"),
           part("PathNorth", (0, 0.02, -38), (12, 0.3, 44), rgb(178, 98, 76), "Brick"),
           part("PlazaTrim", (0, 0.05, 0), (38, 0.5, 38), PINK, "Neon")]
for i in range(9):
    for j in range(9):
        ground.append(part("Tile", ((i - 4) * 4, 0.12, (j - 4) * 4), (4, 0.6, 4), CREAM if (i + j) % 2 else rgb(34, 34, 44)))
ground.append(part("Spawn", (0, 0.5, 0), (10, 0.4, 10), CYAN, "Neon", cls="SpawnLocation", Neutral=True, Duration=0, Transparency=0.4))

CROSS_X, CROSS_Z = (-138, 138), (-200, 62, 200)
streets = []
for x in CROSS_X:
    streets += road(x, 0, 24, 672)
for z in CROSS_Z:
    streets += road(0, z, 672, 24)
    for x in CROSS_X:
        streets.append(part("Junction", (x, -0.3, z), (24, 1, 24), ASPHALT, "Asphalt"))
for a in (-290, -215, -60, 60, 215, 290):
    streets += lamp(a, -184) + lamp(a, 184)
for x in (-122, 122):
    for z in (-300, -240, 130, 240, 300):
        streets += lamp(x, z)
for x in (-300, -220, 220, 300):
    streets += lamp(x, 46)
for x in (-24, 24):
    for i in range(6):
        streets.append(part("Crosswalk", (x, 0.13, 52 + i * 4), (8, 0.1, 2), CREAM, CanCollide=False))
for x in range(-110, 111, 44):
    streets += lamp(x, 46)
for x in (-122, 122):
    for z in (-140, -95, -50, 36):
        streets += lamp(x, z)
for x, z in [(-26, -24), (26, -24), (-26, 24), (26, 24)]:
    streets += lamp(x, z, PINK)
for x, z, tint, along_x in [(-70, 55, TEAL, True), (-2, 69, BRICK, True), (62, 55, MUSTARD, True), (104, 69, rgb(235, 140, 160), True),
                            (-145, -60, CREAM, False), (-131, 10, NAVY, False), (145, -20, TEAL, False), (131, -110, BRICK, False),
                            (-240, 55, MUSTARD, True), (250, 69, NAVY, True), (-70, -207, RED, True), (80, -193, CREAM, True),
                            (-90, 193, TEAL, True), (60, 207, MUSTARD, True), (-145, 280, PINK, False), (131, -290, TEAL, False)]:
    streets += car(x, z, tint, along_x)
for x, z in [(-48, 45), (48, 45), (-122, -20), (122, -20)]:
    streets += [column("Hydrant", x, z, 0, 2.4, 0.7, RED), part("HydrantCap", (x, 2.5, z), (1.3, 1.3, 1.3), RED, shape="Ball")]
for x in (-60, 60):
    streets += [part("PhoneBooth", (x, 4.4, 43), (3.6, 8.8, 3.6), rgb(150, 200, 220), "Glass", Transparency=0.45),
                part("BoothTop", (x, 9.2, 43), (4.2, 1, 4.2), RED), part("Phone", (x, 4.8, 44), (1, 1.8, 0.8), DARK)]

# Shops across the street, facing the spawn plaza, with a taller skyline behind them
city = []
shops = [("DINER", CYAN, TEAL, 20), ("RECORDS", PINK, BRICK, 30), ("ARCADE", CYAN, NAVY, 26), ("CINEMA", GOLD, BROWN, 38),
         ("PIZZA", RED, CREAM, 22), ("VIDEO", PINK, MUSTARD, 32), ("BARBER", CYAN, BRICK, 24)]
for i, (name, accent, tint, h) in enumerate(shops):
    if i in (0, 6):
        continue  # the side streets run through here
    x = (i - 3) * 44
    city += building(x, 104, 42, 38, h, tint, ["north"], name, accent, roof="vents" if i % 2 else None)
    city += building(x + 6, 154, 42, 44, 62 + (i * 29) % 45, [BROWN, NAVY, BRICK, TEAL][i % 4], ["north", "south"], roof="tower" if i % 3 == 1 else None)
# A giant record above the record shop
for radius, tint, mat in [(8, rgb(22, 22, 28), "SmoothPlastic"), (3, PINK, "Neon"), (0.8, CREAM, "SmoothPlastic")]:
    city.append(part("Vinyl", (-88, 38, 90 - (8 - radius) * 0.05), (1, radius * 2, radius * 2), tint, mat, "Cylinder", TURNED))
for i, x in ((0, -190), (6, 190)):
    name, accent, tint, h = shops[i]
    city += building(x, 104, 56, 38, h, tint, ["north"], name, accent, roof="vents")
# City blocks around the training areas
for i, z in enumerate((-134, -91, -48, -5)):
    for x, side, back in ((-168, "east", "west"), (168, "west", "east")):
        n = i + (3 if x > 0 else 0)
        city += building(x, z, 24, 41, 40 + (n * 23) % 42, [BRICK, TEAL, BROWN, MUSTARD, NAVY][n % 5], [side, back],
                         accent=[PINK, CYAN, GOLD][n % 3], roof="tower" if n % 3 == 0 else "vents")
for i in range(1, 6):
    city += building((i - 3) * 44, -168, 42, 22, 46 + (i * 31) % 44, [NAVY, BRICK, MUSTARD, BROWN][i % 4], ["south", "north"],
                     accent=[CYAN, PINK][i % 2], roof="tower" if i % 3 == 0 else None)
# Corner blocks, with shops facing the outer streets
corners = [("MOTEL", CYAN), ("BOWLING", PINK), ("TOYS", GOLD), ("DONUTS", PINK), ("RADIO SHOP", CYAN), ("SKATES", GOLD), ("COMICS", RED), ("KARAOKE", PINK)]
for i, (name, accent) in enumerate(corners):
    x = (-1 if i % 4 < 2 else 1) * (184 if i % 2 else 266)
    z, side = (-242, "south") if i < 4 else (242, "north")
    city += building(x, z, 62, 44, 28 + (i * 17) % 30, [TEAL, BRICK, MUSTARD, NAVY, BROWN][i % 5], [side], name, accent,
                     roof="tower" if i % 3 == 0 else "vents")
# The far skyline
for i in range(9):
    a, h = (i - 4) * 78, 70 + (i * 37) % 60
    tint = [NAVY, BROWN, TEAL, BRICK][i % 4]
    for x, z, w, d, side in [(a, -346, 76, 24, "south"), (a, 346, 76, 24, "north"), (-346, a, 24, 76, "east"), (346, a, 24, 76, "west")]:
        if abs(a) > 300 and side in ("east", "west"):
            continue  # the north and south rows already fill the corners
        city += building(x, z, w, d, h, tint, [side], pitch=14, shop=False, roof="tower" if i % 4 == 1 else None)

# Open lots, saved for new ideas
lots = []
for name, x, z, w, d in [("NorthLot", 0, -272, 220, 100), ("SouthLot", 0, 272, 220, 100),
                         ("WestLot", -256, -68, 130, 210), ("EastLot", 256, -68, 130, 210)]:
    items = [part("Ground", (x, 0.05, z), (w, 0.4, d), rgb(104, 100, 112), "Concrete")]
    for px, pz, sx, sz in [(x, z - d / 2, w, 0.6), (x, z + d / 2, w, 0.6), (x - w / 2, z, 0.6, d), (x + w / 2, z, 0.6, d)]:
        items.append(part("Outline", (px, 0.3, pz), (sx, 0.3, sz), GOLD, "Neon", CanCollide=False))
    side = "south" if z < -200 else "north" if z > 200 else "east" if x < 0 else "west"
    _, dx, dz = SIDES[side]
    bx, bz = x - dx * (w / 2 - 8), z - dz * (d / 2 - 8)
    for offset in (-14, 14):
        items.append(part("BillboardPost", (bx + offset * abs(dz), 7, bz + offset * abs(dx)), (1.4, 14, 1.4), DARK, "Metal"))
    items += neon_sign(side, bx, 19, bz, 40, 11, "COMING SOON", GOLD)
    lots.append(folder(name, items))

# Blocks beside the running street
for x, side in ((-98, "east"), (98, "west")):
    city += building(x, -58, 36, 40, 34, BRICK if x < 0 else NAVY, ["south", side], "HOTEL" if x < 0 else "RADIO", GOLD if x < 0 else CYAN, roof="tower")
    city += building(x, -118, 36, 56, 48, TEAL if x < 0 else BROWN, [side], roof="vents")

# Strength Yard (west): an outdoor street gym
SX = -86
strength = [part("Floor", (SX, 0.1, 0), (60, 0.6, 50), DARK, "Rubber")]
for x, z, w, d in [(SX, -25, 61, 1), (SX, 25, 61, 1)]:
    strength.append(part("Edge", (x, 0.8, z), (w, 1.6, d), RED, "Neon"))
strength.append(part("BrickWall", (SX - 31, 8, 0), (2, 16, 52), BRICK, "Brick"))
strength += neon_sign("east", SX - 29.6, 11, 0, 40, 6, "IRON GYM", RED)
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

# Stamina Track (north): a street that loops around a downtown block
TZ, OX, OZ, LANE = -105, 140, 90, 16
rims = [(0, TZ - OZ / 2 + LANE / 2, OX, LANE), (0, TZ + OZ / 2 - LANE / 2, OX, LANE),
        (-OX / 2 + LANE / 2, TZ, LANE, OZ - 2 * LANE), (OX / 2 - LANE / 2, TZ, LANE, OZ - 2 * LANE)]
track = [part("Lane", (x, -0.15, z), (w, 0.8, d), ASPHALT, "Asphalt") for x, z, w, d in rims]
for inset, tint, mat in ((0.5, GREEN, "Neon"), (LANE / 2, GOLD, "SmoothPlastic"), (LANE - 0.5, GREEN, "Neon")):
    w, d = OX - 2 * inset, OZ - 2 * inset
    for x, z, sx, sz in [(0, TZ - d / 2, w, 0.4), (0, TZ + d / 2, w, 0.4), (-w / 2, TZ, 0.4, d), (w / 2, TZ, 0.4, d)]:
        track.append(part("Line", (x, 0.25, z), (sx, 0.3, sz), tint, mat, CanCollide=False))
track.append(part("Kerb", (0, 0.2, TZ), (OX - 2 * LANE - 1, 0.6, OZ - 2 * LANE - 1), WALK, "Pavement"))
track += building(-35, TZ, 32, 44, 24, CREAM, ["south", "west", "north"], "MILKSHAKES", PINK, roof="vents")
track += building(0, TZ, 34, 44, 52, BRICK, ["south", "north"], "GRAND THEATRE", GOLD, roof="tower")
track += building(35, TZ, 32, 44, 30, TEAL, ["south", "east", "north"], "ROLLER DISCO", CYAN, roof="vents")
track += neon_sign("south", 0, 42, TZ + 23, 30, 8, "DOWNTOWN", PINK)
for x in (-9, 9):
    track.append(part("ArchPost", (x, 7, TZ + OZ / 2 + 1), (1.5, 14, 1.5), GREEN, "Neon"))
track += neon_sign("south", 0, 15.5, TZ + OZ / 2 + 1, 20, 3, "RUN THE BLOCK", GREEN)
track.append(sign(0, 24, TZ + OZ / 2, "STAMINA TRACK", "Keep running to train", GREEN))

# Aura Temple (east): a neon plaza in front of a retro sunset
AX = 86
aura = [disc("Base", AX, 0, 0.6, 26, 1, NAVY, "Concrete"), disc("Step", AX, 0, 1.2, 22, 1, rgb(38, 34, 58), "Concrete"),
        disc("Glow", AX, 0, 1.35, 14, 1, PURPLE, "Neon"), disc("Inner", AX, 0, 1.45, 12.5, 1, rgb(60, 45, 95), "Marble"),
        disc("Ring", AX, 0, 1.5, 7, 1, PINK, "Neon"), disc("Middle", AX, 0, 1.55, 6.2, 1, rgb(60, 45, 95), "Marble")]
for i in range(8):
    a = math.radians(22.5 + 45 * i)
    x, z = AX + 19 * math.cos(a), 19 * math.sin(a)
    tint = PINK if i % 2 else CYAN
    aura += [column("Pillar", x, z, 1.2, 13, 1.1, rgb(38, 34, 58), "Metal"),
             part("Orb", (x, 15.4, z), (2.6, 2.6, 2.6), tint, "Neon", "Ball", children=[light(tint, 18)])]
    for y in (3, 7.5, 12):
        aura.append(column("Tube", x, z, y, 0.6, 1.3, tint, "Neon"))
for i in range(9):
    y = -16 + 4 * i
    width = round(2 * math.sqrt(18 ** 2 - y ** 2), 2)
    mix = i / 8
    aura.append(part("Sunset", (AX + 33, 20 + y, 0), (1, 1.6 + 0.28 * i, width), rgb(255, 60 + 150 * mix, 150 - 70 * mix), "Neon"))
aura.append(sign(AX, 23, 0, "AURA PLAZA", "Meditate here for 2x aura", PURPLE))

# Street trees in planters
trees = []
for x, z in [(-48, -30), (48, -30), (-44, 32), (44, 32), (-20, 44), (20, 44), (-100, 36), (100, 36)]:
    trees += [part("Planter", (x, 0.8, z), (5, 1.6, 5), BROWN, "Brick"), column("Trunk", x, z, 1, 8, 0.6, WOOD, "Wood"),
              part("Leaves", (x, 11, z), (8, 8, 8), rgb(70, 140, 80), "Grass", "Ball")]

zones = [zone("Strength", SX, 0, 60, 50), zone("Aura", AX, 0, 25, 25)]
zones += [zone("Stamina", x, z, w, d) for x, z, w, d in rims]

model = {"className": "Folder", "children": [
    folder("Ground", ground), folder("Streets", streets), folder("City", city), folder("StrengthYard", strength),
    folder("Bags", bags), folder("StaminaTrack", track), folder("AuraTemple", aura), folder("Trees", trees), folder("OpenLots", lots),
    folder("Zones", zones)]}
out = Path(__file__).resolve().parent.parent / "map" / "Map.model.json"
out.write_text(json.dumps(model, separators=(",", ":")) + "\n")


def count(node):
    return ("Size" in node.get("properties", {}) and "CFrame" in node["properties"]) + sum(map(count, node["children"] if "children" in node else []))


print(f"Wrote {out.name}: {count(model)} parts")
