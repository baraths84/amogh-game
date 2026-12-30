"""The safe zone: Barath's own Christmas map, built from four pictures of it.

Seen from above: the race is at z = 0 and goes toward -Z. The four bases stand against the far wall.
  +X end: three leaderboards on the front wall, then three stalls and the prize wheel
  -X end: the Fuse Machine, two eggs, Invite a Friend and the Free Gift
src/shared/Plots.luau has the same SIDE and BACK.
"""
import math
import pathlib
import random
import re

from shapes import FONT, folder, hexed, oval, part, post, text_face, turned

SIDE, BACK, HIGH, OPEN = 150, 160, 54, 77  # half the width, how deep, how high the walls are, half the way out
BROWN, MID, DARK = "A56E2E", "7F4517", "5A250B"
SNOW, WHITE, ICE = "E6F2F8", "F0F9FD", "9DECFC"
WOOD, WOOD_DARK, GRASS = "A98A54", "7B6038", "58D63C"
RED, LEAF, LEAF_DARK, YELLOW, BLUE = "D8283A", "35A83C", "238A31", "F6D73A", "2C63E0"
R = random.Random(16)
NAME = re.search(r'GameName = "([^"]+)"', (pathlib.Path(__file__).parent.parent / "src/shared/Config.luau").read_text()).group(1)


def facing(items, x, z, yaw):
    """Turns things that were built around 0, looking toward +Z, and puts them somewhere."""
    t = turned(0, yaw, 0)

    def go(item):
        cf = item.get("properties", {}).get("CFrame")
        if cf:
            cf = cf["CFrame"]
            p, o = cf["position"], cf["orientation"]
            q = [sum(t[r][k] * p[k] for k in range(3)) for r in range(3)]
            cf["position"] = [round(q[0] + x, 3), round(q[1], 3), round(q[2] + z, 3)]
            cf["orientation"] = [[round(sum(t[r][k] * o[k][c] for k in range(3)), 5) for c in range(3)] for r in range(3)]
        for child in item.get("children", []):
            go(child)
    for item in items:
        go(item)
    return items


def bit(x, y, z, w, h, d, color, **more):
    return part(more.pop("name", "Bit"), (x, y, z), (w, h, d), color, more.pop("turn", (0, 0, 0)), shadow=more.pop("shadow", False), **more)


# WALLS
def patches(out, long, high, count, y0=0, deep=0.5, colors=(MID, DARK, DARK, "8F5520")):
    """Darker squares on a wall that looks toward +Z, like the pixels of a picture. They stand in groups."""
    n = 0
    for _ in range(count):
        x, y = R.uniform(-long / 2, long / 2), R.uniform(0, high * 0.86) * R.choice((1, 1, 0.5))
        color = R.choice(colors)
        for _ in range(R.choice((2, 3, 3, 4))):
            w, h = R.choice((6, 12, 12, 18)), R.choice((6, 6, 12, 18))
            px = max(-long / 2 + w / 2, min(long / 2 - w / 2, round(x / 6) * 6))
            py = max(h / 2, min(high - h / 2, round(y / 6) * 6 + (h / 2) % 6))
            n += 1
            thick = deep + n % 9 * 0.03  # never two in the same place
            out.append(bit(px, y0 + py, thick / 2, w, h, thick, color, name="Patch"))
            x, y = x + R.choice((-9, 9, 6, -6)), y + R.choice((-9, 6, 9, -6))


def drips(out, long, high, color, deep=1.5, tall=7):
    """Snow or grass on top of a wall, hanging down in steps."""
    out.append(bit(0, high - tall / 2 + 1.5, 0.2, long, tall + 3, deep * 2, color, name="Cap"))
    x, last = -long / 2, 0
    while x < long / 2 - 0.1:
        w = min(R.choice((6, 6, 12)), long / 2 - x)
        h = R.choice([n for n in (2, 5, 8, 13, 18) if n != last])
        last = h
        out.append(bit(x + w / 2, high - tall - h / 2 + 0.4, 0.15, w, h + 0.8, deep * 2 - 0.12, color, name="Drip"))
        x += w


def brown_wall(long, high=HIGH, busy=1.0, top=SNOW, base=BROWN, colors=(MID, DARK, DARK, "8F5520")):
    """A wall that looks toward +Z. Its front is at z = 0."""
    out = [bit(0, high / 2, -3, long, high, 6, base, solid=True, name="Wall")]
    patches(out, long, high, round(long / 9 * busy), colors=colors)
    drips(out, long, high, top)
    return out


# DECORATIONS, all of blocks, flat against a wall that looks toward +Z
def wreath(x, y):
    out = []
    for i in range(16):
        a = i * math.pi / 8
        out.append(bit(x + math.cos(a) * 6, y + math.sin(a) * 6, 1.6, 4, 4, 2.6 + i % 2 * 0.5, (LEAF, LEAF_DARK)[i % 2], turn=(0, 0, i * 22.5)))
    for i in range(10):
        a = i * math.pi / 5 + 0.3
        out.append(bit(x + math.cos(a) * 6.1, y + math.sin(a) * 6.1, 3.4, 1.9, 1.9, 1.6, (RED, YELLOW, RED, BLUE)[i % 4], turn=(0, 0, 45 * (i % 2))))
    for s in (-1, 1):  # the bow
        out.append(bit(x + s * 2.4, y - 6.4, 3.8, 3.8, 3, 1.8, RED, turn=(0, 0, s * 18)))
        out.append(bit(x + s * 1.5, y - 9.8, 3.4, 2, 4.8, 1.2, "B81E30", turn=(0, 0, s * 16)))
    out.append(bit(x, y - 6.5, 4.2, 2, 2.2, 1.8, "F04A58"))
    return out


