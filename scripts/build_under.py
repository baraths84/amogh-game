#!/usr/bin/env python3
"""Writes map/Under.model.json: the dimension under the islands, for players with
five rebirths. It waits in ServerStorage until someone goes down there. The water
is just below y = 0. Places here match src/shared/Worlds.luau.
Run: python3 scripts/build_under.py"""
import json
import math
import random
from pathlib import Path

X = 3000  # far enough from the islands that nobody sees it from up there
START = (0, 124, 17)
HEART = (0, 0, 36)
LANTERNS = [(-98, 44, 13), (98, 44, 13), (-80, -92, 13), (80, -92, 13)]
CHESTS = [(-106, 46), (105, 49), (-84, -100), (87, -99), (0, -78)]


def rgb(r, g, b):
    return [round(c / 255, 4) for c in (r, g, b)]


INK, STONE, MOSS, PALE = rgb(52, 58, 88), rgb(98, 106, 140), rgb(62, 132, 130), rgb(196, 214, 222)
GLOW, VIOLET, BONE, RED, ROOT = rgb(126, 236, 214), rgb(160, 132, 230), rgb(214, 214, 204), rgb(184, 74, 80), rgb(98, 78, 112)
WATER, GOLD, WOOD = rgb(18, 26, 46), rgb(222, 178, 92), rgb(84, 62, 66)
rng = random.Random(5)
items = []


def turned(yaw=0.0, lean=0.0, roll=0.0):
    """A rotation: lean and roll first, then turn to face a direction."""
    a, b, c = (math.radians(v) for v in (yaw, lean, roll))
    ca, sa, cb, sb, cc, sc = math.cos(a), math.sin(a), math.cos(b), math.sin(b), math.cos(c), math.sin(c)
    return [[ca * cc + sa * sb * sc, -ca * sc + sa * sb * cc, sa * cb], [cb * sc, cb * cc, -sb], [-sa * cc + ca * sb * sc, sa * sc + ca * sb * cc, ca * cb]]


UPRIGHT = [[0, -1, 0], [1, 0, 0], [0, 0, 1]]


def part(name, x, y, z, w, h, d, color, shape="Block", rot=None, solid=False, children=(), **props):
    mix = math.sin(x * 12.9 + y * 4.1 + z * 78.2) * 43758.5
    mix = (mix - math.floor(mix) - 0.5) * 0.14
    color = [round(min(1, max(0, c * (1 + mix))), 4) for c in color]
    items.append({"name": name, "className": "Part", "properties": {
        "CFrame": {"CFrame": {"position": [round(X + x, 3), round(y, 3), round(z, 3)], "orientation": rot or turned()}},
        "Size": [round(w, 3), round(h, 3), round(d, 3)], "Color": color, "Material": "SmoothPlastic", "Shape": shape, "Anchored": True,
        "TopSurface": "Smooth", "BottomSurface": "Smooth", "CanCollide": solid, "CanQuery": solid, "CastShadow": solid, **props},
        "children": list(children)})


def disc(name, x, z, top, radius, thick, color, solid=False, **props):
    part(name, x, top - thick / 2, z, thick, radius * 2, radius * 2, color, "Cylinder", UPRIGHT, solid, **props)


def light(color, reach, brightness=1.0):
    return {"name": "Light", "className": "PointLight", "properties": {"Color": color, "Range": reach, "Brightness": brightness}}


def reeds(x, z, count, spread):
    for _ in range(count):
        a, far, tall = rng.uniform(0, math.tau), rng.uniform(0, spread), rng.uniform(1.6, 4)
        px, pz = x + math.cos(a) * far, z + math.sin(a) * far
        part("Reed", px, tall / 2, pz, 0.16, tall, 0.16, MOSS, rot=turned(rng.uniform(0, 180), rng.uniform(-9, 9), rng.uniform(-9, 9)))
        part("ReedTip", px, tall + 0.1, pz, 0.34, 0.5, 0.34, GLOW, "Ball", Material="Neon", Transparency=0.15)


