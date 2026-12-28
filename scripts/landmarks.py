# Part of build_map.py, which runs this in the middle of building the rebirth islands.
# Four later islands, then one tall landmark for each of the eight. A landmark
# stands from the start, so there's always something up there to look at.
MOON, JADE, PAGE, DAWN = rgb(206, 220, 246), rgb(92, 178, 140), rgb(226, 190, 132), rgb(255, 204, 112)
MARBLE = rgb(214, 220, 236)

items = arena(5, -192, "MOON TERRACE", 9, rgb(86, 98, 132), MOON, rgb(66, 78, 112))
for i, x, z in around(8, 17.5, -192, 22):  # low pools that hold a moon each
    pool = Spot(items, x, z, i * 45)
    pool.post("PoolRim", 0, 0, 0.7, 0.9, 2.5, MARBLE, "Marble", solid=True)
    pool.post("PoolWater", 0, 0, 1.4, 0.26, 2.1, rgb(84, 112, 168), "Glass")
    pool.post("PoolMoon", 0.5, 0.3, 1.5, 0.2, 0.85, rgb(250, 246, 222))
    for n in range(3):
        pool.add("PoolReed", -1.4 + n * 0.5, 2.8, -1.6 + n % 2 * 0.4, 0.14, 2.8, 0.14, rgb(110, 150, 160), rot=tilt(n * 7 - 7))
moon = Spot(items, ARX, -192)
for n in range(8):  # the moon through a month, cut into the floor
    a = math.radians(n * 45)
    moon.post("Phase", 9.4 * math.cos(a), 9.4 * math.sin(a), 1, 0.1, 1.25, MARBLE)
    if n:
        moon.post("PhaseShade", 9.4 * math.cos(a) + (4 - n) * 0.42, 9.4 * math.sin(a), 1.02, 0.12, 1.2, rgb(66, 78, 112))
for sx in (-1, 1):
    for n in range(3):
        moon.add("MoonBench", sx * 13, 1.5, -5 + n * 5, 1.6, 1, 3.4, MARBLE, "Marble", solid=True)
arenas.append(folder("Arena5", items))

items = arena(6, -240, "DRAGON'S REST", 12, rgb(70, 86, 78), JADE, rgb(52, 66, 60))
for i, x, z in around(9, 18, -240, 10):  # claws of rock with gold bands
    claw = Spot(items, x, z, 90 - (10 + i * 40))
    for n in range(4):
        claw.add("Claw", 0, 1.6 + n * 2.1, -n * n * 0.35, 2.6 - n * 0.55, 2.6, 2.4 - n * 0.5, tone(rgb(110, 126, 116), n * 0.06), "Slate", solid=n == 0, rot=tilt(0, 90 - (10 + i * 40)))
    claw.add("ClawBand", 0, 2.6, -0.1, 2.7, 0.4, 2.6, DAWN, "Metal")
nest = Spot(items, ARX, -240)
for n in range(3):  # eggs, kept warm
    ex, ez = [(11, -5.5), (12.6, -3), (10.4, -2.4)][n]
    nest.add("Egg", ex, 2.2, ez, 1.9, 2.6, 1.9, [JADE, DAWN, BLOOD][n], "SmoothPlastic", shape="Ball")
    nest.add("EggSpot", ex - 0.75, 2.5, ez + 0.2, 0.5, 0.6, 0.6, PALE, shape="Ball")
for n in range(14):
    a = math.tau * n / 14
    nest.add("NestTwig", 11.4 + 2.9 * math.cos(a), 1.3 + n % 3 * 0.25, -3.7 + 2.9 * math.sin(a), 0.4, 0.4, 2.6, tone(WOOD, n % 3 * 0.1 - 0.1), "Wood", turn=-math.degrees(a) + n % 3 * 9)
for n in range(20):  # shed scales
    a, far = rng.uniform(0, math.tau), rng.uniform(6, 15)
    nest.add("Scale", far * math.cos(a), 1.08, far * math.sin(a), 0.9, 0.08, 0.7, tone(JADE, rng.uniform(-0.2, 0.2)), turn=rng.randrange(180))
arenas.append(folder("Arena6", items))

