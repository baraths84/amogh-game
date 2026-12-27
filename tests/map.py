"""Checks the map itself: things that look solid are solid, and every way through stays open."""
import json
import math
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "scripts"))
from solid import should_be_solid  # noqa: E402

MAP = json.load(open(os.path.join(HERE, "..", "map", "Map.model.json")))
solids, loose, named = [], [], {}


def read(folder, item):
    p = item.get("properties", {})
    if "Size" in p and "CFrame" in p:
        at, turn = p["CFrame"]["CFrame"]["position"], p["CFrame"]["CFrame"]["orientation"]
        named.setdefault(item["name"], []).append((folder, at, p["Size"]))
        reach = [sum(abs(turn[r][c]) * p["Size"][c] / 2 for c in range(3)) for r in range(3)]
        if p.get("CanCollide", True):
            solids.append((folder, item["name"], at, turn, p["Size"], p.get("Shape", "Block"), reach))
        elif should_be_solid(folder, item):
            loose.append(f"{folder}/{item['name']}")
    for kid in item.get("children", []):
        read(folder, kid)


for group in MAP["children"]:
    for thing in group.get("children", [group]) if group.get("children") else [group]:
        read(group.get("name"), thing)


def inside(solid, point, grow=0.0):
    _, _, at, turn, size, shape, reach = solid
    away = [point[k] - at[k] for k in range(3)]
    if any(abs(away[k]) > reach[k] + grow for k in range(3)):
        return False
    own = [sum(turn[r][c] * away[r] for r in range(3)) for c in range(3)]
    if shape == "Ball":
        return math.hypot(*own) <= min(size) / 2 + grow
    if shape == "Cylinder":
        return abs(own[0]) <= size[0] / 2 + grow and math.hypot(own[1], own[2]) <= min(size[1], size[2]) / 2 + grow
    return all(abs(own[k]) <= size[k] / 2 + grow for k in range(3))


def blockers(x, floor, z, ignore=()):
    """What a person standing here would be stuck in."""
    near = [s for s in solids if abs(s[2][0] - x) <= s[6][0] + 1 and abs(s[2][2] - z) <= s[6][2] + 1]
    return sorted({s[1] for s in near for up in (2.4, 3.6, 4.8) if s[1] not in ignore and inside(s, (x, floor + up, z), 0.7)})


def floor_under(x, y, z):
    """The highest solid surface at or below y, in tenths of a stud."""
    near = [s for s in solids if abs(s[2][0] - x) <= s[6][0] and abs(s[2][2] - z) <= s[6][2]]
    for n in range(80):
        if any(inside(s, (x, y - n / 10, z)) for s in near):
            return y - n / 10
    return None


failed = 0


def check(name, ok, detail=""):
    global failed
    print(("ok  " if ok else "FAILED: ") + name + ("" if ok else f"  {detail}"))
    failed += not ok


check("nothing solid-looking can be walked through", not loose, sorted(set(loose))[:12])

# Walk up the Spirit Tree one small stride at a time
_, crown, _ = named["TreeCrown"][0]
steps = sorted((at for _, at, _ in named["TreeStep"]), key=lambda at: at[1])
stuck, feet, tall = [], floor_under(steps[0][0], steps[0][1] + 1, steps[0][2]), 0
path = []
for a, b in zip(steps, steps[1:]):
    path += [[a[k] + (b[k] - a[k]) * t / 4 for k in range(3)] for t in range(4)]
last = steps[-1]
path += [[last[k] + (crown[k] - last[k]) * t / 8 for k in range(3)] for t in range(8)]
for x, y, z in path:
    ground = floor_under(x, feet + 1.7, z)
    if ground is None:
        stuck.append(("gap", round(y, 1)))
        continue
    tall = max(tall, ground - feet)
    feet = ground
    held = blockers(x, feet, z)
    if held:
        stuck.append((round(y, 1), held))
check("you can walk all the way up the Spirit Tree", not stuck and tall <= 1.3 and abs(feet - crown[1]) < 1, (stuck[:8], round(tall, 2), feet, crown[1]))
check("the first stair is low enough to step onto", steps[0][1] < 3, steps[0])

# Kairo's paths, the mats and the start
tour = open(os.path.join(HERE, "..", "src", "shared", "Tour.luau")).read()
points = [(0.0, -20.0)]
for line in re.findall(r"path = \{(.*)\},", tour):
    points += [(float(a), float(b)) for a, b in re.findall(r"\{ (-?[\d.]+), (-?[\d.]+) \}", line)]
