#!/usr/bin/env python3
"""Writes map/Map.model.json: the safe zone (plaza.py) and the 27 valleys.

The race runs from z = 0 toward -Z, 6 studs to a meter. The ground is at y = 0.
Bases aren't in here: src/server/Bases.luau builds one for each player who joins.
"""
import json
import math
import random
import re
from pathlib import Path

import plaza as safe
from props import GROWN
from shapes import DECOR, FONT, folder, hexed, oval, part, post, text_face
from valleys import NEW

random.seed(7)
METER, HALF = 8, 60  # the same as in Config.luau
ROOM = 17  # between the edge you can run on and the wall
TALL = 84  # how high the walls are
GREEN, ORANGE, BLUE = "8FE04A", "E2783A", "4A559E"
OUT = Path(__file__).resolve().parent.parent / "map/Map.model.json"


def ground_words(words, x, z, wide, deep):
    """Huge white letters with a thick black edge, lying flat, read from the bases looking at the race."""
    sign = text_face(words, "Top", scale=14, name="Words")
    sign["children"][0]["children"][0]["properties"]["Thickness"] = 16
    # Words on a Top face have their heads toward the part's -X side
    return part("GroundWords", (x, 0.1, z), (deep, 0.1, wide), "FFFFFF", (0, -90, 0), clear=1, shadow=False, children=[sign])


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


VIP = 15  # half as long as the piece of wall a V.I.P room is in


def vip_room(z):
    """A room inside the right wall. The wall comes forward to the lane here, with a solid door in it."""
    x0, x1, half, door, high = HALF + 1.2, HALF + ROOM, VIP, 6, 13
    middle, wide = (x0 + x1) / 2, x1 - x0
    out = [part("Floor", (middle, 0.1, z), (wide, 0.2, half * 2), "5A2A9C", shadow=False),
           part("Wall", (x0 + 1, (TALL + high) / 2 - 0.5, z), (2, TALL - high - 1, door * 2), ORANGE, solid=True, shadow=False),
           part("Ceiling", (middle + 1, 20, z), (wide - 2, 1, half * 2 - 2), ORANGE, solid=True, shadow=False),
           part("WallTop", (middle - 0.7, TALL + 0.5, z), (wide + 1.5, 5, half * 2 + 1.5), "45B04C", shadow=False),
           part("Zone", (middle + 1, 7, z), (wide - 2, 14, half * 2 - 4), "FFFFFF", clear=1, shadow=False)]
    for s in (-1, 1):
        long = half - door
        out.append(part("Wall", (x0 + 1, TALL / 2 - 1, z + s * (door + long / 2)), (2, TALL, long), ORANGE, solid=True, shadow=False))
        out.append(part("Wall", (middle, TALL / 2 - 1, z + s * (half - 1)), (wide, TALL, 2), ORANGE, solid=True, shadow=False))
        out.append(part("WallFoot", (x0 + 0.6, 1.2, z + s * (door + long / 2)), (2.4, 2.4, long + 0.6), "7D8098", shadow=False))
    out.append(part("Door", (x0 + 0.8, high / 2, z), (1.4, high, door * 2), "A9C8F0", solid=True, material="Glass", clear=0.35, shadow=False,
                    children=[text_face("V.I.P", "Left", color="FFE03A", scale=30)]))
    # Inside: a red sofa, a crown on a stand, plants and pink lights
    out.append(part("Rug", (middle, 0.14, z), (wide - 5, 0.2, 16), "FF5FA8", shadow=False))
    out.append(part("Sofa", (x1 - 2.6, 1.3, z), (3.6, 2, 13), "D8283C", shadow=False))
    out.append(part("SofaBack", (x1 - 1.2, 3.2, z), (1.4, 4, 13), "B41E32", shadow=False))
    for s in (-1, 1):
        out.append(part("SofaArm", (x1 - 2.6, 2.1, z + s * 6.8), (3.8, 3, 1.2), "FFC21E", shadow=False))
        out.append(part("Light", (x1 - 0.4, 9, z + s * 4), (0.4, 0.7, 7), "FF7AD9", (s * 28, 0, 0), material="Neon", shadow=False))
        out.append(post("Pot", x1 - 3, 0.2, z + s * 11, 2.4, 2, "FFFFFF", shadow=False))
        out.append(oval("Plant", x1 - 3, 4, z + s * 11, 3.4, 4.6, 3.4, "3FBF5A", shadow=False))
    out.append(post("Stand", x0 + 5, 0.2, z - 10.5, 3, 3, "FFFFFF", shadow=False))
    out.append(post("Crown", x0 + 5, 3.2, z - 10.5, 2.2, 1, "FFC21E", shadow=False))
    for k in range(5):
        a = k * math.pi * 2 / 5
        out.append(oval("Crown", x0 + 5 + math.cos(a) * 0.95, 4.7, z - 10.5 + math.sin(a) * 0.95, 0.6, 1.5, 0.6, "FFC21E", shadow=False))
    # Gold all around the door, a gold carpet up to it, and a sign that hangs over the lane
    gold, edge = "FFC21E", "C98A10"
    for s in (-1, 1):
        out.append(part("Gold", (x0 - 0.2, high / 2 + 0.6, z + s * (door + 1)), (2.6, high + 1.2, 2), gold, solid=True, shadow=False))
    out.append(part("Gold", (x0 - 0.2, high + 1.4, z), (2.6, 2.4, door * 2 + 4), gold, shadow=False))
    out.append(part("Carpet", (x0 - 9, 0.07, z), (18, 0.14, door * 2), gold, shadow=False))
    for s in (-1, 1):
        out.append(part("CarpetEdge", (x0 - 9, 0.09, z + s * door), (18, 0.18, 0.9), edge, shadow=False))
    out.append(part("Pole", (x0 - 7, 27.4, z), (15, 1, 1), edge, shadow=False))
    out.append(part("SignEdge", (x0 - 8, 22, z), (13.4, 9.4, 0.8), edge, shadow=False))
    out.append(part("Sign", (x0 - 8, 22, z), (12.4, 8.4, 1.2), "3A1C6E", shadow=False,
                    children=[text_face("V.I.P", face, color="FFE03A", scale=30) for face in ("Front", "Back")]))
    return out