items = arena(7, -288, "SKY LIBRARY", 16, rgb(98, 74, 62), PAGE, rgb(78, 58, 50))
for i, x, z in around(7, 18.4, -288, 26):  # curved shelves
    shelf = Spot(items, x, z, 270 - (26 + i * 360 / 7))
    shelf.add("ShelfBack", 0, 5, -0.8, 7, 9, 0.4, WOOD, "Wood", solid=True)
    for side in (-1, 1):
        shelf.add("ShelfSide", side * 3.5, 5, 0, 0.4, 9, 2, tone(WOOD, -0.15), "Wood")
    for up in range(4):
        shelf.add("Shelf", 0, 1 + up * 2.6, 0, 7, 0.3, 2, tone(WOOD, 0.1), "Wood")
        at = -3
        while up < 3 and at < 2.9:
            wide = rng.choice((0.4, 0.5, 0.65))
            shelf.add("Book", at + wide / 2, 1.2 + up * 2.6 + 0.85, 0.1, wide - 0.05, rng.choice((1.4, 1.6, 1.9)), 1.3, rng.choice((BLOOD, NAVY, JADE, AMBER, PURPLE, PALE)), rot=None)
            at += wide * rng.choice((1, 1, 1, 1.8))
    shelf.add("ShelfTop", 0, 9.8, 0, 7.8, 0.6, 2.6, tone(WOOD, -0.2), "Wood")
desk = Spot(items, ARX, -288)
for sx, sz in ((-9, 7.5), (9.5, -7)):
    desk.add("Desk", sx, 2.5, sz, 5, 0.4, 3, WOOD, "Wood", solid=True, turn=20)
    desk.add("DeskLeg", sx, 1.6, sz, 4, 1.6, 0.5, tone(WOOD, -0.2), "Wood", turn=20)
    for n in range(3):
        desk.add("DeskBook", sx - 1.2, 2.9 + n * 0.35, sz, 1.6, 0.34, 1.1, (BLOOD, NAVY, AMBER)[n], turn=n * 17)
    for side in (-1, 1):
        desk.add("OpenPage", sx + 1 + side * 0.45, 2.85, sz + 0.2, 0.95, 0.1, 1.3, PALE, rot=tilt(-side * 10, 20))
arenas.append(folder("Arena7", items))

items = arena(8, -336, "THRONE OF DAWN", 20, rgb(150, 112, 84), DAWN, rgb(122, 88, 70))
for i, x, z in around(10, 18, -336, 18):  # broken pillars, as tall as the sun will be
    h = 7 + (i * 3) % 7
    pillar = Spot(items, x, z, i * 36)
    pillar.add("PillarFoot", 0, 1.3, 0, 3, 1, 3, MARBLE, "Marble", solid=True)
    pillar.post("Pillar", 0, 0, 1.7, h, 1, MARBLE, "Marble", solid=True)
    pillar.post("PillarBand", 0, 0, 1.7 + h * 0.3, 0.4, 1.12, DAWN, "Metal")
    pillar.post("PillarBand", 0, 0, 1.7 + h - 0.5, 0.5, 1.2, DAWN, "Metal")
    if i % 2:
        pillar.add("PillarCap", 0, 2 + h, 0, 3, 0.7, 3, MARBLE, "Marble")
sun = Spot(items, ARX, -336)
for n in range(16):
    a = 360 / 16 * n
    ray = Spot(items, ARX, -336, a)
    ray.add("SunRay", 0, 1.08, 8.6, 0.9 if n % 2 else 0.5, 0.08, 4.4 if n % 2 else 2.6, DAWN)
for n in range(7):  # a red carpet
    sun.add("Carpet", 0, 1.1 + n * 0.002, 0, 3, 0.05, 11, BLOOD, "Fabric") if n == 0 else None
arenas.append(folder("Arena8", items))


# Landmarks --------------------------------------------------------------------
def ringed(here, y, dz, radius, thick, color, count=24, skip=(), material="Metal", lean=0.0, wide=0.6):
    """An upright ring that faces dz, made of short straight pieces. lean tips it back."""
    c, s = math.cos(math.radians(here.degrees)), math.sin(math.radians(here.degrees))
    k = math.cos(lean), math.sin(lean)
    for n in range(count):
        if n in skip:
            continue
        a = math.tau * n / count
        dx, up = radius * math.cos(a), radius * math.sin(a)
        # along the ring, outward from its middle, and straight through it
        t, o = (-math.sin(a), math.cos(a) * k[0], -math.cos(a) * k[1]), (math.cos(a), math.sin(a) * k[0], -math.sin(a) * k[1])
        f = (t[1] * o[2] - t[2] * o[1], t[2] * o[0] - t[0] * o[2], t[0] * o[1] - t[1] * o[0])
        world = [(v[0] * c + v[2] * s, v[1], -v[0] * s + v[2] * c) for v in (t, o, f)]
        here.add("Ring", dx, y + up * k[0], dz - up * k[1], math.tau * radius / count * 1.08, thick, wide, color, material, rot=[world[j][i] for i in range(3) for j in range(3)])


