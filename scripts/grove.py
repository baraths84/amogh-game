# Part of build_map.py: the Whisper Grove behind the Aura Plaza, where wild spirits
# live when they aren't out wandering. src/shared/Skills.luau has it as a place.
GROVE_X, GROVE_Z, GROVE_RADIUS = -60, 200, 27
grove = round_island(GROVE_X, GROVE_Z, GROVE_RADIUS) + fringe(round_edge(GROVE_X, GROVE_Z, GROVE_RADIUS, 15))
far = math.dist((0, PLAZA_Z), (GROVE_X, GROVE_Z))
gx, gz = GROVE_X / far, (GROVE_Z - PLAZA_Z) / far
bridges += bridge((gx * 41, 0.06, PLAZA_Z + gz * 41), (GROVE_X - gx * 25, 0.06, GROVE_Z - gz * 25), 9)
facing = math.degrees(math.atan2(-gx, -gz))  # towards the bridge
here = Spot(grove, GROVE_X, GROVE_Z, facing)
CAP, SPOT, SOIL = rgb(196, 84, 66), rgb(244, 230, 208), rgb(116, 88, 66)

grove.append(path(GROVE_X - gx * 26, GROVE_Z - gz * 26, GROVE_X - gx * 9, GROVE_Z - gz * 9, 7))
for n in range(13):  # the clearing: worn stones in a ring
    a = math.tau * n / 13
    here.add("GroveStone", math.sin(a) * 8.4, 0.16, math.cos(a) * 8.4, 2.6 + n % 3 * 0.5, 0.34, 1.9, PATH, "Slate", turn=math.degrees(a) + n % 2 * 14)

# The hollow stump at the back, older than the island: a door, windows and a mossy hat
hx, hz = here.where(0, -15)
grove += [column("HollowTrunk", hx, hz, 0, 11, 5.2, tone(WOOD, -0.05), "Wood"), column("HollowTop", hx, hz, 11, 0.5, 5.5, LEAF, "Grass")]
stump = Spot(grove, hx, hz, facing)
for n in range(11):
    a = math.tau * n / 11
    wide, tall = 2.1 + n % 3 * 0.5, 9 + n * 5 % 4
    if abs((math.degrees(a) + 180) % 360 - 180) > 20:
        stump.add("HollowBark", math.sin(a) * 5.1, tall / 2, math.cos(a) * 5.1, wide, tall, 0.9, tone(WOOD, -0.08 + n % 3 * 0.04), "Wood", turn=math.degrees(a))
        grove.append(limb("HollowRoot", (*stump.where(math.sin(a) * 4.6, math.cos(a) * 4.6)[:1], 2.2, stump.where(math.sin(a) * 4.6, math.cos(a) * 4.6)[1]),
                          (stump.where(math.sin(a) * 8.4, math.cos(a) * 8.4)[0], 0.1, stump.where(math.sin(a) * 8.4, math.cos(a) * 8.4)[1]), 0.8, tone(WOOD, -0.06)))
stump.add("HollowDoor", 0, 2.6, 5.1, 3.2, 5.2, 0.7, rgb(150, 74, 56), "WoodPlanks")
stump.add("HollowDoorTop", 0, 5.4, 5.1, 3.9, 0.8, 1.1, tone(WOOD, -0.14), "Wood")
stump.add("HollowKnob", 1, 2.6, 5.6, 0.4, 0.4, 0.4, AMBER, "Metal", "Ball")
for dx, y in ((-2.7, 7.6), (2.4, 8.3)):
    stump.add("HollowWindow", dx, y, 4.5, 1.7, 1.7, 0.6, rgb(250, 214, 150), turn=dx * 11)
    stump.add("HollowSill", dx, y - 1.05, 4.8, 2.3, 0.35, 0.9, tone(WOOD, -0.14), "Wood", turn=dx * 11)
for n in range(5):
    grove += [puff("HollowMoss", *(lambda w: (w[0], 11.4 + n % 2 * 0.7, w[1]))(stump.where(math.sin(n * 1.3) * 3.4, math.cos(n * 1.3) * 3.4)), 5, 2.6, 5, tone(LEAF, n * 0.04 - 0.08))]
grove.append(limb("HollowBranch", (hx, 10, hz), (stump.where(-8, -2)[0], 19, stump.where(-8, -2)[1]), 1.1, tone(WOOD, -0.05)))
grove += canopy(stump.where(-8, -2)[0], 20, stump.where(-8, -2)[1], 9, LEAF_TEAL, 5)

# Trees that lean in over the clearing
for degrees, out, tall, tint in [(52, 21, 15, LEAF_TEAL), (92, 20, 12, LEAF_GOLD), (134, 21, 16, LEAF), (228, 21, 14, LEAF), (270, 20, 17, LEAF_TEAL), (308, 20, 12, LEAF_PINK)]:
    a = math.radians(degrees)
    grove += tree(*here.where(math.sin(a) * out, math.cos(a) * out), tall, tint)

