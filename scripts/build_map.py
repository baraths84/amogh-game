#!/usr/bin/env python3
"""Writes map/Map.model.json. Ground level is y = 0. Run: python3 scripts/build_map.py"""
import json
import math
import random
from pathlib import Path

from solid import solidify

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


GRASSY = {"MaterialVariant": "AnimeGrass"}  # made in default.project.json


def disc(name, x, z, top, radius, thickness, color, material="SmoothPlastic", **props):
    return part(name, (x, top - thickness / 2, z), (thickness, radius * 2, radius * 2), color, material,
                "Cylinder", UPRIGHT, **props)


def column(name, x, z, bottom, height, radius, color, material="SmoothPlastic", **props):
    return disc(name, x, z, bottom + height, radius, height, color, material, **props)


def folder(name, children):
    return {"name": name, "className": "Folder", "children": children}


def label(x, y, z, title, subtitle, color):
    def text(name, value, top, height, tint):
        return {"name": name, "className": "TextLabel", "properties": {
            "BackgroundTransparency": 0.3, "BackgroundColor3": rgb(24, 20, 38), "BorderSizePixel": 0, "Position": udim2(0, top), "Size": udim2(1, height),
            "Text": value, "TextScaled": True, "TextColor3": tint, "TextStrokeTransparency": 0.5,
            "FontFace": {"Font": {"family": "rbxasset://fonts/families/Kalam.json", "weight": "Bold", "style": "Normal"}}}}
    color = [round(0.55 * c + 0.4, 4) for c in color]  # a paler shade, so it reads easily
    gui = {"name": "Sign", "className": "BillboardGui", "properties": {
        "Size": udim2(22, 5), "MaxDistance": 160, "LightInfluence": 0},
        "children": [text("Title", title, 0, 0.6, color), text("Subtitle", subtitle, 0.6, 0.4, [1, 1, 1])]}
    return part("SignAnchor", (x, y, z), (1, 1, 1), color, Transparency=1, CanCollide=False, CanQuery=False, children=[gui])


def sign(x, y, z, title, subtitle, color, picture, turn=None):
    """A carved board under a little roof, carried by two paper lanterns. Both
    sides can be read, and one looks at the start island. src/client/Signs.luau
    makes it sway."""
    items = []
    turn = math.degrees(math.atan2(x, z)) if turn is None else turn
    here = Spot(items, x, z, turn)
    edge = [round(0.62 * c + 0.12, 4) for c in color]
    glow = [round(0.5 * c + 0.5, 4) for c in color]
    dark = rgb(86, 48, 40)

    def text(name, value, left, top, width, height, tint, thick):
        return {"name": name, "className": "TextLabel", "properties": {
            "BackgroundTransparency": 1, "Position": udim2(left, top), "Size": udim2(width, height), "Text": value, "TextScaled": True, "TextColor3": tint,
            "FontFace": {"Font": {"family": SIGN_FONT, "weight": "Bold", "style": "Normal"}}},
            "children": [{"name": "Ink", "className": "UIStroke", "properties": {"Thickness": thick, "Color": rgb(44, 24, 28)}}]}

    def face(side):
        seal = {"name": "Seal", "className": "Frame", "properties": {
            "Position": udim2(0.035, 0.16), "Size": udim2(0.17, 0.66), "Rotation": -5, "BackgroundColor3": rgb(198, 52, 38), "BorderSizePixel": 0},
            "children": [{"name": "Edge", "className": "UIStroke", "properties": {"Thickness": 5, "Color": rgb(150, 34, 28)}},
                         text("Picture", picture, 0.08, 0.04, 0.84, 0.9, rgb(255, 240, 214), 0)]}
        return {"name": "Lettering" + side, "className": "SurfaceGui", "properties": {
            "Face": side, "SizingMode": "PixelsPerStud", "PixelsPerStud": 30, "LightInfluence": 0, "Brightness": 0.9},
            "children": [seal, text("Title", title, 0.255, 0.08, 0.72, 0.54, rgb(255, 244, 222), 7), text("Subtitle", subtitle, 0.255, 0.62, 0.72, 0.29, glow, 5)]}
    here.add("FloatingBoard", 0, y, 0, 26, 7, 0.9, rgb(150, 92, 62), "Wood", children=[face("Front"), face("Back")])
    for up in (-3.7, 3.7):
        here.add("FloatingRail", 0, y + up, 0, 27.6, 0.8, 1.5, edge, "Wood")
    for side in (-1, 1):
        here.add("FloatingPost", side * 13.3, y, 0, 1, 9, 1.4, dark, "Wood")
        here.add("FloatingCap", side * 13.3, y - 4.7, 0, 1.4, 0.5, 1.8, rgb(255, 214, 130), "Metal")
        here.add("FloatingRoof", side * 7.2, y + 5.7, 0, 15.2, 0.7, 4.4, NAVY, "Slate", rot=tilt(-side * 7, turn))
        here.add("FloatingTip", side * 15.4, y + 5.6, 0, 3, 0.6, 3.6, NAVY, "Slate", rot=tilt(side * 24, turn))
        here.add("FloatingRope", side * 8, y + 9.6, 0, 0.22, 7, 0.22, dark)
        here.add("FloatingLantern", side * 8, y + 13.2, 0, 3.2, 3.8, 3.2, glow, "Neon", shape="Ball", Transparency=0.12)
        here.add("FloatingLanternCap", side * 8, y + 15, 0, 1.6, 0.4, 1.6, dark, "Wood")
        here.add("FloatingLanternCap", side * 8, y + 11.4, 0, 1.6, 0.4, 1.6, dark, "Wood")
    here.add("FloatingRidge", 0, y + 6.7, 0, 9, 0.8, 1.3, edge, "Wood")
    return {"name": "FloatingSign", "className": "Model", "children": items}


def zone(name, x, z, width, depth, height=22):
    return part(name, (x, height / 2 - 1, z), (width, height, depth), [1, 1, 1], Transparency=1,
                CanCollide=False, CanQuery=False, CanTouch=False)


# Soft sunset colors. Nothing is very dark, very bright or flashing, so the map
# is restful to look at.
RED, GREEN, PURPLE = rgb(204, 96, 88), rgb(112, 160, 116), rgb(158, 134, 208)
STONE, DARK, WOOD = rgb(188, 176, 166), rgb(82, 72, 76), rgb(136, 100, 72)
BLOOD, STEEL, AMBER = rgb(190, 96, 92), rgb(126, 154, 178), rgb(240, 196, 124)
ASH, PALE = rgb(216, 208, 198), rgb(252, 246, 234)
SLATE, UMBER = rgb(122, 126, 146), rgb(162, 132, 104)
BRICK, NAVY = rgb(196, 146, 122), rgb(112, 118, 162)
SIGN_FONT = "rbxasset://fonts/families/PermanentMarker.json"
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
    """A dark board with pale lettering. x, z is the board's centre."""
    face, _, dz = SIDES[side]
    size = (width, height, 0.6) if dz else (0.6, height, width)
    trim = (width + 0.8, height + 0.8, 0.4) if dz else (0.4, height + 0.8, width + 0.8)
    gui = {"name": "Lettering", "className": "SurfaceGui", "properties": {
        "Face": face, "SizingMode": "PixelsPerStud", "PixelsPerStud": 30, "LightInfluence": 0.4, "Brightness": 1},
        "children": [{"name": "Text", "className": "TextLabel", "properties": {
            "BackgroundTransparency": 1, "Position": udim2(0.04, 0.06), "Size": udim2(0.92, 0.88), "Text": text,
            "TextScaled": True, "TextColor3": PALE,
            "FontFace": {"Font": {"family": SIGN_FONT, "weight": "Bold", "style": "Normal"}}}}]}
    return [part("SignTrim", (x, y, z), trim, STONE, "Metal"),
            part("SignBoard", (x, y, z), size, rgb(96, 68, 58), "Wood", children=[gui])]


VERMILION, ROOF = rgb(214, 78, 58), rgb(70, 84, 128)


def curved_roof(items, x, z, y, w, d, color, degrees=0):
    """A temple roof: two layers of tiles, with corners that sweep up."""
    spot = Spot(items, x, z, degrees)
    spot.add("RoofEave", 0, y, 0, w, 0.5, d, tone(color, -0.2), "Slate", CastShadow=True)
    spot.add("RoofTiles", 0, y + 0.7, 0, w * 0.84, 1, d * 0.84, color, "Slate")
    spot.add("RoofTiles", 0, y + 1.6, 0, w * 0.6, 1, d * 0.6, tone(color, 0.08), "Slate")
    for sx in (-1, 1):
        for sz in (-1, 1):
            turn = math.degrees(math.atan2(-sz * d, sx * w))
            spot.add("RoofCorner", sx * w * 0.47, y + 0.55, sz * d * 0.47, w * 0.2, 0.45, w * 0.09, tone(color, -0.1), "Slate", rot=tilt(26, degrees + turn))


def spire(x, z, base, width):
    """A watchtower roof in two sweeping layers, with a flag."""
    items = []
    curved_roof(items, x, z, base + 0.6, width * 2, width * 2, ROOF)
    items.append(part("TowerRoom", (x, base + 4, z), (width, 3.4, width), PALE, CanQuery=False, CastShadow=False))
    curved_roof(items, x, z, base + 6, width * 1.5, width * 1.5, ROOF)
    top = base + 8
    items += [column("FlagPole", x, z, top, 7, 0.16, DARK, "Metal", CanQuery=False), part("Flag", (x + 2.1, top + 5.4, z), (4, 2.4, 0.15), VERMILION, "Fabric", CanCollide=False, CanQuery=False),
              part("FlagStripe", (x + 2.1, top + 5.4, z), (4, 0.6, 0.2), PALE, "Fabric", CanCollide=False, CanQuery=False)]
    return items


def shrine_gate(x, z, degrees, width=17):
    """A red wooden gate over a path that runs along dz."""
    items = []
    spot = Spot(items, x, z, degrees)
    for side in (-1, 1):
        spot.post("GateFoot", side * width / 2, 0, 0, 1.4, 1.15, DARK, "Slate")
        spot.post("GatePost", side * width / 2, 0, 0, 13.4, 0.8, VERMILION, "Wood", solid=True)
        spot.add("GateCapEnd", side * (width / 2 + 2.2), 14.9, 0, 5, 0.9, 2, DARK, "Wood", rot=tilt(side * 13, degrees))
        spot.add("PaperLantern", side * width * 0.27, 8.9, 0, 1.7, 1.9, 1.7, rgb(255, 176, 104), "Neon", shape="Ball")
        spot.add("LanternCap", side * width * 0.27, 9.9, 0, 0.9, 0.3, 0.9, DARK, "Wood")
    spot.add("GateBeam", 0, 11, 0, width + 3, 0.9, 0.9, VERMILION, "Wood")
    spot.add("GateBeamTop", 0, 13.6, 0, width + 3.4, 0.9, 1.4, VERMILION, "Wood")
    spot.add("GateCap", 0, 14.4, 0, width + 1.2, 0.9, 2, DARK, "Wood")
    spot.add("GatePlaque", 0, 12.3, 0, 1.8, 1.9, 1.2, AMBER, "Wood")
    return items


def pagoda(x, z, y, tiers=5):
    items = []
    spot = Spot(items, x, z)
    spot.add("PagodaBase", 0, y + 1, 0, 25, 2, 25, STONE, "Slate", solid=True)
    up, wide = y + 2, 17
    for n in range(tiers):
        spot.add("PagodaRoom", 0, up + 4, 0, wide, 8, wide, PALE, solid=True)
        for sx in (-1, 1):
            for sz in (-1, 1):
                spot.add("PagodaPost", sx * wide / 2, up + 4, sz * wide / 2, 0.9, 8, 0.9, VERMILION, "Wood")
        spot.add("PagodaWindow", 0, up + 4.4, 0, wide * 0.5, 3.4, wide + 0.3, rgb(255, 206, 132), "Neon")
        spot.add("PagodaRail", 0, up + 1.2, 0, wide + 1, 0.5, wide + 1, VERMILION, "Wood")
        curved_roof(items, x, z, up + 8.4, wide + 9, wide + 9, ROOF)
        up, wide = up + 10.4, wide - 2.2
    spot.post("PagodaSpire", 0, 0, up, 12, 0.4, AMBER, "Metal")
    for n in range(4):
        spot.post("PagodaRing", 0, 0, up + 2 + n * 2, 0.4, 1.7 - n * 0.3, AMBER, "Metal")
    return items


def gargoyle(x, y, z, facing):
    """A hunched stone figure on a ledge. facing is 1 for south and -1 for north."""
    return [part("Gargoyle", (x, y + 1.4, z), (2, 2.8, 2.4), STONE, "Slate"),
            part("GargoyleHead", (x, y + 3, z + facing * 1.4), (1.5, 1.4, 1.8), STONE, "Slate"),
            part("GargoyleWing", (x - 1.8, y + 2.8, z - facing * 0.6), (1.8, 3.4, 0.4), STONE, "Slate"),
            part("GargoyleWing", (x + 1.8, y + 2.8, z - facing * 0.6), (1.8, 3.4, 0.4), STONE, "Slate")]


def lamp(x, z):
    """An old iron street lamp with one soft, steady light."""
    return [column("LampBase", x, z, 0, 1.4, 0.9, DARK, "Metal"), column("LampPost", x, z, 0, 12, 0.3, DARK, "Metal"),
            part("Lantern", (x, 12.8, z), (1.3, 1.8, 1.3), rgb(255, 216, 158), "Neon", CanCollide=False, children=[light(AMBER, 30, 0.7)]),
            part("LanternCap", (x, 14, z), (2, 0.5, 2), DARK, "Metal", CanCollide=False)]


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


# The world -------------------------------------------------------------------
# Islands float in a sunset. The five main ones are level with each other at
# y = 0, and the four rebirth islands climb above them.
SCORCHED, BONE, EMBER = rgb(84, 70, 74), rgb(206, 190, 164), rgb(196, 62, 30)
GRASS, GRASS_DARK, DIRT = rgb(138, 170, 92), rgb(112, 146, 80), rgb(156, 108, 80)
ROCK, ROCK_DARK, PATH = rgb(158, 136, 130), rgb(130, 110, 112), rgb(206, 188, 164)
WATER, FOAM = rgb(146, 200, 216), rgb(232, 244, 246)
CLOUD, CLOUD_PINK = rgb(255, 214, 176), rgb(246, 160, 142)
LEAF, LEAF_TEAL = rgb(74, 150, 96), rgb(52, 138, 118)
LEAF_PINK, LEAF_GOLD = rgb(236, 158, 150), rgb(240, 178, 92)

START_RADIUS = 50
GYM_X = -130  # the gym, to the left of spawn
TRACK_X = 165  # the track, to the right
PLAZA_Z = 128  # the Aura Plaza, behind
AFK_X, AFK_Z = -96, 96  # the AFK island, behind on the left
GUARD_X, GUARD_Z, GUARD_RADIUS = -222, 98, 44
AFK_RADIUS = 30
# Each element boss has an island of its own. Two are past Stoneheart's lair, and two past the battle courts.
EMBER_X, EMBER_Z = -236, -12
GALE_X, GALE_Z = -252, -134
STORM_X, STORM_Z = 302, -124
TIDE_X, TIDE_Z = 306, -4
LAIR_RADIUS = 46
BRAWL_X, BRAWL_Z = -110, -200  # the Brawl Yard, ahead on the left
ARENA_X, ARENA_Z = 110, -156  # the battle courts, ahead on the right
CLIMB = [(120 * math.cos(math.radians(a)), PLAZA_Z + 120 * math.sin(math.radians(a)), 16 + 16 * i)
         for i, a in enumerate((5, 55, 105, 155))]  # x, z and height of each rebirth island
# The later ones carry on up, in a wider sweep behind the Spirit Tree
CLIMB += [(far * math.cos(math.radians(a)), PLAZA_Z + far * math.sin(math.radians(a)), 80 + 16 * i)
          for i, (a, far) in enumerate(((130, 190), (102, 215), (75, 215), (48, 205)))]
CLIMB_REBIRTHS = (1, 2, 3, 4, 7, 13, 19, 25)  # the same as Config.Arenas
CLIMB_RADIUS = 31


def moved(items, dx, dy, dz):
    """Shifts finished parts somewhere else."""
    for item in items:
        frame = item.get("properties", {}).get("CFrame")
        if frame:
            x, y, z = frame["CFrame"]["position"]
            frame["CFrame"]["position"] = [round(x + dx, 3), round(y + dy, 3), round(z + dz, 3)]
        moved(item.get("children", []), dx, dy, dz)
    return items


def puff(name, x, y, z, w, h, d, color, **props):
    """A stretched ball, for clouds and treetops."""
    return part(name, (x, y, z), (w, h, d), color, "SmoothPlastic", CanCollide=False, CanQuery=False, CanTouch=False, CastShadow=False,
                children=[{"name": "Round", "className": "SpecialMesh", "properties": {"MeshType": "Sphere"}}], **props)


def tone(color, amount):
    """Lighter for amounts above 0, darker below."""
    return [round(c + (1 - c) * amount if amount > 0 else c * (1 + amount), 4) for c in color]


def limb(name, a, b, radius, color, solid=False):
    """A round piece of wood from one point to another."""
    way = [q - p for p, q in zip(a, b)]
    long = math.sqrt(sum(v * v for v in way))
    x = [v / long for v in way]
    flat = math.hypot(x[0], x[2])
    z = [-x[2] / flat, 0, x[0] / flat] if flat > 1e-4 else [0, 0, 1]
    y = [z[1] * x[2] - z[2] * x[1], z[2] * x[0] - z[0] * x[2], z[0] * x[1] - z[1] * x[0]]
    rot = [round(v, 5) for row in zip(x, y, z) for v in row]
    middle = [round((p + q) / 2, 3) for p, q in zip(a, b)]
    return part(name, middle, (round(long + radius * 0.7, 3), round(radius * 2, 3), round(radius * 2, 3)), color, "Wood", "Cylinder", rot,
                CanCollide=solid, CanQuery=solid, CastShadow=radius > 1)


