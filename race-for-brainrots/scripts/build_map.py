#!/usr/bin/env python3
"""Writes map/Map.model.json: the plaza, the two shops, and the 27 valleys.

The race runs from z = 0 toward -Z, 6 studs to a meter. The ground is at y = 0.
Bases aren't in here: src/server/Bases.luau builds one for each player who joins.
"""
import json
import math
import random
import re
from pathlib import Path

from props import GROWN
from shapes import DECOR, FONT, folder, hexed, oval, part, post, text_face
from valleys import NEW

random.seed(7)
METER, HALF = 8, 60  # the same as in Config.luau
ROOM = 17  # between the edge you can run on and the wall
TALL, OPEN = 84, 38  # how high the walls are, and half the opening at the start
GREEN, ORANGE, BLUE = "8FE04A", "E2783A", "4A559E"
OUT = Path(__file__).resolve().parent.parent / "map/Map.model.json"


# THE PLAZA
def ground_words(words, x, z, wide, deep):
    """Huge white letters with a thick black edge, lying flat, read from the bases looking at the race."""
    sign = text_face(words, "Top", scale=14, name="Words")
    sign["children"][0]["children"][0]["properties"]["Thickness"] = 16
    # Words on a Top face have their heads toward the part's -X side
    return part("GroundWords", (x, 0.1, z), (deep, 0.1, wide), "FFFFFF", (0, -90, 0), clear=1, shadow=False, children=[sign])


def shield(x, z, s):
    """Our own gold shield, flat on the grass. Three layers: black edge, gold rim, bright middle."""
    out = []
    for k, (grow, color) in enumerate((("1.16", "16161E"), ("1.0", "E8A21C"), ("0.76", "FFD23A"))):
        g, y = float(grow) * s, 0.06 + k * 0.05
        out.append(part("Shield", (x, y, z - 0.18 * g), (g, 0.1, 0.64 * g), color, shadow=False))
        out.append(post("Shield", x, y - 0.05, z + 0.1 * g, g, 0.1, color, shadow=False))
        out.append(part("Shield", (x, y - 0.01, z + 0.25 * g), (0.66 * g, 0.1, 0.66 * g), color, (0, 45, 0), shadow=False))
    # A star in the middle: two squares on top of each other
    for turn in (0, 45):
        out.append(part("Star", (x, 0.24, z), (0.26 * s, 0.1, 0.26 * s), "FFF6D0", (0, turn, 0), shadow=False))
    return out


def wall(x, z, wide, deep):
    """Tall orange studs, green on top, and a grey edge at the bottom. All around the map."""
    return [part("Wall", (x, TALL / 2 - 1, z), (wide, TALL, deep), ORANGE, solid=True, shadow=False),
            part("WallTop", (x, TALL + 0.5, z), (wide + (3 if wide < deep else 0), 5, deep + (3 if deep <= wide else 0)), "45B04C", shadow=False),
            part("WallFoot", (x, 1.2, z), (wide + (1.6 if wide < deep else 0), 2.4, deep + (1.6 if deep <= wide else 0)), "7D8098", shadow=False)]


def banner(name, words, y, z, reach, wide, tall):
    """A blue board hanging between two walls. Read from both sides."""
    return [part("Rail", (0, y, z), (reach * 2, 2.4, 2.4), BLUE, shadow=False),
            part("BoardEnd", (0, y, z), (wide + 5, tall * 0.62, 2.8), "5A66B4", shadow=False),
            part(name, (0, y, z), (wide, tall, 3.4), BLUE, shadow=False, children=[text_face(words, "Back", scale=16), text_face(words, "Front", scale=16, name="Behind")])]


def plaza():
    """The safe zone: flat, bright and open. Studs on the ground, big words, and arrows to the race."""
    out = [part("Grass", (0, -2, 160), (700, 4, 360), GREEN, solid=True, shadow=False)]
    out.append(ground_words("SAFE ZONE", -8, 92, 96, 24))
    out.extend(shield(56, 92, 20))
    # White arrows from the middle of the bases to the race
    for i in range(27):
        z = 132 - i * 4
        if 78 < z < 106:
            continue  # the words lie here
        for side in (-1, 1):
            out.append(part("Chevron", (side * 0.95, 0.09, z), (2.7, 0.1, 0.95), "FFFFFF", (0, side * -38, 0), shadow=False))
    for side in (-1, 1):
        out.extend(wall(side * 352, 160, 5, 366))
    out.extend(wall(0, 341, 709, 5))
    # The countdown to the next calamity. The screen writes the words.
    out.extend(banner("EventBoard", "", 66, 44, 350, 92, 13))
    return folder("Plaza", out)