def between(here, name, a, b, wide, deep, color, material="Slate", solid=False, shape="Block"):
    """A straight piece from one point to another. Points are dx, y, dz."""
    (ax, ay, az), (bx, by, bz) = a, b
    p, q = here.where(ax, az), here.where(bx, bz)
    d = (q[0] - p[0], by - ay, q[1] - p[1])
    long = math.sqrt(sum(v * v for v in d))
    u = [v / long for v in d]
    side = (0, 0, 1) if abs(u[1]) > 0.95 else (0, 1, 0)
    r = (u[1] * side[2] - u[2] * side[1], u[2] * side[0] - u[0] * side[2], u[0] * side[1] - u[1] * side[0])
    m = math.sqrt(sum(v * v for v in r))
    r = [v / m for v in r]
    f = (r[1] * u[2] - r[2] * u[1], r[2] * u[0] - r[0] * u[2], r[0] * u[1] - r[1] * u[0])
    cols = (u, f, r) if shape == "Cylinder" else (r, u, f)
    if shape == "Cylinder":
        cols = (u, r, [-v for v in f]) if False else (u, f, [u[1] * f[2] - u[2] * f[1], u[2] * f[0] - u[0] * f[2], u[0] * f[1] - u[1] * f[0]])
        size = (long, wide, deep)
    else:
        size = (wide, long, deep)
    here.add(name, (ax + bx) / 2, (ay + by) / 2, (az + bz) / 2, *size, color, material, shape=shape, solid=solid, rot=[round(cols[j][i], 6) for i in range(3) for j in range(3)])


def sakura_pagoda(here):
    here.add("MarkBase", 0, 1.2, 0, 13, 2, 11, STONE, "Slate", solid=True)
    for n in range(3):
        here.add("MarkStep", 0, 0.5 + n * 0.5, 7.6 - n * 0.8, 5, 0.6, 1.6, STONE, "Slate", solid=True)
    up, wide = 2.2, 8.6
    for n in range(5):
        here.add("MarkRoom", 0, up + 2.3, 0, wide, 4.6, wide * 0.86, PALE, solid=n == 0)
        for sx in (-1, 1):
            for sz in (-1, 1):
                here.add("MarkPost", sx * wide / 2, up + 2.3, sz * wide * 0.43, 0.6, 4.6, 0.6, VERMILION, "Wood")
        here.add("MarkRail", 0, up + 0.9, 0, wide + 0.8, 0.35, wide * 0.86 + 0.8, VERMILION, "Wood")
        for dx in (-0.27, 0.27):
            here.add("MarkWindow", dx * wide, up + 2.6, wide * 0.43 + 0.05, wide * 0.2, 1.9, 0.2, rgb(255, 222, 176))
        curved_roof(here.items, here.x, here.z, up + 5, wide + 6, wide + 5, tone(rgb(214, 128, 152), n * 0.03), here.degrees)
        up, wide = up + 6.6, wide - 1.1
    here.post("MarkSpire", 0, 0, up, 7, 0.25, AMBER, "Metal")
    for n in range(4):
        here.post("MarkRing", 0, 0, up + 1 + n * 1.3, 0.3, 1.2 - n * 0.22, AMBER, "Metal")
    here.add("MarkDoor", 0, 4, 3.75, 2.4, 3.6, 0.3, tone(WOOD, -0.2), "Wood")