def isle(x, z, radius, seed):
    """Low, worn rock with a mossy top: two overlapping slabs, so the edge isn't a perfect circle."""
    r = random.Random(seed)
    disc("Isle", x, z, 1, radius, 7, INK, True)
    disc("IsleTop", x, z, 1.25, radius * 0.93, 0.5, MOSS, True)
    for n in range(int(radius * 0.7)):
        a = math.tau * n / int(radius * 0.7) + r.uniform(-0.12, 0.12)
        size = r.uniform(3.4, 6.4)
        part("Shore", x + math.cos(a) * radius, r.uniform(-2.6, -0.9), z + math.sin(a) * radius, size, r.uniform(3, 5), size * 0.8, STONE,
             rot=turned(r.uniform(0, 180), r.uniform(-14, 14), r.uniform(-14, 14)), solid=True)
    disc("Floor", x, z, 1.4, radius * 0.56, 0.5, STONE, True)


def pads(a, b, count, high):
    """Lily pads to jump along, bending to one side so it isn't a straight line."""
    (x1, z1, r1), (x2, z2, r2) = a, b
    far = math.dist((x1, z1), (x2, z2))
    dx, dz = (x2 - x1) / far, (z2 - z1) / far
    bend = rng.choice((-1, 1)) * 7
    for n in range(1, count + 1):
        along = r1 + (far - r1 - r2) * n / (count + 1)
        side = math.sin(n / (count + 1) * math.pi) * bend
        x, z = x1 + dx * along - dz * side, z1 + dz * along + dx * side
        top = 1 + math.sin(n / (count + 1) * math.pi) * high
        radius = 4.6 + (n % 2) * 0.8
        disc("Pad", x, z, top, radius, 0.8, MOSS, True)
        disc("PadRim", x, z, top - 0.16, radius + 0.45, 0.6, rgb(34, 76, 84), True)
        for v in range(5):
            part("PadVein", x, top + 0.03, z, radius * 1.7, 0.06, 0.16, rgb(84, 150, 142), rot=turned(v * 36 + n * 11))
        part("PadStem", x, top / 2 - 2.6, z, 0.9, top + 4, 0.9, rgb(34, 76, 84))
        if n % 2:
            for p in range(6):  # a glowing flower
                q = math.tau * p / 6
                part("Petal", x + math.cos(q) * 0.55 + radius * 0.6, top + 0.5, z + math.sin(q) * 0.55, 0.5, 0.9, 0.24, VIOLET, rot=turned(90 - math.degrees(q), 32))
            part("Heart", x + radius * 0.6, top + 0.5, z, 0.6, 0.6, 0.6, GLOW, "Ball", Material="Neon", children=[light(GLOW, 12, 0.7)])


def torii(x, z, turn, lean, color=RED, sunk=0.0):
    """A gate that fell down here long ago"""
    s, c = math.sin(math.radians(turn)), math.cos(math.radians(turn))
    for side in (-1, 1):
        part("ToriiPost", x + c * side * 5, 5 - sunk, z - s * side * 5, 1.1, 13, 1.1, color, rot=turned(turn, lean), solid=True)
    k = math.sin(math.radians(lean))
    part("ToriiTop", x + s * k * 7, 11.6 - sunk, z + c * k * 7, 15, 1.1, 1.8, color, rot=turned(turn, lean, 3), solid=True)
    part("ToriiCap", x + s * k * 7.6, 12.4 - sunk, z + c * k * 7.6, 17, 0.5, 2.3, INK, rot=turned(turn, lean, 3))
    part("ToriiBar", x + s * k * 5, 9 - sunk, z + c * k * 5, 11.4, 0.8, 1, color, rot=turned(turn, lean))


def strut(name, one, two, thick, color):
    """A beam from one point to another"""
    (x1, y1, z1), (x2, y2, z2) = one, two
    length = math.dist(one, two)
    lean = -math.degrees(math.asin((y2 - y1) / length))
    part(name, (x1 + x2) / 2, (y1 + y2) / 2, (z1 + z2) / 2, thick, thick, length + thick * 0.6, color, rot=turned(math.degrees(math.atan2(x2 - x1, z2 - z1)), lean))