# THE RACE ENTRANCE
def gate():
    """An opening in the orange wall, with the name of the game hanging in it."""
    out = []
    for side in (-1, 1):
        out.extend(wall(side * (OPEN + 354) / 2, 0, 354 - OPEN, 5))
        out.append(part("Side", (side * 31, 11, 1.5), (16, 24, 4), ORANGE, solid=True, shadow=False))  # beside the green light
        out.append(part("SideTop", (side * 31, 23.8, 1.5), (17, 1.8, 5), "45B04C", shadow=False))
    out.extend(banner("Name", "HUSS FOR BRAINROTS", 40, 0, OPEN + 1, 62, 11))
    out.append(part("StartLine", (0, 0.13, -2), (HALF * 2, 0.12, 2.4), "FFFFFF", shadow=False))
    # On the track side: walk back over this to leave a race with what you carry
    out.append(part("ExitMat", (0, 0.2, -7.5), (7, 0.14, 38), "58F08A", (0, 90, 0), material="Neon", shadow=False, children=[text_face("BACK TO BASE", "Top", scale=20)]))
    # A box for everyone on the line. The lanes and the distance are in Config.luau.
    for x in (-20, -10, 0, 10, 20, 30):
        mine = "FFD84A" if x == 0 else "FFFFFF"
        for s in (-1, 1):
            out.append(part("LaneSide", (x + s * 3.6, 0.13, -17.5), (0.5, 0.1, 8), mine, shadow=False))
        out.append(part("LaneFront", (x, 0.13, -21.5), (7.7, 0.1, 0.8), mine, shadow=False))
    out.append(part("Portal", (0, 9, 3), (46, 17.5, 0.6), "58F08A", material="ForceField", clear=0.2, shadow=False))
    out.append(part("Entry", (0, 6, 6), (44, 12, 7), "58F08A", clear=1, shadow=False))  # stepping in here starts a race
    out.append(part("Barrier", (0, 40, 1.5), (90, 80, 1), "FFFFFF", solid=True, clear=1, shadow=False))
    out.append(part("EntryMat", (0, 0.16, 8), (42, 0.14, 8), "58F08A", material="Neon", shadow=False))
    return folder("Gate", out)


# THE SHOPS
def stall_sign(words, color, x, y, z):
    """Words that float over a shop and always face you."""
    line = {"name": "Line", "className": "UIStroke", "properties": {"Thickness": 4, "Color": [0.04, 0.04, 0.07]}}
    label = {"name": "Words", "className": "TextLabel", "properties": {
        "Size": {"UDim2": [[1, 0], [1, 0]]}, "BackgroundTransparency": 1, "Text": words, "TextScaled": True, "TextColor3": hexed(color),
        "FontFace": {"Font": FONT}}, "children": [line]}
    gui = {"name": "Above", "className": "BillboardGui", "properties": {"Size": {"UDim2": [[26, 0], [4.4, 0]]}, "LightInfluence": 0, "MaxDistance": 420}, "children": [label]}
    return part("Floating", (x, y, z), (1, 1, 1), "FFFFFF", clear=1, shadow=False, children=[gui])