def track():
    random.seed(8)
    ground, obstacles, slow, boost, valleys, arches, rooms = [], [], [], [], [], [], []
    for n, (name, sign, kinds, (patch, patch_name)) in enumerate(ZONES):
        z0, z1 = -n * 100 * METER, -(n + 1) * 100 * METER
        long, middle = z0 - z1, (z0 + z1) / 2
        scenery, wide = [], HALF + ROOM
        lounges = [middle] if n % 2 else [middle, middle - 200]  # every other valley has two V.I.P rooms
        ground.append(part("Ground" if n else "Meadow", (0, -2, middle), (wide * 2 + 4, 4, long), FLOORS[n] if n else safe.GRASS, solid=True, shadow=False))
        for side in (-1, 1):
            ground.extend(safe.cliffs(side, wide, long, 1.0) if n == 0 else safe.desert(side, wide, z0, long) if n == 1 else wall(side * (wide + 2.5), middle, 5, long))
            pieces, top = [], z0
            for at in lounges if side > 0 else []:  # a V.I.P room stands in between
                pieces.append(((top + at + VIP) / 2, top - at - VIP))
                top = at - VIP
            pieces.append(((top + z1) / 2, top - z1))
            for at, size in pieces:
                ground.append(part("Edge", (side * (HALF + 2.6), 40, at), (2, 80, size), "FFFFFF", solid=True, clear=1, shadow=False))
            # A few big things from this valley along the wall. The rest stays open.
            z, k = z0 - (96 if side < 0 else 190), n
            for k0 in range(9 if n == 0 else 0):  # the apple trees of the pictures, on the grass behind the way out
                scenery.extend(safe.apple_tree(side * (HALF + 9 + k0 % 2 * 2), -22 - k0 * 30, 0.95 + k0 % 3 * 0.12))
                scenery.extend(safe.bush(side * (HALF + 11 - k0 % 2 * 3), -36 - k0 * 30, 0.8 + k0 % 3 * 0.15))
            if n == 0:
                z -= 260
            while z > z1 + 58:
                while side > 0 and any(abs(z - at) < 34 for at in lounges):
                    z -= 40
                if z <= z1 + 58:
                    break
                GROWN[n][k % len(GROWN[n])](scenery, side * (HALF + 9.5), 0, z, side, DECOR.uniform(1.25, 1.6))
                z, k = z - DECOR.uniform(170, 210), k + 1
        # Obstacles: few, and always lots of room to pass
        z = z0 - (300 if n == 0 else 80)
        while z > z1 + 56:
            for x in random.sample((-46, -23, 0, 23, 46), 1 if n < 2 else random.choice((1, 2))):
                thing = random.choice(kinds)(x + random.uniform(-6, 6), z + random.uniform(-8, 8))
                if x < 40 or all(abs(z - at) > 34 for at in lounges):
                    obstacles.append(thing)
            z -= random.uniform(74, 104)
        z = z0 - (320 if n == 0 else 150)
        while z > z1 + 60:
            x, w = random.choice((-1, 1)) * random.uniform(10, 44), random.uniform(20, 28)
            slow.append(post(patch_name, x, -0.12, z, w, 0.34, patch, material="Neon" if patch_name == "Lava" else "SmoothPlastic", shadow=False))
            z -= random.uniform(180, 260)
        z = z0 - (310 if n == 0 else 190)
        while z > z1 + 60:
            x = random.choice((-34, 0, 34))
            boost.append(part("Boost", (x, 0.12, z), (12, 0.24, 16), "2FD8FF", shadow=False))
            for k in range(3):
                for s in (-1, 1):
                    scenery.append(part("Arrow", (x + s * 1.6, 0.28, z + 4 - k * 4), (4.6, 0.1, 1.3), "FFFFFF", (0, s * -45, 0), shadow=False))
            z -= random.uniform(260, 360)
        for at in lounges:
            rooms.extend(vip_room(at))
        valleys.append(folder(f"Valley{n + 1}", scenery))
        # The name of each valley hangs over its start and lies on the ground
        if n:
            arches.extend(banner(f"Name{n + 1}", name.upper(), 48, z0, wide, 74, 11))
            arches.append(part(f"Advice{n + 1}", (0, 39.4, z0), (58, 5.6, 2.6), "2B3266", shadow=False, children=[text_face(f"RECOMMENDED SPEED: {SPEEDS[n]:,}", "Back", scale=24)]))
        else:  # the sky over the first one stays open, so its name only lies on the grass
            ground.append(ground_words(name.upper(), 0, -300, 92, 18))
            low = ground_words(f"RECOMMENDED SPEED: {SPEEDS[0]:,}", 0, -286, 70, 7)
            low["name"] = "Advice1"
            arches.append(low)
        if n:  # the road before it, where a truck comes out of the wall. Trucks.luau has the same place.
            road = z0 + 20
            ground.append(part("Road", (0, 0.06, road), (wide * 2, 0.12, 22), "4A4E5C", shadow=False))
            for k in range(-7, 8):
                ground.append(part("Dash", (k * 10, 0.14, road), (5, 0.1, 0.9), "FFFFFF", shadow=False))
            for x in (-32, 0, 32):  # ramps that throw you over it
                boost.append(part("Jump", (x, 0.12, road + 22), (15, 0.24, 13), "FF9A2E", shadow=False))
                scenery.append(part("Ramp", (x, 1.15, road + 21.4), (14, 0.5, 12), "FFB347", (11, 0, 0), shadow=False))
                for k in range(2):
                    for s in (-1, 1):
                        scenery.append(part("Arrow", (x + s * 1.9, 1.05 + k * 0.97, road + 24 - k * 5), (5.4, 0.2, 1.5), "FFFFFF", (11, s * -45, 0), shadow=False))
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


spawn = part("Spawn", (0, 0.4, 62), (14, 0.6, 14), "FFFFFF", solid=True, clear=1, kind="SpawnLocation", shadow=False)
spawn["properties"].update(Neutral=True, Duration=0, Enabled=True)
everything = {"className": "Folder", "children": [safe.plaza(), safe.gate(HALF), *safe.stands(), track(), spawn, ground_words("SAFE ZONE", 0, 18, 104, 17)]}


SMOOTH = ("Shield", "Star", "Chevron", "Line", "Arrow", "LaneSide", "LaneFront", "StartLine", "Boost", "Jump", "Ramp", "Pad", "Dash", "Tunnel", "Kerb")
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
