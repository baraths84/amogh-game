# Part of build_under.py: what the fall left behind, out in the open water between
# the lands. Nothing here is on the way to anything, so there's room to look at it.
OLD, RUST, CLOTH = rgb(128, 112, 104), rgb(108, 74, 58), rgb(120, 44, 40)


def rubble(x, z, reach, count, big=3.0):
    for _ in range(count):
        a, far, s = rng.uniform(0, math.tau), reach * math.sqrt(rng.random()), rng.uniform(0.4, 1) * big
        part("Rubble", x + math.cos(a) * far, -2 + s * 0.2, z + math.sin(a) * far, s * 1.3, s * 0.8, s, OLD, rot=turned(rng.uniform(0, 180), rng.uniform(-24, 24), rng.uniform(-24, 24)))


# The Guardian Who Held the Sky: a stone giant, up to the chest in the water -------
giant = At(-226, -4, -34, turn_of(-226, -34), 7, -5)
giant.add("GiantChest", 0, 6, 0, 46, 24, 22, OLD, solid=True)
giant.add("GiantChest", 0, 17, -1, 36, 8, 18, OLD, solid=True)
giant.post("GiantNeck", 0, 18, 0, 6, 10, OLD)
giant.add("GiantHead", 0, 36, 1, 18, 22, 18, OLD, solid=True)
giant.add("GiantJaw", 0, 25.5, 3, 13, 5, 14, OLD)
giant.add("GiantBrow", 0, 40, 9.6, 17, 3, 3.4, OLD, rot=turned(0, 14))
giant.add("GiantNose", 0, 35, 11, 3, 8, 3.4, OLD, rot=turned(0, -10))
giant.add("GiantLip", 0, 28.4, 10.2, 8, 1.3, 1.6, OLD)
for side in (-1, 1):
    giant.add("GiantCheek", side * 5.6, 31.5, 9, 4.4, 6, 2.2, OLD, rot=turned(side * 16))
    giant.add("GiantSocket", side * 4.4, 37, 10, 4.6, 2, 0.8, INK)
    giant.add("GiantEar", side * 9.6, 35, 1, 2, 7, 4, OLD)
    giant.add("GiantShoulder", side * 25, 13, 0, 16, 16, 18, OLD, "Ball", solid=True)
    giant.add("GiantHair", side * 5, 47, -1, 9, 4, 17, OLD, rot=turned(0, 0, -side * 14))
giant.post("GiantKnot", 0, 48, -2, 3.6, 6, OLD)
giant.add("GiantTear", -4.4, 31, 10.6, 0.8, 10, 0.4, GLOW, Material="Neon", Transparency=0.35)
for n in range(6):  # beads, each as big as a person
    a = math.pi * (0.16 + n * 0.136)
    giant.add("GiantBead", math.cos(a) * 14, 19 - math.sin(a) * 7, 11 + math.sin(a) * 1.5, 4, 4, 4, RUST, "Ball")
for one, two in [((-9, 22, 10.6), (-3, 12, 11.4)), ((-3, 12, 11.4), (-7, 4, 11.4)), ((7, 46, 9), (3, 38, 11)), ((14, 18, 9.4), (17, 8, 11.4))]:
    giant.strut("GiantCrack", one, two, 0.7, INK)
# one arm still up, holding nothing
giant.strut("GiantArm", (26, 14, 2), (38, 36, 12), 11, OLD)
giant.strut("GiantArm", (38, 36, 12), (32, 62, 20), 9, OLD)
giant.add("GiantPalm", 31, 68, 22, 13, 5, 13, OLD, rot=turned(0, 12))
for n in range(4):
    giant.strut("GiantFinger", (26 + n * 3.6, 70, 28), (25 + n * 4, 78 + n % 2 * 2, 32), 2.6, OLD)
    giant.strut("GiantFinger", (25 + n * 4, 78 + n % 2 * 2, 32), (26 + n * 3.6, 84, 29), 2.2, OLD)
giant.strut("GiantFinger", (37, 69, 18), (43, 77, 19), 3, OLD)
for dx, dz, long in [(28, 30, 9), (34, 31, 14), (38, 24, 7)]:  # moss hangs from the hand
    giant.add("GiantMoss", dx, 66 - long / 2, dz - 8, 0.5, long, 0.5, MOSS)
rubble(-206, -34, 24, 16, 5)

# The Heron: a sky ship that tried to catch the people who fell --------------------
ship = At(214, -4, -34, turn_of(214, -34) + 62, -9, 16)
for n in range(13):  # ribs and planks, open where it broke
    t = n / 12 * 2 - 1
    half, keel = 9.5 * math.sqrt(max(0.05, 1 - t * t * 0.86)), abs(t) ** 2.4 * 7
    for side in (-1, 1):
        ship.strut("ShipRib", (0, keel, t * 32), (side * half * 0.72, keel + 3.4, t * 32), 0.9, DARKWOOD)
        ship.strut("ShipRib", (side * half * 0.72, keel + 3.4, t * 32), (side * half, 12 + keel * 0.6, t * 32), 0.8, DARKWOOD)
        if n < 12 and not (side == 1 and 6 <= n <= 8):
            for row in range(4):
                if rng.random() < 0.86:
                    k = row / 3
                    ship.add("ShipPlank", side * half * (0.7 + k * 0.3), keel * (1 - k * 0.4) + 3.4 + k * 8, t * 32 + 2.7, 0.5, 2.5, 5.9, WOOD, rot=turned(-side * t * 16, 0, -side * (22 - k * 14)))