def shop(name, words, above, x, z, main, light, icon):
    """A stall of orange studs with a striped roof edge."""
    wood, dark = "DB7B3C", "BC6430"
    out = [
        part("Floor", (x, 0.25, z), (30, 0.5, 18), "C9CDD8", solid=True),
        part("Back", (x, 7, z - 8), (30, 14, 1.4), wood, solid=True, shadow=False),
        part("Counter", (x, 2, z + 2), (20, 4, 2.4), wood, solid=True),
        part("CounterTop", (x, 4.2, z + 2), (21, 0.5, 3.4), "C9CDD8"),
        part("Sign", (x, 14.4, z + 7.6), (30, 5.6, 2), wood, children=[text_face(words, "Back")]),
        part("Keeper", (x, 0.5, z - 3), (1, 0.1, 1), light, clear=1, shadow=False),
        stall_sign(above, main, x, 24, z + 5),
    ]
    for s in (-1, 1):
        out.append(part("Pole", (x + s * 13.8, 7, z + 7), (2.4, 14, 2.4), dark, solid=True))
        out.append(part("Pole", (x + s * 13.8, 7, z - 6), (2.4, 14, 2.4), dark, solid=True))
    out.append(part("Roof", (x, 17.6, z - 1), (31, 1.2, 18), wood, solid=True, shadow=False))
    for i in range(10):  # the stripes hang over the front
        out.append(part("Stripe", (x - 14.4 + i * 3.2, 18.4, z + 7.2), (3.2, 2.6, 4.6), (main, "FFFFFF")[i % 2], shadow=False))
    out.append(post("Pad", x, 0.5, z + 6.4, 4.8, 0.14, "FFFFFF", shadow=False))
    out.append(post("PadMiddle", x, 0.5, z + 6.4, 4, 0.2, main, shadow=False))
    if icon == "speed":  # running shoes on the wall
        for i, color in enumerate(("FF5A5A", "FFD93A", "58F08A")):
            sx = x - 9 + i * 9
            out.append(part("Shelf", (sx, 7.4, z - 6.8), (6, 0.4, 2), "FFFFFF"))
            out.append(oval("Shoe", sx - 0.4, 8.2, z - 6.6, 3.6, 1.2, 1.4, color))
            out.append(part("ShoeBack", (sx + 0.8, 8.8, z - 6.6), (1.3, 1.6, 1.2), color))
            out.append(part("Sole", (sx - 0.2, 7.75, z - 6.6), (3.6, 0.3, 1.4), "FFFFFF"))
    elif icon == "items":  # bottles, a helmet and a bat on the wall
        for sx in (-9, 0, 9):
            out.append(part("Shelf", (x + sx, 7.4, z - 6.8), (6, 0.4, 2), "FFFFFF"))
        for i, color in enumerate(("5AA8FF", "58F08A", "FF7AC8")):
            out.append(post("Bottle", x - 10.6 + i * 1.6, 7.6, z - 6.6, 1.2, 1.8, color))
            out.append(post("Cap", x - 10.6 + i * 1.6, 9.4, z - 6.6, 0.6, 0.6, "FFFFFF"))
        out.append(oval("Helmet", x, 8.6, z - 6.6, 3, 2.6, 2, "8F48E0"))
        out.append(part("Bat", (x + 9, 8.3, z - 6.6), (4.4, 1, 1), "FFC930", shape="Cylinder"))
        out.append(part("BatGrip", (x + 6.4, 8.3, z - 6.6), (1.4, 0.6, 0.6), "6B4020", shape="Cylinder"))
    else:  # weights on the wall
        for i, color in enumerate(("58F08A", "FFD93A", "5AA8FF")):
            sx = x - 9 + i * 9
            out.append(part("Shelf", (sx, 7.4, z - 6.8), (6, 0.4, 2), "FFFFFF"))
            out.append(part("SmallBar", (sx, 8.5, z - 6.6), (3.6, 0.4, 0.4), "D8DEE8", shape="Cylinder"))
            for s in (-1, 1):
                out.append(part("SmallWeight", (sx + s * 1.5, 8.5, z - 6.6), (0.9, 1.7, 1.7), color, shape="Cylinder"))
    out.append(part("Zone", (x, 5, z + 6.4), (5, 10, 5), "FFFFFF", clear=1, shadow=False))
    return folder(name, out)


def boards():
    """The leaderboards, up on the wall over the shops."""
    out = []
    for name, words, x in (("Distance", "FARTHEST RUN", -100), ("Money", "RICHEST", -62), ("Rebirths", "MOST REBIRTHS", 62), ("Found", "MOST BRAINROTS FOUND", 100)):
        out.append(part("Frame", (x, 43, 4), (33, 25, 1.6), BLUE, shadow=False))
        rows = {"name": "Rows", "className": "SurfaceGui", "properties": {"Face": "Back", "SizingMode": "PixelsPerStud", "PixelsPerStud": 23, "LightInfluence": 0}}
        out.append(part(name, (x, 41.3, 5), (30, 19, 0.4), "1B2140", children=[rows], shadow=False))
        out.append(part("Title", (x, 53, 5), (30, 3.6, 0.4), "FFC930", children=[text_face(words, "Back", scale=40)], shadow=False))
    return folder("Boards", out)