def great_hammer(here):
    """The Lava Forge: a forge hall with three stacks, and a hammer as big as a house."""
    basalt = rgb(74, 62, 66)
    here.add("MarkHall", 0, 5.2, -3, 15, 9.4, 8, basalt, "Basalt", solid=True)
    curved_roof(here.items, *here.where(0, -3), 10.2, 19, 12, rgb(112, 54, 48), here.degrees)
    here.add("MarkMouth", 0, 4, 1.05, 5.4, 5.6, 0.3, rgb(255, 140, 66))
    here.add("MarkMouthCore", 0, 3, 1.15, 3.8, 3.4, 0.3, rgb(255, 200, 110))
    for side in (-1, 1):
        here.add("MarkMouthPost", side * 3.2, 4, 1.3, 1.1, 6.2, 1.1, STONE, "Slate")
        here.add("MarkWindow", side * 5.4, 6, 1.05, 1.6, 2.2, 0.2, rgb(255, 164, 86))
    here.add("MarkMouthTop", 0, 7.4, 1.3, 7.6, 1, 1.2, STONE, "Slate")
    for dx, h in ((-5.4, 24), (0, 30), (5.4, 26)):
        here.post("MarkStack", dx, -5, 8, h - 8, 1.5, basalt, "Basalt")
        for n in range(3):
            here.post("MarkStackBand", dx, -5, 12 + n * (h - 13) / 2.4, 0.7, 1.75, IRON, "Metal")
        here.post("MarkStackRim", dx, -5, h, 0.9, 1.95, rgb(222, 112, 66))
        for n in range(3):
            here.add("MarkSmoke", dx + n * 1.4, h + 3 + n * 3, -5 - n * 0.8, 3.4 + n * 1.3, 3 + n, 3.4 + n * 1.3, tone(rgb(126, 100, 104), n * 0.12), shape="Ball", Transparency=0.15 + n * 0.2)
    # the anvil, with something still hot on it
    here.add("MarkAnvilFoot", 0, 1.6, 6.4, 5, 1.6, 3.4, IRON, "Metal", solid=True)
    here.add("MarkAnvilWaist", 0, 3, 6.4, 3, 1.4, 2.2, IRON, "Metal")
    here.add("MarkAnvil", 0, 4.4, 6.4, 7, 1.6, 3, tone(IRON, 0.12), "Metal", solid=True)
    here.add("MarkAnvilHorn", 4.3, 4.6, 6.4, 2.6, 1, 1.6, tone(IRON, 0.12), "Metal", shape="Ball")
    here.add("MarkHotIron", -0.6, 5.4, 6.4, 4, 0.4, 0.8, rgb(255, 176, 92))
    # the hammer, hung from two posts
    for side in (-1, 1):
        between(here, "MarkFrame", (side * 9.4, 0.6, 5.2), (side * 7.4, 24, 5.2), 1.5, 1.5, WOOD, "Wood", solid=True)
        between(here, "MarkBrace", (side * 9.4, 0.6, 1), (side * 7.9, 17, 5.2), 0.9, 0.9, tone(WOOD, -0.15), "Wood")
        here.add("MarkFrameFoot", side * 9.4, 1, 5.2, 3, 1.4, 3, STONE, "Slate", solid=True)
        here.add("MarkChain", side * 3, 21, 5.4, 0.5, 5, 0.5, CHROME, "Metal")
    here.add("MarkFrameTop", 0, 24, 5.2, 19, 1.6, 1.8, WOOD, "Wood")
    here.add("MarkFrameCap", 0, 25.1, 5.2, 21, 0.6, 2.6, rgb(112, 54, 48), "Slate")
    here.add("MarkHammerHead", 0, 15, 6.2, 9.6, 6.4, 6, tone(IRON, 0.2), "Metal")
    for side in (-1, 1):
        here.add("MarkHammerFace", side * 5.2, 15, 6.2, 1.4, 7, 6.6, tone(IRON, -0.1), "Metal")
        here.add("MarkHammerBand", side * 2.6, 15, 6.2, 0.7, 6.8, 6.4, AMBER, "Metal")
    here.add("MarkHammerSeal", 0, 15, 9.3, 2.8, 2.8, 0.3, rgb(255, 150, 76), rot=tilt(45, here.degrees))
    between(here, "MarkHammerHandle", (0, 17.6, 4.4), (0, 21, -9), 1.6, 1.6, WOOD, "Wood")
    for n in range(4):
        between(here, "MarkHammerWrap", (0, 18.6 + n * 0.55, 0.4 - n * 2.2), (0, 18.8 + n * 0.55, -0.4 - n * 2.2), 2, 2, BLOOD, "Fabric")