ship.add("ShipDeck", 0, 10.6, -17, 15, 0.7, 24, PLANK, solid=True)
ship.add("ShipDeck", 0, 10.6, 21, 13, 0.7, 14, PLANK, solid=True)
ship.add("ShipCabin", 0, 14.4, -20, 10, 7, 9, WOOD, solid=True)
ship.add("ShipCabinRoof", 0, 18.4, -20, 13, 0.9, 12, TILE)
for dx in (-3, 3):
    ship.add("ShipWindow", dx, 14.8, -15.4, 1.8, 2, 0.2, PAPER, Material="Neon", Transparency=0.15)
ship.strut("ShipMast", (0, 10, 2), (3, 52, -4), 2, DARKWOOD)
ship.strut("ShipMast", (0, 10, 22), (-9, 26, 27), 1.7, DARKWOOD)
ship.strut("ShipYard", (-15, 40, -3), (19, 43, -2), 1.1, DARKWOOD)
for n in range(5):  # what's left of the sail
    long = [15, 9, 19, 12, 6][n]
    ship.add("ShipSail", -11.5 + n * 6.3, 40.4 - long / 2, -3 + n % 2 * 0.5, 5.6, long, 0.25, CLOTH, rot=turned(n * 5 - 9, 4, n * 3 - 5))
for side in (-1, 1):
    ship.strut("ShipRope", (3 * 0.8, 46, -3), (side * 9, 12, 16), 0.25, INK)
    ship.strut("ShipRope", (3 * 0.8, 46, -3), (side * 9, 12, -16), 0.25, INK)
    for n in range(4):  # the wings it flew with
        ship.strut("ShipWing", (side * 9, 9, 4 - n * 3), (side * (24 + n * 3), 15 - n * 4, 12 - n * 9), 0.6, DARKWOOD)
ship.strut("ShipNeck", (0, 12, 31), (0, 25, 40), 2.6, WOOD)
ship.strut("ShipNeck", (0, 25, 40), (0, 28, 46), 2, WOOD)
ship.add("ShipBeak", 0, 27.4, 50, 1, 1.2, 7, GOLD, rot=turned(0, 12))
ship.post("ShipLantern", 6, 20.5, -14, 0.9, 1.8, PAPER, Material="Neon", Transparency=0.1)
rubble(196, -28, 18, 9, 2.4)

# The Hill of Swords: one for everyone who came down to fight, and stayed ----------
disc("SwordHill", 0, -178, -0.6, 30, 3, INK, True)
disc("SwordHill", 2, -180, 1.6, 21, 3, STONE, True)
disc("SwordHill", 0, -182, 3.8, 12, 3, STONE, True)
for n in range(46):
    a, far = n * 2.4, 27 * math.sqrt((n + 1) / 46)
    if far < 5:
        continue
    foot = 3.8 if far < 11 else 1.6 if far < 20 else -0.6
    big = rng.uniform(0.8, 1.35)
    s = At(math.cos(a) * far, foot, -180 + math.sin(a) * far, rng.uniform(0, 180), rng.uniform(-15, 15), rng.uniform(-15, 15))
    s.add("OldBlade", 0, 2.4 * big, 0, 0.62 * big, 5 * big, 0.16, [rgb(150, 142, 140), RUST][n % 3 == 0])
    s.add("OldGuard", 0, 5 * big, 0, 1.9 * big, 0.3, 0.5, RUST)
    s.add("OldGrip", 0, 5.9 * big, 0, 0.36, 1.7 * big, 0.36, DARKWOOD)
    if n % 6 == 0:
        s.add("OldRibbon", 0.7, 5.3 * big, 0.2, 0.9, 2.6, 0.08, CLOTH, rot=turned(0, 8, 16))
great = At(0, 3.6, -183, 8, 5, -4)  # the first of them
great.add("GreatBlade", 0, 15, 0, 4.4, 32, 0.9, rgb(160, 150, 146), solid=True)
great.add("GreatEdge", 0, 15, 0, 5, 31, 0.3, rgb(196, 186, 178))
great.add("GreatGuard", 0, 32, 0, 13, 1.8, 2.4, RUST)
great.post("GreatGrip", 0, 33, 0, 1.1, 10, DARKWOOD)
for n in range(4):
    great.add("GreatWrap", 0, 34.6 + n * 2.3, 0, 2.5, 0.6, 2.5, CLOTH, rot=turned(0, 0, 12))