def trainer(x, z):
    """The huss trainer: a tiled court with a lock, a screen to buy it at, and a treadmill."""
    out = []
    for i in range(4):  # the grey tiles
        for k in range(3):
            out.append(part("Tile", (x - 10.5 + i * 7, 0.3, z - 7 + k * 7), (7, 0.6, 7), ("C6C9D2", "B4B8C4")[(i + k) % 2], solid=True, shadow=False))
    out.append(part("Mark", (x + 3, 0.62, z - 2), (12, 0.12, 15), "5B86C8", shadow=False))
    # The treadmill. The screens color Frame, and show Glow on the better ones.
    tx, tz = x + 3, z - 2
    out.append(part("Base", (tx, 0.95, tz), (7, 0.7, 13), "2A2E3A", solid=True))
    out.append(part("Belt", (tx, 1.36, tz), (5, 0.14, 12.4), "3A3F4E", shadow=False))
    for i in range(6):
        out.append(part("Stripe", (tx, 1.45, tz - 6.2 + i * 2), (5, 0.06, 0.4), "8A92A6", shadow=False))
    for s in (-1, 1):
        out.append(part("Frame", (tx + s * 3, 1.5, tz), (1, 0.5, 13), "969EB0"))
        out.append(part("Frame", (tx + s * 3, 4, tz - 5.6), (0.8, 5.4, 0.8), "969EB0"))
        out.append(part("Frame", (tx + s * 3, 4.6, tz - 3), (0.7, 0.7, 5.6), "969EB0"))
        out.append(part("Glow", (tx + s * 3.6, 1.5, tz), (0.3, 0.3, 13), "FFFFFF", material="Neon", shadow=False))
    out.append(part("Frame", (tx, 6.8, tz - 5.8), (6.8, 2.6, 0.8), "969EB0"))
    out.append(part("Glow", (tx, 6.8, tz - 5.3), (5.4, 1.4, 0.3), "FFFFFF", material="Neon", shadow=False))
    out.append(part("Zone", (tx, 5.4, tz), (6, 8, 12.6), "FFFFFF", clear=1, shadow=False))
    # The lock
    out.append(part("Lock", (tx, 4.4, z + 6), (4, 3.4, 1.2), "FFC930", shadow=False))
    out.append(part("Lock", (tx, 4.6, z + 6.65), (0.8, 1.2, 0.2), "1A1C24", shadow=False))
    for s in (-1, 1):
        out.append(part("Lock", (tx + s * 1.2, 7, z + 6), (0.7, 2.4, 0.7), "8A92A6", shadow=False))
    out.append(part("Lock", (tx, 8.3, z + 6), (3.1, 0.7, 0.7), "8A92A6", shadow=False))
    # The screen, on a stand in a ring
    sx, sz = x - 20, z + 8
    out.append(post("Ring", sx, 0.02, sz, 11, 0.16, "B4B8C4", shadow=False))
    out.append(post("RingMiddle", sx, 0.03, sz, 8, 0.2, GREEN, shadow=False))
    out.append(part("Stand", (sx, 1.6, sz), (3, 3.2, 1.2), "20242F", solid=True))
    out.append(part("Rim", (sx, 7.4, sz - 0.2), (15.6, 9.2, 0.9), "0E1016", solid=True, shadow=False))
    for i in range(6):  # black checks
        for k in range(4):
            out.append(part("Check", (sx - 6.25 + i * 2.5, 4.15 + k * 2.17, sz + 0.3), (2.5, 2.17, 0.3), ("23262F", "1A1C24")[(i + k) % 2], shadow=False))
    out.append(part("Screen", (sx, 7.4, sz + 0.5), (15, 8.7, 0.12), "1A1C24", clear=0.99, shadow=False))
    # The arrow over it, white with a black edge
    for grow, color, front in ((0.9, "14161C", 0), (0, "FFFFFF", 0.3)):
        out.append(part("Arrow", (sx, 21 + grow * 0.3, sz + front), (3.6 + grow * 2, 4.4 + grow, 1), color, shadow=False))
        wide, tall = 4.2 + grow * 1.7, 4.6 + grow * 1.6
        for s in (-1, 1):  # a wedge is highest at its back, so these hang upside down
            out.append(part("Arrow", (sx + s * wide / 2, 18.9 - tall / 2 + grow * 0.5, sz + front), (1, tall, wide), color, (180, s * -90, 0), kind="WedgePart", shadow=False))
    # The fence around it
    wood, top = "A4622F", "C98148"
    def rail(x1, z1, x2, z2):
        for y in (2, 3.8):
            out.append(part("Rail", ((x1 + x2) / 2, y, (z1 + z2) / 2), (abs(x2 - x1) or 0.8, 0.9, abs(z2 - z1) or 0.8), wood, solid=True, shadow=False))
    left, right, back, front = x - 29.5, x + 15, z - 13, z + 9
    spots = [(left + i * 11.125, back) for i in range(5)] + [(left, back + 7.33 * i) for i in (1, 2, 3)] + [(right, back + 7.33 * i) for i in (1, 2, 3)]
    for px, pz in spots:
        out.append(part("Post", (px, 2.6, pz), (2, 5.2, 2), wood, solid=True))
        out.append(part("PostTop", (px, 5.5, pz), (2.6, 0.8, 2.6), top, shadow=False))
    rail(left, back, right, back)
    rail(left, back, left, front)
    rail(right, back, right, front)
    return folder("Trainer", out)