def cane(x, y):
    out = []
    for i in range(8):
        out.append(bit(x, y - 9 + i * 2, 1.6, 2.6, 2.05, 2.4, (RED, "FFFFFF")[i % 2]))
    for i in range(7):  # the hook
        a = math.pi - i * math.pi / 6
        out.append(bit(x + 3.4 + math.cos(a) * 3.4, y + 7 + math.sin(a) * 3.6, 1.6, 2.6, 2.3, 2.35, (RED, "FFFFFF")[i % 2], turn=(0, 0, 90 - i * 30 + 90)))
    for s in (-1, 1):
        out.append(bit(x + s * 2, y + 1.6, 3.1, 2.8, 2.2, 1.4, LEAF, turn=(0, 0, s * 20)))
    out.append(bit(x, y + 1.4, 3.6, 1.4, 1.6, 1.4, YELLOW))
    return out


def bigger(items, x, y, s):
    for one in items:
        p = one["properties"]
        q = p["CFrame"]["CFrame"]["position"]
        p["CFrame"]["CFrame"]["position"] = [round(x + (q[0] - x) * s, 3), round(y + (q[1] - y) * s, 3), round(q[2] * s, 3)]
        p["Size"] = [round(v * s, 3) for v in p["Size"]]
    return items


def scaled(items, s):
    """The same thing built smaller or bigger, with the same picture on its screens"""
    for one in items:
        p = one["properties"]
        if "Size" in p and "CFrame" in p:
            q = p["CFrame"]["CFrame"]["position"]
            p["CFrame"]["CFrame"]["position"] = [round(v * s, 3) for v in q]
            p["Size"] = [round(v * s, 3) for v in p["Size"]]
            for child in one.get("children", []):
                if "PixelsPerStud" in child.get("properties", {}):
                    child["properties"]["PixelsPerStud"] = round(child["properties"]["PixelsPerStud"] / s, 2)
    return items


