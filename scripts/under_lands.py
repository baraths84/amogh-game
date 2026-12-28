# Part of build_under.py: the four lands, the Last Gate, and the half of the world
# that hangs overhead. src/shared/Deep.luau has the same places in it.
PAPER, TILE, PLASTER = rgb(255, 188, 110), rgb(64, 44, 46), rgb(122, 108, 102)
PLANK, DARKWOOD = rgb(112, 86, 88), rgb(58, 46, 58)


def turn_of(x, z):
    """Faces the middle of the Under."""
    return math.degrees(math.atan2(-x, -z))


class At:
    """Parts round a point, turned to face a way, and maybe tipped over as a whole."""

    def __init__(self, x, y, z, yaw=0.0, lean=0.0, roll=0.0):
        self.o, self.r = (x, y, z), turned(yaw, lean, roll)

    def point(self, dx, dy, dz):
        return tuple(self.o[i] + sum(self.r[i][j] * v for j, v in enumerate((dx, dy, dz))) for i in range(3))

    def add(self, name, dx, dy, dz, w, h, d, color, shape="Block", rot=None, solid=False, **props):
        r = rot or turned()
        whole = [[round(sum(self.r[i][k] * r[k][j] for k in range(3)), 6) for j in range(3)] for i in range(3)]
        part(name, *self.point(dx, dy, dz), w, h, d, color, shape, whole, solid, **props)

    def post(self, name, dx, dy, dz, radius, tall, color, solid=False, **props):
        """An upright cylinder. dy is its foot."""
        self.add(name, dx, dy + tall / 2, dz, tall, radius * 2, radius * 2, color, "Cylinder", UPRIGHT, solid, **props)

    def strut(self, name, one, two, thick, color):
        strut(name, self.point(*one), self.point(*two), thick, color)


def house(at, w=11, d=9, lit=True, roof=TILE):
    """A little timber house. It doesn't mind which way up it is."""
    at.add("HouseBase", 0, 0.5, 0, w + 1.4, 1, d + 1.4, STONE, solid=True)
    at.add("HouseWall", 0, 4, 0, w, 6, d, PLASTER, solid=True)
    for sx in (-1, 1):
        for sz in (-1, 1):
            at.add("HousePost", sx * w / 2, 4, sz * d / 2, 0.7, 6.4, 0.7, DARKWOOD)
            at.add("RoofCorner", sx * (w / 2 + 1.6), 7.5, sz * (d / 2 + 1.4), 2.6, 0.5, 1.2, INK, rot=turned(0, 0, sx * 22))
    at.add("HouseBeam", 0, 6.9, 0, w + 0.5, 0.6, d + 0.5, DARKWOOD)
    for side in (-1, 1):
        for n in range(3):
            at.add("HouseRoof", 0, 7.7 + n * 1.35, side * (d / 2 + 0.5 - n * 2), w + 3.4 - n * 0.5, 0.6, 2.9, tuple(min(1, c * (1 + n * 0.12)) for c in roof), rot=turned(0, side * 36))
    at.add("HouseRidge", 0, 11, 0, w + 3.4, 0.7, 1.1, INK)
    for end in (-1, 1):
        at.add("Gable", end * (w / 2 - 0.3), 8.4, 0, 0.5, 2.6, d * 0.55, PLASTER)
    glass = dict(Material="Neon", Transparency=0.1) if lit else {}
    pane = PAPER if lit else rgb(40, 46, 70)
    for dx in (-w * 0.3, w * 0.3):
        at.add("HouseWindow", dx, 4.4, d / 2 + 0.05, 2, 2.2, 0.2, pane, **glass)
        at.add("WindowBar", dx, 4.4, d / 2 + 0.2, 0.18, 2.3, 0.1, DARKWOOD)
        at.add("WindowBar", dx, 4.4, d / 2 + 0.2, 2.1, 0.18, 0.1, DARKWOOD)
    at.add("HouseDoor", 0, 3.2, d / 2 + 0.05, 2.2, 4.4, 0.3, DARKWOOD)