def ice_palace(here):
    pale, deep = rgb(196, 226, 240), rgb(122, 170, 204)
    here.post("MarkBase", 0, 0, 0.4, 1.8, 8, rgb(150, 174, 194), "Marble", solid=True)
    for n in range(3):
        here.add("MarkStep", 0, 0.6 + n * 0.5, 9.4 - n * 0.9, 5, 0.6, 1.8, rgb(170, 192, 210), "Marble", solid=True)
    for turn in (0, 30, 60):  # a six-sided keep
        here.add("MarkKeep", 0, 9, 0, 9.4, 14, 5.4, deep, "Ice", solid=turn == 0, turn=turn * 2)
    for n, (w, h) in enumerate(((7.4, 9), (5.2, 9), (3, 10), (1.3, 9))):
        for turn in (0, 45):
            here.add("MarkSpire", 0, 18 + n * 6.4, 0, w * 0.8, h, w * 0.8, tone(pale, n * 0.02) if turn else tone(deep, n * 0.08), "Ice", turn=turn + n * 12)
    for n in range(7):  # shards that lean out
        a = math.radians(-60 + n * 50 + 180)
        c, s = math.cos(a), math.sin(a)
        tall = (15, 21, 12, 24, 13, 19, 16)[n]
        if s > 0.75:
            continue
        between(here, "MarkShard", (c * 5.4, 1, s * 5.4), (c * 10, tall, s * 10), 2.8, 2.4, tone(pale, -0.04 * (n % 3)), "Ice")
        between(here, "MarkShardTip", (c * 10, tall, s * 10), (c * 11.2, tall + 5, s * 11.2), 1.4, 1.2, pale, "Ice")
    here.add("MarkDoor", 0, 5, 5, 3.4, 6, 0.6, rgb(58, 92, 134))
    here.add("MarkDoorTop", 0, 8.4, 5, 2.4, 2.4, 0.6, rgb(58, 92, 134), rot=tilt(45, here.degrees))
    for side in (-1, 1):
        here.add("MarkDoorPost", side * 2.2, 5.4, 5.2, 0.8, 7, 0.9, pale, "Ice")
    ringed(here, 31, 0, 5.4, 0.5, rgb(222, 238, 248), count=18, material="Ice", lean=0.5, wide=0.8)


def observatory(here):
    stone, brass = rgb(66, 58, 98), rgb(214, 170, 96)
    here.post("MarkBase", 0, 0, 0.4, 1.6, 9.4, tone(stone, -0.1), "Slate", solid=True)
    here.post("MarkDrum", 0, 0, 2, 11, 7, stone, "Slate", solid=True)
    for n in range(10):
        a = math.radians(n * 36)
        here.add("MarkPier", 7 * math.cos(a), 7.4, 7 * math.sin(a), 1.1, 11, 1.1, tone(stone, 0.15), "Slate", turn=-n * 36)
    for up in (6, 12.8):
        here.post("MarkBand", 0, 0, up, 0.7, 7.6, brass, "Metal")
    here.add("MarkDome", 0, 13.4, 0, 14.4, 14.4, 14.4, rgb(104, 92, 160), "SmoothPlastic", shape="Ball")
    for n in range(4):
        turn = n * 45
        c = Spot(here.items, here.x, here.z, here.degrees + turn)
        ringed(c, 13.4, 0, 7.25, 0.35, brass, count=20, skip=range(11, 19), wide=0.35)
    between(here, "MarkScope", (0, 16, 2), (0, 27, 13), 3.4, 3.4, tone(brass, -0.1), "Metal", shape="Cylinder")
    between(here, "MarkScopeEnd", (0, 26, 12), (0, 29.5, 15.5), 4.6, 4.6, brass, "Metal", shape="Cylinder")
    between(here, "MarkLens", (0, 29.5, 15.5), (0, 29.8, 15.8), 3.9, 3.9, rgb(170, 200, 255), shape="Cylinder")
    for radius, lean, tint in ((12.5, 0.35, brass), (14.4, -0.6, tone(brass, 0.15)), (10.8, 1.2, tone(brass, -0.15))):
        ringed(here, 22, -1, radius, 0.55, tint, count=30, lean=lean, wide=0.7)
    for n, (dx, y, dz, size, tint) in enumerate(((-11.6, 26, -2, 2.6, BLOOD), (11, 17, -4, 2, STEEL), (4, 35.6, -7, 3.2, AMBER))):
        here.add("MarkPlanet", dx, y, dz, size, size, size, tint, shape="Ball")
    here.add("MarkDoor", 0, 4.8, 7, 3, 5.6, 0.6, rgb(38, 32, 62), "Wood")