# The water, with nothing under it that you can see
disc("Water", 0, 0, -2.4, 330, 1, WATER, Reflectance=0.12)
disc("Deep", 0, 0, -14, 330, 1, rgb(8, 10, 22))

isle(*START, 1)
isle(*HEART, 2)
for n, (x, z, r) in enumerate(LANTERNS):
    isle(x, z, r, 10 + n)
pads(START, HEART, 4, 2)
for n, one in enumerate(LANTERNS):
    pads(HEART, one, 3 if n < 2 else 4, 5 + n)
pads(LANTERNS[2], (0, -78, 7), 3, 3)
isle(0, -78, 7, 30)

# The heart: a ring cut in the floor, and the Spirit Tree's roots coming down from above
for n in range(24):
    a = math.tau * n / 24
    part("Rune", math.cos(a) * 24, 1.46, math.sin(a) * 24, 3.4 if n % 3 else 4.6, 0.12, 0.5, VIOLET if n % 3 else GLOW, rot=turned(90 - math.degrees(a)), Material="Neon", Transparency=0.35)
for n in range(13):
    a, wide = math.tau * n / 13 + rng.uniform(-0.15, 0.15), rng.uniform(3, 5.4)
    out, bottom = 13 + n % 4 * 7, 30 + (n * 7) % 5 * 5
    x, y, z = math.cos(a) * 9, 104.0, math.sin(a) * 9
    steps = 6
    for s in range(steps):  # each root bends outward, thinning as it goes
        t = (s + 1) / steps
        nx, nz = math.cos(a + t * 0.7) * (9 + out * t), math.sin(a + t * 0.7) * (9 + out * t)
        ny = 104 - (104 - bottom) * t ** 0.85
        strut("Root", (x, y, z), (nx, ny, nz), wide * (1.1 - t * 0.85), ROOT)
        x, y, z = nx, ny, nz
    part("RootDrop", x, y - 1.4, z, 1.5, 2, 1.5, GLOW, "Ball", Material="Neon", Transparency=0.1, children=[light(GLOW, 34, 0.8)] if n % 2 else [])
part("Trunk", 0, 118, 0, 34, 40, 34, ROOT, "Ball")
part("Seed", 0, 34, 0, 7, 9, 7, VIOLET, "Ball", Transparency=0.35, Material="Neon", children=[light(VIOLET, 60, 1.1)])
for n in range(5):
    a = math.tau * n / 5
    part("SeedCage", math.cos(a) * 4, 35, math.sin(a) * 4, 0.7, 13, 0.7, ROOT, rot=turned(90 - math.degrees(a), 8))
part("SeedVine", 0, 66, 0, 1.4, 56, 1.4, ROOT)

# Each lantern isle: a great stone lantern, dark until someone wakes it
for n, (x, z, r) in enumerate(LANTERNS, 1):
    disc("LanternStep", x, z, 1.9, 4.2, 0.9, STONE, True)
    part("LanternFoot", x, 3.8, z, 2.2, 4.4, 2.2, STONE, solid=True)
    part("LanternTray", x, 6.2, z, 5, 0.8, 5, STONE, solid=True)
    part(f"Lantern{n}", x, 8.4, z, 3.4, 3.6, 3.4, rgb(60, 66, 88), solid=True)
    for dx in (-1.7, 1.7):
        for dz in (-1.7, 1.7):
            part("LanternBar", x + dx, 8.4, z + dz, 0.5, 3.8, 0.5, INK)
    part("LanternRoof", x, 10.8, z, 6.4, 1, 6.4, INK, solid=True)
    part("LanternRoof", x, 11.7, z, 4, 1, 4, INK)
    part("LanternCap", x, 12.8, z, 1.4, 1.6, 1.4, STONE, "Ball")
    reeds(x + 6, z - 5, 9, 4)
    reeds(x - 7, z + 4, 6, 3)
    torii(x + (9 if x < 0 else -9), z + 2, 90 + n * 9, 7 - n * 3, sunk=n % 2 * 1.5)