def around(x, z, degrees, out, y):
    a = math.radians(degrees)
    return (x + out * math.cos(a), y, z + out * math.sin(a))


def canopy(x, y, z, size, color, bumps, turn=0):
    """One rounded cloud of leaves: dark below, bright on top, with a bumpy edge."""
    items = [puff("LeavesUnder", x, y - size * 0.06, z, size, size * 0.4, size, tone(color, -0.3))] if size > 8 else []
    items = items + [
             puff("Leaves", x, y + size * 0.05, z, size * 0.94, size * 0.46, size * 0.94, color),
             puff("LeavesTop", x + size * 0.04, y + size * 0.17, z - size * 0.03, size * 0.64, size * 0.36, size * 0.64, tone(color, 0.16))]
    # What you land on. It can't be seen, so the camera ignores it.
    items.append(disc("Treetop", x, z, y + size * 0.11, size * 0.35, size * 0.36, color, Transparency=1, CastShadow=False))
    for n in range(bumps):
        px, py, pz = around(x, z, turn + 360 * n / bumps, size * 0.4, y - size * 0.02)
        wide = size * (0.42 if n % 2 else 0.36)
        items.append(puff("Leaves", px, py, pz, wide, wide * 0.72, wide, tone(color, -0.08 if n % 2 else 0.06)))
    return items


def tree(x, z, height=9, color=LEAF, y=0):
    """An old, leaning tree: a twisted trunk, spreading roots, and flat clouds of leaves with a few golden lights."""
    turn, girth = rng.randrange(360), height * 0.085
    bark = tone(WOOD, -0.06)
    foot, bend = (x, y - 0.4, z), around(x, z, turn, height * 0.09, y + height * 0.36)
    fork = around(x, z, turn + 200, height * 0.05, y + height * 0.72)
    items = [column("TrunkCore", x, z, y, height * 0.8, girth * 0.9, WOOD, "Wood", Transparency=1, CastShadow=False),
             limb("Trunk", foot, bend, girth, bark), limb("Trunk", bend, fork, girth * 0.8, WOOD)]
    for n in range(4):
        a = turn + 45 + 90 * n
        items.append(limb("Root", around(x, z, a, girth * 0.4, y + girth * 1.3), around(x, z, a + 14, girth * 3.1, y - 0.1), girth * 0.42, bark))
    crowns = [(0, 0.05, 1.12, 0.78, 0.06), (30, 0.42, 0.88, 0.6, -0.04), (150, 0.44, 0.96, 0.62, 0.02), (265, 0.4, 0.8, 0.56, -0.08)]
    for n, (a, out, up, wide, shade) in enumerate(crowns):
        top = around(x, z, turn + a, height * out, y + height * up)
        if n:
            items.append(limb("Branch", fork, (top[0], top[1] - height * 0.06, top[2]), girth * 0.42, WOOD))
        items += canopy(*top, height * wide, tone(color, shade), 2 if n else 3, turn + a)
    for n, a in enumerate((60, 190, 320)):
        px, py, pz = around(x, z, turn + a, height * 0.4, y + height * (0.72 + 0.05 * n))
        items.append(part("Firefly", (px, py, pz), (0.28, 0.28, 0.28), rgb(255, 214, 120), "Neon", "Ball", CanCollide=False, CanQuery=False, CanTouch=False, CastShadow=False))
    return items


TEAL = rgb(110, 232, 220)


def stone_lantern(x, z, degrees):
    items = []
    here = Spot(items, x, z, degrees)
    here.add("LanternFoot", 0, 0.9, 0, 2.2, 0.7, 2.2, STONE, "Slate", solid=True)
    here.post("LanternStem", 0, 0, 1.1, 2.4, 0.5, STONE, "Slate")
    here.add("LanternShelf", 0, 3.6, 0, 2, 0.4, 2, ASH, "Slate")
    here.add("LanternGlow", 0, 4.4, 0, 1.1, 1.2, 1.1, rgb(255, 208, 130), "Neon")
    for dx in (-0.65, 0.65):
        for dz in (-0.65, 0.65):
            here.add("LanternCorner", dx, 4.4, dz, 0.3, 1.2, 0.3, STONE, "Slate")
    here.add("LanternRoof", 0, 5.2, 0, 2.8, 0.4, 2.8, STONE, "Slate")
    here.add("LanternRoof", 0, 5.6, 0, 1.7, 0.5, 1.7, ASH, "Slate")
    here.add("LanternTip", 0, 6.1, 0, 0.6, 0.6, 0.6, STONE, "Slate", shape="Ball")
    return items


def spirit_flower(x, z, size, bottom=0):
    """A white flower with a softly glowing heart."""
    items = [column("Stem", x, z, bottom, size, 0.1, GRASS_DARK, CanCollide=False, CanQuery=False, CastShadow=False)]
    for n in range(5):
        a = 72 * n
        px, py, pz = around(x, z, a, size * 0.32, bottom + size * 1.05)
        items.append(part("Petal", (px, py, pz), (size * 0.6, 0.1, size * 0.34), rgb(236, 250, 246), rot=tilt(28, -a), CanCollide=False, CanQuery=False, CanTouch=False, CastShadow=False))
    items.append(part("FlowerHeart", (x, bottom + size * 1.05, z), (size * 0.3,) * 3, TEAL, "Neon", "Ball", CanCollide=False, CanQuery=False, CanTouch=False, CastShadow=False))
    return items


# The stairway up the Spirit Tree: planks one stud apart in height
TREE_STEPS, TREE_TURN, TREE_OUT, TREE_START = 58, 17.5, 9.2, -100


def spirit_tree(x, z, bottom):
    """The giant tree in the Aura Plaza. src/client/Spirits.luau adds what flies around it."""
    bark, deep = WOOD, tone(WOOD, -0.2)
    items = [column("SpiritTrunk", x, z, bottom, 47, 4.6, deep, "Wood")]
    # Strands that wind around each other, from the roots to the crown
    heights = [(0, 7.0, 1.7), (4, 5.0, 1.9), (10, 4.3, 1.8), (20, 4.2, 1.7), (31, 4.1, 1.6), (42, 3.9, 1.4), (49, 5.4, 1.1)]
    for k in range(9):
        points = [around(x, z, 40 * k + 4 * up * (1 if k % 3 else 0.6), out, bottom + up) for up, out, _ in heights]
        for i in range(len(points) - 1):
            items.append(limb("Strand", points[i], points[i + 1], heights[i][2] * (1 if k % 2 else 0.8), bark if (k + i) % 3 else tone(bark, 0.1)))
    # A stairway of planks winds up to a lookout in the crown. TREE_* is checked by tests/map.py.
    for n in range(TREE_STEPS):
        a, top = TREE_START + TREE_TURN * n, bottom + 1 + n
        px, _, pz = around(x, z, a, TREE_OUT, 0)
        items.append(part("TreeStep", (px, top - 0.3, pz), (4.6, 0.6, 3.6), tone(WOOD, 0.24 if n % 2 else 0.18), "WoodPlanks", rot=yaw(-a)))
        if n % 4 == 1:
            items.append(limb("StepBrace", around(x, z, a, 4, top - 2.6), around(x, z, a, TREE_OUT + 1, top - 0.7), 0.5, bark))
        if n % 6 == 3:
            items.append(part("StepGlow", around(x, z, a, TREE_OUT + 2.1, top + 0.3), (0.5, 0.5, 0.5), rgb(255, 214, 120), "Neon", "Ball", CanCollide=False, CanQuery=False, CanTouch=False, CastShadow=False))
    crown = bottom + TREE_STEPS + 1
    items.append(disc("Lookout", x, z, crown, 6.6, 0.8, tone(WOOD, 0.2), "WoodPlanks"))
    items.append(disc("TreeCrown", x, z, crown + 0.06, 2.2, 0.12, rgb(255, 214, 120), "Neon", CanCollide=False, CanQuery=False, CanTouch=False, CastShadow=False))
    # Roots that wander out over the plaza
    for k in range(11):
        a, reach = 360 / 11 * k + 9, 1.15 if k % 3 == 0 else 0.85
        points = [around(x, z, a, 4.5, bottom + 4.6), around(x, z, a + 6, 8 * reach, bottom + 1.3), around(x, z, a - 5, 12 * reach, bottom + 0.5), around(x, z, a + 5, 16 * reach, bottom - 0.3)]
        for i, thick in enumerate((1.5, 1.05, 0.65)):
            items.append(limb("Root", points[i], points[i + 1], thick, deep if (k + i) % 2 else bark))
    # A straw rope with paper streamers and tassels
    for n in range(20):
        a = 18 * n
        items.append(limb("Rope", around(x, z, a, 6.5, bottom + 11 + 0.5 * math.sin(math.radians(a))), around(x, z, a + 18, 6.5, bottom + 11 + 0.5 * math.sin(math.radians(a + 18))), 0.62, rgb(222, 188, 128) if n % 2 else rgb(202, 164, 106)))
    for n in range(10):
        a = 36 * n + 9
        px, py, pz = around(x, z, a, 7, bottom + 10.2)
        hang = Spot(items, px, pz, 90 - a)
        if n % 2:
            for i in range(4):
                hang.add("PaperStreamer", 0.35 * (i % 2 * 2 - 1), py - 0.5 - 0.75 * i, 0.1, 0.8, 0.85, 0.08, rgb(252, 250, 244), "Fabric")
        else:
            hang.add("TasselKnot", 0, py - 0.4, 0.1, 0.6, 0.7, 0.6, rgb(202, 164, 106), "Fabric", shape="Ball")
            hang.add("Tassel", 0, py - 1.6, 0.1, 0.55, 1.9, 0.55, rgb(222, 188, 128), "Fabric")
    # Glowing marks in the bark. They are made-up signs, not letters.
    for n, up in enumerate((15.5, 6.5, 17, 7.5, 16, 6)):
        px, _, pz = around(x, z, 60 * n + 15, 6.3 if up > 10 else 7.2, 0)
        mark = Spot(items, px, pz, 75 - 60 * n)
        for i in range(3):
            y = bottom + up + 1.3 * i
            mark.add("BarkMark", 0, y, 0, 0.9, 0.16, 0.16, TEAL, "Neon")
            mark.add("BarkMark", (0.3, -0.3, 0)[(n + i) % 3], y - 0.4, 0, 0.16, 0.8, 0.16, TEAL, "Neon")
    # Clouds of leaves, low and wide outside, higher in the middle
    greens = [LEAF, tone(LEAF, -0.1), tone(LEAF_TEAL, 0.04)]
    for n in range(9):
        angle, out, up = 40 * n + 12, 27 if n % 2 else 24, bottom + (33 if n % 2 else 37)
        # Each branch leaves the trunk right under a stair, so it never blocks the way up
        step = (angle - TREE_START) % 360 / TREE_TURN
        while step < 17:
            step += 360 / TREE_TURN
        under = bottom + step - 1.2
        items.append(limb("Bough", around(x, z, angle, 3.5, under - 1.2), around(x, z, angle, TREE_OUT + 3, under - 0.6), 1.5, bark))
        items.append(limb("Bough", around(x, z, angle, TREE_OUT + 3, under - 0.6), around(x, z, angle, out - 2, up - 1), 1.2, bark))
        items += canopy(*around(x, z, angle, out, up), 17 if n % 2 else 19, greens[n % 3], 7, 40 * n)
    for n in range(6):
        items += canopy(*around(x, z, 60 * n + 30, 19, bottom + 44 + n % 2 * 2), 17, greens[(n + 1) % 3], 6, 60 * n)
    items += canopy(x, bottom + TREE_STEPS - 7, z, 19, tone(LEAF, 0.06), 6)
    # Warm light under the leaves
    for n in range(16):
        px, py, pz = around(x, z, 137.5 * n, 8 + n * 1.1, bottom + 29 + n % 4 * 1.6)
        items.append(part("Firefly", (px, py, pz), (0.45, 0.45, 0.45), rgb(255, 214, 120), "Neon", "Ball", CanCollide=False, CanQuery=False, CanTouch=False, CastShadow=False))
    items.append(part("SpiritHeart", (x, bottom + 22, z), (1, 1, 1), TEAL, Transparency=1, CanCollide=False, CanQuery=False, CanTouch=False, children=[light(rgb(255, 214, 140), 46, 0.9)]))
    return items


def pine(x, z, height=13, y=0):
    items = [column("Trunk", x, z, y - 0.5, height * 0.4, 0.6, WOOD, "Wood")]
    for i in range(6):
        items.append(disc("Needles", x, z, y + height * (0.32 + 0.135 * i), height * (0.3 - 0.047 * i), height * 0.11, tone(rgb(86, 136, 104), 0.05 * i - 0.1), "Grass",
                          CanCollide=False, CanQuery=False, CastShadow=i == 0))
    return items


def bush(x, z, color=LEAF, y=0, size=3):
    items = [puff("Bush", x, y + size * 0.22, z, size, size * 0.72, size, tone(color, -0.1)),
             puff("Bush", x + size * 0.36, y + size * 0.16, z + size * 0.14, size * 0.7, size * 0.5, size * 0.7, color),
             puff("Bush", x - size * 0.2, y + size * 0.4, z + size * 0.1, size * 0.62, size * 0.5, size * 0.62, tone(color, 0.12))]
    for dx, dz in ((0.1, 0.42), (-0.35, 0.3), (0.42, -0.1)):
        items.append(puff("Berry", x + dx * size, y + size * 0.42, z + dz * size, 0.4, 0.4, 0.4, RED if color != LEAF else LEAF_PINK))
    return items


def tuft(x, z, y=0):
    """A little clump of grass, flowers, stones or mushrooms."""
    spot = []
    here = Spot(spot, x, z, rng.randrange(360))
    for n in range(3):
        here.add("Blade", (n - 1) * 0.5, y + 0.6, n % 2 * 0.4, 0.2, 1.3 + n % 2 * 0.4, 0.2, GRASS_DARK, "Grass")
    kind = rng.randrange(4)
    if kind == 0:
        for dx, tall in ((1, 0.9), (1.5, 0.6)):
            here.post("MushroomStem", dx, 0.3, y, tall, 0.14, PALE)
            here.post("MushroomCap", dx, 0.3, y + tall, 0.25, 0.42, RED)
    elif kind == 1:
        here.add("Stone", 1.1, y + 0.3, 0.2, 1.3, 0.8, 1, ROCK, "Slate", turn=20)
        here.add("Stone", 1.8, y + 0.2, 0.7, 0.7, 0.5, 0.7, STONE, "Slate", turn=50)
    else:
        for dx, dz in ((0.9, 0.3), (-0.8, 0.6), (0.3, -0.7)):
            here.add("Stem", dx, y + 0.4, dz, 0.1, 0.9, 0.1, GRASS_DARK)
            here.add("Flower", dx, y + 0.95, dz, 0.45, 0.45, 0.45, rng.choice([LEAF_PINK, LEAF_GOLD, PALE, PURPLE]), shape="Ball")
    return spot


def cottage(x, z, degrees, wall=PALE, roof=RED, y=0):
    """A timber-framed house with a pitched roof. Its door faces dz."""
    items = []
    here = Spot(items, x, z, degrees)
    here.add("Foundation", 0, y + 0.4, 0, 13, 0.9, 11, STONE, "Slate", solid=True)
    here.add("House", 0, y + 4.4, 0, 12, 7.4, 10, wall, "SmoothPlastic", solid=True)
    for dx in (-5.9, 5.9):
        for dz in (-4.9, 4.9):
            here.add("Beam", dx, y + 4.4, dz, 0.7, 7.4, 0.7, WOOD, "Wood")
    for dz in (-5, 5):
        here.add("Beam", 0, y + 7.8, dz, 12.4, 0.6, 0.5, WOOD, "Wood")
        for i in range(4):  # the gable
            here.add("Gable", 0, y + 8.6 + i * 1.25, dz * 0.96, 10.6 - i * 2.7, 1.3, 0.5, wall)
    for side in (-1, 1):
        lean = tilt(-side * 42, degrees)
        here.add("Roof", side * 3.4, y + 10.5, 0, 9.4, 0.7, 12.4, roof, "Slate", rot=lean, CastShadow=True)
        for step in (-2.6, 0, 2.6):
            c, d = math.cos(math.radians(42)), math.sin(math.radians(42))
            here.add("RoofTile", side * (3.4 + step * c + 0.3), y + 10.8 - step * d, 0, 0.5, 0.25, 12.6, tone(roof, -0.18), "Slate", rot=lean)
    here.add("Ridge", 0, y + 13.7, 0, 1, 0.6, 12.8, tone(roof, -0.25), "Slate")
    for side in (-1, 1):
        for end in (-1, 1):
            here.add("RoofCorner", side * 7.4, y + 7.9, end * 5.9, 2.6, 0.5, 1.2, tone(roof, -0.18), "Slate", rot=tilt(side * 20, degrees))
    here.add("Chimney", 3.8, y + 12.6, -2.6, 1.6, 5, 1.6, BRICK, "Brick")
    here.add("ChimneyTop", 3.8, y + 15.2, -2.6, 2.1, 0.5, 2.1, STONE, "Slate")
    here.add("Door", 0, y + 3.2, 5.05, 2.8, 5, 0.3, tone(WOOD, -0.2), "Wood")
    here.add("DoorFrame", 0, y + 5.95, 5.1, 3.6, 0.5, 0.5, WOOD, "Wood")
    here.add("Knob", 0.9, y + 3.2, 5.3, 0.3, 0.3, 0.3, AMBER, "Metal", shape="Ball")
    here.add("Step", 0, y + 0.3, 6.3, 4, 0.6, 2, STONE, "Slate")
    here.add("AtticWindow", 0, y + 9.8, 5.1, 1.7, 1.7, 0.4, rgb(255, 226, 170))
    for dx in (-3.9, 3.9):
        here.add("Window", dx, y + 4.6, 5.05, 2, 2.4, 0.3, rgb(255, 226, 170))
        here.add("WindowBar", dx, y + 4.6, 5.2, 0.2, 2.4, 0.2, WOOD, "Wood")
        here.add("WindowBar", dx, y + 4.6, 5.2, 2, 0.2, 0.2, WOOD, "Wood")
        for side in (-1, 1):
            here.add("Shutter", dx + side * 1.35, y + 4.6, 5.15, 0.65, 2.6, 0.2, tone(roof, 0.1), "Wood")
        here.add("FlowerBox", dx, y + 3, 5.5, 2.4, 0.5, 0.8, WOOD, "Wood")
        for n in (-0.7, 0, 0.7):
            here.add("Flower", dx + n, y + 3.5, 5.5, 0.55, 0.55, 0.55, LEAF_PINK if n else LEAF_GOLD, shape="Ball")
    return items