def crescent(here):
    """A moon you could sit on, standing in its own cradle."""
    here.post("MarkBase", 0, 0, 0.4, 1.6, 8.6, MARBLE, "Marble", solid=True)
    here.post("MarkBase", 0, 0, 2, 1.2, 6, tone(MARBLE, -0.12), "Marble", solid=True)
    big = 13.5
    for n in range(26):
        a = math.radians(-148 + n * 11.2 - 6)
        thick = 0.7 + 5.6 * max(0, math.sin(math.pi * (n + 0.5) / 26)) ** 1.1
        r = big - thick / 2
        dx, up = r * math.sin(a), 18 - r * math.cos(a)
        here.add("MarkMoon", dx, up, 0, big * math.radians(12.6), thick, 1 + thick * 0.42, tone(rgb(250, 240, 208), -0.05 * (n % 2)), rot=tilt(math.degrees(a), here.degrees))
        if n % 5 == 2 and thick > 3:
            here.add("MarkCrater", dx * 0.99, up, 0.5 + thick * 0.21, 1.5, 1.5, 0.3, rgb(222, 208, 176), shape="Ball")
    for side in (-1, 1):  # two hands of stone that hold it
        between(here, "MarkArm", (side * 5, 2, 0), (side * 9.4, 9, 0), 2, 2.4, tone(MARBLE, -0.05), "Marble")
        between(here, "MarkArm", (side * 9.4, 9, 0), (side * 9, 12.4, 0), 1.4, 2, MARBLE, "Marble")
    here.add("MarkSwingRope", -2, 21, 0, 0.18, 14, 0.18, WOOD)  # and a swing, of course
    here.add("MarkSwingRope", 2, 21, 0, 0.18, 14, 0.18, WOOD)
    here.add("MarkSwingBeam", 0, 28, 0, 13, 0.5, 0.6, WOOD, "Wood")
    here.add("MarkSwing", 0, 14, 0, 5, 0.4, 1.6, WOOD, "Wood")
    for n, (dx, y, size) in enumerate(((3, 33, 2), (-5, 35, 1.4), (8, 29, 1.2))):
        for turn in (0, 45):
            here.add("MarkStar", dx, y, 0, size, size, 0.4, rgb(255, 240, 190), rot=tilt(turn, here.degrees))


def stone_dragon(here):
    """A dragon asleep round a pillar, long enough ago to have turned to jade."""
    here.post("MarkBase", 0, 0, 0.4, 1.8, 8.4, STONE, "Slate", solid=True)
    here.post("MarkPillar", 0, 0, 2, 27, 3, tone(STONE, -0.12), "Slate", solid=True)
    for n in range(4):
        here.post("MarkPillarBand", 0, 0, 4 + n * 7, 0.8, 3.3, DAWN, "Metal")
    points = []
    for n in range(57):
        a = n / 56
        turn = a * math.tau * 2.9 + 1.2
        far = 7.2 - a * 2.2 + (max(0, 0.12 - a) * 14)
        points.append((far * math.cos(turn), 1.8 + a * 27, far * math.sin(turn)))
    for n in range(56):
        size = 1 + 2.2 * math.sin(min(1, (n + 4) / 34) * math.pi / 2)
        between(here, "MarkBody", points[n], points[n + 1], size, size, tone(JADE, 0.08 if n % 2 else -0.04), "SmoothPlastic", shape="Cylinder")
        if n % 2 == 0:
            x, y, z = points[n]
            here.add("MarkFin", x * (1 + size * 0.07), y + size * 0.5, z * (1 + size * 0.07), 0.4, 1.2, 1.2, DAWN, rot=tilt(45, here.degrees + n * 18.6))
    hx, hy, hz = 0, 31, 5.4  # the head rests on top and looks at the island
    between(here, "MarkNeck", points[-1], (hx, hy - 0.4, hz - 3.4), 3.2, 3.2, JADE, shape="Cylinder")
    here.add("MarkSkull", hx, hy, hz - 1.4, 4.4, 3.8, 4.6, JADE, shape="Ball")
    here.add("MarkSnout", hx, hy - 0.6, hz + 1.6, 3, 1.9, 4.2, tone(JADE, 0.08))
    here.add("MarkNose", hx, hy + 0.3, hz + 3.4, 2.4, 1, 1.3, tone(JADE, 0.14), shape="Ball")
    here.add("MarkJaw", hx, hy - 1.9, hz + 1.2, 2.5, 0.8, 4, tone(JADE, -0.14))
    for side in (-1, 1):
        here.add("MarkEye", hx + side * 1.55, hy + 0.7, hz + 0.5, 0.9, 0.4, 1.1, DAWN, shape="Ball")
        here.add("MarkBrow", hx + side * 1.5, hy + 1.3, hz + 0.5, 1.3, 0.6, 2, tone(JADE, -0.2), rot=tilt(side * 18, here.degrees))
        between(here, "MarkHorn", (hx + side * 1.2, hy + 1.4, hz - 1.6), (hx + side * 2.6, hy + 4, hz - 4), 0.8, 0.8, DAWN)
        between(here, "MarkHorn", (hx + side * 2.6, hy + 4, hz - 4), (hx + side * 2.2, hy + 6.4, hz - 5), 0.5, 0.5, DAWN)
        between(here, "MarkWhisker", (hx + side * 1.3, hy - 0.4, hz + 3.2), (hx + side * 4.4, hy - 2.4, hz + 4.4), 0.25, 0.25, PALE)
        between(here, "MarkWhisker", (hx + side * 4.4, hy - 2.4, hz + 4.4), (hx + side * 5.6, hy - 5.4, hz + 3.6), 0.2, 0.2, PALE)
        for n in range(3):
            here.add("MarkTooth", hx + side * 1.2, hy - 1.5, hz + 0.9 + n * 1.1, 0.25, 0.7, 0.3, PALE)
    for n in range(5):
        here.add("MarkMane", 0, hy + 1.6 - n * 0.9, hz - 3.4 - n * 0.5, 4.8 - n * 0.6, 1.5, 0.9, tone(DAWN, -0.05 * n), "Fabric", rot=tilt(0, here.degrees))