def hang(out, long, first=0, step=31):
    """Wreaths and candy canes, taking turns along a wall"""
    count = int((long - 24) // step) + 1
    for i in range(count):
        x = (i - (count - 1) / 2) * step
        out.extend(bigger((wreath if (i + first) % 2 == 0 else cane)(x, 31), x, 31, 1.35))


def star(x, y, z, s):
    out = [bit(x, y, z, 1.5 * s, 1.5 * s, 1.1 * s, YELLOW)]
    for i in range(5):
        a = math.pi / 2 + i * math.pi * 0.4
        out.append(bit(x + math.cos(a) * 1.15 * s, y + math.sin(a) * 1.15 * s, z, 0.9 * s, 1.5 * s, 0.9 * s, "FFE75C", turn=(0, 0, math.degrees(a) - 90)))
    return out


def present(x, y, z, s, color, ribbon):
    return [bit(x, y + s / 2, z, s, s, s, color), bit(x, y + s / 2, z, s * 0.24, s * 1.04, s * 1.04, ribbon), bit(x, y + s / 2, z, s * 1.04, s * 1.03, s * 0.24, ribbon)]


def fir(x, y, z, s=1.0):
    """A Christmas tree with snow, balls, a star and presents under it"""
    out = [bit(x, y + 2 * s, z, 3 * s, 4 * s, 3 * s, "7A4A22")]
    for i, w in enumerate((15, 12, 9, 6)):
        h = y + (5.4 + i * 4.2) * s
        for turn in (0, 45):
            out.append(bit(x, h + turn * 0.004, z, w * s * 0.86, 4.4 * s, w * s * 0.86, (LEAF, LEAF_DARK)[turn > 0], turn=(0, turn, 0)))
        out.append(bit(x, h + 2.2 * s, z, w * s * 0.72, 0.9 * s, w * s * 0.72, "F2FAFF", turn=(0, 22, 0)))
        for k in range(4):
            a = k * math.pi / 2 + i * 0.7
            out.append(bit(x + math.cos(a) * w * 0.47 * s, h - 0.6 * s, z + math.sin(a) * w * 0.47 * s, 1.5 * s, 1.5 * s, 1.5 * s, (RED, YELLOW, BLUE)[(i + k) % 3], turn=(0, -math.degrees(a), 0)))
    out += star(x, y + 23 * s, z, 1.5 * s)
    for i, (dx, dz) in enumerate(((-6, 3), (-2, 6), (3, 6), (6.5, 2))):
        out += present(x + dx * s, y, z + dz * s, (3, 2.6, 3.2, 2.6)[i] * s, (RED, YELLOW, "2F9E48", BLUE)[i], (YELLOW, RED, RED, YELLOW)[i])
    return out


def apple_tree(x, z, s=1.0, y=0):
    out = [bit(x, y + 4 * s, z, 2.6 * s, 8 * s, 2.6 * s, "8A5A2C"), bit(x, y + 11 * s, z, 12 * s, 7 * s, 12 * s, "46B53A", turn=(0, 0, 0)),
           bit(x, y + 11 * s, z, 14.4 * s, 4.6 * s, 9 * s, "55C846"), bit(x, y + 11 * s, z, 9 * s, 4.6 * s, 14.4 * s, "3EA834"), bit(x, y + 15.4 * s, z, 8 * s, 3 * s, 8 * s, "63D653")]
    for k in range(5):
        a = k * 1.26 + x
        out.append(bit(x + math.cos(a) * 6.3 * s, y + (9.6 + k % 3 * 1.7) * s, z + math.sin(a) * 6.3 * s, 1.5 * s, 1.5 * s, 1.5 * s, "E33A2E"))
    return out


# THINGS TO USE. Every one is built looking toward +Z.
def circle(color, z, wide=13):
    return post("Circle", 0, 0.02, z, wide, 0.12, color, shadow=False)


def words(text, color, y, wide=22, tall=4, sub=None, edge="1B1030", name="Floating"):
    """Floating words that always look at you"""
    kids, share = [], 1 if not sub else 0.5
    rows = [("Words", text, color, 0, share)] + [(f"Sub{i + 1}", t, c, 0.5 + i * 0.27, 0.25) for i, (t, c) in enumerate(sub or [])]
    for n, t, c, top, h in rows:
        kids.append({"name": n, "className": "TextLabel", "properties": {
            "Position": {"UDim2": [[0, 0], [top, 0]]}, "Size": {"UDim2": [[1, 0], [h, 0]]}, "BackgroundTransparency": 1, "Text": t, "TextScaled": True,
            "TextColor3": hexed(c), "FontFace": {"Font": FONT}}, "children": [{"name": "Line", "className": "UIStroke", "properties": {"Thickness": 4, "Color": hexed(edge)}}]})
    gui = {"name": "Above", "className": "BillboardGui", "properties": {"Size": {"UDim2": [[wide, 0], [tall if not sub else tall * 2, 0]]}, "LightInfluence": 0, "MaxDistance": 260}, "children": kids}
    return part(name, (0, y, 0), (1, 1, 1), "FFFFFF", clear=1, shadow=False, children=[gui])


def stall(name, text, color, stripe, icon, x, z, yaw):
    """A wooden stall with a striped roof under snow and a string of lights"""
    out = [bit(0, 0.25, -1, 24, 0.5, 14, "7E93B8", solid=True, name="Floor"), bit(0, 6, -7, 22, 12, 1, "8E7040", solid=True, name="Back"),
           bit(0, 2.2, 3, 22, 3.6, 2.6, "C9B07A", solid=True, name="Counter"), bit(0, 4.3, 3, 23.4, 0.7, 3.8, "EADBB0", name="CounterTop"),
           words(text, color, 21, 18, 4.4), part("Keeper", (0, 0.5, -2.4), (1, 0.1, 1), stripe, clear=1, shadow=False)]
    for s in (-1, 1):
        for d in (-6, 5):
            out.append(bit(s * 10.6, 6.6, d, 1.6, 12.6, 1.6, WOOD_DARK, solid=True, name="Pole"))
        out.append(bit(s * 10.6, 4, -1, 1, 7, 10, "A98A54", name="Panel"))
    for i in range(8):  # the roof, sloping to the front
        c = (stripe, "F7FBFF")[i % 2]
        out.append(bit(-10.5 + i * 3, 13.6, -0.6, 3.02, 0.9, 15.4, c, turn=(14, 0, 0), name="Roof"))
        out.append(bit(-10.5 + i * 3, 11, 7.1, 3.02, 2.2, 0.8, c, name="Fringe"))
    out.append(bit(0, 14.9, -2.6, 24.6, 1, 10, "F2FAFF", turn=(14, 0, 0), name="Snow"))
    for i in range(6):
        out.append(bit(-10 + i * 4, 12.5 - i % 2 * 0.5, 6.7, 2.4, 1.4 + i % 3 * 0.5, 1.7, "F2FAFF", name="Snow"))
    for i in range(9):  # lights
        out.append(bit(-10 + i * 2.5, 9.4 - math.sin(i * math.pi / 8) * 1.3, 7.3, 0.9, 1.1, 0.9, (RED, "4DB8FF", "58D66A", YELLOW, "C46BF0")[i % 5], material="Neon", name="Light"))
    if icon == "speed":  # shoes
        for i, c in enumerate((RED, YELLOW, "4DB8FF")):
            sx = -6 + i * 6
            out += [bit(sx, 5, 3, 3.6, 0.5, 1.7, "FFFFFF"), bit(sx + 0.2, 5.7, 3, 3, 1, 1.6, c), bit(sx - 0.9, 6.6, 3, 1.2, 1, 1.5, c)]
    elif icon == "strength":  # weights
        for i, c in enumerate((RED, "4DB8FF")):
            sx = -5 + i * 10
            out.append(bit(sx, 5.7, 3, 4.6, 0.5, 0.5, "D5DBE6"))
            for s in (-1, 1):
                out += [bit(sx + s * 1.9, 5.7, 3, 0.9, 2.2, 2.2, c), bit(sx + s * 2.7, 5.7, 3, 0.6, 1.5, 1.5, "F7FBFF")]
    elif icon == "sell":  # money on the counter, and a crate
        for i in range(3):
            for k in range(2 + i % 2):
                out += [bit(-7 + i * 3.6, 5 + k * 0.8, 3, 2.8, 0.75, 1.6, ("3FB552", "2F9A44")[k % 2]), bit(-7 + i * 3.6, 5 + k * 0.8, 3, 0.8, 0.8, 1.7, "D8FFD8")]
        out += [bit(6.4, 6, 3, 3.4, 2.8, 2.8, "B4823C"), bit(6.4, 6, 4.5, 3.6, 0.6, 0.3, "8A5F28"), bit(6.4, 7.5, 3, 3.6, 0.5, 3, "8A5F28")]
    else:  # crates and presents
        out += present(-7, 4.6, 3, 2.4, BLUE, YELLOW) + present(-3.6, 4.6, 3, 2, YELLOW, RED) + present(6.6, 4.6, 3, 2.6, "2F9E48", RED)
    out.append(circle(stripe, 12))
    out.append(part("Zone", (0, 5, 10.6), (5, 10, 5), "FFFFFF", clear=1, shadow=False))
    return folder(name, facing(scaled(out, 0.86), x, z, yaw))


def robux_icon(x, y):
    return [part("Coin", (x, y, 0.9), (0.5, 3.6, 3.6), "E0A21C", (0, 90, 0), "Cylinder", shadow=False), part("Coin", (x, y, 1), (0.5, 2.6, 2.6), "FFD23F", (0, 90, 0), "Cylinder", shadow=False),
            bit(x, y, 1.2, 1, 1, 0.3, "E0A21C", turn=(0, 0, 45))]


def cash_icon(x, y):
    return [bit(x, y + k * 0.7 - 0.7, 0.9 + k * 0.1, 3.8, 1.8, 0.4, ("2C8C3C", "3FB552", "66DC74")[k], turn=(0, 0, 8)) for k in range(3)] + [bit(x, y + 0.7, 1.4, 1, 1, 0.2, "D8FFD8", turn=(0, 0, 8))]


def shoe_icon(x, y):
    return [bit(x, y - 1, 1, 3.8, 0.6, 0.6, "FFFFFF"), bit(x + 0.2, y - 0.2, 1, 3.2, 1.1, 0.6, RED), bit(x - 0.9, y + 0.8, 1, 1.3, 1.3, 0.6, RED)]


def board(name, title, color, face, icon, x):
    """A tall leaderboard in a frame of ice stone"""
    out = [bit(0, 19, -0.6, 25, 38, 2.4, "8FA9CC", solid=True, name="Frame"), bit(0, 19, 0, 21, 37, 2, "B7CCE6", name="Frame")]
    for s in (-1, 1):
        out.append(bit(s * 11.6, 19.6, 0.4, 2.4, 39.2, 3, "A3BBDA", name="Frame"))
    out += [bit(0, 38.6, 0.4, 27, 2.4, 3.6, "C6D8EC", name="Frame"), bit(0, 0.8, 0.6, 27, 1.6, 4, "8FA9CC", name="Frame")]
    out.append(part(name + "Title", (0, 33.6, 1.1), (14, 3.6, 0.3), "B7CCE6", clear=1, shadow=False, children=[text_face(title, "Back", color=color, scale=40)]))
    for s in (-1, 1):
        out += icon(s * 9, 33.6)
    rows = {"name": "Rows", "className": "SurfaceGui", "properties": {"Face": "Back", "SizingMode": "PixelsPerStud", "PixelsPerStud": 26, "LightInfluence": 0}}
    out.append(part(name, (0, 16.4, 1.15), (18, 28, 0.5), face, children=[rows], shadow=False))
    return facing(scaled(out, 0.78), x, 3.4, 0)


def fuse(x, z, yaw):
    """Barath's machine: purple blocks, a blue screen with a question mark, a pink one, and a lever"""
    P, PD, PL = "6A35C8", "4C2496", "8A56E6"
    out = [bit(0, 0.6, 0, 30, 1.2, 12, PD, solid=True, name="Foot"), bit(-8, 6, -1, 13, 10, 9, P, solid=True, name="Body"), bit(5, 9, -1, 14, 16, 9, P, solid=True, name="Body"),
           bit(-8, 11.4, -1, 14, 1, 10, "8C93A8"), bit(5, 17.4, -1, 15, 1, 10, PL), bit(-10, 13.2, -1, 3, 3, 3, "8C93A8"), bit(-10, 15, -1, 4, 1, 4, "3FBF7A"), bit(-5, 12.6, 0, 6, 0.8, 1, RED),
           bit(7, 19, -1, 3, 3, 3, "8C93A8"), bit(7, 21, -1, 4.4, 1.2, 4.4, "3FBF7A")]
    out.append(bit(5, 9, 3.7, 10.4, 12.4, 0.8, PD))
    out.append(part("Screen", (5, 9, 4.2), (8.6, 10.6, 0.5), "7FE6FF", material="Neon", shadow=False, children=[text_face("?", "Back", scale=30)]))
    out += [bit(-8, 6.2, 3.7, 9.6, 6.4, 0.8, PD), part("Input", (-8, 6.6, 4.2), (7.8, 4.6, 0.5), "FF9BE8", material="Neon", shadow=False)]
    for i in range(4):
        out.append(bit(-11 + i * 2, 2.6, 3.8, 1.2, 1, 0.7, (RED, YELLOW, "58D66A", "4DB8FF")[i], material="Neon"))
    for i in range(6):
        for s in (-1, 1):
            out.append(bit(5 + s * 6, 3 + i * 2.4, 3.8, 0.9, 0.9, 0.7, ("FFE98A", "FF8AD8")[i % 2], material="Neon"))
    for i in range(3):
        for k, c in enumerate((YELLOW, "22222C")):
            out.append(bit(13.2 + (i * 2 + k) * 1.1 - 1, 1.8, 3.6, 1.1, 1.2, 4, c))
    out += [bit(15, 2.6, 1, 5, 2.6, 5, "5A6078", solid=True, name="LeverBox"), bit(15.4, 6.6, 1, 0.7, 6, 0.7, "C9D0DE", turn=(0, 0, -14)), part("Knob", (16.2, 9.8, 1), (2, 2, 2), RED, shape="Ball", shadow=False)]
    out += [circle("F04CD8", 12, 15), part("Zone", (0, 5, 11), (13, 10, 9), "FFFFFF", clear=1, shadow=False), words("Fuse Machine", "D07CFF", 26, 30, 5, edge="2A0E52")]
    return folder("Fuse", facing(out, x, z, yaw))


def egg_shape(y, base, light, s=1.0):
    """An egg of stacked blocks"""
    out = []
    for i, w in enumerate((4.6, 6.4, 7.4, 7.6, 7, 5.8, 4, 2)):
        for turn in (0, 45):
            out.append(bit(0, y + i * 1.25 * s, turn * 0.0004, w * s * 0.84, 1.3 * s, w * s * 0.84, (base, light)[(i + turn // 45) % 2], turn=(0, turn, 0), name="Shell"))
    return out


def scale_egg(x, z, yaw):
    """The gold one with scales, horns and wings of ice"""
    out = egg_shape(3.2, "F2B822", "FFD84A")
    for s in (-1, 1):
        for i in range(3):  # horns
            out.append(bit(s * (2.2 + i * 0.7), 12 + i * 1.3, 0, 1.4 - i * 0.3, 1.8, 1.4 - i * 0.3, ("F7F2E0", "E8DFC0")[i % 2], turn=(0, 0, s * -(20 + i * 6))))
        for i in range(4):  # wings
            out.append(bit(s * (4.8 + i * 1.3), 8.4 + i * 1.1, -0.8, 1.7, 5.6 - i * 1.1, 0.8, ("8FE8FF", "5CC6F2")[i % 2], turn=(0, 0, s * -(16 + i * 9))))
        out.append(bit(s * 1.8, 7.6, 3.4, 1, 1, 0.6, "5A3A08"))
    out += [bit(0, 1, 0, 9, 2, 9, "BFE9FA", solid=True, name="Stand"), bit(0, 2.5, 0, 7, 1, 7, "F2FAFF"), circle("FFD84A", 9, 12),
            words("Blizzard Egg", "FFD23F", 21, 16, 3, [("", "FFFFFF"), ("", "9CFFB0")], edge="4A2E04")]
    return folder("Limited", facing(out, x, z, yaw))


def feather_egg(x, z, yaw):
    """The purple one with a crown of white and red feathers"""
    # The egg itself is drawn by EggShop.luau, the same one as in its window
    out = [bit(0, 1, 0, 9, 2, 9, "4C2496", solid=True, name="Stand"), bit(0, 2.5, 0, 7, 1, 7, "8544E2"), circle("B04CF0", 9, 14),
            words("Jingle Egg", "D07CFF", 23, 16, 3, [("", "FFFFFF"), ("", "9CFFB0")], edge="2A0E52")]
    return folder("LuckyEgg", facing(out, x, z, yaw))


def friend(x, z, yaw):
    """A black figure on a blue circle"""
    B = "121218"
    out = [bit(0, 4.6, 0, 2, 2, 1, B, solid=True, name="Body"), bit(0, 6.3, 0, 1.3, 1.3, 1.2, B, name="Head")]
    for s in (-1, 1):
        out += [bit(s * 0.55, 2.6, 0, 0.95, 2, 1, B, name="Leg"), bit(s * 1.8, 4.7, 0, 0.95, 2.1, 1, B, turn=(0, 0, s * 28), name="Arm")]
    for one in out:  # as tall as a player and a half
        p = one["properties"]
        p["Size"] = [round(v * 1.4, 3) for v in p["Size"]]
        q = p["CFrame"]["CFrame"]["position"]
        p["CFrame"]["CFrame"]["position"] = [round(q[0] * 1.4, 3), round((q[1] - 1.6) * 1.4 + 0.1, 3), round(q[2] * 1.4, 3)]
    out += [circle("4DB8FF", 0, 13), part("Spot", (0, 1, 0), (1, 1, 1), "FFFFFF", clear=1, shadow=False), words("Invite a Friend", "8DF25A", 14, 22, 3.4, [("", "8FE0FF"), ("Your friend here!", "FFFFFF")], edge="123008")]
    return folder("Invite", facing(out, x, z, yaw))


def gift(x, z, yaw):
    pink, gold = "F0509E", "FFD23F"
    out = [post("Plate", 0, 0, 0, 16, 0.9, "4D8FE8", solid=True), bit(0, 4.4, 0, 9, 7, 9, pink, solid=True, name="Box"), bit(0, 8.4, 0, 10, 1.8, 10, "FF6FB4", name="Lid"),
           bit(0, 4.6, 0, 1.8, 7.2, 9.3, gold), bit(0, 4.6, 0, 9.3, 7.2, 1.8, gold), bit(0, 8.45, 0, 2, 1.9, 10.3, gold), bit(0, 8.45, 0, 10.3, 1.9, 2, gold), bit(0, 10.2, 0, 2, 2, 2, "FFE27A")]
    for s in (-1, 1):
        out += [bit(s * 2.4, 11, 0, 3.6, 2.6, 1.6, gold, turn=(0, 0, s * 24)), bit(s * 2, 9.8, 0, 2.6, 0.9, 1.6, "E0A21C", turn=(0, 0, s * -16))]
    out += [circle("FF6FE0", 12, 12), part("Spot", (0, 4, 3), (1, 1, 1), "FFFFFF", clear=1, shadow=False), words("Free Gift", "FF5FA0", 18, 18, 4, [("", "FFFFFF"), ("", "9CFFB0")], edge="4A0A28")]
    return folder("Gift", facing(out, x, z, yaw))


def wheel(x, z, yaw):
    """Where the wheel turns. The screens draw the wheel itself, its prizes and the words."""
    c, y = 0, 15.6
    out = [bit(0, 0.5, -0.4, 30, 1, 10, "D8AE2C", solid=True, name="Floor"), bit(0, 1.4, -0.8, 26, 1, 7, "F2CC48", name="Floor")]
    for s in (-1, 1):
        out.append(bit(s * 11, 6, -2.6, 3, 10, 3, "3A2CC8", solid=True, name="Leg"))
    out.append(part("Axle", (c, y, -1.6), (15, 2.4, 1.6), "3A2CC8", shadow=False))
    out.append(part("Hub", (c, y, 0), (1, 1, 1), "FFFFFF", clear=1, shadow=False))
    out.append(part("Edge", (c, y, -0.75), (0.6, 23.4, 23.4), "181A22", (0, 90, 0), shadow=False, shape="Cylinder"))
    for i in range(24):  # the rim: blue, yellow and white blocks
        a = i * math.pi / 12
        out.append(bit(c + math.cos(a) * 12.6, y + math.sin(a) * 12.6, -0.3, 3.4, 2.4, 2.2 + i % 2 * 0.3, ("3A2CC8", "F2CC48", "3A2CC8", "3A2CC8")[i % 4], turn=(0, 0, 90 + i * 15), name="Rim"))
    for i in range(12):
        a = (i + 0.5) * math.pi / 6
        out.append(bit(c + math.cos(a) * 12.8, y + math.sin(a) * 12.8, 1.1, 1.5, 1.5, 0.8, "FFFFFF", turn=(0, 0, i * 30 + 15), material="Neon", name="Lamp"))
    out += [part("CapEdge", (c, y, 0.55), (1, 4.4, 4.4), "181A22", (0, 90, 0), shadow=False, shape="Cylinder"), part("Cap", (c, y, 0.75), (1, 3.7, 3.7), "FFC834", (0, 90, 0), shadow=False, shape="Cylinder")]
    out += star(c, y + 17.4, -0.4, 2.6)
    out += [bit(c, y + 13, 1.6, 3.6, 4, 1.2, "D8283A", name="Arrow"), bit(c, y + 10.6, 1.6, 2.2, 2.2, 1.2, "D8283A", turn=(0, 0, 45), name="Arrow"), bit(c, y + 13.4, 2.3, 0.8, 2, 0.3, "FFFFFF", name="Arrow"), bit(c, y + 13.4, 2.3, 2, 0.8, 0.3, "FFFFFF", name="Arrow")]
    out += [bit(20.6, 8.6, -2, 13.6, 15.2, 1, "3A2CC8", solid=True, name="OddsFrame"), bit(20.6, 8.6, -1.4, 12.4, 13.8, 0.4, "22283C", name="Odds"), circle("FFD84A", 9.5, 15), post("Pad", 0, 0.05, 9.5, 5, 0.14, "FFF2B0", shadow=False)]
    return folder("Wheel", facing(out, x, z, yaw))


# THE GROUND
def floor():
    out = [part("Under", (0, -3, 230), (640, 4, 500), ICE, solid=True, shadow=False)]
    size = 20  # blue and white, right up to the walls and under the bases too
    for i in range(SIDE * 2 // size):
        for k in range(BACK // size):
            out.append(part("Tile", (-SIDE + size / 2 + i * size, -1, (k + 0.5) * size), (size, 2, size), (ICE, WHITE)[(i + k) % 2], solid=True, shadow=False))
    for x in PLOTS:  # a black board beside each court
        s = -1 if x > 0 else 1
        out += [bit(x + s * 25, 6, 67, 8, 6, 0.8, "16161E", solid=True, name="Black"), bit(x + s * 22.6, 1.6, 67, 0.9, 3.2, 0.8, "16161E", name="Black"), bit(x + s * 27.4, 1.6, 67, 0.9, 3.2, 0.8, "16161E", name="Black")]
    for i in range(7):  # gold arrows to the way out
        z = 60 - i * 6
        out.append(part("Chevron", (0, 0.1, z), (1.5, 0.2, 3), "FFC928", shadow=False))
        for s in (-1, 1):
            out.append(part("Chevron", (s * 0.95, 0.11, z - 1.6), (3, 0.2, 1.1), "FFC928", (0, s * -45, 0), shadow=False))
    return out


PLOTS = (-94, -33, 33, 94)  # the same as in Plots.luau


def plaza():
    out = floor()
    back = brown_wall(SIDE * 2 + 12)
    hang(back, SIDE * 2)
    out += facing(back, 0, BACK, 180)
    for s in (-1, 1):
        end = brown_wall(BACK)
        hang(end, BACK, 1 if s > 0 else 0)
        out += facing(end, s * SIDE, BACK / 2, -90 * s)
        front = brown_wall(SIDE - OPEN + 6)
        out += facing(front, s * (SIDE + OPEN + 6) / 2, 2.5, 0)
        out.append(bit(s * OPEN + s * 2.6, HIGH / 2, 0.5, 5.4, HIGH, 9, MID, solid=True, name="Wall"))
        out.append(bit(s * OPEN + s * 2.6, HIGH, 0.5, 6.6, 6, 10.4, SNOW, name="Cap"))
        for i in range(4):  # trees on top of the walls
            out += facing(fir(0, HIGH + 1.4, 0, 1.15), s * (SIDE + 5), 24 + i * 37, -90 * s)
    for i in range(7):
        out += facing(fir(0, HIGH + 1.4, 0, 1.15), -132 + i * 44, BACK + 5, 180)
    # An unseen lid on the walls, so nobody can climb out over a base
    for s in (-1, 1):
        out.append(part("Edge", (s * (SIDE + 3), 300, BACK / 2), (6, 600, BACK + 20), "FFFFFF", solid=True, clear=1, shadow=False))
    out.append(part("Edge", (0, 300, BACK + 3), (SIDE * 2 + 20, 600, 6), "FFFFFF", solid=True, clear=1, shadow=False))
    # The big wooden sign over the way out
    for s in (-1, 1):
        out.append(bit(s * 58, 48, -1, 46, 5, 5, "AA8D56", name="Beam"))
        out.append(bit(s * 58, 51, -1, 46, 1.4, 5.8, "F2FAFF", name="Snow"))
        for k in range(3):
            out.append(bit(s * (44 + k * 14), 48, -1, 1.2, 5.6, 5.6, WOOD_DARK, name="Beam"))
    out += [bit(0, 45, -1, 76, 27, 4, WOOD, name="Sign"), bit(0, 59, -1, 78, 1.6, 5, WOOD_DARK, name="Sign"), bit(0, 31, -1, 78, 1.6, 5, WOOD_DARK, name="Sign"),
            bit(-4, 65, -1, 46, 11, 3.4, WOOD, name="Sign"), bit(-4, 71, -1, 47.4, 1.4, 4.2, WOOD_DARK, name="Sign")]

    def face(side, name):
        def label(n, text, y, h, more=None, color="FFFFFF"):
            line = {"name": "Line", "className": "UIStroke", "properties": {"Thickness": 5, "Color": hexed("3A2812")}}
            return {"name": n, "className": "TextLabel", "properties": {"Position": {"UDim2": [[0.03, 0], [y, 0]]}, "Size": {"UDim2": [[0.94, 0], [h, 0]]}, "BackgroundTransparency": 1, "Text": text,
                    "TextScaled": True, "TextColor3": hexed(color), "FontFace": {"Font": FONT}}, "children": [line] + (more or [])}
        rain = [(0, "58F0A0"), (0.2, "4DA8FF"), (0.42, "6A4DFF"), (0.6, "F04CE0"), (0.76, "FF7A3C"), (1, "8DF25A")]
        grad = {"name": "Rainbow", "className": "UIGradient", "properties": {"Color": {"ColorSequence": {"keypoints": [{"time": t, "color": hexed(c)} for t, c in rain]}}}}
        return {"name": name, "className": "SurfaceGui", "properties": {"Face": side, "SizingMode": "PixelsPerStud", "PixelsPerStud": 16, "LightInfluence": 0},
                "children": [label("Words", "", 0.62, 0.32), label("Name", NAME.replace(" FOR ", "\nFOR "), 0.05, 0.54, [grad])]}

    out.append(part("EventBoard", (0, 45, -1), (74, 25, 4.4), WOOD, clear=1, shadow=False, children=[face("Back", "Sign"), face("Front", "Behind")]))
    out.append(part("WeekBoard", (2, 65, -1), (33, 9, 3.8), WOOD, clear=1, shadow=False, children=[text_face("", "Back", scale=26)]))
    out += [part("Clock", (-20.6, 65, 1), (1.4, 7, 7), RED, (0, 90, 0), "Cylinder", shadow=False), part("Clock", (-20.6, 65, 1.5), (1.2, 5.4, 5.4), "FFFFFF", (0, 90, 0), "Cylinder", shadow=False),
            bit(-20.6, 66, 2.2, 0.5, 2.2, 0.3, "22222C"), bit(-19.8, 65, 2.2, 1.8, 0.5, 0.3, "22222C")]
    for s in (-1, 1):
        out.append(bit(-20.6 + s * 2.6, 68.8, 1, 2.4, 1.8, 1.4, YELLOW, turn=(0, 0, s * -35)))
    return folder("Plaza", out)


def gate(half):
    out = [part("Side", (0, 0.13, -2), (half * 2, 0.12, 2.4), "FFFFFF", shadow=False)]
    out[0]["name"] = "StartLine"
    out.append(part("EntryMat", (0, 0.05, 3), (OPEN * 2, 0.16, 3), "FFFFFF", shadow=False))  # the white line to the grass
    out.append(part("Portal", (0, 9, 3), (46, 17.5, 0.6), "58F08A", clear=1, shadow=False))
    out.append(part("Entry", (0, 6, 5), (OPEN * 2 - 2, 12, 7), "58F08A", clear=1, shadow=False))  # stepping in here starts a race
    out.append(part("Barrier", (0, 100, 0.5), (OPEN * 2 + 4, 200, 1), "FFFFFF", solid=True, clear=1, shadow=False))
    # Only seen in a race: walk back over this to leave it with what you carry
    out.append(part("ExitMat", (0, 0.2, -7.5), (7, 0.14, 38), "58F08A", (0, 90, 0), material="Neon", shadow=False, children=[text_face("BACK TO BASE", "Top", scale=20)]))
    for x in (-20, -10, 0, 10, 20, 30):  # a box for everyone on the line. Config.luau has the lanes.
        mine = "FFD84A" if x == 0 else "FFFFFF"
        for s in (-1, 1):
            out.append(part("LaneSide", (x + s * 3.6, 0.13, -17.5), (0.5, 0.1, 8), mine, shadow=False))
        out.append(part("LaneFront", (x, 0.13, -21.5), (7.7, 0.1, 0.8), mine, shadow=False))
    return folder("Gate", out)


def cliffs(side, edge, long, busy):
    """The wall along the first valley: a brown cliff, and green steps with apple trees above its start"""
    out = brown_wall(long, 84, busy, GRASS, colors=(MID, DARK, DARK, "8F5520", "C08A3E", "B9803A"))
    out[0]["name"] = "Cliff"
    out = facing(out, side * edge, -long / 2, -90 * side)
    z = -232
    while z > -long + 12:  # and trees all along its top
        out += apple_tree(side * (edge + 9), z, R.uniform(0.9, 1.25), 85)
        z -= R.uniform(34, 48)
    out.append(bit(side * (edge + 13), 82, -long / 2 - 105, 20, 6, long - 210, GRASS, name="HillTop"))
    for i, (x0, x1, z0, z1, top) in enumerate(((0, 26, -4, -170, 88), (26, 56, -8, -190, 102), (56, 92, -20, -210, 116))):
        x, w, z, d = side * (edge + 6 + (x0 + x1) / 2), x1 - x0, (z0 + z1) / 2, z0 - z1
        out.append(bit(x, top / 2 - 2, z, w, top - 4, d, BROWN, name="Hill"))
        out.append(bit(x, top - 1, z, w + 1.6, 5, d + 1.6, GRASS, name="HillTop"))
        front = []
        patches(front, w, top - 10, 7)
        drips(front, w, top, GRASS, 1.2, 4)
        out += facing(front, x, z0, 0)
        inner = []
        if i:
            drips(inner, d, top, GRASS, 1.2, 4)
            out += facing(inner, side * (edge + 6 + x0), z, -90 * side)
        for k in range(6):
            out += apple_tree(x + (k % 2 * 2 - 1) * w * 0.2, z0 - 14 - k * 25, 1.1, top + 1)
    return out


def desert(side, edge, start, long):
    """The second valley: the same cliff in yellow, with palms and cactuses on top, and steps beside its start"""
    out = brown_wall(long, 84, 0.42, "F7DD7C", base="E2B347", colors=("C48A2C", "B4771F", "F0CB62", "D39C38"))
    out[0]["name"] = "Cliff"
    out = facing(out, side * edge, start - long / 2, -90 * side)
    out.append(bit(side * (edge + 13), 82, start - long / 2, 20, 6, long, "F7DD7C", name="HillTop"))
    z, k = start - 14, 0
    while z > start - long + 12:
        x = side * (edge + 9)
        if k % 3 == 2:
            out += [bit(x, 91, z, 3, 13, 3, LEAF), bit(x, 91, z + 3.4, 1.8, 1.8, 4, LEAF), bit(x, 93.4, z + 4.8, 1.8, 5, 1.8, LEAF), bit(x, 89.6, z - 3.4, 1.8, 1.8, 4, LEAF), bit(x, 92, z - 4.8, 1.8, 5, 1.8, LEAF)]
        else:
            out += palm(x, z, R.uniform(0.9, 1.2), 85)
        z, k = z - R.uniform(36, 50), k + 1
    for i in range(4):  # steps of sandstone against the cliff
        w = 13 - i * 3.2
        out.append(bit(side * (edge - w / 2), 1.6 + i * 3.2, start - 46, w, 3.2, 30 - i * 7, ("F0CB62", "E2B347")[i % 2], name="Step"))
    return out


def palm(x, z, s=1.0, y=0):
    out = [bit(x + k * 0.5 * s, y + (2 + k * 3.6) * s, z, 1.8 * s, 3.8 * s, 1.8 * s, ("A9743A", "BC854A")[k % 2]) for k in range(4)]
    top, x = y + 14.6 * s, x + 1.7 * s
    for dx, dz in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        for k in range(3):
            a, b = (4 if dx else 3) * s, (4 if dz else 3) * s
            out.append(bit(x + dx * (1.6 + k * 3) * s, top - (0, 0.9, 2.9)[k] * s, z + dz * (1.6 + k * 3) * s, a, 1.3 * s, b, (LEAF, "4CC04A", LEAF)[k]))
    return out


def bush(x, z, s=1.0):
    """A round green one with pink flowers"""
    out = [bit(x, 1.5 * s, z, 9 * s, 3 * s, 6.4 * s, "4DBB43"), bit(x, 1.7 * s, z, 6.6 * s, 3.4 * s, 8.6 * s, "44AE3B"), bit(x, 3.6 * s, z, 6.4 * s, 1.8 * s, 5.4 * s, "62D055")]
    for k in range(6):
        a = k * 1.05 + x + z
        out.append(bit(x + math.cos(a) * 3.7 * s, (1.6 + k % 3 * 0.9) * s, z + math.sin(a) * 3.2 * s, 1.1 * s, 1.1 * s, 1.1 * s, ("F26AC0", "FFB0E0")[k % 2]))
    return out


def stands():
    """Everything you can use, in the places of the pictures"""
    wall = SIDE - 9
    return [folder("Boards", board("Robux", "Robux Spent", "FFD23F", "C0602A", robux_icon, 94) + board("Money", "Top Money", "8DF25A", "1F7A38", cash_icon, 116) + board("Speed", "Top Speed", "7FE0FF", "2348B8", shoe_icon, 138)),
            stall("SpeedShop", "Speed", "7DF26A", "3FB552", "speed", wall, 20, -90), stall("SellShop", "Sell", "FFD84A", "E0384A", "sell", wall, 41.5, -90),
            stall("StrengthShop", "Strength", "FF5A5A", "E0384A", "strength", wall, 63, -90), wheel(SIDE - 7, 90, -90),
            fuse(-SIDE + 9, 63, 90), scale_egg(-SIDE + 12, 38, 90), feather_egg(-SIDE + 20, 15, 45), friend(-110, 16, 0), gift(-90, 15, 0),
            stall("ItemShop", "Items", "7FC8FF", "3F8FF0", "items", -wall, 91, 90)]