SPEEDS = [int(n) for n in re.findall(r"speed = (\d+)", (OUT.parent.parent / "src/shared/Zones.luau").read_text())]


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
    # name, sign color, obstacles, slow patch color and name
    ("Starter Valley", "3FA84A", (fence, hay), ("8A6238", "Mud")),
    ("Desert Valley", "E08A2C", (cactus, lambda x, z: rock(x, z, "D99A54")), ("D9A648", "Quicksand")),
    ("Lava Valley", "E8482C", (lambda x, z: rock(x, z, "3A2C34", "FF7A2C"), lambda x, z: rock(x, z, "4A3A42")), ("FF9A24", "Lava")),
    ("Jungle Valley", "1F7A3C", (trunk, trunk, lambda x, z: rock(x, z, "6B8A6A")), ("4E6A34", "Swamp")),
    ("Galaxy Valley", "7A3FE0", (crystal, lambda x, z: rock(x, z, "7E74A8")), ("241A5C", "Stardust")),
    ("Glitch Valley", "E82CB4", (glitch,), ("1E1E2C", "Static")),
    ("Secret Valley", "E0A010", (pillar, crystal), ("FF9ECF", "Bubblegum")),
]
# The floor of each valley: one clean, bright color, and never the same as the one before
FLOORS = [
    GREEN, "FFD65C", "FF6A55", "3FBF5F", "A66BF5", "2FC9CC", "FFB52E", "9ADCFF", "3F9DF5",
    "FF9A3D", "FFE04A", "FF6FA8", "8B5CF0", "35D0A0", "D66BE0", "C98A55", "A5D93C", "CFE4FF",
    "8C97AD", "F2D184", "F0573F", "FFB3D4", "7FA6D8", "FFC21F", "5B6CF0", "5F8FA8", "D98A45",
]


def blend(a, b, share):
    """A color between two others"""
    return "".join(f"{round(int(a[i:i + 2], 16) * (1 - share) + int(b[i:i + 2], 16) * share):02X}" for i in (0, 2, 4))


# Valleys 8 to 27 come from valleys.py
def in_the_way(what, s, wide, deep, tall):
    def build(x, z):
        out = []
        what(out, x, 0, z, 1, s)
        return model("Block", x, z, wide, deep, tall, out)
    return build


for new in NEW:
    ZONES.append((new["name"], new["sign"], tuple(in_the_way(*one) for one in new["block"]), new["slow"]))
    GROWN.append(new["props"])


def vip_room(z):
    """A glass room against the right wall. Going in sends the Husatron after someone else."""
    x0, x1, deep, tall = HALF - 13, HALF + ROOM, 18, 17
    glass = dict(material="Glass", clear=0.55, shadow=False)
    sign = lambda side: part("Words", (x0 - 0.3, 11, z), (0.2, 7, 16), "FFFFFF", clear=1, shadow=False, children=[text_face("V.I.P", side, color="FFE03A", scale=30)])
    return [part("Floor", ((x0 + x1) / 2, 0.1, z), (x1 - x0, 0.2, deep), "FFD23F", shadow=False),
            part("Glass", (x0, tall / 2, z), (0.6, tall, deep), "C4DCFF", **glass),
            part("Glass", ((x0 + x1) / 2, tall / 2, z - deep / 2), (x1 - x0, tall, 0.6), "C4DCFF", **glass),
            part("Glass", ((x0 + x1) / 2, tall / 2, z + deep / 2), (x1 - x0, tall, 0.6), "C4DCFF", **glass),
            sign("Left"),
            part("Front", ((x0 + HALF) / 2, 11, z + deep / 2 + 0.5), (13, 7, 0.2), "FFFFFF", clear=1, shadow=False, children=[text_face("V.I.P", "Back", color="FFE03A", scale=30)]),
            part("Zone", ((x0 + HALF + 2) / 2, 6, z), (15, 12, deep), "FFFFFF", clear=1, shadow=False)]