bad = []
for (x1, z1), (x2, z2) in zip(points, points[1:]):
    strides = max(1, int(math.hypot(x2 - x1, z2 - z1) / 2))
    for t in range(strides + 1):
        x, z = x1 + (x2 - x1) * t / strides, z1 + (z2 - z1) * t / strides
        ground = floor_under(x, 4, z)
        held = blockers(x, ground, z) if ground is not None else ["nothing to stand on"]
        if held:
            bad.append((round(x), round(z), held))
check("the tour's paths are clear", not bad, bad[:8])

# Teleport spots, and a walk out to every boss's island
skills = open(os.path.join(HERE, "..", "src", "shared", "Skills.luau")).read()
places = {n: (float(x), float(y), float(z)) for n, x, y, z in re.findall(r'name = "([^"]+)", x = (-?[\d.]+), y = (-?[\d.]+), z = (-?[\d.]+)', skills)}
bad = [n for n, (x, y, z) in places.items() if (g := floor_under(x, y, z)) is None or blockers(x, g, z)]
check("you can teleport to every island safely", len(places) == 16 and not bad, bad)
walks = [[(-108, 98), (-222, 98), (-236, -12), (-252, -134)], [(110, -98), (118, -92), (216, -92), (232, -118), (302, -124), (306, -4)]]
bad = []
for walk in walks:
    for (x1, z1), (x2, z2) in zip(walk, walk[1:]):
        strides = int(math.hypot(x2 - x1, z2 - z1) / 2)
        for t in range(strides + 1):
            x, z = x1 + (x2 - x1) * t / strides, z1 + (z2 - z1) * t / strides
            ground = floor_under(x, 3, z)
            held = blockers(x, ground, z) if ground is not None else ["nothing to stand on"]
            if held:
                bad.append((round(x), round(z), held))
check("you can walk to every boss's island", not bad, bad[:12])
lua = open(os.path.join(HERE, "..", "src", "shared", "Islets.luau")).read()
sky = [tuple(map(float, m)) for m in re.findall(r"Vector3\.new\((-?\d+), (-?\d+), (-?\d+)\),", lua.split("Islets.Sky = {")[1].split("}")[0])]
off = [n + 1 for n, (x, y, z) in enumerate(sky)
       if any(f"{kind}{n + 1}" not in named or math.dist((x, z), named[f"{kind}{n + 1}"][0][1][::2]) > 22 for kind in ("Scroll", "Blossom", "Bell"))]
check("every sky island has its scroll, blossom and bell", len(sky) == 11 and not off, off)
# The tower: src/shared/Climb.luau and the map agree, and every stair can be climbed
climb = open(os.path.join(HERE, "..", "src", "shared", "Climb.luau")).read()
cx, cy, cz = map(float, re.search(r"Center = Vector3\.new\((-?\d+), (-?\d+), (-?\d+)\)", climb).groups())
radius, rise, half, storeys = (float(re.search(rf"Climb\.{k} = (\d+)", climb).group(1)) for k in ("Radius", "Rise", "Half", "Storeys"))


def middle(n):
    angle = math.radians((n - 1) * 45)
    return cx + math.sin(angle) * radius, cy + (n - 1) * rise, cz + math.cos(angle) * radius


floors = [at for _, at, _ in named["RingFloor"]]
off = [n for n in range(1, int(storeys) + 1) if not any(math.dist(middle(n), (x, y + 0.4, z)) < 0.1 for x, y, z in floors)]
check("the tower's floors are where the game expects them", len(floors) == storeys and not off, off)
solids = [one for one in solids if not re.match(r"(Gate|Back)\d+$", one[1])]  # the server opens these
bad = []
for n in range(1, int(storeys)):
    (x1, y1, z1), (x2, y2, z2) = middle(n), middle(n + 1)
    dx, dz = x2 - x1, z2 - z1
    ahead = (math.copysign(1, dx), 0) if abs(dx) > abs(dz) else (0, math.copysign(1, dz))
    side = (0, dz / 2) if ahead[0] else (dx / 2, 0)
    far = abs(dx if ahead[0] else dz)
    feet, x = y1 + 0.4, 0
    for t in range(int(far) + 1):
        if t < half - 6 or t > far - half + 6:
            continue
        x, z = x1 + ahead[0] * t + side[0], z1 + ahead[1] * t + side[1]
        ground = floor_under(x, feet + 2.2, z)
        held = [] if ground is None else blockers(x, ground, z)
        if ground is None or abs(ground - feet) > 1.8 or held:
            bad.append((n, t, ground, feet, held))
            break
        feet = ground
    if abs(feet - y2 - 0.4) > 0.3:
        bad.append((n, "top", feet, y2))
check("you can climb every flight of tower stairs", not bad, bad[:6])
print(f"{len(solids)} solid parts")
sys.exit(1 if failed else 0)