def river(number, points, wide):
    """A stream of lost aura. The game makes it shine once that land's echo is free."""
    for (x1, y1, z1), (x2, y2, z2) in zip(points, points[1:]):
        strut_wide(f"River{number}", (x1, y1, z1), (x2, y2, z2), wide, 0.3, GLOW, Material="Neon", Transparency=0.72)
        strut_wide(f"RiverEdge{number}", (x1, y1 - 0.12, z1), (x2, y2 - 0.12, z2), wide + 1.6, 0.2, VIOLET, Material="Neon", Transparency=0.86)


def strut_wide(name, one, two, wide, tall, color, **props):
    (x1, y1, z1), (x2, y2, z2) = one, two
    length = math.dist(one, two)
    lean = -math.degrees(math.asin((y2 - y1) / length))
    part(name, (x1 + x2) / 2, (y1 + y2) / 2, (z1 + z2) / 2, wide, tall, length + wide * 0.35, color, rot=turned(math.degrees(math.atan2(x2 - x1, z2 - z1)), lean), **props)


for n, (x, z, r) in enumerate(LANDS):
    isle(x, z, r, 40 + n)
    pads(LANTERNS[n], (x, z, r), 3 if n < 2 else 2, 3)
    out = math.hypot(x, z)
    ux, uz = x / out, z / out
    # its river: down from the dark above, across the water, to the heart
    sx, sz = -uz * (r + 7), ux * (r + 7)
    fall = [(x + sx + ux * 14, 118 - k * 24 if k < 5 else -1.3, z + sz + uz * 14) for k in range(6)]
    fall = [(px + math.sin(k * 1.7) * 2, py, pz + math.cos(k * 1.3) * 2) for k, (px, py, pz) in enumerate(fall)]
    run = []
    for k in range(9):
        t = k / 8
        bx, bz = (x + sx + ux * 14) * (1 - t) + ux * 38 * t, (z + sz + uz * 14) * (1 - t) + uz * 38 * t
        side = math.sin(t * math.tau) * 9
        run.append((bx - uz * side, -1.3, bz + ux * side))
    river(n + 1, fall, 5)
    river(n + 1, run, 6)
    # a root as thick as a house, all the way from the Spirit Tree
    a = math.atan2(z, x)
    bend = 0.16 if n % 2 else -0.16
    last = (math.cos(a) * 14, 112, math.sin(a) * 14)
    for k in range(1, 8):
        t = k / 7
        far = 14 + (out + 6 - 14) * t
        q = a + math.sin(t * math.pi) * bend
        now = (math.cos(q) * far, 112 - 34 * t * t + math.sin(t * math.pi) * 10, math.sin(q) * far)
        strut("GreatRoot", last, now, 9.5 - t * 5.5, ROOT)
        if k > 2:
            tail = (now[0] + rng.uniform(-6, 6), now[1] - rng.uniform(14, 26), now[2] + rng.uniform(-6, 6))
            strut("RootTail", now, tail, 1.4, ROOT)
            part("RootDrop", tail[0], tail[1] - 0.8, tail[2], 1.2, 1.7, 1.2, GLOW, "Ball", Material="Neon", Transparency=0.1)
        last = now


# 1. The Drowned Village -------------------------------------------------------
x, z, r = LANDS[0]
here = At(x, 1.4, z, turn_of(x, z))
house(At(*here.point(-14, -0.6, -13), turn_of(x, z) + 24, 0, 4))
house(At(*here.point(13, -2.2, -14), turn_of(x, z) - 30, -7, -6), 10, 9, roof=rgb(96, 58, 78))
house(At(*here.point(-24, -4.6, 6), turn_of(x, z) + 80, 9, 7), 10, 8, lit=False)
house(At(*here.point(26, -6.4, 0), turn_of(x, z) - 84, -14, 10), 11, 8, lit=False, roof=rgb(66, 84, 92))
here.post("WellWall", 0, -0.2, -19, 2.6, 2.6, STONE, True)
here.post("WellWater", 0, 2.1, -19, 2.1, 0.4, GLOW, Material="Neon", Transparency=0.4)
for side in (-1, 1):
    here.add("WellPost", side * 2.3, 4.4, -19, 0.5, 6, 0.5, DARKWOOD)
