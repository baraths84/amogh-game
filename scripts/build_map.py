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
        for floor in range(max(0, int((h - 11.5) // 9))):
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
track.append(sign(0, 24, TZ + OZ / 2, "STAMINA TRACK", "Dodge the robots for 3x", GREEN))

# Aura Temple (east): a neon plaza in front of a retro sunset
AX = 86
aura = [disc("Base", AX, 0, 0.6, 26, 1, NAVY, "Concrete"), disc("Step", AX, 0, 1.2, 22, 1, rgb(38, 34, 58), "Concrete"),
        disc("Glow", AX, 0, 1.35, 14, 1, PURPLE, "SmoothPlastic"), disc("Inner", AX, 0, 1.45, 12.5, 1, rgb(60, 45, 95), "Marble"),
        disc("Ring", AX, 0, 1.5, 7, 1, BLOOD, "SmoothPlastic"), disc("Middle", AX, 0, 1.55, 6.2, 1, rgb(60, 45, 95), "Marble")]
for i in range(8):
    a = math.radians(22.5 + 45 * i)
    x, z = AX + 19 * math.cos(a), 19 * math.sin(a)
    aura += [column("Pillar", x, z, 1.2, 13, 1.1, STONE, "Slate"), part("PillarCap", (x, 14.5, z), (3.2, 0.9, 3.2), STONE, "Slate"),
             column("PillarBase", x, z, 1.2, 1.2, 1.7, STONE, "Slate")]
    if i % 4 == 0:
        aura.append(part("Lantern", (x, 15.8, z), (1.3, 1.8, 1.3), rgb(120, 104, 170), "Neon", children=[light(PURPLE, 26, 0.8)]))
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
arenas.append(folder("Arena1", items))

items = arena(2, -48, "LAVA FORGE", 4, rgb(50, 42, 44), LAVA, rgb(35, 30, 34))
for i, x, z in around(10, 18, -48):
    h = 6 + (i * 7) % 9
    items += [part("Basalt", (x, h / 2, z), (4, h, 4), rgb(45, 38, 42), "Basalt", rot=yaw(i * 31)),
              part("Ember", (x, h + 0.2, z), (2.6, 0.5, 2.6), LAVA, "SmoothPlastic", rot=yaw(i * 31))]
for i in range(6):
    items.append(part("Crack", (ARX, 1.1, -48), (24, 0.2, 0.5), LAVA, "SmoothPlastic", rot=yaw(i * 30), CanCollide=False))
arenas.append(folder("Arena2", items))

items = arena(3, -96, "ICE TEMPLE", 5, rgb(94, 108, 120), ICE, rgb(70, 86, 100))
for i, x, z in around(12, 18, -96):
    h = 7 + (i * 5) % 12
    items += [part("Crystal", (x, h / 2, z), (2.6, h, 2.6), ICE, "Glass", rot=yaw(i * 25), Transparency=0.25),
              part("CrystalTip", (x, h + 0.8, z), (1.4, 1.6, 1.4), [1, 1, 1], "SmoothPlastic", rot=yaw(i * 25 + 45))]
arenas.append(folder("Arena3", items))

items = arena(4, -144, "COSMIC VOID", 7, rgb(22, 18, 40), COSMIC, rgb(16, 12, 32))
for i, x, z in around(5, 17, -144, 10):
    tint = [BLOOD, STEEL, AMBER, PURPLE, GREEN][i]
    y, r = 6 + (i * 5) % 9, 3 + i % 3
    items += [part("Planet", (x, y, z), (r, r, r), tint, "SmoothPlastic", "Ball", CanCollide=False),
              disc("PlanetRing", x, z, y + 0.1, r, 0.2, ASH, "SmoothPlastic", Transparency=0.5, CanCollide=False)]
for i in range(16):
    a, rad = rng.uniform(0, math.tau), rng.uniform(4, 19)
    items.append(part("Star", (round(ARX + rad * math.cos(a), 2), round(rng.uniform(7, 22), 2), round(-144 + rad * math.sin(a), 2)),
                      (0.5, 0.5, 0.5), [1, 1, 1], "SmoothPlastic", "Ball", CanCollide=False, CastShadow=False))
arenas.append(folder("Arena4", items))

# Bot Battle (west lot)
BX, BZ, BW, BD = -256, -60, 124, 180
brawl = [part("Floor", (BX, 0.1, BZ), (BW, 0.6, BD), rgb(56, 58, 66), "Slate")]
for x, z, w, d in [(BX, BZ - BD / 2, BW, 1), (BX - BW / 2, BZ, 1, BD), (BX + BW / 2, BZ, 1, BD),
                   (BX - 38, BZ + BD / 2, 48, 1), (BX + 38, BZ + BD / 2, 48, 1)]:
    brawl += [part("Wall", (x, 3, z), (w, 6, d), DARK, "Metal"), part("WallGlow", (x, 6.2, z), (w + 0.4, 0.5, d + 0.4), RED, "SmoothPlastic")]
for x in (BX - 14, BX + 14):
    brawl.append(part("GatePost", (x, 9, BZ + BD / 2), (2, 18, 2), RED, "SmoothPlastic"))
brawl += street_sign("south", BX, 18, BZ + BD / 2, 34, 5, "Bot Battle")
for dx, dz in [(-40, -70), (40, -70), (-40, 20), (40, 20)]:
    brawl += lamp(BX + dx, BZ + dz)
brawl.append(sign(BX, 27, BZ + BD / 2, "BOT BATTLE", "Train all 3 stats at once", RED))
cover = []


def crate(x, z, w, d, tint):
    return part("Cover", (x, 2.6, z), (w, 5.2, d), tint, "Metal")


for dx, dz in [(-38, -58), (30, -60), (0, -32), (-40, -10), (38, -6), (-4, 18), (-36, 44), (34, 42)]:
    cover.append(crate(BX + dx, BZ + dz, 8, 8, SLATE if (dx + dz) % 4 else UMBER))

# Aura Arena (north lot): three courts, so three matches can run at once
arena_lot = [part("Ground", (0, 0.05, -272), (226, 0.4, 104), rgb(60, 62, 72), "Slate")]
for i, x in enumerate((-73, 0, 73)):
    z, tint = -284, [STEEL, UMBER, RED][i]
    arena_lot.append(part("CourtFloor", (x, 0.15, z), (68, 0.5, 74), rgb(50, 53, 63), "SmoothPlastic"))
    arena_lot.append(part("HalfWay", (x, 0.45, z), (66, 0.1, 0.6), tint, "SmoothPlastic", CanCollide=False))
    arena_lot.append(disc("CourtCircle", x, z, 0.46, 8, 0.1, tint, "SmoothPlastic", CanCollide=False))
    arena_lot.append(disc("CourtCircleIn", x, z, 0.48, 7.3, 0.1, rgb(50, 53, 63), CanCollide=False))
    for wx, wz, w, d in [(x, z - 37, 69, 1), (x, z + 37, 69, 1), (x - 34, z, 1, 74), (x + 34, z, 1, 74)]:
        arena_lot += [part("CourtWall", (wx, 25, wz), (w, 50, d), STEEL, Transparency=0.86),
                      part("CourtEdge", (wx, 0.8, wz), (w + 0.3, 1.2, d + 0.3), tint, "SmoothPlastic")]
    for dx, dz in [(-18, -12), (18, 12), (18, -12), (-18, 12)]:
        cover.append(crate(x + dx, z + dz, 7, 4, tint))
for x in (-40, 40):
    arena_lot.append(part("ArenaPost", (x, 10, -221), (2, 20, 2), AMBER, "SmoothPlastic"))
arena_lot += street_sign("south", 0, 20, -221, 82, 9, "Aura Arena")
arena_lot += street_sign("south", 0, 13.5, -221, 70, 2.6, "1v1   2v2   3v3   Win Cash")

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