def stall(x, z, degrees, cloth, goods):
    """A market stall with a striped awning."""
    items = []
    here = Spot(items, x, z, degrees)
    here.add("Counter", 0, 1.7, 1.4, 8, 3, 1.6, WOOD, "WoodPlanks", solid=True)
    here.add("CounterTop", 0, 3.3, 1.4, 8.6, 0.3, 2.2, tone(WOOD, 0.2), "Wood")
    for dx in (-4, 4):
        for dz in (-1.8, 2):
            here.add("Pole", dx, 4, dz, 0.35, 8, 0.35, WOOD, "Wood")
    for n in range(6):
        here.add("Awning", -3.75 + n * 1.5, 8.2, 0.4, 1.5, 0.3, 6, PALE if n % 2 else cloth, "Fabric")
        here.add("AwningFringe", -3.75 + n * 1.5, 7.7, 3.4, 1.5, 0.9, 0.15, PALE if n % 2 else cloth, "Fabric")
    for n in range(3):
        here.add("Basket", -2.7 + n * 2.7, 3.7, 1.4, 2, 0.7, 1.4, tone(WOOD, 0.1), "Wood")
        for m in range(4):
            here.add("Fruit", -3.2 + n * 2.7 + m % 2 * 0.9, 4.2, 1.1 + m // 2 * 0.6, 0.7, 0.7, 0.7, goods[n], shape="Ball")
    here.add("Crate", 3, 1, -1.2, 2, 2, 2, tone(WOOD, -0.1), "WoodPlanks", turn=12)
    return items


def fringe(points, y=0):
    """Grass that spills over an island's edge, with vines. points are x, z and the way out in degrees."""
    items = []
    for n, (x, z, out) in enumerate(points):
        here = Spot(items, x, z, out)
        drop = 1.2 + n * 7 % 5 * 0.5
        here.add("Overhang", 0, y - drop / 2 - 0.1, 0.25, 4.6, drop, 0.9, tone(GRASS, -0.06 if n % 2 else 0.05), "Grass")
        if n % 2 == 0:
            long = 6 + n * 5 % 9
            here.add("Vine", 1.2, y - long / 2, 0.8, 0.3, long, 0.3, GRASS_DARK, "Grass")
            here.add("VineLeaf", 1.2, y - long * 0.55, 1, 1, 0.8, 0.4, LEAF, "Grass", turn=30)
            here.add("VineLeaf", 1.2, y - long, 1, 0.8, 0.9, 0.4, LEAF_PINK if n % 4 else LEAF, "Grass")
    return items


def round_edge(x, z, radius, count):
    return [(x + radius * math.sin(math.tau * n / count), z + radius * math.cos(math.tau * n / count), 360 * n / count) for n in range(count)]


def wide_edge(x, z, w, d, corner=22, gap=13):
    points = []
    for side, length, reach in ((0, w, d), (90, d, w), (180, w, d), (270, d, w)):
        count = int((length - corner * 2) // gap)
        for n in range(count):
            spot = Spot([], x, z, side)
            points.append((*spot.where((n - (count - 1) / 2) * gap, reach / 2), side))
    return points


def underside(x, z, w, d, y):
    """Rock that narrows to a point below an island."""
    parts = []
    depth = min(w, d) * 0.62
    for i, (scale, share) in enumerate([(0.9, 0.22), (0.7, 0.26), (0.46, 0.27), (0.22, 0.25)]):
        top = y - 5 - depth * sum((0.22, 0.26, 0.27, 0.25)[:i])
        tall = depth * share + 2
        sx, sz = rng.uniform(-0.03, 0.03) * w, rng.uniform(-0.03, 0.03) * d
        for turn in (0, 45) if abs(w - d) < 1 else (0,):
            size = scale * (0.76 if abs(w - d) < 1 else 0.94)
            parts.append(part("Rock", (x + sx, top - tall / 2, z + sz), (w * size, tall, d * size), ROCK_DARK if (i + turn) % 2 else ROCK, "Slate",
                              rot=yaw(turn + rng.uniform(-5, 5)), CastShadow=False))
    spikes = 7 if abs(w - d) < 1 else 14
    for i in range(spikes):  # loose spikes of rock round the edge
        a = math.tau * i / spikes + rng.uniform(-0.3, 0.3)
        tall = depth * rng.uniform(0.25, 0.5)
        wide = min(w, d) * rng.uniform(0.1, 0.17)
        parts.append(part("RockSpike", (x + w * 0.38 * math.cos(a), y - 4 - tall / 2, z + d * 0.38 * math.sin(a)), (wide, tall, wide), ROCK, "Slate",
                          rot=yaw(rng.randrange(90)), CastShadow=False))
    return parts


def round_island(x, z, radius, y=0, grass=GRASS, top="Grass"):
    return [disc("Grass", x, z, y, radius, 3, grass, top, **(GRASSY if top == "Grass" else {})), disc("Soil", x, z, y - 3, radius * 0.985, 3, DIRT, "Ground", CastShadow=False),
            ] + underside(x, z, radius * 2, radius * 2, y)


def wide_island(x, z, w, d, corner=22, grass=GRASS):
    """A rounded rectangle."""
    parts = []
    for name, top, thick, inset, tint, material in (("Grass", 0, 3, 0, grass, "Grass"), ("Soil", -3, 3, 1, DIRT, "Ground")):
        iw, id_ = w - inset * 2, d - inset * 2
        # The second slab and the corners sit a hair lower, so they don't flicker where they overlap.
        look = GRASSY if name == "Grass" else {}
        parts += [part(name, (x, top - thick / 2, z), (iw, thick, id_ - corner * 2), tint, material, **look),
                  part(name, (x, top - 0.02 - thick / 2, z), (iw - corner * 2, thick, id_), tint, material, **look)]
        for sx in (-1, 1):
            for sz in (-1, 1):
                parts.append(disc(name, x + sx * (iw / 2 - corner), z + sz * (id_ / 2 - corner), top - 0.04, corner, thick, tint, material, **look))
    return parts + underside(x, z, w, d, 0)


def bridge(start, end, width=13):
    """A stone bridge with low railings. start and end are x, y, z, at the walking surface."""
    parts = []
    along = [e - s for s, e in zip(start, end)]
    length = math.sqrt(sum(c * c for c in along))
    f = [c / length for c in along]
    flat = math.hypot(f[0], f[2])
    r = [f[2] / flat, 0, -f[0] / flat]
    u = [f[1] * r[2] - f[2] * r[1], f[2] * r[0] - f[0] * r[2], f[0] * r[1] - f[1] * r[0]]
    rot = [r[0], u[0], f[0], r[1], u[1], f[1], r[2], u[2], f[2]]
    rot = [round(v, 6) for v in rot]
    middle = [(s + e) / 2 for s, e in zip(start, end)]

    def put(name, across, up, on, w, h, d, color, material="Slate", **props):
        at = [round(m + r[i] * across + u[i] * up + f[i] * on, 3) for i, m in enumerate(middle)]
        parts.append(part(name, at, (w, h, d), color, material, rot=rot, **props))

    detail = {"CanCollide": False, "CanQuery": False, "CastShadow": False}
    put("Bridge", 0, -0.9, 0, width, 2, length + 4, PATH, "Cobblestone")
    put("BridgeUnder", 0, -2.6, 0, width * 0.7, 1.8, length - 1, ROCK, CastShadow=False)
    for side in (-1, 1):
        edge = side * (width / 2 - 0.5)
        put("BridgeKerb", edge, 0.35, 0, 1, 0.7, length, STONE)
        put("BridgeRail", edge, 2.9, 0, 0.5, 0.45, length, WOOD, "Wood", **detail)
        put("BridgeStop", edge, 2, 0, 0.6, 4, length, WOOD, Transparency=1, CanQuery=False)
        count = max(2, round(length / 8))
        for n in range(count + 1):
            at = -length / 2 + length * n / count
            tall = 4.6 if n in (0, count) else 3
            put("BridgePost", edge, tall / 2, at, 1.3 if n in (0, count) else 0.7, tall, 1.3 if n in (0, count) else 0.7, STONE, **detail)
            if n in (0, count):
                put("BridgeLamp", edge, 5.2, at, 0.9, 1.1, 0.9, rgb(255, 216, 158), "Neon", **detail)
    for n in range(int(length // 6)):
        put("BridgeJoint", 0, 0.12, -length / 2 + 3 + n * 6, width - 2, 0.06, 0.25, UMBER, "SmoothPlastic", **detail)
    return parts


def waterfall(x, z, degrees, width=9, drop=78):
    """A stream that runs off an island's edge. At 0 degrees it falls to the south."""
    items = []
    spot = Spot(items, x, z, degrees)
    spot.add("Stream", 0, 0.08, -8, width, 0.2, 18, WATER, "Glass", Transparency=0.15)
    spot.post("Pool", 0, -17, 0, 0.17, width * 0.95, WATER, "Glass", Transparency=0.15)
    for side in (-1, 1):
        for n in range(4):
            spot.add("Bank", side * (width / 2 + 0.7), 0.3, -1 - n * 4.4, 1.8, 1.4 + n % 2 * 0.5, 2.6, ROCK, "Slate", turn=n * 25)
    spot.add("Sheet", 0, -drop / 2 + 0.1, 1.2, width, drop, 0.8, WATER, "Glass", Transparency=0.35)
    spot.add("Lip", 0, 0.1, 1, width, 0.6, 1.4, FOAM, "SmoothPlastic", Transparency=0.25)
    for n in range(4):
        dx, dz = spot.where((n - 1.5) * width * 0.32, 1.5)
        items.append(puff("Mist", dx, -drop + 3 + n % 2 * 4, dz, 13, 9, 13, FOAM, Transparency=0.45))
    return items


def path(x1, z1, x2, z2, width=11):
    """A flat stone path between two points."""
    length = math.dist((x1, z1), (x2, z2))
    return part("Path", ((x1 + x2) / 2, 0.02, (z1 + z2) / 2), (width, 0.3, length), PATH, "Cobblestone",
                rot=yaw(math.degrees(math.atan2(x2 - x1, z2 - z1))))


SPAWN_TURN = 58  # new players face the sunset, between the gym and the Sunken Blade
ground = round_island(0, 0, START_RADIUS)
ground += [disc("PlazaTrim", 0, 0, 0.3, 20, 0.6, STONE, "Slate"), disc("Plaza", 0, 0, 0.42, 18.5, 0.6, PATH, "Cobblestone"),
           disc("PlazaRing", 0, 0, 0.46, 10, 0.6, LEAF_GOLD, "SmoothPlastic"), disc("PlazaMiddle", 0, 0, 0.5, 9.2, 0.6, PATH, "Slate")]
ground.append(part("Spawn", (0, 0.5, 0), (10, 0.4, 10), STONE, "Slate", rot=yaw(SPAWN_TURN), cls="SpawnLocation", Neutral=True, Duration=0, Transparency=1))
ground += wide_island(GYM_X + 2, 0, 88, 82)
ground += wide_island(TRACK_X, 0, 168, 118)
ground += wide_island(BRAWL_X, BRAWL_Z + 6, 150, 214)
ground += wide_island(ARENA_X, ARENA_Z + 4, 254, 134)
ground += round_island(0, PLAZA_Z, 43) + round_island(AFK_X, AFK_Z, AFK_RADIUS)
ground += round_island(GUARD_X, GUARD_Z, GUARD_RADIUS, grass=SCORCHED, top="Basalt")
SAND, ASHEN, MEADOW, DUSK = rgb(236, 214, 170), rgb(92, 66, 62), rgb(160, 190, 110), rgb(98, 92, 134)
ground += round_island(EMBER_X, EMBER_Z, LAIR_RADIUS, grass=ASHEN, top="Basalt") + round_island(TIDE_X, TIDE_Z, LAIR_RADIUS, grass=SAND, top="Sand")
ground += round_island(GALE_X, GALE_Z, LAIR_RADIUS, grass=MEADOW) + round_island(STORM_X, STORM_Z, LAIR_RADIUS, grass=DUSK, top="Slate")
for x, z, y in CLIMB:
    ground += round_island(x, z, CLIMB_RADIUS, y)

for points, y in [(round_edge(0, 0, START_RADIUS, 22), 0), (wide_edge(GYM_X + 2, 0, 88, 82), 0), (wide_edge(TRACK_X, 0, 168, 118), 0),
                  (wide_edge(BRAWL_X, BRAWL_Z + 6, 150, 214, gap=17), 0), (wide_edge(ARENA_X, ARENA_Z + 4, 254, 134, gap=17), 0),
                  (round_edge(0, PLAZA_Z, 43, 18), 0), (round_edge(AFK_X, AFK_Z, AFK_RADIUS, 14), 0), (round_edge(GUARD_X, GUARD_Z, GUARD_RADIUS, 18), 0), (round_edge(GALE_X, GALE_Z, LAIR_RADIUS, 20), 0)] + [(round_edge(x, z, CLIMB_RADIUS, 14), y) for x, z, y in CLIMB]:
    ground += fringe(points, y)

# Bridges from the start island, and the climb to the rebirth islands
bridges = []
for (x1, z1), (x2, z2) in [((-48, 0), (-84, 0)), ((48, 0), (83, 0)), ((0, 48), (0, 87)), ((-33, -35), (-86, -90)), ((33, -35), (84, -88)), ((-34, 34), (-76, 76))]:
    bridges += bridge((x1, 0.06, z1), (x2, 0.06, z2))
    far = math.hypot(x1, z1)
    ground.append(path(x1 / far * 18, z1 / far * 18, x1, z1))
    if x1 * z1 == 0:  # the diagonal roads stay open, so you can see the sky
        bridges += shrine_gate(x1 * 0.93, z1 * 0.93, math.degrees(math.atan2(x1, z1)))
bridges += bridge((AFK_X - AFK_RADIUS + 2, 0.06, GUARD_Z), (GUARD_X + GUARD_RADIUS - 2, 0.06, GUARD_Z))
before = (0, PLAZA_Z, 0, 43)
for x, z, y in CLIMB:
    bx, bz, by, reach = before
    gap = math.dist((bx, bz), (x, z))
    dx, dz = (x - bx) / gap, (z - bz) / gap
    bridges += bridge((bx + dx * (reach - 2), by + 0.06, bz + dz * (reach - 2)), (x - dx * (CLIMB_RADIUS - 2), y + 0.06, z - dz * (CLIMB_RADIUS - 2)), 11)
    before = (x, z, y, CLIMB_RADIUS)
ground += [path(GYM_X + 33, 0, -84, 0), path(BRAWL_X, -106, BRAWL_X, -98, 18), path(-86, -90, BRAWL_X, -100),
           path(84, -88, ARENA_X, -100), path(83, 0, 97, 0)]

falls = waterfall(AFK_X - 21, AFK_Z + 19, -48, 7) + waterfall(GYM_X + 24, 40.6, 0, 7) + waterfall(TRACK_X + 50, 58.6, 0, 11) + waterfall(-42, PLAZA_Z + 6, -90, 7)
falls += waterfall(ARENA_X + 118, -90, 35, 8)

# Plants, away from the paths
trees = []
for x, z, h, tint in [(42, 14, 9, LEAF_PINK), (-44, 14, 10, LEAF_PINK), 
                      (-25, -42, 8, LEAF_GOLD), (25, -42, 9, LEAF_PINK),
                      (-90, -30, 10, LEAF), (-90, 30, 9, LEAF_TEAL), (-165, 34, 10, LEAF_GOLD), (-165, -33, 9, LEAF),
                      (90, -46, 10, LEAF_PINK), (90, 46, 9, LEAF), (240, -46, 10, LEAF_GOLD), (240, 44, 11, LEAF),
                      (-52, -94, 10, LEAF_GOLD), (-168, -96, 11, LEAF_PINK), (-140, -96, 8, LEAF), (20, -92, 10, LEAF), (200, -94, 10, LEAF_PINK),
                      (30, PLAZA_Z - 28, 9, LEAF_TEAL), (-30, PLAZA_Z - 27, 10, LEAF), (-12, PLAZA_Z + 37, 10, LEAF_GOLD), (16, PLAZA_Z + 36, 9, LEAF)]:
    trees += tree(x, z, h, tint)
for x, z, y in CLIMB:
    a = math.atan2(z - PLAZA_Z, x) + 0.95  # clear of the landmark
    trees += tree(x + 26 * math.cos(a), z + 26 * math.sin(a), 8, LEAF_TEAL, y)
for x, z, h in [(-164, -20, 14), (-164, 18, 12), (-92, 40, 11), (-176, -104, 15), (-48, -104, 13), (-8, -96, 13), (228, -96, 14), (243, -30, 14), (243, 26, 12), (36, PLAZA_Z + 14, 12), (-33, PLAZA_Z + 20, 14)]:
    trees += pine(x, z, h)
for n, (x, z) in enumerate([(22, 22), (39, 34), (24, 40), (-46, 8), (-22, 42), (46, -9), (-46, -9), (-97, -14), (-97, 14), (-97, -22), (-97, 22), (-84, 22), (-88, -20),
                            (96, 30), (96, -30), (128, 14), (200, -12), (-130, -98), (-88, -98), (76, -96), (140, -96), (176, -96), (22, PLAZA_Z + 32), (-24, PLAZA_Z + 32),
                            (38, PLAZA_Z - 14), (-37, PLAZA_Z - 14)]):
    trees += bush(x, z, [LEAF, LEAF_PINK, LEAF_GOLD][n % 3], size=3 + n % 3 * 0.7)

# A little village on the start island
trees += cottage(32, 28, 229, PALE, RED) + stall(37, -15, -112, RED, [RED, AMBER, LEAF]) + stall(-37, -15, 112, NAVY, [PURPLE, LEAF_PINK, AMBER])
signpost = Spot(trees, 16, -15)
signpost.post("SignPost", 0, 0, 0, 9, 0.3, WOOD, "Wood")
for text, y, turn in [("IRON GYM", 8, 90), ("TRACK", 6.6, -90), ("BATTLES", 5.2, 0)]:
    x, z = signpost.where(0, 0.5)
    trees += street_sign("south", x, y, z, 6.4, 1.1, text)
# Old paving round the middle. Some stones have sunk, and a few are missing.
for n, a in enumerate(range(0, 360, 13)):
    if n in (4, 5, 11, 19, 24):
        continue
    out = 15.6 + (n * 7 % 5) * 0.5
    Spot(trees, 0, 0, a + n * 5 % 7).add("PlazaStone", 0, 0.38 + (n * 3 % 4) * 0.05, out, 2.2 + n % 3 * 0.5, 0.5, 1.7 + n % 4 * 0.35, tone(ASH, -0.04 * (n % 4)), "Slate", turn=n * 11 % 17 - 8)

# The Sunken Blade: a champion's sword, taller than a house, left where it fell.
# The rope and paper charms are new. Someone still looks after it.
blade = Spot(trees, 0, -47.2, 8)
lean = tilt(83, 8)
for low, high, wide, tint in ((0, 9, 3.6, STEEL), (9, 18, 3.3, tone(STEEL, 0.12)), (18, 24.5, 3.1, tone(STEEL, 0.2))):
    mid = (low + high) / 2
    blade.add("BladeSteel", mid * 0.123, mid, 0, high - low + 0.3, wide, 0.7, tint, "Metal", rot=lean, solid=low == 0)
    blade.add("BladeEdge", mid * 0.123 + wide / 2, mid - 0.2, 0, high - low + 0.2, 0.5, 0.4, PALE, "Metal", rot=lean)
blade.add("BladeGuard", 3.1, 25.2, 0, 1.1, 6.6, 2, AMBER, "Metal", rot=lean)
blade.add("BladeGrip", 3.6, 29, 0, 6.6, 1.5, 1.3, rgb(74, 48, 56), "Fabric", rot=lean)
for n in range(5):
    blade.add("BladeWrap", 3.22 + n * 0.16, 26.7 + n * 1.2, 0, 0.5, 1.75, 1.5, RED, "Fabric", rot=tilt(83 + (14 if n % 2 else -14), 8))
blade.add("BladePommel", 4.1, 32.6, 0, 1, 2, 1.8, AMBER, "Metal", rot=lean)
for n, (dx, dz, size, turn) in enumerate(((-3.2, 0.8, 3.2, 20), (3.4, 1.2, 2.6, 50), (0.6, 2.4, 2, 10), (-1.6, -1.8, 2.8, 70), (4.9, -1, 1.7, 35))):
    blade.add("BladeRock", dx, size * 0.3, dz, size, size * 0.9, size * 0.8, tone(ROCK, -0.06 * n), "Slate", rot=tilt(12 + n * 9, turn), solid=True)
for n in range(3):
    blade.add("BladeRope", 0.8 + n * 0.05, 6.4 + n * 0.5, 0, 0.5, 4.3, 1.5, rgb(222, 190, 134), "Fabric", rot=lean)
for n, dx in enumerate((-1.1, 0.4, 1.9)):
    blade.add("PaperCharm", dx + 0.4, 4.9 - n * 0.3, 0.9, 0.8, 1.9, 0.08, PALE, "Fabric", rot=tilt(n * 5 - 4, 8))
for n in range(7):  # somebody has been counting
    blade.add("ChalkMark", 0.2 + n * 0.24 + (0.2 if n > 4 else 0), 10.4, 0.38, 0.09, 1, 0.05, PALE, rot=tilt(n * 3 - 8, 8))

# Kairo's camp, beside it. He says it's temporary.
camp = Spot(trees, -11.5, -32, 24)
camp.add("CampMat", 0, 0.32, 0, 7.6, 0.25, 3.2, rgb(196, 178, 112), "Fabric")
camp.add("CampBlanket", 1.5, 0.55, 0.2, 4.2, 0.35, 3, rgb(66, 92, 126), "Fabric", turn=4)
camp.add("CampPillow", -2.8, 0.75, 0, 1.4, 0.6, 2.1, PALE, "Fabric", turn=-9)
for n in range(5):
    a = n * 72 + 12
    camp.add("FireStone", 5.6 + 1.2 * math.cos(math.radians(a)), 0.4, 3 + 1.2 * math.sin(math.radians(a)), 0.9, 0.7, 0.8, tone(STONE, -0.08 * n), "Slate", turn=a)
camp.add("FireLog", 5.6, 0.5, 3, 1.9, 0.35, 0.35, UMBER, "Wood", turn=30)
camp.add("FireLog", 5.6, 0.6, 3, 1.7, 0.35, 0.35, WOOD, "Wood", turn=-40)
camp.add("CampFlame", 5.6, 1.2, 3, 0.8, 1.3, 0.8, rgb(255, 150, 60), "Neon", shape="Ball", children=[light(rgb(255, 170, 90), 14, 0.7)])
for side in (-1, 1):
    camp.post("KettlePole", 5.6 + side * 1.7, 3, 0, 3.6, 0.12, DARK, "Metal")
camp.add("KettleBar", 5.6, 3.5, 3, 3.7, 0.16, 0.16, DARK, "Metal")
camp.add("Kettle", 5.6, 2.5, 3, 1.3, 1.1, 1.3, rgb(70, 76, 84), "Metal", shape="Ball")
for n, (dx, dz, turn) in enumerate(((-4.8, 2.2, 20), (-4.1, 2.8, -15))):
    camp.add("Sandal", dx, 0.35, dz, 0.55, 0.2, 1.3, rgb(214, 178, 110), "Fabric", turn=turn)
for n, tint in enumerate((RED, rgb(84, 126, 118), AMBER)):  # his reading pile
    camp.add("Book", -4.6, 0.45 + n * 0.32, -1.4, 1.5, 0.3, 1.1, tint, "Fabric", turn=n * 17 - 12)
camp.add("Bowl", 3.4, 0.55, 3.4, 0.9, 0.45, 0.9, rgb(182, 74, 58), shape="Ball")
camp.add("Dumpling", 3.4, 0.85, 3.4, 0.45, 0.35, 0.45, PALE, shape="Ball")

for n in range(84):
    cx, cz, w, d = [(0, 0, 44, 44), (-88, 0, 6, 34), (TRACK_X, 0, 40, 24), (0, PLAZA_Z, 38, 38)][n % 4]
    a = rng.uniform(0, math.tau)
    x, z = cx + w * math.cos(a), cz + d * math.sin(a)
    if min(abs(x), abs(z)) > 9 and abs(abs(x) - abs(z)) > 9:  # not on a path
        trees += tuft(x, z)

# A small market by the roads
trees += stall(-19, 28, 90, AMBER, [AMBER, RED, LEAF_PINK]) + stall(-34, 14, 100, LEAF_PINK, [PURPLE, AMBER, RED])

# The small islands and what's on them. src/shared/Islets.luau knows where they are.
CHEST_X, CHEST_Z, RANGE_X, RANGE_Z, SHRINE_X, SHRINE_Z, HIGH = 70, -30, 66, 64, -66, 40, 26
ground += round_island(CHEST_X, CHEST_Z, 12) + round_island(RANGE_X, RANGE_Z, 12, HIGH) + round_island(SHRINE_X, SHRINE_Z, 12, HIGH)
bridges += bridge((46, 0.06, -19.7), (60, 0.06, -25.7), 7)
islets = [disc("TreasureSand", CHEST_X, CHEST_Z, 0.2, 8, 0.4, SAND, "Sand"), sign(CHEST_X, 12, CHEST_Z, "TREASURE", "Fills up every 20 minutes", AMBER, "宝")]
box = Spot(islets, CHEST_X, CHEST_Z, -67)  # facing the bridge
box.add("Chest", 0, 1.8, 0, 4.4, 2.8, 3, tone(WOOD, -0.1), "WoodPlanks", solid=True)
for dx in (-1.9, 0, 1.9):
    box.add("ChestBand", dx, 1.8, 0, 0.4, 2.9, 3.15, AMBER, "Metal")
    box.add("ChestLidBand", dx, 3.75, 0, 0.42, 1.25, 3.2, AMBER, "Metal")
box.add("ChestGold", 0, 3.1, 0, 3.8, 0.5, 2.5, rgb(255, 214, 120), "Metal")
box.add("ChestLid", 0, 3.7, 0, 4.5, 1.1, 3.1, WOOD, "WoodPlanks")
box.add("ChestLidLock", 0, 3.3, 1.65, 0.8, 1, 0.3, rgb(255, 214, 120), "Metal")
for n in range(9):
    box.add("Coin", rng.uniform(-4, 4), 0.45, rng.uniform(2.4, 4.4), 0.7, 0.12, 0.7, rgb(255, 214, 120), "Metal", turn=n * 20)
trees += tree(CHEST_X + 5, CHEST_Z - 7, 7, LEAF_TEAL) + bush(CHEST_X + 7, CHEST_Z + 5, LEAF_PINK) + bush(CHEST_X - 3, CHEST_Z - 9, LEAF_GOLD)

islets += [disc("RangeMat", RANGE_X, RANGE_Z, HIGH + 0.25, 4.5, 0.5, RED, "Fabric"), disc("RangeMatMiddle", RANGE_X, RANGE_Z, HIGH + 0.3, 3, 0.5, PALE, "Fabric"),
           disc("RangeDot", RANGE_X, RANGE_Z, HIGH + 0.35, 1.4, 0.5, RED, "Fabric"), sign(RANGE_X, HIGH + 13, RANGE_Z, "TARGET RANGE", "Tap one to start. Hit 12!", RED, "的")]
frame = Spot(islets, RANGE_X, RANGE_Z, 45)
for side in (-1, 1):
    frame.post("RangePost", side * 9, 6, HIGH, 9, 0.45, RED, "Wood", solid=True)
    frame.add("RangeFlag", side * 9, HIGH + 7.5, 6.6, 1.8, 3, 0.15, PALE, "Fabric")
frame.add("RangeBeam", 0, HIGH + 9.2, 6, 20, 0.7, 0.9, NAVY, "Wood")
for n in range(9):  # nine painted targets, hung in three rows from paper lanterns
    column_, row = n % 3, n // 3
    a = 45 + (column_ - 1) * 32
    tx, tz = Spot([], RANGE_X, RANGE_Z, a).where(0, 17)
    ty = HIGH + 4 + row * 4
    rings = []
    for m, (wide, tint) in enumerate(((1.7, RED), (1.3, PALE), (0.9, RED), (0.45, rgb(255, 214, 120)))):
        rings.append(part("TargetRing" if m else "TargetBoard", (tx, ty, tz), (0.4 + m * 0.16, wide * 2, wide * 2), tint, "SmoothPlastic", "Cylinder", yaw(a - 90), CanCollide=False, CastShadow=False))
    islets.append({"name": f"Target{n + 1}", "className": "Model", "properties": {}, "children": rings})
    islets.append(column("TargetString", tx, tz, ty + 1.6, 1 if row < 2 else 1.6, 0.06, DARK, "Fabric", CanCollide=False, CanQuery=False, CastShadow=False))
    if row == 2:
        islets.append(part("TargetFloat", (tx, ty + 4, tz), (2.2, 2.6, 2.2), rgb(255, 214, 150), "Neon", "Ball", CanCollide=False, CanQuery=False, CastShadow=False))
        islets.append(column("FloatCap", tx, tz, ty + 5.1, 0.3, 0.7, DARK, "Wood", CanCollide=False, CanQuery=False, CastShadow=False))
trees += bush(RANGE_X - 8, RANGE_Z - 3, LEAF, HIGH) + bush(RANGE_X - 2, RANGE_Z - 9, LEAF_PINK, HIGH)

islets += [disc("ShrineFloor", SHRINE_X, SHRINE_Z, HIGH + 0.25, 6.5, 0.5, ASH, "Slate"), disc("ShrineRing", SHRINE_X, SHRINE_Z, HIGH + 0.3, 4.6, 0.5, TEAL, "Neon", Transparency=0.4),
           disc("ShrineSeat", SHRINE_X, SHRINE_Z, HIGH + 0.35, 4.2, 0.5, PALE, "Marble"), sign(SHRINE_X, HIGH + 15, SHRINE_Z, "QUIET SHRINE", "Sit. Breathe. 1.5x boost", TEAL, "静")]
hall = Spot(islets, SHRINE_X, SHRINE_Z, 60)
for dx in (-5.2, 5.2):
    for dz in (-5.2, 5.2):
        hall.post("ShrinePost", dx, dz, HIGH, 7.6, 0.45, RED, "Wood", solid=True)
for step, wide in enumerate((14, 9.6, 5)):
    hall.add("ShrineRoof", 0, HIGH + 8 + step * 1.3, 0, wide, 0.8, wide, NAVY if step % 2 == 0 else tone(NAVY, 0.15), "Slate")
hall.add("ShrineTip", 0, HIGH + 12, 0, 1.4, 1.8, 1.4, AMBER, "Metal", shape="Ball")
for dx in (-1, 1):
    islets += moved(stone_lantern(*hall.where(dx * 4, 9), 60), 0, HIGH, 0)

for n in range(8):  # the sky rings, in a circle over the start island
    a = math.radians(22.5 + n * 45)
    x, y, z = 38 * math.sin(a), 25 + 2 * math.sin(a * 2), 38 * math.cos(a)
    for m in range(16):
        b = math.tau * m / 16
        out, up = 6 * math.cos(b), 6 * math.sin(b)
        ox, oz = math.sin(a), math.cos(a)
        tx, ty, tz = -math.sin(b) * ox, math.cos(b), -math.sin(b) * oz  # along the hoop
        fx, fz = math.cos(a), -math.sin(a)  # along the course
        nx, ny, nz = ty * fz, tz * fx - tx * fz, -ty * fx  # out of the hoop
        spin = [round(v, 5) for v in (tx, nx, fx, ty, ny, 0, tz, nz, fz)]
        islets.append(part(f"SkyRing{n + 1}", (x + out * ox, y + up, z + out * oz), (2.5, 0.6, 0.6), rgb(255, 206, 110) if m % 2 else rgb(255, 232, 178),
                           "Neon" if n == 0 else "SmoothPlastic", rot=spin, CanCollide=False, CanQuery=False, CastShadow=False))

# The AFK island: a quiet place to stand still and keep earning
afk = [disc("Deck", AFK_X, AFK_Z, 0.5, 15, 0.8, WOOD, "WoodPlanks"), disc("DeckRim", AFK_X, AFK_Z, 0.4, 16, 0.8, tone(WOOD, -0.2), "Wood"),
       disc("Rug", AFK_X, AFK_Z, 0.58, 8, 0.2, PURPLE, "Fabric"), disc("RugRing", AFK_X, AFK_Z, 0.62, 6.4, 0.2, PALE, "Fabric"),
       disc("RugMiddle", AFK_X, AFK_Z, 0.66, 5.6, 0.2, tone(PURPLE, 0.25), "Fabric"), path(-76, 76, -85, 85),
       sign(AFK_X, 19, AFK_Z, "AFK ISLAND", "Nap here. Still get stronger", PURPLE, "眠")]
for n, a in enumerate((0, 60, 120, 180, 240, 300)):
    seat = Spot(afk, AFK_X, AFK_Z, a)
    tint = [LEAF_PINK, STEEL, LEAF_GOLD][n % 3]
    seat.post("Cushion", 0, 10.6, 0.5, 0.9, 1.7, tint, "Fabric")
    seat.post("CushionButton", 0, 10.6, 1.4, 0.12, 0.35, PALE, "Fabric")
for a in (75, 195, 315):  # hammocks
    nap = Spot(afk, AFK_X, AFK_Z, a)
    for dx in (-5, 5):
        nap.post("HammockPost", dx, 21, 0, 6.4, 0.4, WOOD, "Wood", solid=True)
        nap.add("HammockRope", dx * 0.8, 4.9, 21, 2.4, 0.14, 0.14, PALE, "Fabric", rot=tilt(35 if dx > 0 else -35, a))
    for n in range(7):
        dx = (n - 3) * 0.95
        nap.add("Hammock", dx, 3.3 + dx * dx * 0.12, 21, 1.1, 0.25, 3, [RED, PALE][n % 2], "Fabric", rot=tilt(dx * 9, a))
    nap.add("Pillow", 2.6, 4.4, 21, 1, 0.6, 2.2, PALE, "Fabric", rot=tilt(24, a))
trees += tree(AFK_X + 25, AFK_Z - 3, 9, LEAF_TEAL) + tree(AFK_X - 4, AFK_Z - 25, 9, LEAF) + pine(AFK_X + 8, AFK_Z + 25, 13)
for dx, dz in ((20, 14), (-25, -5), (-14, -20), (2, 26)):
    trees += bush(AFK_X + dx, AFK_Z + dz, LEAF_PINK)

# Guardian Island, where Stoneheart sleeps. The guardian itself is drawn by the game.
CHAR = rgb(52, 45, 52)
guard = [disc("Arena", GUARD_X, GUARD_Z, 0.12, 36, 0.4, CHAR, "Basalt"), disc("ArenaRing", GUARD_X, GUARD_Z, 0.18, 24, 0.4, EMBER, "CrackedLava"),
         disc("ArenaFloor", GUARD_X, GUARD_Z, 0.22, 22.6, 0.4, tone(CHAR, -0.02), "Basalt"), disc("Seat", GUARD_X, GUARD_Z, 0.7, 8, 0.9, EMBER, "CrackedLava"),
         path(GUARD_X + 34, GUARD_Z, GUARD_X + 42, GUARD_Z, 13), sign(GUARD_X, 34, GUARD_Z, "STONEHEART'S LAIR", "Shh. It's sleeping... for now", RED, "岩")]
for n in range(14):  # cracks of cooling lava, running out from its seat
    a = 90 + 360 * n / 14
    lava = Spot(guard, GUARD_X, GUARD_Z, a)
    for i, (dx, far, long, turn) in enumerate(((0, 12.5, 8, 9), (1.1, 19.4, 7, -14), (-0.4, 27.4, 9, 11))):
        lava.add("Crack", dx * (1 if n % 2 else -1), 0.24, far, 0.5 - i * 0.12, 0.08, long, EMBER, "Neon", turn=turn if n % 2 else -turn, CanQuery=False)
for n in range(12):  # a ring of black stones, and huge ribs that lean over the fight
    a = 90 + 360 * n / 12
    if n in (0, 11, 1):
        continue  # the way in
    stone = Spot(guard, GUARD_X, GUARD_Z, a)
    tall = 9 + n * 5 % 4 * 1.6
    if n % 2:
        for i in range(5):
            stone.add("Rib", 0, 1.4 + i * 3.3, 39.4 - i * i * 0.42, 2.1 - i * 0.32, 4.6, 2.1 - i * 0.32, BONE, "Limestone", solid=i == 0, rot=tilt(0, a))
    else:
        stone.add("StandingStone", 0, tall / 2 - 0.3, 38.5, 5, tall, 2.4, CHAR, "Basalt", solid=True, rot=tilt((n % 3 - 1) * 4, a))
        stone.add("StoneTip", 0.3, tall + 0.8, 38.5, 2.8, 3.4, 1.8, CHAR, "Basalt", rot=tilt(12 if n % 4 else -12, a))
        stone.add("Rune", 0, tall * 0.55, 37.2, 0.4, 2.6, 0.2, EMBER, "Neon")
        stone.add("Rune", 0, tall * 0.55 + 0.7, 37.2, 1.5, 0.35, 0.2, EMBER, "Neon", rot=tilt(30 if n % 2 else -30, a))
for n, (a, far) in enumerate(((52, 32), (128, 33), (232, 33), (310, 32))):  # skulls of whatever fought it before
    skull = Spot(guard, GUARD_X, GUARD_Z, a)
    skull.add("Skull", 0, 1, far, 2.4, 2.1, 2.5, BONE, "Limestone", shape="Ball", turn=180)
    skull.add("SkullJaw", 0, 0.45, far - 1.2, 1.4, 0.8, 1, BONE, "Limestone")
    for side in (-1, 1):
        skull.add("SkullEye", side * 0.45, 1.15, far - 1, 0.55, 0.55, 0.3, rgb(20, 16, 22))
        skull.add("SkullHorn", side * 1.3, 1.9, far, 0.4, 1.7, 0.4, CHAR, "Basalt", rot=tilt(-40 * side, a))
for side in (-1, 1):
    guard += stone_lantern(GUARD_X + 40, GUARD_Z + side * 11, 90)
bridges += shrine_gate(GUARD_X + 39, GUARD_Z, 90)
trees += tree(GUARD_X - 30, GUARD_Z + 27, 11, rgb(92, 26, 34), 0) + tree(GUARD_X - 30, GUARD_Z - 27, 10, rgb(70, 24, 34), 0)

# The element islands -----------------------------------------------------------
# Each has a clear, round floor to fight on, a gate for every bridge, and its
# landmark on the far side, tall enough to see from the start.
def ways_between(x1, z1, x2, z2, r1=LAIR_RADIUS, r2=LAIR_RADIUS):
    """A bridge between two round islands, with a gate at each end."""
    global bridges
    gap = math.dist((x1, z1), (x2, z2))
    dx, dz = (x2 - x1) / gap, (z2 - z1) / gap
    bridges += bridge((x1 + dx * (r1 - 2), 0.06, z1 + dz * (r1 - 2)), (x2 - dx * (r2 - 2), 0.06, z2 - dz * (r2 - 2)))
    turn = math.degrees(math.atan2(dx, dz))
    if r2 == LAIR_RADIUS:
        bridges += shrine_gate(x2 - dx * (r2 - 5), z2 - dz * (r2 - 5), turn)


def lair(x, z, floor, trim, glow, material, title, words, picture):
    """The floor of a boss's island: rings of stone, and glowing lines running out from its seat."""
    items = [disc("Arena", x, z, 0.12, 37, 0.4, trim, material), disc("ArenaRing", x, z, 0.18, 24.4, 0.4, glow, "SmoothPlastic"),
             disc("ArenaFloor", x, z, 0.22, 23, 0.4, floor, material), disc("SeatRim", x, z, 0.55, 9, 0.9, trim, material), disc("Seat", x, z, 0.7, 8, 0.9, glow, "SmoothPlastic"),
             sign(x, 36, z, title, words, glow, picture)]
    for n in range(12):
        line = Spot(items, x, z, 30 * n + 15)
        line.add("Crack", 0, 0.25, 16, 0.5, 0.08, 9, glow, "SmoothPlastic", CanQuery=False)
        line.add("ArenaTile", 0, 0.2, 30.5, 11, 0.2, 0.4, floor, material, CanQuery=False)
        line.add("ArenaTile", 7.4, 0.2, 29.5, 0.4, 0.2, 11, floor, material, turn=-15, CanQuery=False)
    return items


def clear_of(a, gaps, room=17):
    return all(abs((a - gap + 180) % 360 - 180) > room for gap in gaps)


def slope(items, x, z, y, low, high, tall, sides, color, material, turn=0):
    """One tier of a mountain: slabs leaning in, all the way round."""
    lean = math.degrees(math.atan2(low - high, tall))
    long = math.hypot(low - high, tall)
    for n in range(sides):
        side = Spot(items, x, z, turn + 360 * n / sides)
        wide = 2 * math.tan(math.pi / sides) * low * 1.04
        c, s = math.cos(math.radians(lean)), math.sin(math.radians(lean))
        a, _, b, _, _, _, e, _, f = yaw(turn + 360 * n / sides)
        rot = [a, -b * s, b * c, 0, c, s, e, -f * s, f * c]
        side.add("Slope", 0, y + tall / 2, (low + high) / 2 - 1.4, wide, long + 0.6, 3.4, tone(color, 0.05 if n % 2 else -0.06), material, solid=True, rot=[round(v, 5) for v in rot])


def crystal(items, x, z, y, height, wide, color, lean=0, turn=0, solid=True):
    """A six-sided crystal with a point, and a bright heart you can just see."""
    here = Spot(items, x, z, turn)
    for spin in (0, 60, 120):
        frame = tilt(lean, turn)
        c, s = math.cos(math.radians(spin)), math.sin(math.radians(spin))
        a, b, cc, d, e, f, g, h, i = frame
        rot = [round(v, 5) for v in (a * c - cc * s, b, a * s + cc * c, d * c - f * s, e, d * s + f * c, g * c - i * s, h, g * s + i * c)]
        way = (-math.sin(math.radians(lean)), math.cos(math.radians(lean)))
        for up, tall, share, tint in ((height * 0.38, height * 0.8, 1, color), (height * 0.84, height * 0.18, 0.66, tone(color, 0.15)), (height * 0.96, height * 0.13, 0.33, tone(color, 0.35))):
            here.add("Crystal", way[0] * up, y + way[1] * up, 0, wide * share, tall, wide * share * 0.577, tint, "Glass", solid=solid and spin == 0, rot=rot, Transparency=0.12)


ways_between(GUARD_X, GUARD_Z, EMBER_X, EMBER_Z, GUARD_RADIUS)
ways_between(EMBER_X, EMBER_Z, GALE_X, GALE_Z)
ways_between(STORM_X, STORM_Z, TIDE_X, TIDE_Z)
bridges += bridge((235, 0.06, -118), (STORM_X - LAIR_RADIUS + 2, 0.06, -120)) + shrine_gate(STORM_X - LAIR_RADIUS + 5, -120, 90)

# Ember Isle: a volcano, and the forges at its foot
LAVA, MAGMA, IRON = rgb(255, 122, 40), rgb(226, 78, 34), rgb(96, 88, 96)
CRAG = rgb(104, 72, 66)
ember = lair(EMBER_X, EMBER_Z, rgb(112, 76, 68), rgb(84, 58, 56), rgb(255, 150, 70), "Basalt", "EMBER ISLE", "EMBERJAW's kitchen. Bring water", "火")
VX, VZ = EMBER_X - 74, EMBER_Z
ember += round_island(VX, VZ, 34, -2, ASHEN, "Basalt")
slope(ember, VX, VZ, -3, 31, 20, 20, 12, CRAG, "Basalt")
slope(ember, VX, VZ, 16, 21, 12, 18, 12, tone(CRAG, -0.08), "Basalt", 15)
slope(ember, VX, VZ, 33, 13, 8.5, 13, 10, tone(CRAG, -0.16), "Basalt", 8)
ember += [disc("LavaLake", VX, VZ, 44, 8, 1.5, LAVA, "Neon", children=[light(rgb(255, 150, 80), 50, 1)])]
for a, bend in ((62, 9), (100, -8), (146, 10), (250, -7)):  # lava running down it
    for (r1, y1), (r2, y2), wide in (((7.4, 45.5), (12.4, 33), 1.3), ((12.4, 33), (20.6, 16), 1.7), ((20.6, 16), (30.6, -1.4), 2.1)):
        p, q = Spot([], VX, VZ, a + bend * (r1 / 30)), Spot([], VX, VZ, a + bend * (r2 / 30))
        (px, pz), (qx, qz) = p.where(0, r1 + 0.6), q.where(0, r2 + 0.6)
        flow = limb("LavaFlow", (px, y1, pz), (qx, y2, qz), wide, LAVA)
        flow["properties"].update(Material="Neon", CastShadow=False, CanQuery=False)
        ember.append(flow)
for n, (dx, up, dz, wide) in enumerate(((0, 56, 0, 16), (-6, 65, 4, 21), (-15, 75, 7, 27), (-27, 85, 11, 33))):  # its smoke
    ember.append(puff("CloudSmoke", VX + dx, up, VZ + dz, wide, wide * 0.7, wide, tone(rgb(150, 112, 118), n * 0.09), Transparency=0.2 + n * 0.08))
for a in (292, 248, 214, 326):  # forges with glowing mouths
    if not clear_of(a, (7, 188, 90), 18):
        continue
    hut = Spot(ember, EMBER_X, EMBER_Z, a)
    hut.add("Forge", 0, 3, 41, 9, 6, 6, CRAG, "Brick", solid=True)
    hut.add("ForgeTop", 0, 6.4, 41, 10, 0.9, 7, IRON, "DiamondPlate", solid=True)
    hut.add("ForgeArch", 0, 2.6, 37.9, 5, 5, 0.6, IRON, "Metal")
    hut.add("ForgeFire", 0, 2.3, 37.6, 3.8, 3.8, 0.3, LAVA, "Neon")
    for dx in (-1.2, 0, 1.2):
        hut.add("ForgeGrate", dx, 2.3, 37.4, 0.25, 3.9, 0.25, IRON, "Metal")
    hut.post("Chimney", 2.6, 42, 6, 8, 1.3, CRAG, "Brick", solid=True)
    hut.post("ChimneyRim", 2.6, 42, 13.6, 0.9, 1.6, IRON, "Metal")
    hx, hz = hut.where(2.6, 42)
    ember.append(puff("CloudSmoke", hx, 17, hz, 3.4, 3, 3.4, rgb(196, 164, 160), Transparency=0.3))
    ember.append(puff("CloudSmoke", hx - 1, 20, hz + 0.8, 4.8, 4, 4.8, rgb(206, 176, 170), Transparency=0.45))
for a in (60, 122, 160, 232, 308, 34):  # anvils on stumps, and piles of glowing coal
    spot = Spot(ember, EMBER_X, EMBER_Z, a)
    spot.post("AnvilStump", 0, 40.5, 0, 1.6, 1.3, WOOD, "Wood", solid=True)
    spot.add("Anvil", 0, 2.1, 40.5, 1.3, 1, 1.1, IRON, "Metal")
    spot.add("AnvilTop", 0, 2.8, 40.5, 3.4, 0.7, 1.4, tone(IRON, 0.15), "Metal", solid=True)
    spot.post("AnvilHorn", 2.1, 40.5, 2.55, 0.5, 0.45, tone(IRON, 0.15), "Metal")
    spot.add("Hammer", -0.4, 3.35, 40.5, 0.3, 0.3, 2.4, WOOD, "Wood")
    spot.add("HammerHead", -0.4, 3.4, 39.4, 1.3, 0.6, 0.6, tone(IRON, -0.2), "Metal")
    for n, (dx, dz, wide) in enumerate(((4, 40, 2.2), (5.6, 41.4, 1.7), (4.9, 38.6, 1.4))):
        spot.add("Coal", dx, wide * 0.3, dz, wide, wide * 0.8, wide, rgb(70, 48, 48) if n % 2 == 0 else MAGMA, "Basalt" if n % 2 == 0 else "Neon", shape="Ball")
for a in (16, 75, 106, 178, 200, 270):
    rock = Spot(ember, EMBER_X, EMBER_Z, a)
    if clear_of(a, (7, 188, 90), 12):
        rock.add("Fang", 0, 4, 44, 4, 11, 3, CRAG, "Basalt", solid=True, rot=tilt(9, a))
        rock.add("FangTip", -1.4, 10.6, 44, 2.2, 5, 1.8, tone(CRAG, -0.14), "Basalt", rot=tilt(17, a))
lavafall = waterfall(EMBER_X + 15, EMBER_Z + 41, 22, 6)
for item in lavafall:
    tint = {"Stream": LAVA, "Pool": LAVA, "Sheet": MAGMA, "Lip": rgb(255, 176, 90)}.get(item["name"])
    if tint:
        item["properties"].update(Color=tint, Material="Neon", Transparency=0.05)
    if item["name"] == "Mist":
        item["properties"]["Color"] = rgb(226, 160, 140)
# Its pool would cover the floor, so only the fall itself stays.
ember += [item for item in lavafall if item["name"] not in ("Stream", "Pool", "Bank")]

# Tide Isle: coral gardens, and waterfalls from twin peaks
SEA, DEEP = rgb(112, 206, 214), rgb(70, 150, 176)
REEF = [rgb(250, 134, 124), rgb(250, 176, 96), rgb(202, 132, 214), rgb(250, 160, 190), rgb(110, 206, 180)]
tide = lair(TIDE_X, TIDE_Z, rgb(242, 226, 192), rgb(214, 196, 164), rgb(120, 220, 226), "Limestone", "TIDE ISLE", "TIDEMAW swims here. Can you?", "水")
TX, TZ = TIDE_X + 70, TIDE_Z + 4
tide += round_island(TX, TZ, 32, -2, SAND, "Sand") + [disc("Pool", TX - 4, TZ, -1.7, 24, 0.6, SEA, "Glass", Transparency=0.15, CanCollide=False), disc("PoolFloor", TX - 4, TZ, -1.96, 24.6, 0.4, DEEP, "Sand")]
for dz, tall, turn in ((-13, 42, 0), (14, 32, 20)):
    slope(tide, TX + 9, TZ + dz, -3, 13, 9, tall * 0.55, 9, ROCK, "Slate", turn)
    slope(tide, TX + 9, TZ + dz, -3 + tall * 0.53, 9.4, 5, tall * 0.5, 9, tone(ROCK, 0.08), "Slate", turn + 20)
    tide += [disc("PeakGrass", TX + 9, TZ + dz, tall - 1.6, 6.2, 1.6, GRASS, "Grass", **GRASSY)] + tree(TX + 10, TZ + dz + 1, 8, LEAF_TEAL, tall - 1.7)
    for out, top, low, wide in ((-9.8, tall - 1.2, tall * 0.5, 4.4), (-13.8, tall * 0.5, -2, 5.6)):
        tide.append(part("Sheet", (TX + 9 + out, (top + low) / 2, TZ + dz), (0.8, top - low, wide), rgb(170, 226, 236), "Glass", CanCollide=False, CanQuery=False, CastShadow=False, Transparency=0.25))
        tide.append(part("Lip", (TX + 9 + out + 1.4, top + 0.1, TZ + dz), (4, 0.4, wide), FOAM, CanCollide=False, CanQuery=False, CastShadow=False, Transparency=0.2))
        for n in range(3):
            tide.append(puff("Mist", TX + 8 + out, low + 0.8, TZ + dz + (n - 1) * 2.4, 3.6, 2.4, 3.6, FOAM, Transparency=0.4))


def coral(items, x, z, size, color, kind):
    """Branching coral, a cluster of tubes, or a round brain coral."""
    if kind == 0:
        for n in range(5):
            a = 72 * n + size * 40
            mid = around(x, z, a, size * 0.32, size * 0.8)
            items.append(limb("Coral", (x, -0.2, z), mid, size * 0.16, color, True))
            for m in (-1, 1):
                end = around(mid[0], mid[2], a + m * 42, size * 0.3, size * (1.35 + 0.12 * n))
                items += [limb("Coral", mid, end, size * 0.1, tone(color, 0.12)),
                          part("CoralTip", end, (size * 0.26,) * 3, tone(color, 0.4), "SmoothPlastic", "Ball", CanCollide=False, CanQuery=False, CastShadow=False)]
    elif kind == 1:
        for n in range(7):
            px, _, pz = around(x, z, 52 * n, size * 0.42 * (n > 0), 0)
            tall = size * (0.7 + n * 3 % 5 * 0.2)
            items += [column("CoralTube", px, pz, -0.2, tall, size * 0.2, tone(color, -0.05 * (n % 2)), "Sandstone"),
                      disc("CoralMouth", px, pz, tall - 0.12, size * 0.13, 0.1, tone(color, -0.45), CanCollide=False, CanQuery=False)]
    else:
        items.append(part("CoralDome", (x, size * 0.2, z), (size * 1.5,) * 3, color, "Sandstone", "Ball"))
        for n in range(4):
            items.append(part("CoralRidge", (x, size * 0.2, z), (0.22, size * 1.54, size * 1.54), tone(color, 0.3), "SmoothPlastic", "Cylinder", rot=yaw(45 * n), CanCollide=False, CanQuery=False, CastShadow=False))


for n in range(22):
    a = 360 * n / 22 + 4
    if clear_of(a, (182, 90, 270), 13):
        x, z = Spot([], TIDE_X, TIDE_Z, a).where(0, 41 + n % 3 * 1.2)
        coral(tide, x, z, 2.4 + n * 7 % 4 * 0.5, REEF[n % 5], n % 3)
for a in (38, 142, 318, 222):  # giant shells with a pearl
    shell = Spot(tide, TIDE_X, TIDE_Z, a)
    for n in range(7):
        ray = (n - 3) * 13
        shell.add("ShellRib", math.sin(math.radians(ray)) * 2.6, 0.7 + math.cos(math.radians(ray)) * 2.4, 40.4, 1.4, 5, 0.6, [PALE, rgb(250, 200, 190)][n % 2], "Limestone", solid=True, rot=tilt(-ray, a))
    shell.post("ShellBase", 0, 39, 0, 0.7, 3.1, PALE, "Limestone", solid=True)
    shell.add("Pearl", 0, 1.7, 38.6, 1.9, 1.9, 1.9, rgb(236, 246, 255), "SmoothPlastic", shape="Ball", Reflectance=0.2)
for z in (-26, 26):  # a rock arch each side, dripping
    span = Spot(tide, TIDE_X + 34, TIDE_Z + z, 0)
    for side in (-1, 1):
        span.add("ArchRock", side * 6, 5, 0, 4.4, 11, 4.4, ROCK, "Slate", solid=True, rot=tilt(side * 7))
    span.add("ArchRock", 0, 11.2, 0, 13, 3.6, 4.2, tone(ROCK, 0.08), "Slate", solid=True)
    span.add("ArchMoss", 0, 13.1, 0, 11, 0.6, 3.8, GRASS, "Grass", solid=True)
    span.add("Sheet", 0, 5, 0, 7, 9.2, 0.3, rgb(180, 230, 238), "Glass", Transparency=0.45)
tide += waterfall(TIDE_X - 17, TIDE_Z + 40, -23, 7)[-7:]

# Gale Isle: windmills, and kites on the breeze
CANVAS, MINT = rgb(250, 240, 214), rgb(126, 214, 178)
gale = lair(GALE_X, GALE_Z, rgb(212, 216, 190), rgb(176, 186, 156), MINT, "Cobblestone", "GALE ISLE", "GALEWING says hold on to your hat", "風")


def windmill(items, x, z, y, height, degrees):
    """A round tower that narrows, with four canvas sails that face the way it looks."""
    here = Spot(items, x, z, degrees)
    wide = height * 0.2
    for n in range(4):
        here.post("MillWall", 0, 0, y + height * 0.2 * n, height * 0.21, wide * (1 - n * 0.11), PALE if n % 2 == 0 else tone(PALE, -0.06), "Plaster", solid=True)
        here.post("MillBand", 0, 0, y + height * 0.2 * (n + 1) - 0.3, 0.6, wide * (1 - n * 0.11) + 0.2, WOOD, "Wood")
    here.add("MillDoor", 0, y + 2.4, wide + 0.05, 3, 4.8, 0.5, WOOD, "WoodPlanks")
    for up in (0.36, 0.58):
        here.add("MillWindow", 0, y + height * up, wide * 0.87, 1.5, 1.9, 0.5, rgb(255, 214, 140), "Neon")
        here.add("MillSill", 0, y + height * up - 1.1, wide * 0.92, 2.1, 0.3, 0.7, WOOD, "Wood")
    curved_roof(items, x, z, y + height * 0.81, wide * 2.3, wide * 2.3, VERMILION, degrees)
    hub = y + height * 0.76
    here.add("MillAxle", 0, hub, wide * 0.95, 0.9, 0.9, wide * 0.9, WOOD, "Wood")
    here.add("MillHub", 0, hub, wide * 1.42, 1.6, 1.6, 1, tone(WOOD, -0.2), "Wood", shape="Ball")
    long = height * 0.44
    for n in range(4):
        roll = 90 * n + 22
        c, s = math.cos(math.radians(roll)), math.sin(math.radians(roll))
        here.add("SailArm", -s * long / 2, hub + c * long / 2, wide * 1.45, 0.4, long, 0.4, WOOD, "Wood", rot=tilt(roll, degrees))
        here.add("SailCloth", -s * long * 0.6 + c * 1.5, hub + c * long * 0.6 + s * 1.5, wide * 1.42, 2.6, long * 0.7, 0.16, CANVAS if n % 2 else rgb(250, 186, 150), "Fabric", rot=tilt(roll, degrees))
        for k in range(3):
            up = long * (0.36 + 0.24 * k)
            here.add("SailLath", -s * up + c * 1.5, hub + c * up + s * 1.5, wide * 1.47, 2.8, 0.16, 0.16, WOOD, "Wood", rot=tilt(roll, degrees))


GX, GZ = GALE_X - 66, GALE_Z - 2
gale += round_island(GX, GZ, 28, -1, MEADOW)
slope(gale, GX, GZ, -2, 24, 15, 7, 12, GRASS, "Grass")
gale.append(disc("HillTop", GX, GZ, 4.8, 15.6, 3, MEADOW, "Grass", **GRASSY))
windmill(gale, GX, GZ, 4.6, 40, 90)
for a, tall in ((318, 24), (232, 20)):
    x, z = Spot([], GALE_X, GALE_Z, a).where(0, 41)
    windmill(gale, x, z, 0, tall, a + 180)


def kite(items, x, y, z, degrees, size, color, foot):
    """A diamond kite with a ribbon tail, tied to a peg in the grass."""
    here = Spot(items, x, z, degrees)
    here.add("KiteCloth", 0, y, 0, size, size, 0.12, color, "Fabric", rot=tilt(45, degrees))
    here.add("KiteCloth", 0, y, 0.08, size * 0.56, size * 0.56, 0.12, CANVAS, "Fabric", rot=tilt(45, degrees))
    here.add("KiteSpar", 0, y, -0.1, 0.16, size * 1.4, 0.16, WOOD, "Wood")
    here.add("KiteSpar", 0, y, -0.1, size * 1.4, 0.16, 0.16, WOOD, "Wood")
    for n in range(5):
        here.add("KiteTailFlag", math.sin(n * 1.1) * 0.8, y - size * 0.8 - n * 1.25, -0.2, 1.2 - n * 0.12, 0.9, 0.1, [color, CANVAS][n % 2], "Fabric", rot=tilt(35 if n % 2 else -35, degrees))
    line = limb("KiteString", (x, y, z), (foot[0], 0.2, foot[1]), 0.05, PALE)
    line["properties"].update(CastShadow=False, CanQuery=False, CanCollide=False)
    items += [line, column("KitePeg", foot[0], foot[1], 0, 1, 0.25, WOOD, "Wood")]


for n, (a, far, up) in enumerate(((52, 48, 26), (126, 50, 32), (160, 46, 23), (274, 50, 30), (346, 47, 25), (206, 50, 36))):
    x, z = Spot([], GALE_X, GALE_Z, a).where(0, far)
    kite(gale, x, up, z, a + 180, 5 + n % 3, [RED, STEEL, AMBER, PURPLE, LEAF_PINK, MINT][n], Spot([], GALE_X, GALE_Z, a).where(3, 41))
for n in range(12):  # posts of ribbons and bells round the edge
    a = 30 * n + 15
    if clear_of(a, (8, 90, 318, 232), 12):
        pole = Spot(gale, GALE_X, GALE_Z, a)
        pole.post("RibbonPole", 0, 42.5, 0, 9, 0.28, WOOD, "Wood", solid=True)
        pole.add("RibbonArm", 0, 8.4, 42.5, 4.4, 0.35, 0.35, WOOD, "Wood")
        for dx, tint in ((-1.8, VERMILION), (0, CANVAS), (1.8, MINT)):
            pole.add("BannerRibbon", dx, 6.4, 42.5, 0.9, 3.8, 0.1, tint, "Fabric", rot=tilt(6 if n % 2 else -6, a))
        pole.add("WindBell", 0, 9.4, 42.5, 0.9, 1, 0.9, AMBER, "Metal", shape="Ball")
for n in range(9):  # rocks the wind holds up
    a = 40 * n + 20
    x, z = Spot([], GALE_X, GALE_Z, a).where(0, 60 + n % 3 * 7)
    y, wide = 6 + n * 5 % 4 * 5, 4 + n % 3 * 1.6
    gale += [disc("DriftGrass", x, z, y, wide, 1, MEADOW, "Grass", **GRASSY), part("DriftRock", (x, y - 2, z), (wide * 1.4, 2.8, wide * 1.4), ROCK, "Slate", rot=yaw(a)),
             part("DriftRock", (x, y - 4.2, z), (wide * 0.7, 2.4, wide * 0.7), ROCK_DARK, "Slate", rot=yaw(a + 40))]
gale += tree(*Spot([], GALE_X, GALE_Z, 60).where(0, 41), 9, LEAF_GOLD) + tree(*Spot([], GALE_X, GALE_Z, 150).where(0, 41), 10, LEAF_TEAL)

# Storm Isle: crystals under a dark cloud. The lightning is still, never flashing.
VOLT, AMETHYST, INDIGO = rgb(255, 226, 120), rgb(156, 128, 230), rgb(104, 112, 214)
storm = lair(STORM_X, STORM_Z, rgb(122, 114, 160), rgb(92, 86, 128), VOLT, "Slate", "STORM ISLE", "VOLTUSK is shocked to see you", "雷")
SX2, SZ2 = STORM_X + 68, STORM_Z - 6
storm += round_island(SX2, SZ2, 28, -2, DUSK, "Slate")
crystal(storm, SX2, SZ2, -3, 74, 13, AMETHYST)
for n, (a, far, tall, lean) in enumerate(((20, 11, 44, 9), (95, 13, 34, 14), (165, 11, 50, 8), (230, 13, 30, 16), (300, 12, 40, 11), (60, 21, 18, 22), (200, 21, 20, 20), (330, 21, 16, 24), (130, 21, 15, 24))):
    x, z = Spot([], SX2, SZ2, a).where(0, far)
    crystal(storm, x, z, -3, tall, 4 + tall * 0.08, [INDIGO, AMETHYST, tone(AMETHYST, 0.2)][n % 3], -lean, a - 90)
storm.append(part("SpireHeart", (SX2, 26, SZ2), (4, 44, 4), rgb(226, 208, 255), "Neon", CanCollide=False, CanQuery=False, CastShadow=False, children=[light(rgb(190, 160, 255), 55, 0.9)]))
for n in range(16):
    a = 22.5 * n + 8
    if clear_of(a, (2, 274, 90), 15):
        x, z = Spot([], STORM_X, STORM_Z, a).where(0, 42)
        crystal(storm, x, z, -0.6, 8 + n * 5 % 4 * 3, 2.6, [AMETHYST, INDIGO][n % 2], (n % 3 - 1) * 9, a)
        for m, (dx, dz, tall) in enumerate(((3, -1, 4.5), (-2.6, -1.4, 3.4))):
            x, z = Spot([], STORM_X, STORM_Z, a).where(dx, 42 + dz)
            crystal(storm, x, z, -0.4, tall, 1.3, tone(INDIGO, 0.2), 18 - 36 * m, a, solid=False)
for a in (45, 135, 225, 315):  # iron rods that hold a steady spark
    rod_at = Spot(storm, STORM_X, STORM_Z, a)
    rod_at.post("RodFoot", 0, 38.6, 0, 1.4, 1.6, SLATE, "Slate", solid=True)
    rod_at.post("Rod", 0, 38.6, 1.2, 10, 0.3, IRON, "Metal", solid=True)
    for up in (4, 6.4, 8.8):
        rod_at.post("RodCoil", 0, 38.6, up, 0.5, 0.9, AMBER, "Metal")
    rod_at.add("RodSpark", 0, 12, 38.6, 1.7, 1.7, 1.7, VOLT, "Neon", shape="Ball")
for n in range(15):  # the storm cloud over the spire
    a, far = 137.5 * n, math.sqrt(n) * 8.4
    x, z = Spot([], SX2, SZ2, a).where(0, far)
    wide = 34 - n * 0.9
    storm.append(puff("Cloud", x, 88 + n % 3 * 4, z, wide, wide * 0.5, wide * 0.9, [rgb(112, 96, 146), rgb(134, 110, 160), rgb(94, 84, 130)][n % 3]))
for a, reach in ((20, 19), (150, 22), (265, 20)):  # lightning, as a painter would draw it
    points = []
    for n, (share, up) in enumerate(((1.1, 80), (0.86, 70), (1.0, 66), (0.7, 53), (0.84, 50), (0.5, 38))):
        x, z = Spot([], SX2, SZ2, a + n * 3).where(0, reach * share)
        points.append((x, up, z))
    for n, (p, q) in enumerate(zip(points, points[1:])):
        bolt = limb("StarBolt", p, q, 0.55 - n * 0.07, VOLT)
        bolt["properties"].update(Material="Neon", CastShadow=False, CanQuery=False, CanCollide=False)
        storm.append(bolt)

# Clouds below and around, and small islands in the distance
sky = []
for n in range(54):
    a, far = rng.uniform(0, math.tau), math.sqrt(rng.uniform(0, 1)) * 620
    x, z, y = far * math.cos(a), 20 + far * math.sin(a), rng.uniform(-128, -92)
    wide = rng.uniform(90, 170)
    tint = CLOUD if n % 3 else CLOUD_PINK
    sky.append(puff("Cloud", x, y, z, wide, wide * 0.26, wide * 0.72, tint, Transparency=0.12))
    sky.append(puff("Cloud", x + wide * 0.26, y + wide * 0.09, z + wide * 0.1, wide * 0.5, wide * 0.26, wide * 0.44, tint, Transparency=0.12))


def cumulus(x, y, z, size):
    """A tall painted cloud: warm shadow below, bright heaped tops."""
    items = []
    for dx, up, wide, color in [(0, 0, 1.5, CLOUD_PINK), (-0.55, 0.05, 0.8, tone(CLOUD_PINK, -0.08)), (0.6, 0.04, 0.85, tone(CLOUD_PINK, -0.05)), (-0.3, 0.3, 0.8, CLOUD),
                                (0.32, 0.34, 0.85, CLOUD), (0, 0.6, 0.78, tone(CLOUD, 0.25)), (0.22, 0.86, 0.5, tone(CLOUD, 0.45)), (-0.2, 0.8, 0.44, tone(CLOUD, 0.4))]:
        along = math.atan2(-x, z)  # spread sideways, as seen from the start
        items.append(puff("Cloud", x + math.cos(along) * dx * size, y + up * size, z + math.sin(along) * dx * size, wide * size, wide * size * 0.62, wide * size, color))
    return items


for n in range(11):
    a, far = math.tau * n / 11 + rng.uniform(-0.15, 0.15), rng.uniform(560, 680)
    sky += cumulus(far * math.cos(a), rng.uniform(-60, 10), far * math.sin(a), rng.uniform(110, 170))
# Small islands far out, for flyers. Each has a bell that refills your flight, a
# lost scroll and a spirit blossom. src/shared/Islets.luau knows where they are.
SKY = [(-305, 22, 86, 15), (-175, 62, 40, 11), (300, 40, 110, 18), (240, 66, -60, 12), (60, 74, -270, 20), (-122, 38, -292, 12),
       (-230, 12, 190, 20), (215, 14, 215, 22), (-262, 30, -184, 16), (262, 34, -196, 18), (-60, 18, -330, 27)]


def wonders(n, x, z, r, y):
    items = []
    here = Spot(items, x, z, math.degrees(math.atan2(-x, -z)))  # facing the start island
    front = r * 0.52
    here.add("PedestalFoot", 0, y + 0.3, front, 3.2, 0.6, 3.2, ASH, "Slate", solid=True)
    here.add("Pedestal", 0, y + 1.5, front, 1.8, 2, 1.8, STONE, "Slate", solid=True)
    here.add("PedestalTop", 0, y + 2.65, front, 2.6, 0.4, 2.6, ASH, "Slate", solid=True)
    turn = tilt(0, here.degrees)
    sx, sz = here.where(0, front)
    items.append(part(f"Scroll{n}", (sx, y + 3.7, sz), (2, 0.8, 0.8), rgb(250, 232, 196), "Fabric", "Cylinder", turn, CanCollide=False, CanQuery=False, CastShadow=False))
    items.append(part(f"Scroll{n}", (sx, y + 3.7, sz), (0.35, 0.9, 0.9), RED, "Fabric", "Cylinder", turn, CanCollide=False, CanQuery=False, CastShadow=False))
    for end in (-1.1, 1.1):
        ex, ez = here.where(end, front)
        items.append(part(f"Scroll{n}", (ex, y + 3.7, ez), (0.3, 0.55, 0.55), AMBER, "Metal", "Cylinder", turn, CanCollide=False, CanQuery=False, CastShadow=False))
    # The bell, in a red wooden frame
    side = -r * 0.5
    for dx in (-2, 2):
        here.post("BellPost", side + dx, front * 0.4, y, 7, 0.32, RED, "Wood", solid=True)
    here.add("BellBeam", side, y + 6.9, front * 0.4, 6, 0.6, 0.8, NAVY, "Wood")
    here.add("BellBeam", side, y + 5.9, front * 0.4, 4.4, 0.35, 0.4, RED, "Wood")
    here.post("BellCord", side, front * 0.4, y + 5.1, 0.8, 0.08, DARK, "Fabric")
    bx, bz = here.where(side, front * 0.4)
    for top, wide, tall in ((5.2, 0.7, 0.5), (4.8, 1.05, 1.3), (3.6, 1.3, 0.5)):
        items.append(column(f"Bell{n}", bx, bz, y + top - tall, tall, wide, tone(AMBER, -0.1 if tall > 1 else 0.1), "Metal", CanCollide=False, CanQuery=False, CastShadow=False))
    # The blossom: petals round a glowing heart
    fx, fz = here.where(r * 0.5, front * 0.9)
    items.append(column("BlossomStem", fx, fz, y, 1.6, 0.12, LEAF_TEAL, "Grass", CanCollide=False, CanQuery=False, CastShadow=False))
    items.append(part(f"Blossom{n}", (fx, y + 1.9, fz), (0.9, 0.9, 0.9), rgb(255, 226, 150), "Neon", "Ball", CanCollide=False, CanQuery=False, CastShadow=False))
    for m in range(6):
        a = math.tau * m / 6
        items.append(puff(f"Blossom{n}", fx + math.cos(a) * 0.85, y + 1.75, fz + math.sin(a) * 0.85, 1.1, 0.45, 1.1, rgb(255, 168, 206)))
    return items


sky += pagoda(-60, -330, 18) + tree(-40, -319, 12, LEAF_PINK, 18) + tree(-80, -321, 11, LEAF, 18)
for n, (x, y, z, r) in enumerate(SKY):
    sky += round_island(x, z, r, y)
    islets += wonders(n + 1, x, z, r, y)
    if r == 27:
        continue  # the pagoda's
    face = Spot([], x, z, math.degrees(math.atan2(-x, -z)))
    sky += bush(*face.where(-r * 0.75, r * 0.2), [LEAF_PINK, LEAF_GOLD, LEAF][n % 3], y) + bush(*face.where(r * 0.72, -r * 0.05), [LEAF, LEAF_PINK, LEAF_TEAL][n % 3], y)
    sky += moved(stone_lantern(*face.where(r * 0.3, r * 0.78), face.degrees), 0, y, 0)
    sky += tree(*face.where(r * 0.25, -r * 0.4), r * 0.6, [LEAF, LEAF_TEAL][r % 2], y)
    if r >= 17:
        sky += cottage(*face.where(-r * 0.3, -r * 0.35), face.degrees, [PALE, ASH][r % 2], [RED, NAVY, GREEN][r % 3], y)

# Iron Gym (west): a building you walk into. The door faces spawn, and the
# middle of the room stays clear so the tutorial line leads straight in.
SX, GW, GD, GH = GYM_X, 60, 50, 20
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
for u, z in [(-15, -10), (-15, 10), (3, -10), (3, 10), (20, 0)]:
    box("LampCord", u, 17, z, 0.15, 5, 0.15, DARK, CanCollide=False)
    gym.append(column("LampShade", SX + u, z, 13.7, 1, 1.5, DARK, "Metal", CanCollide=False))
    gym.append(column("LampBulb", SX + u, z, 13.4, 0.3, 1, rgb(188, 156, 108), "Neon", CanCollide=False,
                      children=[light(rgb(255, 214, 160), 30, 0.9)]))

# Outside: awnings, planters, ivy, side windows and things on the roof
for z in (-16, 16):
    for n in range(8):
        box("Awning", 33, 12.2, z - 7.9 + n * 2.25, 4.4, 0.3, 2.25, PALE if n % 2 else RED, "Fabric", rot=tilt(-20), CanCollide=False)
    box("Planter", 32.6, 0.9, z, 1.8, 1.6, 14, WOOD, "WoodPlanks")
    for n in range(5):
        gym += [puff("PlanterBush", SX + 32.6, 2.2, z - 5.6 + n * 2.8, 2, 2, 2.4, [LEAF, LEAF_PINK][n % 2])]
for z, side in ((-26.2, -1), (26.2, 1)):
    for u in (-20, -5, 10):
        box("SideWindow", u, 9, z, 7, 7, 0.4, rgb(255, 226, 170))
        box("SideFrame", u, 12.8, z, 8, 0.7, 0.8, STONE, "Slate")
        box("SideSill", u, 5.2, z, 8, 0.7, 1.2, STONE, "Slate")
        for du in (-3.5, 0, 3.5):
            box("SideBar", u + du, 9, z, 0.4, 7, 0.6, DARK, "Metal")
    for u in (-28, -12.5, 2.5, 20):
        box("Buttress", u, 9, z + side * 0.4, 2, 18, 1.4, tone(BRICK, -0.12), "Brick")
    for n in range(7):
        gym.append(puff("Ivy", SX + 24 + n % 3 * 1.7, 2 + n * 2.2, z + side * 0.3, 3.4, 3, 1.2, tone(LEAF, -0.1 + n % 3 * 0.08)))
for u, z, w in [(-18, -12, 7), (-16, 10, 6), (8, 14, 5)]:
    box("RoofUnit", u, GH + 2.6, z, w, 3.4, 5, ASH, "Metal")
    box("RoofVent", u, GH + 2.6, z + 2.6, w - 1.4, 2.2, 0.2, DARK, "Metal")
    gym.append(column("RoofFan", SX + u, z, GH + 4.3, 0.4, 1.8, IRON, "Metal"))
gym += [column("WaterTank", SX - 2, -14, GH + 4, 7, 3.4, WOOD, "WoodPlanks"), column("TankBand", SX - 2, -14, GH + 5.5, 0.4, 3.5, DARK, "Metal"),
        column("TankBand", SX - 2, -14, GH + 9, 0.4, 3.5, DARK, "Metal"), column("TankLid", SX - 2, -14, GH + 11, 0.8, 3.8, RED, "Metal")]
for du in (-2.2, 2.2):
    for dz in (-2.2, 2.2):
        box("TankLeg", -2 + du, GH + 2.5, -14 + dz, 0.5, 3.4, 0.5, DARK, "Metal")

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
# src/client/Workout.luau draws the coach here.
coach = [part("Spot", (SX + 22, 0.6, 17), (1, 1, 1), DARK, Transparency=1, CanCollide=False, CanQuery=False)]
gym.append(sign(SX + 32, 29, 0, "IRON GYM", "Pop the bubbles for 3x", RED, "力"))

# Stamina Track (east): a running loop around a garden
OX, OZ, LANE = 140, 90, 16
CLAY = rgb(190, 116, 92)
rims = [(TRACK_X, -OZ / 2 + LANE / 2, OX, LANE), (TRACK_X, OZ / 2 - LANE / 2, OX, LANE),
        (TRACK_X - OX / 2 + LANE / 2, 0, LANE, OZ - 2 * LANE), (TRACK_X + OX / 2 - LANE / 2, 0, LANE, OZ - 2 * LANE)]
track = [part("Lane", (x, -0.15, z), (w, 0.8, d), CLAY, "Ground") for x, z, w, d in rims]
for inset, tint in ((0.5, PALE), (LANE / 2, rgb(214, 160, 136)), (LANE - 0.5, PALE)):
    w, d = OX - 2 * inset, OZ - 2 * inset
    for x, z, sx, sz in [(0, -d / 2, w, 0.4), (0, d / 2, w, 0.4), (-w / 2, 0, 0.4, d), (w / 2, 0, 0.4, d)]:
        track.append(part("Line", (TRACK_X + x, 0.25, z), (sx, 0.12, sz), tint, CanCollide=False, CastShadow=False))
paint = Spot(track, TRACK_X, 0)
for row in range(2):
    for n in range(8):
        paint.add("StartLine", -OX / 2 + 1 + n * 2, 0.29, -11 + row * 2, 2, 0.08, 2, PALE if (row + n) % 2 else UMBER)
for x, z, degrees in [(-35, OZ / 2 - 8, 90), (35, OZ / 2 - 8, 90), (-35, 8 - OZ / 2, 90), (35, 8 - OZ / 2, 90), (62, 0, 0), (-62, 12, 0)]:
    for side in (-1, 1):  # arrows point both ways, because runners can go either way round
        mark = Spot(track, TRACK_X + x, z, degrees)
        for dx in (-1, 1):
            mark.add("LaneArrow", dx * 1.1, 0.29, side * 3.4, 0.5, 0.08, 3, rgb(222, 172, 150), turn=dx * side * -45)

# The garden in the middle: a pond, a windmill, flower beds and picnic spots
garden = Spot(track, TRACK_X, 0)
garden.post("PondEdge", 14, 2, 0, 0.35, 15, STONE, "Slate")
garden.post("Pond", 14, 2, 0, 0.42, 14, WATER, "Glass", Transparency=0.1)
for dx, dz, wide in [(8, 6, 1.6), (20, -4, 1.9), (22, 7, 1.3), (12, -6, 1.2)]:
    garden.post("LilyPad", dx, dz, 0.42, 0.1, wide, LEAF, "Grass")
    garden.add("Lotus", dx, 0.8, dz, 0.9, 0.7, 0.9, LEAF_PINK, shape="Ball")
garden.post("MillStep", -26, -4, 0, 0.8, 9, STONE, "Slate", solid=True)
for n, (radius, tall) in enumerate([(6.6, 8), (5.8, 8), (5, 8)]):
    garden.post("Mill", -26, -4, 0.8 + n * 8, tall, radius, rgb(236, 224, 204) if n % 2 == 0 else rgb(226, 210, 188), "Concrete", solid=True)
for n, radius in enumerate((6, 4.4, 2.8, 1.2)):
    garden.post("MillRoof", -26, -4, 24.8 + n * 1.8, 1.8, radius, BLOOD, "WoodPlanks", CastShadow=True)
garden.add("MillDoor", -26, 3.4, 2.6, 3.4, 5.2, 0.6, WOOD, "WoodPlanks")
garden.add("MillWindow", -26, 13, 1.9, 2, 2.4, 0.5, rgb(255, 216, 158), "Neon")
garden.add("MillAxle", -26, 21, 2.6, 1.2, 1.2, 4, DARK, "Wood")
for n in range(4):  # the sails
    lean = 20 + n * 90
    c, s = math.cos(math.radians(lean)), math.sin(math.radians(lean))
    x, z = garden.where(-26 - s * 7.5, 4.2)
    for name, wide, tall, shift, tint, material in (("SailArm", 0.5, 15, 0, WOOD, "Wood"), ("Sail", 2.8, 11.5, 1.6, PALE, "Fabric")):
        track.append(part(name, (x + c * shift, 21 + c * 7.5 + s * shift, z + (0.2 if name == "Sail" else 0)), (wide, tall, 0.25), tint, material, rot=tilt(lean),
                          CanCollide=False, CanQuery=False))
for dx, dz, w in [(-2, -20, 26), (32, -21, 16), (-34, 21, 20), (4, 23, 22), (36, 21, 14)]:
    garden.add("FlowerBed", dx, 0.3, dz, w, 0.9, 3, DIRT, "Ground")
    for n in range(int(w // 2)):
        garden.add("Flower", dx - w / 2 + 1 + n * 2, 1.3, dz + (n % 3 - 1) * 0.8, 0.9, 0.9, 0.9, [LEAF_PINK, LEAF_GOLD, PALE, BLOOD][n % 4], shape="Ball")
        garden.add("Stem", dx - w / 2 + 1 + n * 2, 0.9, dz + (n % 3 - 1) * 0.8, 0.15, 0.8, 0.15, GRASS_DARK, "Grass")
for dx, dz, tint in [(-10, 12, BLOOD), (38, 8, STEEL)]:
    garden.add("Blanket", dx, 0.08, dz, 7, 0.14, 5, tint, "Fabric", turn=12)
    garden.add("Basket", dx + 1.6, 0.8, dz - 0.6, 1.8, 1.2, 1.2, UMBER, "Wood", turn=30)
for dx, dz, degrees in [(14, -16, 0), (14, 20, 180), (-42, -10, 90)]:
    bench(track, TRACK_X + dx, dz, degrees)
for dx, dz, h, tint in [(-40, 12, 9, LEAF), (-44, -20, 10, LEAF_TEAL), (0, -10, 8, LEAF_GOLD), (44, -6, 9, LEAF_TEAL), (30, 14, 8, LEAF)]:
    track += tree(TRACK_X + dx, dz, h, tint)

# Around the outside: a fence, benches, a water stand and the arch you come in by
for z in (-52, 52):
    railing(track, TRACK_X - 62, z, TRACK_X + (62 if z < 0 else 36), z, 9)
railing(track, TRACK_X + 77, -36, TRACK_X + 77, 36, 9)
for z in (-20, 20):
    bench(track, TRACK_X - 77, z, 90)
for x, z in [(TRACK_X - 77, -30), (TRACK_X - 77, 30), (TRACK_X + 74, -48), (TRACK_X + 74, 48)]:
    track += lamp(x, z)
stand = Spot(track, TRACK_X - 76, 12, 90)
stand.add("StandTable", 0, 1.8, 0, 6, 2.8, 2.4, WOOD, "WoodPlanks", solid=True)
stand.add("StandRoof", 0, 8, 0, 7, 0.4, 4, GREEN, "Fabric")
for dx in (-3.2, 3.2):
    stand.add("StandPole", dx, 4.4, -1.6, 0.3, 7.6, 0.3, DARK, "Metal")
for n in range(6):
    stand.post("Cup", -2.4 + n * 0.6, 0.4 if n % 2 else -0.3, 3.2, 0.5, 0.22, PALE)
stand.post("WaterTank", 2, 0, 3.2, 2, 0.8, STEEL, "Glass", Transparency=0.3)
for z in (-8, 8):
    track.append(part("ArchPost", (TRACK_X - 80, 7, z), (1.5, 14, 1.5), WOOD, "Wood"))
track.append(sign(TRACK_X - 72, 24, 0, "STAMINA TRACK", "Dodge the runners for 3x", GREEN, "走"))

# Aura Plaza (south): a ring of old stone pillars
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
aura.append(sign(AX, 21, -27, "AURA PLAZA", "Stand still. Glow up. 2x aura", PURPLE, "気"))
for i in range(4):
    aura += stone_lantern(*[round(v, 2) for v in around(AX, 0, 45 * i * 2 + 45, 28, 0)[::2]], 0)
for i in range(14):
    aura += spirit_flower(*[round(v, 2) for v in around(AX, 0, 360 / 14 * i + 8, 29 + i % 3 * 1.6, 0)[::2]], 1.5 + i % 3 * 0.5)

aura = moved(aura, -AX, 0, PLAZA_Z)
elder = spirit_tree(0, PLAZA_Z, 1.4)

# Meditation arenas, each on its own island above the one before
ARX, ARR = 224, 21
arenas, gates = [], []


def petal_tree(x, z, h, color):
    return [column("Trunk", x, z, 0.6, h, 0.6, WOOD, "Wood"),
            part("Blossom", (x, h + 2, z), (8, 6, 8), color, "Grass", "Ball", CanCollide=False),
            part("Blossom", (x + 2.5, h + 0.6, z + 1.5), (5, 4, 5), color, "Grass", "Ball", CanCollide=False)]


def beside(index, z):
    """Where an arena's sign floats: to one side, so it never hides the landmark."""
    x2, z2, _ = CLIMB[index - 1]
    out = math.atan2(z2 - PLAZA_Z, x2) - 1.25
    return round(ARX + 25 * math.cos(out), 2), 17, round(z + 25 * math.sin(out), 2)


def arena(index, z, title, bonus, base, glow, middle):
    items = [disc("Base", ARX, z, 0.8, ARR, 0.9, base, "Slate"), disc("Glow", ARX, z, 0.95, 13, 0.9, glow, "SmoothPlastic"),
             disc("Middle", ARX, z, 1.05, 12, 0.9, middle, "Slate"), disc("Heart", ARX, z, 1.15, 4, 0.9, glow, "Neon", children=[light(glow, 30, 0.8)]),
             sign(*beside(index, z), title, f"Rebirth {CLIMB_REBIRTHS[index - 1]}: {bonus}x aura", glow, ["桜", "炎", "氷", "宙", "月", "龍", "書", "暁"][index - 1], math.degrees(math.atan2(*CLIMB[index - 1][:2])))]
    # The gate is see-through, so everyone can see what they are working for.
    walls = []
    for i in range(16):
        angle = 360 / 16 * i
        a = math.radians(angle)
        x2, z2 = ARX + (ARR + 1) * math.cos(a), z + (ARR + 1) * math.sin(a)
        walls.append(part("Gate", (x2, 9, z2), (0.5, 18, 8.8), glow, rot=yaw(-angle), Transparency=0.82, CanQuery=False))
    gates.append(folder(f"Arena{index}", walls))
    return items


def around(count, radius, z, start=0):
    for i in range(count):
        a = math.radians(start + 360 / count * i)
        yield i, round(ARX + radius * math.cos(a), 2), round(z + radius * math.sin(a), 2)


BLOSSOM, LAVA, ICE, COSMIC = rgb(238, 172, 188), rgb(222, 112, 66), rgb(160, 204, 222), rgb(142, 120, 212)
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

exec(compile((Path(__file__).parent / "landmarks.py").read_text(), "landmarks.py", "exec"))  # the later islands, and a landmark for each

for i, (x, z, y) in enumerate(CLIMB):  # they were laid out in a row, so carry each one up to its island
    for group in (arenas[i], gates[i]):
        moved([group], round(x - ARX, 3), y, round(z + 48 * i, 3))

# Brawl Yard (north-west)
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
for dx, dz in [(-40, -70), (40, -70), (-40, 20), (40, 20)]:
    brawl += lamp(BX + dx, BZ + dz)
brawl.append(sign(BX, 31, GZ, "BRAWL YARD", "Train all 3 stats at once", RED, "戦"))
cover = []


def cover_block(x, z, w, d, color, material, **props):
    """The solid middle of a piece of cover. Bots steer around these."""
    cover.append(part("Cover", (x, 2.9, z), (w, 5.2, d), color, material, **props))
    return Spot(brawl if x < -190 else arena_lot, x, z)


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

moved(brawl, BRAWL_X - BX, 0, BRAWL_Z - BZ)
moved(cover, BRAWL_X - BX, 0, BRAWL_Z - BZ)

# Aura Arena (north-east): three courts, so three matches can run at once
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
arena_lot += street_sign("south", 0, 16.4, -221, 56, 2.6, "1v1   2v2   3v3   Win Ryo")

moved(arena_lot, ARENA_X, 0, ARENA_Z + 272)
moved(cover[8:], ARENA_X, 0, ARENA_Z + 272)

# The Endless Tower: ten floors that wind up round a great pagoda, far ahead. The
# only way in is the BATTLE menu. src/shared/Climb.luau has the same numbers. The
# floors are one model, so the server can copy and turn it when more people climb.
TOWER_X, TOWER_Y, TOWER_Z, TOWER_R, TOWER_RISE, TOWER_HALF, STOREYS = 111, 10, -410, 84, 14, 22, 10
tower, spiral = [], []


def storey_at(n):
    angle = math.radians((n - 1) * 45)
    return TOWER_X + math.sin(angle) * TOWER_R, TOWER_Y + (n - 1) * TOWER_RISE, TOWER_Z + math.cos(angle) * TOWER_R


def way_up(n):
    """Which way the stairs leave floor n, how far to the side they are, and the gap to cross."""
    x, _, z = storey_at(n)
    nx, _, nz = storey_at(n + 1)
    dx, dz = nx - x, nz - z
    if abs(dx) > abs(dz):
        return (math.copysign(1, dx), 0), (0, dz / 2), abs(dx) - TOWER_HALF * 2
    return (0, math.copysign(1, dz)), (dx / 2, 0), abs(dz) - TOWER_HALF * 2


def edge_wall(x, y, z, way, side, name):
    """An unseen wall along one edge, with an opening 12 wide if the stairs are there."""
    ax, az = way
    out = TOWER_HALF + 0.3
    spans = [(-TOWER_HALF, TOWER_HALF)]
    if side is not None:
        middle = side[0] + side[1]
        spans = [(-TOWER_HALF, middle - 6), (middle + 6, TOWER_HALF)]
    for low, high in spans:
        wide, mid = high - low, (low + high) / 2
        at = (x + ax * out + (mid if az else 0), y, z + az * out + (mid if ax else 0))
        size = (lambda t: (wide, t, 0.6)) if az else (lambda t: (0.6, t, wide))
        spiral.append(part("RingWall", (at[0], y + 10, at[2]), size(20), STEEL, Transparency=1, CastShadow=False, CanQuery=False))
        spiral.append(part("RingRail", (at[0], y + 2.6, at[2]), size(0.5), RED, "Wood", CastShadow=False))
    if side is not None:
        size = (12, 9, 0.5) if az else (0.5, 9, 12)
        spiral.append(part(name, (x + ax * out + side[0], y + 5, z + az * out + side[1]), size, rgb(255, 190, 110), "ForceField" if name.startswith("Gate") else "SmoothPlastic",
                           Transparency=0.55 if name.startswith("Gate") else 1, CastShadow=False, CanQuery=False))


def storey(n):
    x, y, z = storey_at(n)
    theme = (n - 1) // 2
    boards, wood, trim, tint = [
        (rgb(150, 104, 76), "WoodPlanks", RED, rgb(255, 206, 140)),
        (rgb(142, 150, 96), "WoodPlanks", rgb(92, 140, 78), rgb(210, 255, 170)),
        (rgb(84, 66, 68), "Slate", rgb(196, 84, 40), rgb(255, 130, 50)),
        (rgb(176, 206, 224), "Marble", rgb(90, 140, 190), rgb(190, 236, 255)),
        (rgb(70, 58, 112), "Marble", rgb(196, 156, 90), rgb(220, 190, 255)),
    ][theme]
    spot = Spot(spiral, x, z)
    spiral.append(part("RingFloor", (x, y - 0.4, z), (44, 1.6, 44), boards, wood))
    spiral.append(part("RingUnder", (x, y - 2.6, z), (36, 3, 36), tone(boards, -0.25), "Slate", CastShadow=False))
    spiral.append(part("RingFoot", (x, y - 5.6, z), (20, 3.4, 20), tone(boards, -0.35), "Slate", CastShadow=False))
    spiral.append(disc("RingCircle", x, z, y + 0.46, 9, 0.1, trim, "SmoothPlastic", CanCollide=False, CastShadow=False))
    spiral.append(disc("RingCircleIn", x, z, y + 0.49, 8.2, 0.1, tone(boards, 0.08), wood, CanCollide=False, CastShadow=False))
    ahead, side, gap = way_up(n)
    behind, back_side, _ = way_up(n - 1)
    enter = (-behind[0], -behind[1])
    for way in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        if way == ahead and n < STOREYS:
            edge_wall(x, y, z, way, side, f"Gate{n}")
        elif way == enter and n > 1:
            edge_wall(x, y, z, way, (-back_side[0], -back_side[1]), f"Back{n}")
        else:
            edge_wall(x, y, z, way, None, "")
    for sx in (-1, 1):
        for sz in (-1, 1):
            spot.add("RingPost", sx * 21.4, y + 4, sz * 21.4, 1.4, 8, 1.4, trim, "Wood", solid=True)
            spot.add("RingLantern", sx * 21.4, y + 8.8, sz * 21.4, 1.8, 1.8, 1.8, tint, "Neon")
            spot.add("RingCap", sx * 21.4, y + 10, sz * 21.4, 3.2, 0.6, 3.2, DARK, "Slate")
    spiral[-1]["children"].append(light(tint, 26, 0.6))
    # Two blocks to hide behind, either side of the way in
    right = (-behind[1], behind[0])
    for s in (-1, 1):
        cx, cz = x - behind[0] * 4 + right[0] * 8 * s, z - behind[1] * 4 + right[1] * 8 * s
        w, d = (6, 3) if behind[1] else (3, 6)
        spiral.append(part("Cover", (cx, y + 3, cz), (w, 5.2, d), tone(boards, -0.12), "Slate"))
        spiral.append(part("CoverCap", (cx, y + 5.8, cz), (w + 0.8, 0.5, d + 0.8), trim, "Wood", CastShadow=False))
    # What each pair of floors is about, kept to the corners
    for sx, sz in ((-1, -1), (1, 1), (1, -1), (-1, 1)):
        px, pz = sx * 17.6, sz * 17.6
        if theme == 0:
            spot.add("ShrineStone", px, y + 1.6, pz, 1.6, 2.6, 1.6, STONE, "Slate")
            spot.add("ShrineRoof", px, y + 3.2, pz, 3, 0.6, 3, DARK, "Slate")
        elif theme == 1:
            for k in range(3):
                spot.add("Bamboo", px + k * 1.1 - 1, y + 5 + k, pz + (k % 2) * 1.2, 0.5, 9 + k * 2, 0.5, rgb(126, 178, 84), "SmoothPlastic", rot=tilt(sx * 3 + k * 2, 0))
            spot.add("BambooLeaves", px, y + 10, pz, 4.6, 1.6, 4.2, rgb(110, 184, 92), shape="Ball")
        elif theme == 2:
            spot.add("Brazier", px, y + 1.4, pz, 2.4, 2, 2.4, rgb(54, 46, 50), "Metal")
            spot.add("BrazierFlame", px, y + 3.2, pz, 1.6, 2, 1.6, rgb(255, 130, 44), "Neon", shape="Ball")
        elif theme == 3:
            for k in range(3):
                spot.add("IceShard", px + k * 1.2 - 1.2, y + 2 + k % 2, pz - k * 0.5, 1.1, 4 + k % 2 * 2, 1.1, rgb(178, 226, 255), "Glass", rot=tilt(sx * 10 - k * 9, 20 * k), Transparency=0.2)
        else:
            spot.add("StarStand", px, y + 1.6, pz, 1, 2.6, 1, rgb(196, 156, 90), "Metal")
            spot.add("StarOrb", px, y + 4, pz, 2, 2, 2, rgb(226, 206, 255), "Neon", shape="Ball")
    # The stairs: one long slope to walk on, with steps laid over it
    if n < STOREYS:
        ax, az = ahead
        start = TOWER_HALF - 0.6
        run = gap + 1.2
        long = math.hypot(run, TOWER_RISE)
        lean = math.degrees(math.atan2(TOWER_RISE, run))
        mx, mz = x + ax * (start + run / 2) + side[0], z + az * (start + run / 2) + side[1]
        facing = math.degrees(math.atan2(-az, ax))
        spiral.append(part("Stair", (mx, y + TOWER_RISE / 2 - 0.05, mz), (long, 0.8, 10), tone(boards, -0.1), wood, rot=tilt(lean, facing)))
        steps = 9
        for k in range(steps):
            along = (k + 0.5) / steps
            sx, sz = x + ax * (start + run * along) + side[0], z + az * (start + run * along) + side[1]
            spiral.append(part("StairTread", (sx, y + TOWER_RISE * along + 0.45, sz), (1, 0.35, 10.6) if ax else (10.6, 0.35, 1), trim, "Wood", CanCollide=False, CanQuery=False, CastShadow=False))
        spiral.append(part(f"Glow{n}", (mx, y + TOWER_RISE / 2 + 0.6, mz), (long, 0.1, 9), rgb(255, 224, 150), "Neon", rot=tilt(lean, facing), Transparency=1, CanCollide=False, CanQuery=False, CastShadow=False))
        for s in (-1, 1):
            wx, wz = mx + (0 if ax else s * 5.6), mz + (s * 5.6 if ax else 0)
            spiral.append(part("StairWall", (wx, y + TOWER_RISE / 2 + 8, wz), (run + 2, TOWER_RISE + 16, 0.6) if ax else (0.6, TOWER_RISE + 16, run + 2), STEEL, Transparency=1, CastShadow=False, CanQuery=False))
            spiral.append(part("StairRail", (wx, y + TOWER_RISE / 2 + 3, wz), (long, 0.5, 0.5), RED, "Wood", rot=tilt(lean, facing), CastShadow=False))


for n in range(1, STOREYS + 1):
    storey(n)
# The pagoda in the middle, taller than the last floor
tower += round_island(TOWER_X, TOWER_Z, 34)
spot = Spot(tower, TOWER_X, TOWER_Z)
spot.add("PagodaBase", 0, 2, 0, 44, 4, 44, STONE, "Slate", solid=True)
up, wide = 4, 34
for n in range(9):
    spot.add("PagodaRoom", 0, up + 7, 0, wide, 14, wide, PALE, solid=True)
    for sx in (-1, 1):
        for sz in (-1, 1):
            spot.add("PagodaPost", sx * wide / 2, up + 7, sz * wide / 2, 1.6, 14, 1.6, VERMILION, "Wood")
    spot.add("PagodaWindow", 0, up + 7.6, 0, wide * 0.5, 5, wide + 0.4, rgb(255, 206, 132), "Neon")
    spot.add("PagodaWindow", 0, up + 7.6, 0, wide + 0.4, 5, wide * 0.5, rgb(255, 206, 132), "Neon")
    spot.add("PagodaRail", 0, up + 2, 0, wide + 1.6, 0.8, wide + 1.6, VERMILION, "Wood")
    curved_roof(tower, TOWER_X, TOWER_Z, up + 14.4, wide + 12, wide + 12, ROOF)
    up, wide = up + 17.4, wide - 2.4
spot.post("PagodaSpire", 0, 0, up, 24, 0.8, AMBER, "Metal")
for n in range(5):
    spot.post("PagodaRing", 0, 0, up + 4 + n * 3.4, 0.7, 3.4 - n * 0.5, AMBER, "Metal")
tower.append({"name": "Spiral", "className": "Model", "properties": {}, "children": spiral})

# Leaderboards on the start island. The server fills in the names.
boards = []
for name, title, x, z, tint in [("AuraBoard", "Most Aura", -14.5, -42, PURPLE), ("CashBoard", "Most Ryo Won", 14.5, -42, AMBER),
                                ("TimeBoard", "Most Time Played", -19, 41, STEEL), ("RobuxBoard", "Top Robux", 19, 41, GREEN)]:
    behind = 0.1 if z > 0 else -0.1  # they all face spawn
    def text(label, value, top, height, color, align="Center", size=None):
        props = {"BackgroundTransparency": 1, "Position": udim2(0.04, top), "Size": udim2(0.92, height), "Text": value,
                 "TextColor3": color, "TextXAlignment": align, "TextYAlignment": "Top",
                 "FontFace": {"Font": {"family": SIGN_FONT if not size else "rbxasset://fonts/families/Kalam.json",
                                       "weight": "Regular" if not size else "Bold", "style": "Normal"}}}
        props.update({"TextSize": size} if size else {"TextScaled": True})
        return {"name": label, "className": "TextLabel", "properties": props}
    gui = {"name": "Board", "className": "SurfaceGui", "properties": {
        "Face": "Front" if z > 0 else "Back", "SizingMode": "PixelsPerStud", "PixelsPerStud": 30, "LightInfluence": 0.4, "Brightness": 1},
        "children": [text("Title", title, 0.02, 0.12, rgb(166, 44, 36)), text("List", "Loading...", 0.17, 0.8, rgb(44, 30, 34), "Left", 27)]}
    boards.append(part(name, (x, 8, z), (15, 13, 0.6), rgb(236, 220, 188), children=[gui]))
    ground += [part("BoardTrim", (x, 8, z + behind), (15.8, 13.8, 0.4), tint, "SmoothPlastic"),
               part("BoardPost", (x - 5, 0.8, z + behind), (1, 1.6, 0.6), DARK, "Metal"), part("BoardPost", (x + 5, 0.8, z + behind), (1, 1.6, 0.6), DARK, "Metal")]

zones = [zone("Strength", SX, 0, 60, 50), zone("Aura", 0, PLAZA_Z, 34, 34)]
zones += [moved([zone(f"Arena{i + 1}", x, z, 28, 28)], 0, y, 0)[0] for i, (x, z, y) in enumerate(CLIMB)]
zones.append(zone("Guardian", GUARD_X, GUARD_Z, 62, 62, 60))
zones += [zone("GuardianFire", EMBER_X, EMBER_Z, 62, 62, 60), zone("GuardianWater", TIDE_X, TIDE_Z, 62, 62, 60),
          zone("GuardianWind", GALE_X, GALE_Z, 62, 62, 60), zone("GuardianStorm", STORM_X, STORM_Z, 62, 62, 60)]
zones.append(zone("Afk", AFK_X, AFK_Z, 40, 40))
zones.append(zone("Brawl", BRAWL_X, BRAWL_Z, BW - 2, BD - 2, 60))
zones += [zone("Stamina", x, z, w, d) for x, z, w, d in rims]


def sunlit(items):
    """Lifts the darkest floors and stones so they suit the daylight. Iron stays dark."""
    for item in items:
        color = item.get("properties", {}).get("Color")
        if color and max(color) < 0.45 and color != DARK:
            item["properties"]["Color"] = [round(c, 4) for c in (0.44 + color[0] * 1.02, 0.41 + color[1], 0.39 + color[2] * 1.02)]
        sunlit(item.get("children", []))


sunlit(brawl + arena_lot + aura + [arenas[0]])

# The sunset lights the main islands. No lamps, strings of lanterns or glowing
# dots there: only the boss islands and the Sky Tower have lights of their own.
OUT = {"Firefly", "StepGlow", "BridgeLamp", "LampBase", "LampPost", "Lantern", "BrazierFlame", "PaperLantern"}
UNLIT = {"LanternGlow": rgb(120, 108, 100), "LanternBox": rgb(120, 108, 100), "TargetFloat": rgb(236, 206, 170), "FlowerHeart": rgb(244, 206, 120)}


def unlit(items):
    kept = []
    for item in items:
        props, name = item.get("properties", {}), item.get("name", "")
        if name in OUT or item.get("className") == "PointLight" or (name == "LanternCap" and props.get("Material") != "Slate"):
            continue
        if props.get("Material") == "Neon" and name != "TreeCrown":
            props["Material"] = "SmoothPlastic"
            if name in UNLIT:
                props["Color"] = UNLIT[name]
        if "children" in item:
            item["children"] = unlit(item["children"])
        kept.append(item)
    return kept


for group in (ground, bridges, trees, track, aura, elder, brawl, arena_lot, afk, islets, boards, gates, cover, arenas, sky):
    group[:] = unlit(group)

PAINTED = {"Wood", "WoodPlanks", "Slate", "Brick", "Metal", "Fabric", "Ground", "Cobblestone", "Limestone", "Basalt", "Sandstone",
           "Marble", "Concrete", "Rubber", "Plaster", "Leather", "Sand", "CorrodedMetal", "DiamondPlate", "Snow"}


def paint(items):
    """Turns stock textures into flat paint, mixed a little differently each time."""
    for item in items:
        props = item.get("properties", {})
        if props.get("Material") in PAINTED:
            x, y, z = props["CFrame"]["CFrame"]["position"]
            mix = math.sin(x * 12.9 + y * 4.1 + z * 78.2) * 43758.5
            mix = mix - math.floor(mix) - 0.5
            small = max(props["Size"]) < 30  # big floors keep one even color, so seams don't show
            if small:
                warm = 1 + mix * 0.05
                props["Color"] = [round(min(1, max(0, c * (1 + mix * 0.13) * k)), 4) for c, k in zip(props["Color"], (warm, 1, 2 - warm))]
            props["Material"] = "SmoothPlastic"
        paint(item.get("children", []))


model = {"className": "Folder", "children": [
    folder("Islands", ground), folder("Bridges", bridges), folder("Waterfalls", falls), folder("Trees", trees), folder("Sky", sky),
    folder("IronGym", gym), folder("Equipment", equipment), folder("Weights", weights), folder("Coach", coach),
    folder("StaminaTrack", track), folder("AuraPlaza", aura), folder("SpiritTree", elder), folder("Arenas", arenas), folder("Gates", gates),
    folder("BotBattle", brawl), folder("Cover", cover), folder("AuraArena", arena_lot), folder("Tower", tower), folder("Boards", boards),
    folder("AfkIsland", afk), folder("Islets", islets), folder("GuardianIsland", guard), folder("EmberIsle", ember), folder("TideIsle", tide), folder("GaleIsle", gale), folder("StormIsle", storm),
    folder("Zones", zones)]}
for one in model["children"]:
    paint(one["children"])
made_solid = sum(solidify(one["name"], one["children"]) for one in model["children"])
out = Path(__file__).resolve().parent.parent / "map" / "Map.model.json"
out.write_text(json.dumps(model, separators=(",", ":")) + "\n")


def count(node):
    return ("Size" in node.get("properties", {}) and "CFrame" in node["properties"]) + sum(map(count, node["children"] if "children" in node else []))


print(f"Wrote {out.name}: {count(model)} parts")