here.add("WellRoof", 0, 7.6, -18, 6.4, 0.5, 2.8, TILE, rot=turned(0, 30))
here.add("WellRoof", 0, 7.6, -20, 6.4, 0.5, 2.8, TILE, rot=turned(0, -30))
for n in range(5):  # five bells in an arc
    a = math.radians(-64 + n * 32)
    bell = At(*here.point(math.sin(a) * 15, 0, math.cos(a) * 15 - 3), turn_of(x, z) + math.degrees(a))
    for side in (-1, 1):
        bell.add("BellPost", side * 1.9, 3.6, 0, 0.6, 7.2, 0.6, RED, solid=True)
    bell.add("BellBeam", 0, 7.3, 0, 5.6, 0.6, 0.9, RED)
    bell.add("BellCap", 0, 7.8, 0, 6.6, 0.4, 1.7, INK)
    size = 1.1 - n * 0.09
    bell.post(f"Bell{n + 1}", 0, 4, 0, 1.15 * size, 2.2 * size, GOLD)
    bell.post("BellLip", 0, 3.85, 0, 1.35 * size, 0.4, rgb(178, 138, 70))
    bell.add("BellTop", 0, 4 + 2.2 * size, 0, 1.9 * size, 1.5 * size, 1.9 * size, GOLD, "Ball")
    bell.post("BellMat", 0, 0.02, 0, 3, 0.16, rgb(74, 82, 116))
    bell.add("BellMark", 0, 0.22, 0, 0.5, 0.06, 2.6 - n * 0.3, GLOW, Material="Neon", Transparency=0.35)
for n in range(9):  # washing nobody took in
    here.add("Washing", -7 + n * 1.6, 7.2 - abs(n - 4) * -0.12, -10.6, 1.1, 1.7 + n % 3 * 0.4, 0.1, [PALE, RED, STONE, MOSS][n % 4], rot=turned(0, 5 - n))
strut("WashingLine", here.point(-10.5, 7.8, -10.6), here.point(9.4, 7.6, -10.6), 0.14, PALE)
for n, (dx, dz, tip) in enumerate(((7, -4, 0), (8.4, -5.4, 0), (-7, 3, 80), (-19, -3, 0))):
    here.add("Crate", dx, 0.95, dz, 1.9, 1.9, 1.9, PLANK, rot=turned(n * 31, tip * 0.1), solid=True)
boat = At(*here.point(4, -1.8, 30), turn_of(x, z) + 62, 0, 9)
boat.add("BoatFloor", 0, 0.3, 0, 3, 0.4, 9, PLANK)
for side in (-1, 1):
    boat.add("BoatSide", side * 1.7, 1, 0, 0.3, 1.5, 9.4, DARKWOOD, rot=turned(0, 0, -side * 16))
    boat.add("BoatEnd", 0, 1.1, side * 5, 2.6, 1.6, 0.4, DARKWOOD, rot=turned(0, side * 24))

# 2. The Isle Upside Down ------------------------------------------------------
x, z, r = LANDS[1]
here = At(x, 1.4, z, turn_of(x, z))
TOP = 58
CLIMB = []
for n in range(10):  # the way up: pieces of a street that never finished falling
    a, far = math.radians(150 + n * 47), 19 - n * 0.55
    dy = 3.2 + n * 6
    spot = here.point(math.cos(a) * far, dy, math.sin(a) * far)
    CLIMB.append(spot)
    step = At(*spot, n * 29, 0, 0)
    step.add("ClimbStone", 0, -0.6, 0, 6.4, 1.2, 6.4, STONE, solid=True)
    step.add("ClimbTop", 0, 0.05, 0, 5.8, 0.14, 5.8, MOSS)
    step.add("ClimbRock", 0, -2, 0.3, 4.4, 2, 4.2, INK, rot=turned(20))
    step.add("ClimbRock", 0.4, -3.6, 0, 2.4, 2, 2.2, INK, rot=turned(50))
    step.add("ClimbFlame", 2.3, 1, 2.3, 0.7, 1, 0.7, PAPER, Material="Neon", Transparency=0.1)
    step.add("ClimbFlameFoot", 2.3, 0.3, 2.3, 1.1, 0.5, 1.1, DARKWOOD)
