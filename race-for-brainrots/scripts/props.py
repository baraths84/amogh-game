"""What stands on the walls beside the track and floats above it, valley by valley.

Each prop takes (out, x, y, z, side, size) and stands on y. side is -1 on the left of
the track and 1 on the right. Nothing here is solid. They are made of blocks, balls and
cylinders on purpose: Roblox draws those much faster than stretched ovals.
"""
import math

from shapes import DECOR, part, post


def ball(name, x, y, z, w, color, **more):
    return part(name, (x, y, z), (w, w, w), color, shape="Ball", shadow=False, **more)


def bent(out, name, x, y, z, side, wide, reach, color, tip=None, joints=6, curl=36, **more):
    """An arm of round pieces that curls over toward the track and gets thinner."""
    angle, long = -14, reach / joints
    for k in range(joints):
        a = math.radians(angle)
        nx, ny = x - side * math.sin(a) * long, y + math.cos(a) * long
        w = wide * (1 - 0.12 * k)
        out.append(part(name, ((x + nx) / 2, (y + ny) / 2, z), (long * 1.25, w, w), color, (0, 0, 90 + side * angle), "Cylinder", shadow=False, **more))
        x, y, angle = nx, ny, angle + curl
    if tip:
        out.append(ball("Tip", x, y, z, wide * 0.9, tip, material="Neon"))


# STARTER VALLEY
def tree(out, x, y, z, side, s):
    out.append(post("Trunk", x, y, z, 2 * s, 10 * s, "8A5A34", shadow=False, material="Wood"))
    for dx, dy, dz, w in ((0, 13, 0, 11), (-4, 10, 2, 8), (4, 10.5, -2, 8.5)):
        out.append(ball("Leaves", x + dx * s, y + dy * s, z + dz * s, w * s, DECOR.choice(("4DB944", "3FA84A", "66CC52")), material="Grass"))


def sunflower(out, x, y, z, side, s):
    out.append(post("Stem", x, y, z, 1.1 * s, 13 * s, "3FA34A", shadow=False))
    out.append(part("Leaf", (x + 2 * s, y + 5 * s, z), (4.4 * s, 0.5, 2 * s), "4DB944", (0, 0, 28), shadow=False))
    for k in range(4):
        out.append(part("Petals", (x, y + 14 * s, z + 0.4), (9 * s, 3 * s, 0.7), "FFD23A", (0, 0, k * 45), shadow=False))
    out.append(part("Seeds", (x, y + 14 * s, z + 0.8), (1.2, 5 * s, 5 * s), "7A4A26", (0, 90, 0), "Cylinder", shadow=False))


def toadstool(out, x, y, z, side, s):
    mushroom(out, x, y, z, side, s * 0.8, ("E8413C",), "FFF6E4", "FFFFFF", "SmoothPlastic")


# DESERT VALLEY
def saguaro(out, x, y, z, side, s):
    out.append(post("Cactus", x, y, z, 3.4 * s, 15 * s, "3FA857", shadow=False))
    out.append(ball("Top", x, y + 15 * s, z, 3.4 * s, "3FA857"))
    for d, h in ((-1, 5), (1, 7.5)):
        out.append(part("Arm", (x + d * 2.6 * s, y + h * s, z), (4 * s, 1.9 * s, 1.9 * s), "3FA857", shape="Cylinder", shadow=False))
        out.append(post("Arm", x + d * 4.4 * s, y + (h - 0.8) * s, z, 1.9 * s, 5 * s, "3FA857", shadow=False))
        out.append(ball("Bloom", x + d * 4.4 * s, y + (h + 4.6) * s, z, 2.2 * s, "FF7FB0"))


def stack(out, x, y, z, side, s):
    """Flat stones balanced on each other."""
    h = 0
    for k, w in enumerate((8, 6, 7, 4.6, 9)):
        out.append(part("Stone", (x + DECOR.uniform(-0.6, 0.6) * s, y + (h + 1.6) * s, z), (w * s, 3.3 * s, w * 0.9 * s), ("C9783C", "E8A45C", "D98A4A")[k % 3], (0, k * 23, 0), shadow=False, material="Sandstone"))
        h += 3.2


