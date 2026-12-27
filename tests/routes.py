#!/usr/bin/env python3
"""Finds walking routes through the map, for the tour in src/shared/Tour.luau.
Run: python3 tests/routes.py x,z x,z ...   Prints the corners between each pair of places."""
import heapq
import json
import math
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CLEARANCE = 2.2


def shapes():
    """Everything solid: the walls that would stop someone, and the floors they can stand on.
    Each is x, z, half width, half depth, turn, and whether it is round."""
    walls, floors = [], []

    def walk(node):
        p = node.get("properties", {})
        if "CFrame" in p and p.get("CanCollide", True) and node["className"] in ("Part", "SpawnLocation"):
            x, y, z = p["CFrame"]["CFrame"]["position"]
            turn = p["CFrame"]["CFrame"]["orientation"]
            tall = sum(abs(turn[1][k]) * p["Size"][k] for k in range(3)) / 2
            if turn[1][1] > 0.999:  # upright, facing any way
                shape = (x, z, p["Size"][0] / 2, p["Size"][2] / 2, math.atan2(turn[0][2], turn[0][0]), p.get("Shape") == "Ball")
            elif p.get("Shape") == "Cylinder" and abs(turn[1][0]) > 0.999:
                shape = (x, z, p["Size"][1] / 2, p["Size"][1] / 2, 0, True)
            else:
                half = [sum(abs(turn[i][k]) * p["Size"][k] for k in range(3)) / 2 for i in (0, 2)]
                shape = (x, z, half[0], half[1], 0, False)
            if y - tall < 5.5 and y + tall > 1.7:
                walls.append(shape)
            elif -0.7 < y + tall <= 1.7:
                floors.append(shape)
        for child in node.get("children", []):
            walk(child)

    walk(json.loads((ROOT / "map/Map.model.json").read_text()))
    return walls, floors


WALLS, FLOORS = shapes()


def inside(shape, x, z, margin):
    sx, sz, hw, hd, turn, round_ = shape
    dx, dz = x - sx, z - sz
    if round_:
        return math.hypot(dx, dz) < hw + margin
    c, s = math.cos(turn), math.sin(turn)
    return abs(dx * c - dz * s) < hw + margin and abs(dx * s + dz * c) < hd + margin


def blocked(x, z, clearance=CLEARANCE):
    return any(inside(wall, x, z, clearance) for wall in WALLS) or not any(inside(floor, x, z, -0.5) for floor in FLOORS)


def clear(a, b, clearance=CLEARANCE):
    steps = max(1, int(math.dist(a, b)))
    return not any(blocked(a[0] + (b[0] - a[0]) * i / steps, a[1] + (b[1] - a[1]) * i / steps, clearance) for i in range(steps + 1))


def route(start, goal):
    cell = 2
    first, last = (round(start[0] / cell), round(start[1] / cell)), (round(goal[0] / cell), round(goal[1] / cell))
    seen, came, queue, bad = {first: 0}, {}, [(0, first)], {}
    while queue:
        _, at = heapq.heappop(queue)
        if at == last:
            break
        for dx in (-1, 0, 1):
            for dz in (-1, 0, 1):
                to = (at[0] + dx, at[1] + dz)
                if to not in bad:
                    bad[to] = blocked(to[0] * cell, to[1] * cell)
                cost = seen[at] + math.hypot(dx, dz)
                if not bad[to] and cost < seen.get(to, 1e9) and clear((at[0] * cell, at[1] * cell), (to[0] * cell, to[1] * cell), 1.6):
                    seen[to], came[to] = cost, at
                    heapq.heappush(queue, (cost + math.dist(to, last), to))
    if last not in came:
        return None
    path = [last]
    while path[-1] != first:
        path.append(came[path[-1]])
    points = [(x * cell, z * cell) for x, z in reversed(path)]
    corners = [points[0]]
    while corners[-1] != points[-1]:
        i = points.index(corners[-1])
        corners.append(next(p for p in reversed(points[i + 1:]) if p == points[i + 1] or clear(corners[-1], p)))
    return corners[1:]


if __name__ == "__main__":
    places = [tuple(float(v) for v in arg.split(",")) for arg in sys.argv[1:]]
    for a, b in zip(places, places[1:]):
        print(a, "->", b, route(a, b))