flipped = At(*here.point(0, TOP - 12, 0), 14, 180)  # an island the wrong way up
flipped.post("Hanging", 0, -9, 0, 14, 5, INK)
flipped.post("HangingGrass", 0, -4.2, 0, 14.4, 1.2, MOSS)
for n in range(9):
    a = math.tau * n / 9
    flipped.add("HangingRock", math.cos(a) * 10, -11 - n % 3 * 1.4, math.sin(a) * 10, 8, 7, 8, [INK, STONE][n % 2], rot=turned(n * 41, 6))
house(At(*flipped.point(-5, -3.2, -3), 40, 180), 8, 7)
for dx, dz, tall in ((5, 3, 7), (7, -5, 5.4), (-6, 7, 6)):
    flipped.post("HangingTrunk", dx, -3, dz, 0.5, tall, DARKWOOD)
    for k in range(3):
        flipped.add("HangingLeaves", dx + math.cos(k * 2.1) * 1.5, tall - 2.6 + k * 0.6, dz + math.sin(k * 2.1) * 1.5, 4.4, 3.4, 4.4, [rgb(74, 150, 146), MOSS, rgb(96, 172, 158)][k], "Ball")
here.post("Summit", 0, TOP - 2.4, 0, 9, 3, INK, True)
here.post("SummitTop", 0, TOP + 0.5, 0, 8.4, 0.3, MOSS, True)
here.post("BeaconFoot", 0, TOP + 0.6, 0, 2.6, 1, STONE, True)
here.post("BeaconBowl", 0, TOP + 1.6, 0, 2, 1.1, GOLD, True)
here.add("Beacon", 0, TOP + 3.6, 0, 2.4, 2.4, 2.4, PAPER, "Ball", Material="Neon", Transparency=0.2, children=[light(PAPER, 50, 1)])
CLIMB.append(here.point(0, TOP + 0.6, 5))
for n in range(6):
    a = math.tau * n / 6
    here.add("SummitPost", math.cos(a) * 8, TOP + 1.8, math.sin(a) * 8, 0.4, 2.6, 0.4, RED)
desk = At(*here.point(-7, 0, 9), turn_of(x, z) + 30)  # the mapmaker's camp
desk.add("MapTable", 0, 2, 0, 5.6, 0.4, 3.4, PLANK, solid=True)
for sx in (-1, 1):
    desk.add("TableLeg", sx * 2.3, 1, 0, 0.4, 2, 2.8, DARKWOOD)
desk.add("Map", 0, 2.24, 0, 4.4, 0.06, 2.6, rgb(226, 208, 168))
for n in range(4):
    desk.add("MapInk", -1.4 + n * 0.95, 2.28, math.sin(n * 2) * 0.6, 0.7, 0.05, 0.5 + n % 2 * 0.3, [MOSS, STONE, RED, VIOLET][n], "Ball")