def ribs(out, x, y, z, side, s):
    """The bones of something very big."""
    for k in range(4):
        for d in (-1, 1):
            out.append(part("Rib", (x + d * 4.4 * s, y + 4 * s, z + (k - 1.5) * 4 * s), (1.3 * s, 9 * s, 1.3 * s), "FFF4DC", (0, 0, d * 14), shadow=False))
            out.append(part("Rib", (x + d * 2.4 * s, y + 9 * s, z + (k - 1.5) * 4 * s), (1.2 * s, 5.4 * s, 1.2 * s), "FFF4DC", (0, 0, d * 62), shadow=False))


# LAVA VALLEY
def spikes(out, x, y, z, side, s):
    for dx, dz, w, h, tilt in ((0, 0, 4, 17, 4), (4, 1.6, 3, 11, -16), (-4, -1, 3, 12, 18), (1, -4, 2.6, 8, 0)):
        out.append(part("Spike", (x + dx * s, y + h * 0.42 * s, z + dz * s), (w * s, h * s, w * s), ("2A2028", "3A2C36")[h % 2], (0, 45, tilt), shadow=False, material="Basalt"))
        out.append(part("Hot", (x + dx * s, y + 0.5, z + dz * s), (w * 1.35 * s, 1, w * 1.35 * s), "FF8A3C", (0, 45, 0), shadow=False, material="Neon"))


def ember(out, x, y, z, side, s):
    """A burnt tree that still glows."""
    out.append(post("Trunk", x, y, z, 2.2 * s, 11 * s, "2A2028", shadow=False, material="Basalt"))
    for d, h, tilt in ((-1, 8, 42), (1, 10, -38), (-0.4, 12, 14)):
        out.append(part("Branch", (x + d * 3 * s, y + h * s, z), (1.1 * s, 8 * s, 1.1 * s), "2A2028", (0, 0, tilt), shadow=False))
        out.append(ball("Ember", x + d * 5.6 * s, y + (h + 3.6) * s, z, 4.4 * s, "FF8A3C", material="Neon"))


def lavafall(out, x, y, z, side, s):
    """Lava pouring down the wall this stands on."""
    out.append(part("LavaPool", (x, y + 0.3, z), (13, 0.7, 9), "FF7A2C", shadow=False, material="Neon"))
    out.append(part("LavaFall", (x - side * 7.2, y / 2, z), (1.4, y + 0.8, 7), "FF7A2C", shadow=False, material="Neon"))
    out.append(part("LavaHot", (x - side * 7.8, y / 2, z), (0.8, y + 0.8, 2.6), "FFB84A", shadow=False, material="Neon"))
    out.append(part("LavaPuddle", (x - side * 11, 0.2, z), (9, 0.4, 13), "FF7A2C", shadow=False, material="Neon"))


# JUNGLE VALLEY
def kapok(out, x, y, z, side, s):
    out.append(post("Trunk", x, y, z, 3.4 * s, 20 * s, "7A4E2C", shadow=False, material="Wood"))
    for k, (dx, dy, w) in enumerate(((0, 23, 24), (-6, 19, 15), (6, 18, 16))):
        out.append(post("Canopy", x + dx * s, y + dy * s, z + (k - 1) * 3 * s, w * s, 4 * s, ("2FA25A", "237A3E", "3FB54A")[k], shadow=False, material="LeafyGrass"))
    for dx, h in ((-9, 9), (8, 11), (3, 7)):
        out.append(part("Vine", (x + dx * s, y + (18 - h / 2) * s, z + 5 * s), (0.5, h * s, 0.5), "5CC64E", shadow=False))


def fern(out, x, y, z, side, s):
    for k in range(7):
        a = k * math.tau / 7
        out.append(part("Fern", (x + math.cos(a) * 3.4 * s, y + 3 * s, z + math.sin(a) * 3.4 * s), (8.6 * s, 0.5, 2.6 * s), ("3FB54A", "2F9E48")[k % 2], (0, -math.degrees(a), 38), shadow=False))
    out.append(ball("Fruit", x, y + 2.4 * s, z, 3.4 * s, "FF5A8A"))