great.add("GreatPommel", 0, 44, 0, 3.4, 3.4, 3.4, RUST, "Ball")
great.add("GreatLine", 0, 14, 0.5, 0.5, 24, 0.1, EMBER, Material="Neon", Transparency=0.3)

# The Leaning Tower: five floors of somewhere that used to have a view -------------
tower = At(112, -7, 178, turn_of(112, 178), -11, 13)
for n in range(5):
    w, y = 24 - n * 3.2, n * 11
    tower.add("TowerWall", 0, y + 4.4, 0, w, 8.8, w, PLASTER, solid=True)
    tower.add("TowerRail", 0, y + 1, 0, w + 3.6, 0.6, w + 3.6, DARKWOOD)
    for sx in (-1, 1):
        for sz in (-1, 1):
            tower.add("TowerPost", sx * w / 2, y + 4.4, sz * w / 2, 1.1, 8.8, 1.1, RED)
            tower.add("TowerHorn", sx * (w / 2 + 4), y + 10.3, sz * (w / 2 + 4), 3.4, 0.7, 3.4, TILE, rot=turned(45 * sx * sz, 0, 0))
    if n != 3:
        for k in range(4):
            tower.add("TowerRoof", math.sin(k * math.pi / 2) * (w / 2 + 1.4), y + 9.7, math.cos(k * math.pi / 2) * (w / 2 + 1.4), w + 8, 0.7, 6.4, TILE, rot=turned(k * 90, 24))
    for k in range(-1, 2):
        lit = (n + k) % 4 == 0
        tower.add("TowerWindow", k * w * 0.29, y + 5, w / 2 + 0.1, w * 0.17, 3.4, 0.3, PAPER if lit else INK, **(dict(Material="Neon", Transparency=0.15) if lit else {}))
tower.post("TowerSpike", 0, 54, 0, 0.6, 14, RUST)
for k in range(4):
    tower.post("TowerRing", 0, 57 + k * 2.4, 0, 1.8 - k * 0.3, 0.5, RUST)
rubble(104, 168, 20, 12, 3.4)

# The bridge that came down in one night -------------------------------------------
for n in range(8):
    if n in (2, 5):
        rubble(-150 + n * 13, 176 + math.sin(n) * 4, 6, 6, 3.4)
        continue
    one = At(-150 + n * 13, -3, 176 + math.sin(n * 1.3) * 3, 90 + rng.uniform(-6, 6), rng.uniform(-6, 6), rng.uniform(-9, 9))
    high = [9, 13, 0, 16, 15, 0, 12, 7][n]
    for side in (-1, 1):
        one.add("BridgePier", side * 4.4, high / 2, 0, 2.4, high, 3.4, OLD, solid=True)
        one.add("BridgeRail", side * 5.4, high + 2.6, 0, 0.8, 1, 11, OLD)
        for k in (-4, 0, 4):
            one.add("BridgeStub", side * 5.4, high + 1.6, k, 0.7, 2, 0.7, OLD)
    one.add("BridgeDeck", 0, high + 0.5, 0, 12, 1.4, 11.4, OLD, solid=True)
    for k in range(3):
        one.add("BridgeStone", -3 + k * 3, high + 1.3, rng.uniform(-3, 3), 2.7, 0.3, rng.uniform(4, 8), STONE)
        if k < 2:
            one.add("BridgeVine", rng.uniform(-5, 5), high - 2.4, 5.6, 0.35, 5, 0.35, MOSS)

# The old road: flat stones just under the water, going from land to land ----------
for (x1, z1), (x2, z2) in [((-60, 150), (-164, 98)), ((62, 150), (160, 98)), ((-196, 20), (-172, -96)), ((196, 20), (170, -92)), ((-118, -152), (-34, -176)), ((112, -152), (34, -176))]:
    long = math.hypot(x2 - x1, z2 - z1)
    for n in range(int(long / 7)):
        t = n * 7 / long
        if rng.random() < 0.8:
            part("OldRoad", x1 + (x2 - x1) * t + rng.uniform(-2.4, 2.4), -1.86, z1 + (z2 - z1) * t + rng.uniform(-2.4, 2.4), rng.uniform(3.6, 6.4), 0.5, rng.uniform(3.4, 5.4), OLD, rot=turned(rng.uniform(0, 90), rng.uniform(-3, 3), rng.uniform(-3, 3)))
    for t in (0.3, 0.7):  # small stone lanterns that marked the way
        x, z = x1 + (x2 - x1) * t + 5, z1 + (z2 - z1) * t + 4
        s = At(x, -2.4, z, rng.uniform(0, 90), rng.uniform(-9, 9), rng.uniform(-9, 9))
        s.post("RoadLantern", 0, 0, 0, 0.8, 4, OLD)
        s.add("RoadLantern", 0, 4.7, 0, 2.2, 1.7, 2.2, OLD)
        s.add("RoadLanternRoof", 0, 6, 0, 3.4, 0.8, 3.4, INK)