# Mushrooms you can sit under
for dx, dz, tall, wide in [(12, 5, 6, 4.4), (15, 1.4, 3.6, 2.8), (-13, 6, 4.6, 3.6), (-10.6, 9, 2.6, 2), (10, -11, 5.2, 3.8)]:
    here.post("BigStem", dx, dz, 0, tall, wide * 0.2, SPOT, "Sand", solid=True)
    here.post("BigGills", dx, dz, tall - 0.3, 0.4, wide * 0.8, tone(SPOT, -0.12), "Fabric")
    mx, mz = here.where(dx, dz)
    grove += [puff("BigCap", mx, tall + 0.5, mz, wide * 2, wide * 0.9, wide * 2, CAP), puff("BigCap", mx, tall + 1.1, mz, wide * 1.4, wide * 0.9, wide * 1.4, tone(CAP, 0.08))]
    for n in range(6):
        a = n * 1.05 + dx
        grove.append(puff("BigSpot", mx + math.cos(a) * wide * 0.62, tall + 0.5 + wide * 0.3, mz + math.sin(a) * wide * 0.62, wide * 0.3, wide * 0.18, wide * 0.3, SPOT))

# Burrows: little round doors in the hillside
for degrees, tint in ((72, rgb(94, 138, 122)), (112, rgb(196, 146, 74)), (250, rgb(140, 98, 136)), (292, rgb(168, 84, 66))):
    a = math.radians(degrees)
    bx, bz = here.where(math.sin(a) * 15.5, math.cos(a) * 15.5)
    hill = Spot(grove, bx, bz, facing + degrees + 180)
    grove += [puff("BurrowHill", bx, 0.4, bz, 7.4, 6, 6.4, tone(GRASS, -0.02), Material="Grass"), puff("BurrowTuft", bx, 3.2, bz, 2.6, 1.2, 2.4, LEAF)]
    hill.add("BurrowFrame", 0, 1.6, 2.85, 0.5, 3.1, 3.1, tone(WOOD, -0.12), "Wood", "Cylinder", turn=90)
    hill.add("BurrowDoor", 0, 1.6, 3.02, 0.5, 2.5, 2.5, tint, "WoodPlanks", "Cylinder", turn=90)
    hill.add("BurrowKnob", 0.7, 1.6, 3.35, 0.26, 0.26, 0.26, AMBER, "Metal", "Ball")
    hill.add("BurrowStep", 0, 0.2, 4.4, 2, 0.4, 1.4, PATH, "Slate")
    hill.post("BurrowPipe", -1.5, -0.6, 2.4, 2, 0.35, tone(ROCK, -0.1), "Slate")

# Small bowls of food on a flat rock, and three stone spirits keeping watch
here.add("FeastRock", 4.6, 0.6, 2.6, 5, 1.2, 3.4, ROCK, "Slate", solid=True, turn=18)
for dx, dz, tint in ((3.4, 2.2, LEAF_GOLD), (4.7, 3.1, RED), (5.9, 2.4, LEAF_PINK)):
    here.post("Bowl", dx, dz, 1.2, 0.5, 0.65, tone(WOOD, 0.06), "Wood")
    for n in range(4):
        here.add("BowlFruit", dx + math.cos(n * 1.6) * 0.3, 1.85, dz + math.sin(n * 1.6) * 0.3, 0.44, 0.44, 0.44, tint, shape="Ball")
for dx, dz, turn in ((-6.6, 11, 24), (6.6, 11, -24), (-6, -5.5, 40)):  # foxes, sitting
    fox = Spot(grove, *here.where(dx, dz), facing + turn)
    fox.add("FoxBase", 0, 0.6, 0, 2.6, 1.2, 3.2, STONE, "Slate", solid=True)
    fox.add("FoxBody", 0, 2.2, -0.4, 1.5, 2.4, 1.6, tone(STONE, 0.05), "Slate", solid=True)
    fox.add("FoxChest", 0, 2.4, 0.4, 1.1, 1.8, 0.7, tone(STONE, 0.12), "Slate")
    fox.add("FoxHead", 0, 4, 0.2, 1.4, 1.2, 1.4, tone(STONE, 0.05), "Slate")
    fox.add("FoxNose", 0, 3.75, 1.15, 0.6, 0.5, 0.9, tone(STONE, 0.12), "Slate")
    fox.add("FoxTail", 0, 2.8, -1.5, 0.9, 2.8, 0.9, tone(STONE, 0.08), "Slate")
    fox.add("FoxScarf", 0, 3.3, 0.2, 1.7, 0.5, 1.6, rgb(178, 62, 50), "Fabric")
    for side in (-0.45, 0.45):
        fox.add("FoxEar", side, 4.9, 0, 0.45, 0.9, 0.4, tone(STONE, 0.05), "Slate")
        fox.add("FoxPaw", side, 1.4, 1, 0.5, 0.5, 0.9, tone(STONE, 0.12), "Slate")
for n in range(15):
    a, out = n * 2.4, 10.5 + n % 4 * 3.6
    if out * math.cos(a) < 9 or abs(out * math.sin(a)) > 6:
        grove += tuft(*here.where(math.sin(a) * out, math.cos(a) * out))
grove += [bush(*here.where(-19.5, 8), LEAF_PINK, 0, 3.4), bush(*here.where(18, 13), LEAF, 0, 3)][0] + bush(*here.where(18.6, 11), LEAF, 0, 3)
signs = here.where(-10.5, 22.5)
for dx in (-13.4, -7.6):
    here.post("GroveSignPost", dx, 22.5, 0, 7, 0.3, tone(WOOD, -0.1), "Wood", solid=True)
grove.append(small(sign(signs[0], 6.4, signs[1], "WHISPER GROVE", "Wild spirits live here", rgb(96, 150, 104), "森", facing), 0.5))