def totem(out, x, y, z, side, s):
    for k, color in enumerate(("D8743A", "3FA0A8", "E8B43A")):
        h = y + (2.8 + k * 5.6) * s
        out.append(part("Totem", (x, h, z), ((6.4 - k * 0.5) * s, 5.6 * s, 5.4 * s), color, (0, side * -24, 0), shadow=False, material="Wood"))
        for d in (-1, 1):
            out.append(part("Eye", (x - side * 1.1 * s + d * 1.4 * s, h + 0.7 * s, z + 2.7 * s), (1.3 * s, 1.5 * s, 0.9 * s), "FFFFFF", (0, side * -24, 0), shadow=False))
    out.append(part("Wings", (x, y + 13.6 * s, z), (17 * s, 2.4 * s, 1.6 * s), "E8483C", (0, side * -24, 0), shadow=False, material="Wood"))


# GALAXY VALLEY
def mushroom(out, x, y, z, side, s, caps=("6A3CE0", "8A4CF0"), stem="FFA02C", spot="F4E8FF", look="Neon"):
    """A giant one with a glowing stem and rim under a flat, stepped cap."""
    cap = DECOR.choice(caps)
    out.append(post("Stem", x, y, z, 4 * s, 11 * s, stem, shadow=False, material=look))
    out.append(post("Rim", x, y + 10 * s, z, 15 * s, 1.5 * s, stem, shadow=False, material=look))
    for k, w in enumerate((18, 14.5, 9)):
        out.append(post("Cap", x, y + (11.4 + k * 2.2) * s, z, w * s, 2.3 * s, cap, shadow=False))
    for a, r, k in ((1.2, 6.9, 0), (2.4, 5, 1), (0.4, 5, 1), (1.6, 2, 2)):
        out.append(post("Spot", x + math.cos(a) * r * s, y + (13.3 + k * 2.2) * s, z + math.sin(a) * r * s, 2.6 * s, 0.7 * s, spot, shadow=False))


def tentacle(out, x, y, z, side, s):
    bent(out, "Tentacle", x, y - 1, z, side, 4.4 * s, 27 * s, DECOR.choice(("5A34D8", "7A44E8")), "4FE8F0", joints=7)


def glowstalks(out, x, y, z, side, s):
    """Cyan stalks that split in two, with a bulb on every end."""
    for dx, h in ((-2.6, 8), (2.4, 11)):
        out.append(post("Stalk", x + dx * s, y, z, 1.6 * s, h * s, "4FE8F0", shadow=False, material="Neon"))
        for d in (-1, 1):
            out.append(part("Stalk", (x + (dx + d * 1.6) * s, y + (h + 1.4) * s, z), (1.3 * s, 5 * s, 1.3 * s), "4FE8F0", (0, 0, -d * 40), shadow=False, material="Neon"))
            out.append(ball("Bulb", x + (dx + d * 3.4) * s, y + (h + 3.6) * s, z, 3.4 * s, "8AF6F8", material="Neon"))


# GLITCH VALLEY
def frame(out, x, y, z, side, s):
    """Only the edges of a cube, standing on a corner of another."""
    color, w = DECOR.choice(("00E5E8", "FF32C8")), 9 * s
    for a in (-1, 1):
        for b in (-1, 1):
            for size, at in (((w, 0.9, 0.9), (0, a, b)), ((0.9, w, 0.9), (a, 0, b)), ((0.9, 0.9, w), (a, b, 0))):
                out.append(part("Wire", (x + at[0] * w / 2, y + w / 2 + 1 + at[1] * w / 2, z + at[2] * w / 2), size, color, shadow=False, material="Neon"))
    out.append(part("Core", (x, y + w / 2 + 1, z), (w * 0.4,) * 3, "FFFFFF", (20, 30, 0), shadow=False))


def arcade(out, x, y, z, side, s):
    main, light = DECOR.choice((("FF32C8", "00E5E8"), ("2A3CC8", "FFE14A"), ("1E1E2C", "FF32C8")))
    turn = (0, side * -20, 0)
    out.append(part("Cabinet", (x, y + 7 * s, z), (8 * s, 14 * s, 6 * s), main, turn, shadow=False))
    out.append(part("Glass", (x - side * s, y + 8.6 * s, z + 2.9 * s), (6.4 * s, 4.6 * s, 0.8 * s), light, turn, shadow=False, material="Neon"))
    out.append(part("Buttons", (x - side * 1.3 * s, y + 5 * s, z + 3.8 * s), (7.8 * s, 1 * s, 2.6 * s), "FFFFFF", turn, shadow=False))
    out.append(part("Marquee", (x - side * s, y + 12.6 * s, z + 2.9 * s), (7.8 * s, 2 * s, 1.2 * s), "FFFFFF", turn, shadow=False))