def book_tower(here):
    """A stack of books as tall as a house, with a reading room on top."""
    here.post("MarkBase", 0, 0, 0.4, 1.4, 8.6, STONE, "Slate", solid=True)
    up = 1.8
    for n, (w, d, h, tint, turn) in enumerate(((13, 10, 3.6, BLOOD, 6), (12, 9.4, 3, NAVY, -9), (12.6, 9, 4, JADE, 4), (10.6, 8.6, 2.8, AMBER, -14), (11, 8, 3.6, PURPLE, 10), (9.6, 7.6, 3, rgb(120, 70, 60), -5), (9, 7, 3.4, STEEL, 13))):
        for lid in (0.25, h - 0.25):
            here.add("MarkCover", 0, up + lid, 0, w, 0.5, d, tint, "Fabric", turn=turn, solid=lid < 1)
        here.add("MarkPages", 0.3, up + h / 2, 0, w - 1, h - 0.9, d - 0.7, rgb(244, 230, 200), "Fabric", turn=turn, solid=n < 2)
        spine = Spot(here.items, here.x, here.z, here.degrees + turn)
        spine.add("MarkSpine", -w / 2, up + h / 2, 0, 0.6, h, d, tone(tint, -0.12), "Fabric")
        for dz in (-0.3, 0.3):
            spine.add("MarkSpineBand", -w / 2 - 0.12, up + h / 2, d * dz, 0.6, h + 0.05, 0.5, DAWN, "Metal")
        if n % 2:
            spine.add("MarkBookmark", w * 0.28, up + h * 0.3, d / 2 + 0.5, 1, 0.12, 2.6, BLOOD, "Fabric", rot=tilt(0, here.degrees + turn))
        up += h
    for sx in (-1, 1):
        for sz in (-1, 1):
            here.add("MarkPost", sx * 2.8, up + 2.4, sz * 2.4, 0.5, 4.8, 0.5, VERMILION, "Wood")
    here.add("MarkRoomBack", 0, up + 2.2, -2.2, 5.4, 4.2, 0.4, PALE)
    curved_roof(here.items, here.x, here.z, up + 5, 10, 9, rgb(70, 110, 120), here.degrees)
    here.post("MarkSpire", 0, 0, up + 7, 4, 0.2, DAWN, "Metal")
    for n in range(17):  # a ladder up the front
        here.add("MarkRung", 0, 2 + n * 1.45, 6.9 - n * 0.17, 2, 0.25, 0.3, WOOD, "Wood")
    for side in (-1, 1):
        between(here, "MarkLadder", (side * 1.1, 1, 7), (side * 1.1, 26, 4.2), 0.3, 0.3, WOOD, "Wood")
    for n, (dx, y, dz, turn) in enumerate(((-9.6, 15, 2, 30), (9.4, 20, 3, -40), (-8.4, 26, -1, 70), (8.6, 30, -2, 15))):  # open books on the wind
        book = Spot(here.items, *here.where(dx, dz), here.degrees + turn)
        for side in (-1, 1):
            book.add("MarkFlyingPage", side * 1.05, y + 0.25, 0, 2.2, 0.35, 2.8, rgb(246, 234, 208), rot=tilt(side * 20, here.degrees + turn))
            book.add("MarkFlyingCover", side * 1.1, y, 0, 2.4, 0.2, 3.1, (BLOOD, NAVY, JADE, PURPLE)[n], "Fabric", rot=tilt(side * 20, here.degrees + turn))