# Chests that sank here
for n, (x, z) in enumerate(CHESTS, 1):
    turn = rng.uniform(-40, 40)
    part("ChestBox", x, 2.2, z, 3.4, 1.7, 2.2, WOOD, rot=turned(turn), solid=True)
    part(f"ChestLid{n}", x, 3.4, z, 3.6, 0.8, 2.4, WOOD, rot=turned(turn), solid=True)
    part("ChestBand", x, 2.3, z, 3.55, 0.36, 2.35, GOLD, rot=turned(turn))
    part("ChestLock", x + math.sin(math.radians(turn)) * 1.2, 2.8, z + math.cos(math.radians(turn)) * 1.2, 0.7, 0.8, 0.2, GOLD, rot=turned(turn))

# Where you arrive, and what's left of the things that fell
torii(0, 136, 0, -4)
reeds(-9, 128, 12, 5)
reeds(10, 118, 10, 4)
for n, (x, z, turn, lean, sunk) in enumerate([(-52, 96, 24, 16, 4), (60, 104, -50, -12, 5), (-130, -20, 80, 20, 6), (134, -30, 100, -18, 5), (30, -130, 10, 14, 6), (-150, 90, 40, -9, 3)]):
    torii(x, z, turn, lean, [RED, STONE][n % 2], sunk)
for n in range(9):  # the ribs of something that was very big
    size = 1 - abs(n - 4) * 0.12
    for side in (-1, 1):
        arc = [(120 + n * 5.4, math.sin(math.radians(q)) * 19 * size - 5, -118 + side * math.cos(math.radians(q)) * 14 * size) for q in range(0, 91, 18)]
        for one, two in zip(arc, arc[1:]):
            strut("Rib", one, two, 1.7 * size, BONE)
part("Spine", 141.6, 12, -118, 54, 2, 2.4, BONE)
for n in range(22):  # paper lanterns that drifted down and never went out
    a, far = math.tau * n / 22 + rng.uniform(-0.1, 0.1), rng.uniform(46, 150)
    x, y, z = math.cos(a) * far, -1.2 + n % 3 * 0.1, math.sin(a) * far
    part("Drifting", x, y + 0.7, z, 1.7, 1.9, 1.7, [rgb(255, 206, 140), GLOW][n % 4 == 0], "Block", Material="Neon", Transparency=0.12, rot=turned(n * 37, 6), children=[light(rgb(255, 206, 140), 16, 0.8)] if n % 3 == 0 else [])
    part("DriftBase", x, y - 0.35, z, 2.3, 0.3, 2.3, WOOD, rot=turned(n * 37, 6))
for n in range(30):  # small lights far out over the water
    a, far = rng.uniform(0, math.tau), rng.uniform(120, 260)
    part("FarLight", math.cos(a) * far, rng.uniform(3, 40), math.sin(a) * far, 1, 1, 1, [GLOW, VIOLET, PALE][n % 3], "Ball", Material="Neon", Transparency=0.3)
for n in range(16):  # rocks rising out of the water
    a, far = math.tau * n / 16 + rng.uniform(-0.1, 0.1), rng.uniform(190, 280)
    tall = rng.uniform(30, 90)
    for s in range(3):
        k = 1 - s * 0.28
        part("Spire", math.cos(a) * far + s * 2, tall * (s + 0.5) / 3 - 4, math.sin(a) * far, 26 * k, tall / 3 + 3, 22 * k, INK, rot=turned(n * 31 + s * 17, rng.uniform(-4, 4), rng.uniform(-4, 4)))

out = Path(__file__).resolve().parent.parent / "map" / "Under.model.json"
out.write_text(json.dumps({"className": "Folder", "children": items}, separators=(",", ":")) + "\n")
print(f"Wrote {out.name}: {len(items)} parts")