def limited(x, z):
    """The pedestal of the brainrot that only ten players can own."""
    return folder("Limited", [
        part("Foot", (x, 0.7, z), (15, 1.4, 15), "7A80A8", solid=True),
        part("Shine", (x, 1.9, z), (13.6, 1, 13.6), "FF9CF2", material="Neon", shadow=False),
        part("Stand", (x, 3, z), (15, 1.2, 15), "7A80A8", solid=True)])


def track():
    random.seed(8)
    ground, obstacles, slow, boost, valleys, arches, rooms = [], [], [], [], [], [], []
    for n, (name, sign, kinds, (patch, patch_name)) in enumerate(ZONES):
        z0, z1 = -n * 100 * METER, -(n + 1) * 100 * METER
        long, middle = z0 - z1, (z0 + z1) / 2
        scenery, wide = [], HALF + ROOM
        ground.append(part("Ground", (0, -2, middle), (wide * 2 + 4, 4, long), FLOORS[n], solid=True, shadow=False))
        for side in (-1, 1):
            ground.extend(wall(side * (wide + 2.5), middle, 5, long))
            ground.append(part("Edge", (side * (HALF + 2.6), 40, middle), (2, 80, long), "FFFFFF", solid=True, clear=1, shadow=False))
            # A few big things from this valley along the wall. The rest stays open.
            z, k = z0 - (96 if side < 0 else 190), n
            while z > z1 + 58:
                if side > 0 and abs(z - middle) < 30:
                    z -= 40  # the V.I.P room
                GROWN[n][k % len(GROWN[n])](scenery, side * (HALF + 9.5), 0, z, side, DECOR.uniform(1.25, 1.6))
                z, k = z - DECOR.uniform(170, 210), k + 1
        # Obstacles: few, and always lots of room to pass
        z = z0 - (110 if n == 0 else 80)
        while z > z1 + 56:
            for x in random.sample((-46, -23, 0, 23, 46), 1 if n < 2 else random.choice((1, 2))):
                thing = random.choice(kinds)(x + random.uniform(-6, 6), z + random.uniform(-8, 8))
                if x < 40 or abs(z - middle) > 30:
                    obstacles.append(thing)
            z -= random.uniform(74, 104)
        z = z0 - 150
        while z > z1 + 60:
            x, w = random.choice((-1, 1)) * random.uniform(10, 44), random.uniform(20, 28)
            slow.append(post(patch_name, x, -0.12, z, w, 0.34, patch, material="Neon" if patch_name == "Lava" else "SmoothPlastic", shadow=False))
            z -= random.uniform(180, 260)
        z = z0 - 190
        while z > z1 + 60:
            x = random.choice((-34, 0, 34))
            boost.append(part("Boost", (x, 0.12, z), (12, 0.24, 16), "2FD8FF", shadow=False))
            for k in range(3):
                for s in (-1, 1):
                    scenery.append(part("Arrow", (x + s * 1.6, 0.28, z + 4 - k * 4), (4.6, 0.1, 1.3), "FFFFFF", (0, s * -45, 0), shadow=False))
            z -= random.uniform(260, 360)
        rooms.extend(vip_room(middle))
        valleys.append(folder(f"Valley{n + 1}", scenery))
        # The name of each valley hangs over its start and lies on the ground
        at = z0 if n else -110
        arches.extend(banner(f"Name{n + 1}", name.upper(), 48, at, wide, 74, 11))
        arches.append(part(f"Advice{n + 1}", (0, 39.4, at), (58, 5.6, 2.6), "2B3266", shadow=False, children=[text_face(f"RECOMMENDED SPEED: {SPEEDS[n]:,}", "Back", scale=24)]))
        if n:  # the road before it, where a truck comes out of the wall. Trucks.luau has the same place.
            road = z0 + 20
            ground.append(part("Road", (0, 0.06, road), (wide * 2, 0.12, 22), "4A4E5C", shadow=False))
            for k in range(-7, 8):
                ground.append(part("Dash", (k * 10, 0.14, road), (5, 0.1, 0.9), "FFFFFF", shadow=False))
            for side in (-1, 1):
                ground.append(part("Kerb", (0, 0.16, road + side * 11), (wide * 2, 0.3, 1), "FFD84A", shadow=False))
                arches.append(part("TunnelRim", (side * (wide - 0.1), 9, road), (1, 18, 19), "C6CAD6", shadow=False))
                arches.append(part("Tunnel", (side * (wide - 0.4), 7.8, road), (1, 15.6, 15), "14161E", shadow=False))
            ground.append(part("Line", (0, 0.13, z0), (wide * 2, 0.14, 3), "FFFFFF", shadow=False))
            ground.append(ground_words(name.upper(), 0, z0 - 22, 92, 18))
    for m in range(50, len(ZONES) * 100, 50):
        z = -m * METER
        if m % 100:
            ground.append(part("Line", (0, 0.13, z), (HALF * 2 + ROOM * 2, 0.14, 1), "FFFFFF", shadow=False))
        # Words on top of a part have their heads toward its -X side, so it is turned to read right for runners
        ground.append(part("Meters", (-HALF + 9, 0.12, z + 6), (7, 0.1, 15), "FFFFFF", (0, -90, 0), clear=1, shadow=False, children=[text_face(f"{m}m", "Top", scale=20)]))
    end = -len(ZONES) * 100 * METER
    arches.extend(wall(0, end - 3, (HALF + ROOM) * 2 + 12, 6))
    arches.append(part("EndWall", (0, 40, end + 0.4), (96, 22, 2), BLUE, children=[text_face("YOU MADE IT!", "Back", scale=14)]))
    return folder("Track", [folder("Ground", ground), folder("Obstacles", obstacles), folder("Slow", slow), folder("Boost", boost), folder("Vip", rooms), folder("Scenery", valleys), folder("Arches", arches)])