for n in range(5):
    desk.add("Scroll", 4.6 + n % 2 * 0.6, 0.4 + n // 2 * 0.6, -1 + n * 0.5, 2.6, 0.6, 0.6, rgb(226, 208, 168), "Cylinder", rot=turned(n * 6))
tent = At(*here.point(9, 0, 11), turn_of(x, z) - 24)
for side in (-1, 1):
    tent.add("Tent", side * 1.9, 2.4, 0, 0.3, 6, 7, rgb(120, 78, 96), rot=turned(0, 0, side * 38))
tent.add("TentPole", 0, 4.7, 0, 0.3, 0.3, 7.6, DARKWOOD)

# 3. The Silent Dojo -----------------------------------------------------------
x, z, r = LANDS[2]
here = At(x, 1.4, z, turn_of(x, z))
here.add("DojoStep", 0, 0.2, 0, 37, 0.7, 33, STONE, solid=True)
for n in range(11):
    here.add("DojoFloor", -16.4 + n * 3.28, 0.62, 0, 3.1, 0.5, 30, [PLANK, rgb(100, 78, 84)][n % 2], solid=True)
here.post("DojoRing", 0, 0.8, 0, 10.4, 0.1, rgb(150, 116, 108))
here.post("DojoRingIn", 0, 0.82, 0, 9.8, 0.1, PLANK)
for n in range(3):
    here.add("DojoCrest", 0, 0.94, 0, 1.2, 0.06, 6.4, VIOLET, rot=turned(n * 60), Material="Neon", Transparency=0.6)
heights = (13, 13, 5.4, 13, 8.2, 3.2, 13, 10)
for n, tall in enumerate(heights):
    sx, dz = (-1 if n < 4 else 1), -12.6 + (n % 4) * 8.4
    here.post("DojoPillar", sx * 16.4, 0.7, dz, 0.9, tall, RED, True)
    here.add("DojoPillarFoot", sx * 16.4, 1, dz, 2.6, 0.8, 2.6, STONE, solid=True)
    if tall < 13:
        here.add("DojoRubble", sx * 14.4, 1.2, dz + 1.6, 2.2, 1.5, 1.8, STONE, rot=turned(n * 40, 14))
here.add("DojoBack", 0, 6, -14.6, 25, 10.6, 0.7, PLASTER, solid=True)
for n in range(6):
    here.add("DojoScreen", -10.4 + n * 4.16, 5.4, -14.2, 3.7, 7.6, 0.2, rgb(206, 196, 184) if n != 3 else INK)
    for k in range(3):
        here.add("ScreenBar", -10.4 + n * 4.16, 3 + k * 2.4, -14.05, 3.7, 0.16, 0.14, DARKWOOD)
for n in range(4):  # what's left of the roof
    here.add("DojoRoof", -11 + n * 1.2, 13.9 + n * 1.1, -10.4 + n * 0.8, 19 - n * 3.4, 0.9, 11 - n * 2, TILE, rot=turned(0, 7, 3))
for n, (dx, dy, dz, turn) in enumerate(((9, 19, -5, 20), (14, 25, 4, 50), (4, 27, -11, 75), (-9, 24, 8, 10), (-15, 21, 13, 33))):  # and what's still falling
    here.add("RoofPiece", dx, dy, dz, 6 - n * 0.5, 0.8, 4.4, TILE, rot=turned(turn, 24 - n * 11, n * 9))
    here.add("RoofPieceUnder", dx, dy - 0.7, dz, 4.6 - n * 0.4, 0.5, 3.2, DARKWOOD, rot=turned(turn, 24 - n * 11, n * 9))
for side in (-1, 1):
    rack = At(*here.point(side * 11, 0.8, -11.6), turn_of(x, z))
    for k in (-1, 1):
        rack.add("RackPost", k * 2.4, 1.9, 0, 0.4, 3.8, 0.6, DARKWOOD)
    for k in range(3):
        rack.add("RackSword", 0, 1.3 + k * 1.1, 0.3, 5.6, 0.2, 0.3, [BONE, RED, STONE][k])
        rack.add("RackHilt", -2.1, 1.3 + k * 1.1, 0.3, 1.3, 0.34, 0.42, INK)
    flag = At(*here.point(side * 16.4, 0.7, 14.6), turn_of(x, z))
    flag.add("TornFlagPole", 0, 7, 0, 0.4, 14, 0.4, DARKWOOD)
    for k in range(4):
        flag.add("TornFlag", side * -1.6, 12.2 - k * 1.7, 0, 2.9 - k * 0.45, 1.7, 0.12, VIOLET, rot=turned(0, 0, side * k * 3))
sword = At(*here.point(-20, 0, 17), 30, 0, 13)
sword.add("OldBlade", 0, 7.4, 0, 2, 13, 0.5, STONE)
sword.add("OldGuard", 0, 14.2, 0, 4.4, 0.7, 1.4, GOLD)
sword.add("OldGrip", 0, 16.6, 0, 0.9, 4.2, 0.9, RED)

# 4. The Long Bones ------------------------------------------------------------
x, z, r = LANDS[3]
here = At(x, 1.4, z, turn_of(x, z) + 90)
for n in range(9):  # ribs you can walk under
    size = 1 - abs(n - 4) * 0.075
    along = -30 + n * 7.4
    for side in (-1, 1):
        arc = [(along, math.sin(math.radians(q)) * 21 * size - 3, side * math.cos(math.radians(q)) * 19 * size) for q in range(0, 91, 15)]
        for one, two in zip(arc, arc[1:]):
            here.strut("Rib", one, two, 1.9 * size, BONE)
    here.add("Vertebra", along, 21 * size - 2.4, 0, 3.8, 3, 3.4, BONE, rot=turned(0, 0, 0))
    here.add("VertebraFin", along, 21 * size + 0.4, 0, 1.1, 3.4, 1, BONE, rot=turned(0, 0, 14))
skull = At(*here.point(-42, 5.5, 0), turn_of(x, z) + 90)  # its head, resting on the water
skull.add("Skull", 0, 0, 0, 15, 12, 13, BONE, "Block")
skull.add("SkullTop", 1, 5, 0, 12, 5, 10.6, BONE)
skull.add("SkullBrow", -4.6, 4.8, 0, 5, 3, 13.8, rgb(196, 196, 188))
skull.add("Snout", -12, -1.8, 0, 13, 6.4, 8.8, BONE)
skull.add("SnoutTop", -10.4, 2, 0, 8.6, 2, 5.6, rgb(196, 196, 188))
skull.add("Jaw", -9.6, -6, 0, 17, 2, 7.6, rgb(190, 190, 184), rot=turned(0, 0, -5))
for side in (-1, 1):
    skull.add("EyeHole", -4.4, 1.6, side * 6.2, 4.2, 3.6, 1.2, rgb(20, 24, 44))
    skull.add("EyeLight", -4.4, 1.6, side * 6.6, 1.3, 1.3, 0.6, GLOW, "Ball", Material="Neon")
    horn = [(3, 5, side * 5), (8, 10, side * 9), (15, 12, side * 11), (21, 10, side * 10)]
    for one, two, thick in zip(horn, horn[1:], (2.6, 1.9, 1.1)):
        skull.strut("SkullHorn", one, two, thick, BONE)
    for n in range(6):
        skull.add("SkullTooth", -17 + n * 2.2, -4.7, side * 3.7, 0.8, 2, 0.7, PALE, rot=turned(0, side * 8))
bellx = At(*here.point(14, 0, 9), 20)  # the diver's things
bellx.post("DiveBell", 0, 0.2, 0, 2.7, 4.6, rgb(150, 112, 72), True)
bellx.add("DiveBellTop", 0, 5, 0, 5.4, 4, 5.4, rgb(150, 112, 72), "Ball")
bellx.add("DiveBellGlass", 0, 3.2, 2.5, 1.9, 1.9, 0.5, PAPER, "Ball", Material="Neon", Transparency=0.1)
for y in (0.8, 4.4):
    bellx.post("DiveBellBand", 0, y, 0, 2.9, 0.5, GOLD)
strut("DiveRope", bellx.point(0, 6.6, 0), bellx.point(3, 24, -9), 0.3, PALE)
for n in range(15):  # coral that glows a little
    a, far = rng.uniform(0, math.tau), rng.uniform(17, 27)
    base = here.point(math.cos(a) * far, 0, math.sin(a) * far)
    tint = [rgb(206, 104, 140), VIOLET, rgb(92, 188, 196)][n % 3]
    for k in range(3):
        tip = (base[0] + math.cos(k * 2.2 + n) * 1.4, 2.8 + k * 1.1, base[2] + math.sin(k * 2.2 + n) * 1.4)
        strut("Coral", base, tip, 0.55, tint)
        part("CoralTip", *tip, 0.9, 0.9, 0.9, tint, "Ball", Material="Neon", Transparency=0.35)

# The Last Gate, behind the heart ------------------------------------------------
gate = At(0, 1.2, -32, 0)
for side in (-1, 1):
    for n in range(5):
        gate.add("GatePillar", side * 13, 2.6 + n * 5.4, 0, 5.6 - n * 0.3, 5.2, 5.6 - n * 0.3, [STONE, INK][n % 2], solid=n == 0)
        gate.add("GateRune", side * 13, 2.6 + n * 5.4, 2.9 - n * 0.15, 1.1, 2.6, 0.3, VIOLET, Material="Neon", Transparency=0.45, rot=turned(0, 0, 45))
    gate.add("GateDoor", side * 5.1, 12.4, 0, 10, 24.4, 1.6, rgb(44, 48, 78), solid=True)
    for k in range(4):
        gate.add("GateDoorBand", side * 5.1, 3.6 + k * 5.8, 0.95, 10, 0.8, 0.5, GOLD)
    gate.add("GateRing", side * 2.2, 11, 1.4, 0.6, 3, 0.5, GOLD, rot=turned(0, 0, 0))
    gate.strut("GateChain", (side * 11, 21, 1.8), (-side * 9.6, 5, 1.8), 0.7, STONE)
    for k in range(6):  # wings of stone, folded over it
        gate.strut("GateWing", (side * 10, 25 + k * 0.8, 0.4), (side * (20 + k * 2.6), 38 - k * 5.4, -1 + k * 0.3), 2.2 - k * 0.2, [STONE, rgb(118, 126, 160)][k % 2])
gate.add("GateTop", 0, 27.4, 0, 33, 4.4, 6.4, INK)
gate.add("GateTopTrim", 0, 29.9, 0, 36, 0.8, 7.4, GOLD)
gate.add("GateCrown", 0, 33, 0, 7.4, 7.4, 2, STONE, rot=turned(0, 0, 45))
for n in range(4):  # one light for each echo
    gate.add(f"GateLight{n + 1}", -7.5 + n * 5, 27.4, 3.4, 2.4, 2.4, 0.6, rgb(60, 66, 88), "Ball")
gate.add("GateSeal", 0, 12.4, 1.6, 6.4, 6.4, 0.7, rgb(74, 64, 118), rot=turned(0, 0, 45))
gate.add("GateSealEye", 0, 12.4, 2.1, 2.6, 2.6, 0.7, VIOLET, "Ball", Material="Neon", Transparency=0.2)

# Overhead: the underside of everything, and pieces of it that hang on -----------
for n in range(11):
    a, far = math.tau * n / 11 + 0.25, 74 + n % 3 * 42
    px, pz, py = math.cos(a) * far, math.sin(a) * far, 92 + n * 7 % 5 * 11
    wide = 15 + n % 4 * 5
    bit = At(px, py, pz, n * 47, 180 + rng.uniform(-6, 6), rng.uniform(-5, 5))
    bit.post("Hung", 0, -3, 0, wide, 4, INK)
    bit.post("HungGrass", 0, 1, 0, wide * 1.02, 1, MOSS)
    for k in range(6):
        b = math.tau * k / 6
        bit.add("HungRock", math.cos(b) * wide * 0.6, -6.5 - k % 2 * 3, math.sin(b) * wide * 0.6, wide * 0.6, 9, wide * 0.6, [INK, STONE][k % 2], rot=turned(k * 37, 5))
    if n % 2:
        house(At(*bit.point(0, 1.6, 0), n * 47, 180), 9, 8, roof=[TILE, rgb(96, 58, 78)][n % 4 == 1])
    else:
        for k in range(3):
            q = k * 2.1 + n
            bit.post("HangingTrunk", math.cos(q) * wide * 0.45, 1.4, math.sin(q) * wide * 0.45, 0.6, 6 + k, DARKWOOD)
            for m in range(2):
                bit.add("HangingLeaves", math.cos(q) * wide * 0.45 + m * 2, 8 + k + m * 0.8, math.sin(q) * wide * 0.45, 6 - m, 4.4, 6 - m, [rgb(74, 150, 146), rgb(124, 92, 158)][m], "Ball")
print("climb:", ", ".join(f"Vector3.new({round(a, 1)}, {round(b, 1)}, {round(c, 1)})" for a, b, c in CLIMB))
bells = [(p["properties"]["CFrame"]["CFrame"]["position"]) for p in items if p["name"].startswith("Bell") and p["name"][4:].isdigit()]
print("bells:", ", ".join(f"Vector3.new({round(b[0] - X, 1)}, 1.4, {round(b[2], 1)})" for b in bells))