def pixeltree(out, x, y, z, side, s):
    out.append(part("Trunk", (x, y + 5 * s, z), (2.4 * s, 10 * s, 2.4 * s), "1E1E2C", shadow=False))
    for k, (dx, dy, w) in enumerate(((0, 13, 8), (-4, 10, 5), (4, 11, 5), (2, 18, 4))):
        out.append(part("Pixel", (x + dx * s, y + dy * s, z + (k % 2) * s), (w * s,) * 3, ("00D6DC", "FF32C8", "FFFFFF", "00D6DC")[k], shadow=False))


# SECRET VALLEY
def cane(out, x, y, z, side, s):
    for k in range(6):
        out.append(post("Cane", x, y + k * 2.4 * s, z, 2.4 * s, 2.45 * s, ("FFFFFF", "FF5A8A")[k % 2], shadow=False))
    for k in range(5):
        a = math.pi * (k + 0.5) / 5
        out.append(part("Cane", (x - side * (3.4 - math.cos(a) * 3.4) * s, y + (14.2 + math.sin(a) * 3.4) * s, z), (2.6 * s, 2.4 * s, 2.4 * s), ("FFFFFF", "FF5A8A")[k % 2], (0, 0, 90 + side * -math.degrees(a)), "Cylinder", shadow=False))


def lollipop(out, x, y, z, side, s):
    color = DECOR.choice(("FF7AB8", "7AD8FF", "8AE07A", "B48AFF"))
    out.append(post("Stick", x, y, z, 1.2 * s, 12 * s, "FFFFFF", shadow=False))
    for k, (w, c) in enumerate(((12, color), (9, "FFFFFF"), (6, color), (3, "FFFFFF"))):
        out.append(part("Candy", (x, y + 16 * s, z), ((2 + k * 0.5) * s, w * s, w * s), c, (0, 90, 0), "Cylinder", shadow=False))


def cupcake(out, x, y, z, side, s):
    out.append(post("Cup", x, y, z, 9 * s, 5.4 * s, "FFC930", shadow=False))
    for k, w in enumerate((12, 9, 5.6)):
        out.append(post("Icing", x, y + (5.2 + k * 2.6) * s, z, w * s, 2.8 * s, ("FF9ECF", "FFFFFF", "FF9ECF")[k], shadow=False))
    out.append(ball("Cherry", x, y + 14 * s, z, 3.6 * s, "E8344A"))


GROWN = [
    (tree, sunflower, toadstool, tree),
    (saguaro, stack, ribs),
    (spikes, ember, lavafall),
    (kapok, fern, totem),
    (mushroom, tentacle, mushroom, glowstalks),
    (frame, arcade, pixeltree),
    (cane, lollipop, cupcake),
]

# Islands in the sky: top, rock, glowing rim, and what grows on them
FLOATING = [
    ("6FD64F", "A87848", None, tree, "Grass"),
    ("F7D27A", "C9783C", None, saguaro, "Sand"),
    ("5E4650", "2E222A", "FF8A3C", ember, "Basalt"),
    ("4AB562", "6B7A5A", None, kapok, "LeafyGrass"),
    ("7A44E8", "4A3296", "FFA02C", glowstalks, "SmoothPlastic"),
    ("2AB8B4", "14506A", "FF32C8", pixeltree, "SmoothPlastic"),
    ("FFF0B8", "FF9ECF", "FFD93A", lollipop, "Sand"),
]


def island(out, n, x, y, z, side, s):
    top, rock, rim, grows, look = FLOATING[n]
    out.append(post("Island", x, y - 2 * s, z, 26 * s, 3 * s, top, shadow=False, material=look))
    if rim:
        out.append(post("IslandRim", x, y - 3.2 * s, z, 28 * s, 1.3 * s, rim, shadow=False, material="Neon"))
    for k, w in enumerate((21, 14, 7)):
        out.append(part("IslandRock", (x, y - (5.4 + k * 5) * s, z), (w * s, 5.4 * s, w * s), rock, (0, k * 28, 0), shadow=False))
    grows(out, x - 4 * s, y + s * 0.9, z, side, s * 0.9)
    grows(out, x + 6 * s, y + s * 0.9, z - 4 * s, side, s * 0.6)