def dawn_throne(here):
    """A throne for someone very large, with the sun behind it."""
    for n in range(5):
        here.add("MarkStep", 0, 0.7 + n * 0.8, 1.2 - n * 0.9, 17 - n * 1.6, 0.9, 14 - n * 1.8, MARBLE if n % 2 else tone(MARBLE, -0.1), "Marble", solid=True)
    here.add("MarkSeat", 0, 7, -2, 8, 5, 6, tone(MARBLE, 0.04), "Marble", solid=True)
    here.add("MarkCushion", 0, 9.8, -1.4, 6.6, 0.9, 5, BLOOD, "Fabric")
    here.add("MarkBack", 0, 17, -4.8, 8, 17, 1.6, tone(MARBLE, 0.04), "Marble", solid=True)
    here.add("MarkBackCloth", 0, 16.4, -3.9, 5.4, 13, 0.3, BLOOD, "Fabric")
    here.add("MarkBackTop", 0, 25.4, -4.8, 5.6, 5.6, 1.5, tone(MARBLE, 0.04), "Marble", rot=tilt(45, here.degrees))
    for side in (-1, 1):
        here.add("MarkArmRest", side * 4.6, 10.6, -1.8, 1.8, 2, 6.8, DAWN, "Metal")
        here.add("MarkArmPost", side * 4.6, 7.4, 1.2, 1.6, 6, 1.4, MARBLE, "Marble")
        here.add("MarkLionHead", side * 4.6, 11.6, 2, 2.4, 2.4, 2.4, DAWN, "Metal", shape="Ball")
        here.add("MarkLionNose", side * 4.6, 11.2, 3.2, 1.1, 1, 1, tone(DAWN, -0.12), "Metal", shape="Ball")
        here.add("MarkBackPost", side * 4.6, 17.5, -4.8, 1.4, 19, 2, DAWN, "Metal")
        here.add("MarkBackKnob", side * 4.6, 28, -4.8, 2.4, 2.4, 2.4, DAWN, "Metal", shape="Ball")
        curved = [(side * 5.4, 14, -5.4), (side * 9.6, 18, -6), (side * 12.4, 24, -6), (side * 13.4, 31, -6)]
        for n in range(3):  # two wings
            for f in range(4 - n):
                a, b = curved[n], curved[n + 1]
                between(here, "MarkFeather", (a[0], a[1] - f * 1.2, a[2] + f * 0.15), (b[0] + side * (1.6 - f * 0.4), b[1] - f * 2.2, b[2] + f * 0.15), 1.5, 0.4, tone(PALE, -0.06 * f), "Marble")
    ringed(here, 27, -6.8, 8.4, 0.9, DAWN, count=28, wide=0.7)
    ringed(here, 27, -6.8, 6.8, 0.4, tone(DAWN, 0.2), count=24, wide=0.5)
    for n in range(16):
        a = math.tau * n / 16
        r1, r2 = 9.2, 13.4 if n % 2 else 11.4
        between(here, "MarkRay", (r1 * math.cos(a), 27 + r1 * math.sin(a), -6.8), (r2 * math.cos(a), 27 + r2 * math.sin(a), -6.8), 1.1 if n % 2 else 0.7, 0.5, DAWN if n % 2 else tone(DAWN, 0.25), "Metal")


CLEAR = ("Base", "Glow", "Middle", "Heart", "FloatingSign", "Crack", "MapStar", "MapLine", "Petal")  # flat, or in the way of nothing
for i, make in enumerate((sakura_pagoda, great_hammer, ice_palace, observatory, crescent, stone_dragon, book_tower, dawn_throne)):
    x, z, _ = CLIMB[i]
    out = math.atan2(z - PLAZA_Z, x)
    there = (ARX + 22.6 * math.cos(out), -48 * i + 22.6 * math.sin(out))
    built = arenas[i]["children"]
    built[:] = [item for item in built if item["name"] in CLEAR or "CFrame" not in item.get("properties", {})
                or math.dist((item["properties"]["CFrame"]["CFrame"]["position"][0], item["properties"]["CFrame"]["CFrame"]["position"][2]), there) > 11.5]
    landmark = []
    make(Spot(landmark, *there, math.degrees(math.atan2(-math.cos(out), -math.sin(out)))))
    built.append(folder("Landmark", landmark))