spawn = part("Spawn", (0, 0.4, 84), (14, 0.6, 14), "FFFFFF", solid=True, clear=1, kind="SpawnLocation", shadow=False)
spawn["properties"].update(Neutral=True, Duration=0, Enabled=True)
everything = {"className": "Folder", "children": [
    plaza(), gate(),
    shop("SpeedShop", "SPEED", "Upgrade Speed", -72, 16, "FFC930", "FFF2C0", "speed"), shop("StrengthShop", "STRENGTH", "Upgrade Strength", 72, 16, "3F9DF5", "CFE6FF", "strength"),
    shop("ItemShop", "ITEMS", "Item Shop", 112, 16, "A45CF0", "E8D4FF", "items"),
    boards(), trainer(-104, 18), limited(-48, 62), track(), spawn]}


SMOOTH = ("Shield", "Star", "Chevron", "Line", "Arrow", "LaneSide", "LaneFront", "StartLine", "Boost", "Pad", "Dash", "Tunnel", "Kerb")
SIDES = ("TopSurface", "BottomSurface", "LeftSurface", "RightSurface", "FrontSurface", "BackSurface")


def one_look(item):
    """One look for the whole map: flat bright colors, and classic studs on every side of every
    block that is big enough to show them. Roblox only draws studs on the Plastic material."""
    props = item.get("properties", {})
    if props.get("Material") not in (None, "Neon", "ForceField", "Glass"):
        block = item["className"] == "Part" and "Shape" not in props and not any(k["className"] == "SpecialMesh" for k in item["children"])
        props["Material"] = "SmoothPlastic"
        if block and not props.get("Transparency") and sorted(props["Size"])[1] >= 2 and item["name"] not in SMOOTH:
            props["Material"] = "Plastic"
            props.update({side: "Studs" for side in SIDES})
    for child in item.get("children", []):
        one_look(child)


def count(item):
    return int("Size" in item.get("properties", {}) and item["className"] != "TextLabel") + sum(map(count, item.get("children", [])))


one_look(everything)
OUT.parent.mkdir(exist_ok=True)
OUT.write_text(json.dumps(everything, separators=(",", ":")))
print(count(everything), "parts,", OUT.stat().st_size // 1024, "KB")
