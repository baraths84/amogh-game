"""Valleys 8 to 27. Each one says what it's made of, what stands on its walls, what is in
the way, and its big sights. The first seven are in build_map.py and props.py.

Things are lists of pieces, drawn at size 1 and scaled when placed:
  ("b", x, y, z, wide, high, deep, color)   a block standing on y
  ("c", x, y, z, wide, high, color)         a round pillar standing on y
  ("o", x, y, z, wide, color)               a ball with its middle at y
  ("d", x, y, z, wide, deep, color)         a disc facing the runners, middle at y
  ("l", x, y, z, long, wide, color)         a roller lying across, middle at y
and after the color, if needed, a tilt (degrees, sideways) and a material.
"""
from shapes import part, post


def thing(*pieces):
    def build(out, x, y, z, side, s):
        for kind, px, py, pz, *rest in pieces:
            at = next(i for i, v in enumerate(rest) if isinstance(v, str))
            size, color, extra = [v * s for v in rest[:at]], rest[at], rest[at + 1:]
            tilt = next((e for e in extra if not isinstance(e, str)), 0)
            look = next((e for e in extra if isinstance(e, str)), "SmoothPlastic")
            wx, wy, wz = x + px * s, y + py * s, z + pz * s
            if kind == "b":
                w, h, d = size
                out.append(part("Block", (wx, wy + h / 2, wz), (w, h, d), color, (0, 0, tilt), shadow=False, material=look))
            elif kind == "c":
                out.append(post("Pillar", wx, wy, wz, size[0], size[1], color, (0, tilt), shadow=False, material=look))
            elif kind == "o":
                out.append(part("Ball", (wx, wy, wz), (size[0],) * 3, color, shape="Ball", shadow=False, material=look))
            elif kind == "d":
                out.append(part("Disc", (wx, wy, wz), (size[1], size[0], size[0]), color, (0, 90, 0), "Cylinder", shadow=False, material=look))
            else:
                out.append(part("Roller", (wx, wy, wz), (size[0], size[1], size[1]), color, (0, 0, tilt), "Cylinder", shadow=False, material=look))
    return build


def big(what, s):
    """The same thing as one of the big sights beside the track."""
    return lambda out, x, z, side: what(out, x, 0, z, side, s)


# 8 ICE
pine = thing(("c", 0, 0, 0, 1.6, 4, "7A5A40"), ("c", 0, 3, 0, 9, 3, "3E8F7A"), ("c", 0, 6, 0, 7, 3, "F4FBFF"), ("c", 0, 9, 0, 5, 3, "3E8F7A"), ("c", 0, 12, 0, 2.6, 3, "F4FBFF"))
snowman = thing(("o", 0, 3, 0, 7, "FFFFFF"), ("o", 0, 8, 0, 5, "FFFFFF"), ("o", 0, 11.6, 0, 3.6, "FFFFFF"), ("c", 0, 13, 0, 3.4, 2.4, "2A3040"), ("l", 0, 9.8, 0, 3.8, 1.2, "E8413C"), ("b", 0, 11.2, 2, 0.7, 0.7, 2, "FF8A3C"), ("o", -0.8, 12.2, 1.5, 0.7, "2A3040"), ("o", 0.8, 12.2, 1.5, 0.7, "2A3040"))
icicles = thing(("b", 0, 0, 0, 3.4, 15, 3.4, "9ADCFF", 4, "Glass"), ("b", 3, 0, 1, 2.6, 9, 2.6, "C8F0FF", -16, "Glass"), ("b", -3, 0, 0, 2.6, 10, 2.6, "7CC8F8", 16, "Glass"))
igloo = thing(("c", 0, 0, 0, 16, 3, "FFFFFF"), ("c", 0, 3, 0, 14, 3, "E4F4FF"), ("c", 0, 6, 0, 10, 2.4, "FFFFFF"), ("c", 0, 8.4, 0, 5, 1.4, "E4F4FF"), ("b", 0, 0, 7, 6, 5.6, 5, "E4F4FF"), ("b", 0, 0, 9.6, 3.6, 4, 0.3, "3A5A78"))
# 9 OCEAN
coral = thing(("c", 0, 0, 0, 2.4, 9, "FF7A8A"), ("c", -3, 4, 0, 1.8, 6, "FF7A8A"), ("l", -1.6, 4.6, 0, 3.6, 1.8, "FF7A8A"), ("c", 3, 6, 0, 1.8, 6, "FF9A7A"), ("l", 1.6, 6.6, 0, 3.6, 1.8, "FF9A7A"), ("o", 0, 9.4, 0, 3, "FFC0B0"), ("o", -3, 10.4, 0, 2.6, "FFC0B0"), ("o", 3, 12.4, 0, 2.6, "FFC0B0"))
kelp = thing(*[("b", dx + (k % 2) * 1.2 - 0.6, k * 3.2, dz, 1.4, 3.8, 0.6, ("2FA25A", "4CC46E")[k % 2], (14, -14)[k % 2]) for dx, dz, n in ((-2.6, 0, 5), (0.4, 1, 6), (3.2, -1, 4)) for k in range(n)])
jelly = thing(("c", 0, 12, 0, 8, 2.4, "FF9AE0"), ("c", 0, 14.4, 0, 5.4, 1.8, "FFC0F0"), *[("b", dx, 5, dz, 0.7, 7, 0.7, "FFC0F0", dx * 3) for dx, dz in ((-2.6, 0), (-0.9, 1.6), (0.9, -1.4), (2.6, 0.4))])
ship = thing(("b", 0, 0, 0, 26, 7, 10, "8A5A34", 9, "WoodPlanks"), ("b", -11, 5, 0, 7, 6, 10, "A06E40", 9, "WoodPlanks"), ("c", 1, 6, 0, 1.4, 24, "6A4426", -9, "Wood"), ("b", 3, 14, 0.8, 14, 10, 0.4, "F4ECD8", 9), ("d", 3, 5, 5.2, 3, 0.4, "4FC8F0"), ("d", -4, 4, 5.2, 3, 0.4, "4FC8F0"))
# 10 PUMPKIN
pumpkin = thing(("o", 0, 3.6, 0, 8, "FF8A2C"), ("o", -2.4, 3.4, 0, 7, "F07A1C"), ("o", 2.4, 3.4, 0, 7, "F07A1C"), ("c", 0, 7, 0, 1.4, 2.4, "4C8A3A", 10), ("b", -1.6, 4, 3.6, 1.4, 1.6, 0.8, "FFE45C", 45, "Neon"), ("b", 1.6, 4, 3.6, 1.4, 1.6, 0.8, "FFE45C", 45, "Neon"), ("b", 0, 1.8, 3.7, 4.4, 1, 0.8, "FFE45C", "Neon"))
scarecrow = thing(("c", 0, 0, 0, 0.9, 12, "8A5A34"), ("l", 0, 8.6, 0, 11, 1.4, "C8463A"), ("b", 0, 5.4, 0, 4.2, 5, 2, "C8463A"), ("o", 0, 12.2, 0, 4, "F2CB55"), ("c", 0, 13.6, 0, 6, 0.6, "7A4E2C"), ("c", 0, 14.2, 0, 3.2, 2.4, "7A4E2C"), ("o", -0.8, 12.6, 1.8, 0.6, "2A2028"), ("o", 0.8, 12.6, 1.8, 0.6, "2A2028"))
autumn = thing(("c", 0, 0, 0, 2, 10, "6A4630", "Wood"), ("o", 0, 13, 0, 11, "E8702C"), ("o", -4, 10.6, 2, 7.6, "F2A03A"), ("o", 4, 11, -1, 8, "D84A2C"))
# 11 CHEESE
wedge = thing(("b", 0, 0, 0, 14, 8, 8, "FFD23A"), ("b", 0, 8, 0, 14, 0.9, 8, "FFB62C"), ("d", -4, 4.6, 3.8, 3.4, 0.8, "E8A21C"), ("d", 1, 2.6, 3.8, 2.4, 0.8, "E8A21C"), ("d", 4.4, 5.4, 3.8, 2.8, 0.8, "E8A21C"))
wheel = thing(("d", 0, 6, 0, 12, 4, "F26A3A"), ("d", 0, 6, 0.4, 10.6, 4, "FFD23A"), ("d", -2, 7.6, 2.3, 2.4, 0.4, "E8A21C"), ("d", 2.4, 5, 2.3, 3, 0.4, "E8A21C"))
mousehole = thing(("c", 0, 0, 0, 9, 9, "FFE27A"), ("c", 0, 9, 0, 10, 1.4, "FFB62C"), ("d", 0, 3, 4.2, 5, 1, "7A5010"), ("o", -1, 3, 4.6, 1.8, "B8B4C4"), ("o", 1, 3, 4.6, 1.8, "B8B4C4"), ("o", 0, 2, 4.8, 2.4, "B8B4C4"), ("o", 0, 2, 6, 0.7, "FF8AA8"))
# 12 TOYS
bricks = thing(("b", 0, 0, 0, 10, 4, 6, "E8413C"), ("b", -1.6, 4, 0, 7, 4, 6, "2F8BF0"), ("b", 1, 8, 0, 5, 4, 6, "FFC930"), *[("c", dx, y, 1.6, 1.8, 0.9, c) for dx, y, c in ((-3.4, 8, "2F8BF0"), (3.6, 4, "E8413C"), (-0.2, 12, "FFC930"), (2.2, 12, "FFC930"))])
rings = thing(("c", 0, 0, 0, 12, 1.6, "FFFFFF"), *[("c", 0, 1.6 + k * 2.6, 0, 11 - k * 1.9, 2.5, c) for k, c in enumerate(("E8413C", "FF9A3C", "FFD84A", "4CC45A", "3A8BF0"))], ("o", 0, 15.4, 0, 3, "B060F0"))
teddy = thing(("o", 0, 4.4, 0, 8.4, "B8783E"), ("o", 0, 10.6, 0, 6.6, "B8783E"), ("o", -2.6, 13.4, 0, 2.6, "8A5428"), ("o", 2.6, 13.4, 0, 2.6, "8A5428"), ("o", 0, 9.8, 2.6, 2.8, "F0D0A0"), ("o", 0, 10.4, 3.9, 0.9, "2A2028"), ("o", -1.3, 11.6, 2.8, 0.8, "2A2028"), ("o", 1.3, 11.6, 2.8, 0.8, "2A2028"), ("o", -3.4, 1.6, 2.6, 3.4, "8A5428"), ("o", 3.4, 1.6, 2.6, 3.4, "8A5428"))
# 13 MUSIC
note = thing(("o", -3, 2.4, 0, 4.6, "2A2440"), ("o", 4, 3.6, 0, 4.6, "2A2440"), ("b", -1.2, 2.4, 0, 1, 12, 1, "2A2440"), ("b", 5.8, 3.6, 0, 1, 12, 1, "2A2440"), ("b", 2.3, 13.6, 0, 8.2, 2.4, 1, "2A2440", 9))
speaker = thing(("b", 0, 0, 0, 8, 14, 6, "3A2C5C"), ("d", 0, 4.4, 2.9, 6, 0.6, "FF7AC0"), ("d", 0, 4.4, 3.2, 3, 0.6, "2A2440"), ("d", 0, 10.6, 2.9, 4, 0.6, "5CD8FF"), ("d", 0, 10.6, 3.2, 1.8, 0.6, "2A2440"))
keys = thing(*[("b", -6 + k * 3, 0, 0, 2.8, 10, 4, "FFFFFF") for k in range(5)], *[("b", dx, 4, 1.2, 1.6, 6.4, 2.6, "2A2440") for dx in (-4.5, -1.5, 4.5)], ("b", 0, 10, 0, 16, 2.4, 5, "C83A78"))
# 14 GEMS
def gem(color, light):
    return thing(("b", 0, 0, 0, 5, 12, 5, color, 6, "Glass"), ("b", 0, 1.6, 0, 3, 13, 3, light, 6, "Neon"), ("b", 4, 0, 1, 3.6, 8, 3.6, color, -18, "Glass"), ("b", -4, 0, -1, 3.6, 7, 3.6, light, 20, "Glass"))


ruby, emerald, sapphire = gem("E83A5A", "FF9AAE"), gem("2CB86A", "9AF0B8"), gem("3A6AF0", "A8C4FF")
cart = thing(("b", 0, 2.4, 0, 11, 6, 7, "7A5A44", "WoodPlanks"), ("d", -3.4, 1.8, 3.8, 3.6, 0.8, "3A3A48"), ("d", 3.4, 1.8, 3.8, 3.6, 0.8, "3A3A48"), ("b", -2.6, 7, 0, 3, 4, 3, "E83A5A", 20, "Neon"), ("b", 0.4, 7.4, 1, 3, 4.6, 3, "3A6AF0", -10, "Neon"), ("b", 3, 7, 0, 3, 3.6, 3, "2CB86A", 24, "Neon"))
# 15 MUSHROOMS
def shroom(cap, spot):
    return thing(("c", 0, 0, 0, 4, 9, "FFF4E0"), ("c", 0, 8, 0, 14, 2.2, cap), ("c", 0, 10.2, 0, 11.4, 2.2, cap), ("c", 0, 12.4, 0, 7, 1.8, cap), ("c", 0, 14.2, 0, 2.6, 0.5, spot), ("c", 4.4, 12.4, 1.6, 2.4, 0.5, spot), ("c", -3.6, 12.4, 2.8, 2.4, 0.5, spot), ("d", 0, 9, 7, 2, 0.4, spot))


redcap, bluecap = shroom("E8413C", "FFFFFF"), shroom("4C8AF0", "FFF0B0")
house = thing(("c", 0, 0, 0, 9, 9, "FFF4E0"), ("c", 0, 8.6, 0, 17, 2.6, "E8413C"), ("c", 0, 11.2, 0, 13, 2.6, "E8413C"), ("c", 0, 13.8, 0, 7, 2.2, "E8413C"), ("b", 0, 0, 4.2, 3.6, 5.6, 0.8, "8A5A34"), ("d", 0, 7.2, 4.5, 2, 0.4, "7FDCFF"), ("c", 4, 13.8, 2, 2.6, 0.5, "FFFFFF"), ("c", -4, 13.8, 2, 2.6, 0.5, "FFFFFF"))
# 16 GEARS
def cog(color, dark):
    return thing(("b", 0, 0, 0, 3, 5, 3, "5A4A40", "Metal"), ("d", 0, 9, 0, 10, 2, color, "Metal"), *[("b", 0, 2.4, 0, 2.6, 13.2, 1.8, color, a, "Metal") for a in (0, 45, 90, 135)], ("d", 0, 9, 0.4, 4, 2.2, dark, "Metal"))


brass, copper = cog("E0A83A", "6A4A1C"), cog("D0703C", "5A2C18")
boiler = thing(("c", 0, 0, 0, 9, 12, "B8623A", "Metal"), ("c", 0, 12, 0, 6, 2, "8A4628", "Metal"), ("c", 2.6, 12, 0, 2, 7, "4A4048", "Metal"), ("c", 0, 3, 0, 9.5, 1, "E0A83A", "Metal"), ("c", 0, 8.6, 0, 9.5, 1, "E0A83A", "Metal"), ("d", 0, 6.2, 4.4, 3.6, 0.6, "FFF4DC"), ("b", 0.4, 6.2, 4.8, 0.4, 1.6, 0.3, "E8413C", -30), ("o", 3.6, 21, 0, 4, "F0ECE8"), ("o", 5.6, 24, 0, 5, "F0ECE8"))
# 17 DINOS
egg = thing(("c", 0, 0, 0, 9, 1.8, "8A6A3C", "Grass"), ("o", 0, 4.6, 0, 7, "F4F0DC"), ("o", 0, 6.4, 0, 5.6, "F4F0DC"), ("o", -1.8, 5.4, 2.4, 2, "6AC47A"), ("o", 1.8, 7, 1.8, 1.8, "6AC47A"), ("o", 1, 3.6, 2.9, 1.6, "6AC47A"))
dino = thing(("o", 0, 7, 0, 9, "5CB85A"), ("o", 0, 6, 3.4, 5.6, "CDE8A0"), ("c", 0, 9, 1, 4, 9, "5CB85A"), ("o", 0, 19, 2.4, 5.4, "5CB85A"), ("o", 0, 18, 5, 3.6, "5CB85A"), ("o", -1.7, 20.4, 3.8, 1.5, "FFFFFF"), ("o", 1.7, 20.4, 3.8, 1.5, "FFFFFF"), ("o", -1.7, 20.4, 4.5, 0.7, "2A2028"), ("o", 1.7, 20.4, 4.5, 0.7, "2A2028"), ("c", -2.8, 0, 1, 3, 5, "4AA04A"), ("c", 2.8, 0, 1, 3, 5, "4AA04A"))
skull = thing(("b", 0, 3, 0, 9, 7, 8, "FFF4DC"), ("b", 0, 1, 4, 7, 3, 6, "FFF4DC"), ("d", -2.4, 7, 4, 2.6, 0.6, "4A3A2C"), ("d", 2.4, 7, 4, 2.6, 0.6, "4A3A2C"), *[("b", dx, 0, 6.4, 1.2, 1.8, 1.2, "FFFFFF") for dx in (-2.4, -0.8, 0.8, 2.4)])
# 18 CLOUDS
def balloon(color, light):
    return thing(("b", 0, 0, 0, 4, 3, 4, "A06E40", "WoodPlanks"), ("b", -1.7, 3, 0, 0.3, 4.6, 0.3, "FFFFFF"), ("b", 1.7, 3, 0, 0.3, 4.6, 0.3, "FFFFFF"), ("c", 0, 7, 0, 5, 1.6, light), ("o", 0, 12.4, 0, 11, color), ("c", 0, 11.8, 0, 11.3, 1.4, light))


redballoon, blueballoon = balloon("FF6A6A", "FFFFFF"), balloon("5CA8FF", "FFE45C")
puff = thing(("o", 0, 4, 0, 9, "FFFFFF"), ("o", -5, 3, 0, 6.6, "F0F6FF"), ("o", 5, 3, 0, 7, "F0F6FF"), ("o", 2, 7.4, 0, 6, "FFFFFF"))
column = thing(("b", 0, 0, 0, 7, 1.6, 7, "FFFFFF", "Marble"), ("c", 0, 1.6, 0, 4.4, 13, "F4F0FF", "Marble"), ("b", 0, 14.6, 0, 7, 1.6, 7, "FFD93A"), ("o", 0, 18, 0, 3.8, "FFF4B0", "Neon"))
# 19 CITY
def tower(color, window, floors):
    return thing(("b", 0, 0, 0, 10, floors * 4 + 2, 9, color), ("b", 0, floors * 4 + 2, 0, 11, 1, 10, "FFFFFF"), *[("b", 0, 2 + k * 4, 4.4, 8, 2, 0.5, window) for k in range(floors)], ("c", 2, floors * 4 + 3, 0, 0.6, 5, "8A90A8"))


tall, wide = tower("4A6AA8", "FFE9A8", 5), tower("C86A7A", "BFE8FF", 3)
lights = thing(("c", 0, 0, 0, 1, 9, "3A4054"), ("b", 0, 9, 0, 3.4, 8.4, 2.6, "2A3040"), ("d", 0, 15.4, 1.3, 2, 0.5, "FF5A5A"), ("d", 0, 13.1, 1.3, 2, 0.5, "FFD23A"), ("d", 0, 10.8, 1.3, 2, 0.5, "4CDC6A"))
cone = thing(("b", 0, 0, 0, 6, 0.8, 6, "FF7A2C"), ("c", 0, 0.8, 0, 4.4, 2, "FF7A2C"), ("c", 0, 2.8, 0, 3.4, 1.6, "FFFFFF"), ("c", 0, 4.4, 0, 2.6, 1.6, "FF7A2C"), ("c", 0, 6, 0, 1.6, 1.4, "FFFFFF"))
# 20 PIRATES
chest = thing(("b", 0, 0, 0, 10, 5, 6, "8A5A34", "WoodPlanks"), ("l", 0, 7.4, -2.6, 10, 5, "A06E40", "WoodPlanks"), ("b", 0, 4.4, 0.4, 8.6, 1.6, 4.6, "FFD23A", "Foil"), ("o", -2, 6, 0.6, 2, "E83A5A"), ("o", 1.6, 6, 1, 1.8, "4CC4F0"), ("b", 0, 3, 3, 1.8, 2, 0.6, "FFD23A"))
cannon = thing(("b", 0, 0, 0, 7, 2.4, 5, "8A5A34", "WoodPlanks"), ("l", 0.6, 4.4, 0, 11, 3.6, "3A3C4A", 14, "Metal"), ("d", -2.2, 2, 2.8, 3.6, 0.8, "6A4426"), ("d", 2.2, 2, 2.8, 3.6, 0.8, "6A4426"), ("o", -5, 1.2, 2, 2.4, "2A2C38"))
barrels = thing(("c", -2.6, 0, 0, 4.6, 6, "A06E40", "WoodPlanks"), ("c", 2.6, 0, 0, 4.6, 6, "8A5A34", "WoodPlanks"), ("c", 0, 6, 0, 4.6, 6, "A06E40", "WoodPlanks"), ("c", -2.6, 2.4, 0, 4.9, 0.8, "4A4C5A"), ("c", 2.6, 2.4, 0, 4.9, 0.8, "4A4C5A"), ("c", 0, 8.4, 0, 4.9, 0.8, "4A4C5A"))
# 21 PIZZA
burger = thing(("c", 0, 0, 0, 12, 2.6, "E8A44A"), ("c", 0, 2.6, 0, 12.6, 1, "6ACC4A"), ("c", 0, 3.6, 0, 12, 2.2, "7A4426"), ("b", 0, 5.8, 0, 9.4, 0.6, 9.4, "FFC930"), ("c", 0, 6.4, 0, 12, 1.2, "E8413C"), ("c", 0, 7.6, 0, 12, 2.4, "F0B05A"), ("c", 0, 10, 0, 8.6, 1.8, "F0B05A"))
pizza = thing(("d", 0, 7.4, 0, 14, 1.6, "D8924A"), ("d", 0, 7.4, 0.3, 12, 1.6, "FFD25A"), *[("d", dx, 7.4 + dy, 0.7, 2.6, 1.4, "E0483A") for dx, dy in ((-3, 2), (2.6, 3), (0, -0.6), (3.4, -2), (-2.6, -3.4))], ("b", 0, 0, -0.4, 3, 2, 3, "FFFFFF"))
soda = thing(("c", 0, 0, 0, 6, 10, "E8413C"), ("c", 0, 3, 0, 6.3, 3.4, "FFFFFF"), ("c", 0, 10, 0, 6.8, 1, "FFFFFF"), ("c", 1, 11, 0, 1, 5, "5CC8FF", 10))
# 22 SAKURA
sakura = thing(("c", 0, 0, 0, 2, 10, "6A4A40", 5, "Wood"), ("o", 0, 13, 0, 11, "FFB4D4"), ("o", -4.6, 10.8, 1, 8, "FF9AC4"), ("o", 4.6, 11.4, -1, 8.4, "FFD0E4"))
torii = thing(("c", -6, 0, 0, 1.8, 14, "E0402C"), ("c", 6, 0, 0, 1.8, 14, "E0402C"), ("b", 0, 10, 0, 15, 1.4, 1.4, "E0402C"), ("b", 0, 14, 0, 19, 1.8, 2.4, "2A2430"), ("b", 0, 11.4, 0, 2.4, 2.6, 1, "FFC930"))
lantern = thing(("b", 0, 0, 0, 5, 1.4, 5, "9A98A8"), ("c", 0, 1.4, 0, 2, 5, "B4B2C0"), ("b", 0, 6.4, 0, 4, 3.4, 4, "FFE9B0", "Neon"), ("b", 0, 9.8, 0, 7, 1.4, 7, "9A98A8"), ("b", 0, 11.2, 0, 3.6, 1.2, 3.6, "9A98A8"))
pagoda = thing(*[p for k in range(4) for p in (("b", 0, k * 5, 0, 13 - k * 2.4, 4, 13 - k * 2.4, "FFF0E0"), ("b", 0, 3.8 + k * 5, 0, 18 - k * 2.6, 1.3, 18 - k * 2.6, "C8382C"))], ("c", 0, 20, 0, 1, 5, "FFC930"))
# 23 ROBOTS
robot = thing(("b", 0, 4, 0, 8, 7, 5, "B8C4D4", "Metal"), ("b", 0, 11.6, 0, 6, 5, 5, "D8E0EC", "Metal"), ("o", -1.5, 14.4, 2.4, 1.6, "4FE8F0", "Neon"), ("o", 1.5, 14.4, 2.4, 1.6, "4FE8F0", "Neon"), ("b", 0, 12.2, 2.5, 3, 0.6, 0.3, "3A4054"), ("c", 0, 16.6, 0, 0.5, 2.4, "8A94A8"), ("o", 0, 19.4, 0, 1.4, "FF7A5A"), ("b", -5.4, 5, 0, 2, 6, 2.4, "8A94A8", -12), ("b", 5.4, 5, 0, 2, 6, 2.4, "8A94A8", 12), ("b", -2.2, 0, 0, 2.4, 4, 3, "8A94A8"), ("b", 2.2, 0, 0, 2.4, 4, 3, "8A94A8"))
battery = thing(("c", 0, 0, 0, 6, 5, "3A4054"), ("c", 0, 5, 0, 6, 7, "F0A83A"), ("c", 0, 12, 0, 2.6, 1.4, "D8E0EC"), ("b", 0.5, 7, 3, 1.4, 3, 0.4, "FFFFFF", -24), ("b", -0.5, 5.4, 3, 1.4, 3, 0.4, "FFFFFF", -24))
dish = thing(("c", 0, 0, 0, 5, 1.4, "8A94A8", "Metal"), ("c", 0, 1.4, 0, 1.4, 7, "B8C4D4", "Metal"), ("d", 0, 10.6, 0.6, 10, 1.2, "D8E0EC"), ("d", 0, 10.6, 1.2, 7.6, 0.6, "A8B4C8"), ("o", 0, 10.6, 3, 1.8, "FF7A5A"))
# 24 HONEY
hive = thing(*[("c", 0, k * 2.6, 0, w, 2.7, ("F2B02C", "E09A1C")[k % 2]) for k, w in enumerate((9, 11.4, 11.8, 10, 7, 3.6))], ("d", 0, 4.2, 5.6, 3.4, 0.8, "5A3A14"))
comb = thing(*[("d", dx, dy, 0, 5, 2, c) for dx, dy, c in ((-2.6, 2.6, "F2B02C"), (2.6, 2.6, "FFC94A"), (0, 7, "FFC94A"), (5.2, 7, "F2B02C"), (-5.2, 7, "F2B02C"), (-2.6, 11.4, "FFC94A"), (2.6, 11.4, "F2B02C"))])
bee = thing(("b", 0, 0, 0, 0.8, 7, 0.8, "4CB24A"), ("o", 0, 10, 0, 6.6, "FFD23A"), ("c", 0, 9.2, 0, 6.8, 1.5, "2A2430"), ("o", -1.2, 11, 2.8, 1.2, "2A2430"), ("o", 1.2, 11, 2.8, 1.2, "2A2430"), ("b", -4, 11.6, 0, 5, 0.4, 3, "E8F6FF", -28), ("b", 4, 11.6, 0, 5, 0.4, 3, "E8F6FF", 28))
# 25 MAGIC
hat = thing(("c", 0, 0, 0, 14, 1, "5A3AB4"), ("c", 0, 1, 0, 8.4, 3.4, "6A48CC"), ("c", 0, 1, 0, 8.8, 1.2, "FFD23A"), ("c", 0.4, 4.4, 0, 6, 3.4, "6A48CC", -6), ("c", 1.2, 7.6, 0, 3.8, 3.4, "7A58DC", -14), ("c", 2.6, 10.6, 0, 1.8, 3, "7A58DC", -26))
potion = thing(("o", 0, 4.4, 0, 9, "8AF0B8", "Glass"), ("o", 0, 4, 0, 7.4, "3ADC8A", "Neon"), ("c", 0, 8, 0, 3, 3.6, "C8F8E0", "Glass"), ("c", 0, 11.6, 0, 3.6, 1.6, "A06E40"))
wand = thing(("c", 0, 0, 0, 1.4, 11, "4A3226", 10), ("b", -1.4, 11, 0, 4.6, 4.6, 1.4, "FFE45C", 10, "Neon"), ("b", -1.4, 11, 0, 4.6, 4.6, 1.4, "FFE45C", 55, "Neon"))
wizard = thing(*[("c", 0, k * 6, 0, 13 - k, 6, ("8A84A8", "9C96BA")[k % 2], "Brick") for k in range(4)], ("c", 0, 24, 0, 14, 2, "5A3AB4"), ("c", 0, 26, 0, 10, 4, "6A48CC"), ("c", 0, 30, 0, 6, 4, "6A48CC"), ("c", 0, 34, 0, 2.6, 4, "7A58DC"), ("d", 0, 16, 5.4, 4, 0.6, "FFE9A8", "Neon"), ("b", 0, 0, 6.2, 4, 6, 0.8, "6A4426"))
# 26 STORM
stormcloud = thing(("o", 0, 14, 0, 9, "6A7488"), ("o", -5, 13, 0, 7, "7C869A"), ("o", 5, 13, 0, 7, "7C869A"), ("b", 0.8, 5.6, 0, 1.8, 5, 1, "FFE45C", -24, "Neon"), ("b", -0.8, 1.6, 0, 1.8, 5, 1, "FFE45C", -24, "Neon"))
rod = thing(("c", 0, 0, 0, 6, 2, "5A6478", "Slate"), ("c", 0, 2, 0, 1.2, 14, "C8D0E0", "Metal"), ("c", 0, 6, 0, 3.6, 0.9, "F0A83A"), ("c", 0, 9, 0, 3, 0.9, "F0A83A"), ("c", 0, 12, 0, 2.4, 0.9, "F0A83A"), ("o", 0, 17, 0, 2.6, "BFE8FF", "Neon"))
umbrella = thing(("c", 0, 0, 0, 0.8, 11, "4A4C5A"), ("c", 0, 10, 0, 14, 1.4, "E8413C"), ("c", 0, 11.4, 0, 11, 1.4, "FFFFFF"), ("c", 0, 12.8, 0, 7, 1.4, "E8413C"), ("c", 0, 14.2, 0, 2.6, 1.2, "FFFFFF"))
# 27 HUSATRON: his home, all logs and bats
def log(color):
    return thing(("c", 0, 0, 0, 6, 13, color, "Wood"), ("c", 0, 13, 0, 6.2, 0.7, "F0D0A0"), ("o", -1.4, 9.4, 2.7, 2.4, "FFFFFF"), ("o", 1.4, 9.4, 2.7, 2.4, "FFFFFF"), ("o", -1.4, 9.4, 3.7, 1.1, "2A2028"), ("o", 1.4, 9.4, 3.7, 1.1, "2A2028"), ("b", 0, 5.6, 2.9, 2.6, 0.8, 0.5, "5A2C18"))


logman = log("B87A46")
goldman = thing(("b", 0, 0, 0, 11, 3, 11, "FFFFFF", "Marble"), ("c", 0, 3, 0, 6.4, 15, "FFC930", "Foil"), ("o", -1.5, 13.6, 2.9, 2.6, "FFFFFF"), ("o", 1.5, 13.6, 2.9, 2.6, "FFFFFF"), ("o", -1.5, 13.6, 4, 1.2, "2A2028"), ("o", 1.5, 13.6, 4, 1.2, "2A2028"), ("b", 5, 8, 0, 1.4, 7, 1.4, "FFC930", -40), ("c", 8.4, 11.6, 0, 2.2, 9, "FFE27A", -14), ("b", -5, 7, 0, 1.4, 7, 1.4, "FFC930", 40))
bats = thing(("c", -2, 0, 0, 1.4, 6, "A06A3A", 14, "Wood"), ("c", -4.2, 6, 0, 2.6, 9, "C88A4C", 14, "Wood"), ("c", 2, 0, 0, 1.4, 6, "A06A3A", -14, "Wood"), ("c", 4.2, 6, 0, 2.6, 9, "C88A4C", -14, "Wood"))
drum = thing(("c", 0, 0, 0, 10, 7, "C8463A"), ("c", 0, 0, 0, 10.5, 1, "FFC930"), ("c", 0, 6.4, 0, 10.5, 1, "FFC930"), ("c", 0, 7.4, 0, 9.4, 0.4, "FFF4E0"), ("l", 0, 9, 1, 9, 0.8, "A06A3A", 16))


# name, ground (main, tile, seams and sides), sign, slow patch, ground material,
# peaks (color, top, material), small things, props for the walls, big sights,
# in the way (thing, size, wide, deep, tall), walls (two colors, top, knobs, materials, height),
# islands (top, rock, glowing rim or None), cloud color
NEW = [
    dict(name="Ice Valley", ground=("8FC8EC", "A8D8F4", "6FA3CC"), sign="3A9AD8", slow=("7CB8DC", "Slush"), look="Snow", peak=("8CB4D8", "FFFFFF", "Glacier"),
         small=(("shard", ("9ADCFF", "C8F0FF")), ("pebble", ("FFFFFF", "D8ECF8"))), props=(pine, icicles, snowman), sights=(big(igloo, 3), big(snowman, 3.4)),
         block=((icicles, 0.8, 6, 3.4, 11), (snowman, 0.8, 5.4, 5, 11)), walls=(("7CB4DC", "6CA4D0"), "FFFFFF", "BFE6FA", ("Glacier", "Snow"), 1), island=("FFFFFF", "7CB4DC", None), cloud="FFFFFF"),
    dict(name="Ocean Valley", ground=("F0DCA0", "FFF0C4", "C8B078"), sign="1F8AB8", slow=("3AB0D8", "Puddle"), look="Sand", peak=("2A7AA8", "5CC8E0", "Rock"),
         small=(("pebble", ("FF9A8A", "FFFFFF", "FFC0B0")), ("tuft", ("2FA25A", "4CC46E"))), props=(coral, kelp, jelly), sights=(big(ship, 2.6), big(coral, 3.4)),
         block=((coral, 0.8, 7, 3, 11), (kelp, 0.7, 6, 3, 11)), walls=(("2F86B4", "2878A4"), "5CC8E0", "FF9A8A", ("Rock", "SmoothPlastic"), 1), island=("F0DCA0", "2878A4", "7AF0F0"), cloud="E0F8FF"),
    dict(name="Pumpkin Valley", ground=("C89A4C", "DCB468", "9C7434"), sign="E8702C", slow=("7A5A34", "Mud"), look="Ground", peak=("8A4A34", "E8702C", "Rock"),
         small=(("tuft", ("E8A03A", "D8702C")), ("pebble", ("FF8A2C", "F0A03A"))), props=(pumpkin, scarecrow, autumn), sights=(big(pumpkin, 4.6), big(autumn, 3.4)),
         block=((pumpkin, 0.9, 9, 6, 8), (scarecrow, 0.9, 5, 2, 12)), walls=(("9A5A3A", "8A4C30"), "E0A24A", "FFC96A", ("Rock", "Grass"), 1), island=("DCB468", "8A4C30", None), cloud="FFE4C0"),
    dict(name="Cheese Valley", ground=("FFD84A", "FFE884", "E8AE24"), sign="F26A3A", slow=("FFF4C0", "Fondue"), look="SmoothPlastic", peak=("F2B02C", "FFF0A0", "SmoothPlastic"),
         small=(("pebble", ("FFE27A", "F2B02C")), ("bit", ("FFE27A", "FFC23A"))), props=(wedge, wheel, mousehole), sights=(big(wheel, 4), big(mousehole, 3.6)),
         block=((wheel, 0.8, 9.6, 3.4, 10), (mousehole, 0.7, 7, 7, 8)), walls=(("FFC23A", "F2B02C"), "FFE884", "E09A1C", ("SmoothPlastic", "SmoothPlastic"), 0.9), island=("FFE884", "F2B02C", None), cloud="FFFFFF"),
    dict(name="Toy Valley", ground=("6ACC7A", "8ADE98", "48A85C"), sign="E8413C", slow=("B060F0", "Slime"), look="Plastic", peak=("3A8BF0", "FFD84A", "Plastic"),
         small=(("bit", ("E8413C", "2F8BF0", "FFC930", "FFFFFF")), ("lolly", ("E8413C", "FFC930"))), props=(bricks, rings, teddy), sights=(big(teddy, 3.8), big(rings, 3.4)),
         block=((bricks, 0.8, 8, 5, 11), (rings, 0.7, 8.4, 8.4, 11)), walls=(("E8584C", "D84A40"), "FFD84A", "FF8A7A", ("Plastic", "Plastic"), 1), island=("8ADE98", "3A8BF0", None), cloud="FFFFFF"),
    dict(name="Music Valley", ground=("5A3C8C", "7450AC", "40286A"), sign="C83A78", slow=("FF7AC0", "Bass"), look="SmoothPlastic", peak=("3A2664", "FF7AC0", "SmoothPlastic"),
         small=(("lolly", ("FF7AC0", "5CD8FF", "FFE45C")), ("bit", ("FFFFFF", "2A2440"))), props=(note, speaker, keys), sights=(big(speaker, 3.6), big(note, 3.6)),
         block=((speaker, 0.8, 6.4, 5, 11), (note, 0.8, 9, 3, 12)), walls=(("4A3078", "40286A"), "FF9AD0", "5CD8FF", ("SmoothPlastic", "SmoothPlastic"), 1), island=("7450AC", "40286A", "FF7AC0"), cloud="F0D8FF"),
    dict(name="Gem Valley", ground=("5C6478", "747E96", "424A5C"), sign="2CB86A", slow=("3A6AF0", "Gem Dust"), look="Slate", peak=("4A5266", "9AF0B8", "Slate"),
         small=(("shard", ("E83A5A", "2CB86A", "3A6AF0", "FFD23A")), ("pebble", ("8A94AC", "4A5266"))), props=(ruby, emerald, sapphire), sights=(big(cart, 3.6), big(ruby, 4.2), big(sapphire, 4.2)),
         block=((emerald, 0.8, 8, 4, 10), (cart, 0.7, 8, 6, 8)), walls=(("4E586E", "444C60"), "8A94AC", "9AF0B8", ("Slate", "Slate"), 1.1), island=("747E96", "444C60", "9AF0B8"), cloud="E0E8FF"),
    dict(name="Mushroom Valley", ground=("7AB85A", "94D070", "589440"), sign="E8413C", slow=("8A6AB0", "Spores"), look="Grass", peak=("4C7A5A", "94D070", "Rock"),
         small=(("flower", ("FFFFFF", "FF9AC0", "4C8AF0")), ("tuft", ("589440", "94D070"))), props=(redcap, bluecap, redcap), sights=(big(house, 3), big(bluecap, 3.4)),
         block=((redcap, 0.7, 5, 5, 11), (bluecap, 0.7, 5, 5, 11)), walls=(("8A7050", "7C6446"), "7AB85A", "F0D8B0", ("Rock", "LeafyGrass"), 1), island=("94D070", "7C6446", None), cloud="FFFFFF"),
    dict(name="Gear Valley", ground=("A87C54", "C0946A", "80583A"), sign="B8623A", slow=("3A3038", "Oil"), look="Metal", peak=("6A4A3C", "E0A83A", "CorrodedMetal"),
         small=(("bit", ("E0A83A", "D0703C", "8A94A8")), ("pebble", ("6A4A3C", "C0946A"))), props=(brass, boiler, copper), sights=(big(brass, 4), big(boiler, 2.8)),
         block=((brass, 0.8, 9, 3, 12), (boiler, 0.6, 6, 6, 9)), walls=(("7A5442", "6C483A"), "E0A83A", "D0905C", ("Metal", "Metal"), 1.1), island=("C0946A", "6C483A", "FFC96A"), cloud="E8DCD0"),
    dict(name="Dino Valley", ground=("8CB04A", "A8CC64", "688834"), sign="4AA04A", slow=("5A4A2C", "Tar"), look="LeafyGrass", peak=("7A5A40", "E8803C", "Rock"),
         small=(("tuft", ("5CB85A", "A8CC64")), ("pebble", ("FFF4DC", "9A8464"))), props=(egg, dino, skull), sights=(big(dino, 3), big(skull, 4)),
         block=((egg, 0.9, 7, 7, 9), (skull, 0.8, 7.4, 8, 9)), walls=(("9A7450", "8A6644"), "8CB04A", "C89C70", ("Rock", "LeafyGrass"), 1), island=("A8CC64", "8A6644", None), cloud="FFFFFF"),
    dict(name="Cloud Valley", ground=("BCD8FA", "D0E4FC", "98BCE8"), sign="5CA8FF", slow=("B8D4F8", "Fog"), look="SmoothPlastic", peak=("C8DCF8", "FFFFFF", "SmoothPlastic"),
         small=(("pebble", ("FFFFFF", "E4EEFF")), ("flower", ("FFE45C", "FF9AC0"))), props=(redballoon, puff, column, blueballoon), sights=(big(redballoon, 3), big(blueballoon, 3)),
         block=((column, 0.8, 5.6, 5.6, 13), (puff, 0.7, 9, 5, 7)), walls=(("C4DAFA", "B4CEF6"), "FFFFFF", "EAF2FF", ("SmoothPlastic", "SmoothPlastic"), 0.9), island=("FFFFFF", "C4DAFA", "FFF4B0"), cloud="FFFFFF"),
    dict(name="City Valley", ground=("5A6070", "6C7384", "8A92A4"), sign="3A6AC8", slow=("8A7060", "Wet Cement"), look="Asphalt", peak=("5A78A8", "FFE9A8", "Concrete"),
         small=(("bit", ("FFFFFF", "FFD23A")), ("pebble", ("8A90A0", "B0B6C4"))), props=(tall, lights, wide), sights=(big(tall, 3.2), big(wide, 3.2)),
         block=((cone, 1.1, 6, 6, 9), (lights, 0.8, 3, 3, 13)), walls=(("8A6A60", "7A5C54"), "C8CCD8", "FFE9A8", ("Brick", "Concrete"), 1.1), island=("6CC46A", "8A90A0", None), cloud="F0F0F8"),
    dict(name="Pirate Valley", ground=("F2D48C", "FFE6AC", "D0AC60"), sign="2A2C38", slow=("4FC8F0", "Tide"), look="Sand", peak=("7A8A7A", "4CB24A", "Rock"),
         small=(("pebble", ("FFD23A", "E8B83A")), ("tuft", ("5CB85A", "8CB04A"))), props=(chest, cannon, barrels), sights=(big(ship, 2.8), big(chest, 4)),
         block=((barrels, 0.8, 7.6, 4, 10), (chest, 0.8, 8, 5, 8)), walls=(("8A6A48", "7C5E40"), "D8B470", "FFD23A", ("WoodPlanks", "Sand"), 1), island=("FFE6AC", "7C5E40", None), cloud="FFFFFF"),
    dict(name="Pizza Valley", ground=("F0B45A", "FFCC7C", "C8883A"), sign="E0483A", slow=("E0483A", "Ketchup"), look="SmoothPlastic", peak=("C8583A", "FFD25A", "SmoothPlastic"),
         small=(("bit", ("6ACC4A", "E8413C", "FFD25A")), ("pebble", ("E0483A", "FFF4DC"))), props=(burger, pizza, soda), sights=(big(burger, 4), big(pizza, 4)),
         block=((soda, 0.9, 6, 6, 11), (burger, 0.7, 8.6, 8.6, 8)), walls=(("D8683E", "C85A34"), "FFD25A", "FFE9A8", ("SmoothPlastic", "SmoothPlastic"), 1), island=("FFCC7C", "C85A34", None), cloud="FFF4DC"),
    dict(name="Sakura Valley", ground=("A8D48C", "C0E4A4", "80B068"), sign="E0402C", slow=("8AB8D8", "Pond"), look="Grass", peak=("8A8CB0", "FFFFFF", "Rock"),
         small=(("flower", ("FFB4D4", "FFFFFF")), ("pebble", ("FFB4D4", "FFD0E4", "B4B2C0"))), props=(sakura, lantern, torii, sakura), sights=(big(pagoda, 2.2), big(torii, 3.4)),
         block=((lantern, 0.9, 5.4, 5.4, 11), (sakura, 0.8, 4, 4, 13)), walls=(("9A98B4", "8C8AA8"), "FFC4DC", "FFE4F0", ("Slate", "Grass"), 1), island=("C0E4A4", "8C8AA8", None), cloud="FFE4F2"),
    dict(name="Robot Valley", ground=("8A98B0", "A4B2CA", "66748C"), sign="F0A83A", slow=("4FE8F0", "Coolant"), look="DiamondPlate", peak=("5A6680", "4FE8F0", "Metal"),
         small=(("bit", ("4FE8F0", "FF7A5A", "D8E0EC")), ("bit", ("66748C", "F0A83A"))), props=(robot, battery, dish), sights=(big(robot, 3.2), big(dish, 3.8)),
         block=((battery, 0.9, 5.4, 5.4, 12), (robot, 0.7, 7.6, 4, 12)), walls=(("66748C", "5A6880"), "D8E0EC", "4FE8F0", ("Metal", "Metal"), 1.1), island=("A4B2CA", "5A6880", "4FE8F0"), cloud="E4F0FF"),
    dict(name="Honey Valley", ground=("F2B83A", "FFD060", "C88C1C"), sign="5A3A14", slow=("FF9A1C", "Honey"), look="SmoothPlastic", peak=("C8841C", "FFE08A", "SmoothPlastic"),
         small=(("flower", ("FFFFFF", "FF9AC0", "FFE45C")), ("tuft", ("4CB24A", "7CC85A"))), props=(hive, comb, bee), sights=(big(hive, 3.8), big(comb, 3.6)),
         block=((hive, 0.7, 8, 8, 11), (comb, 0.7, 10, 3, 10)), walls=(("E09A1C", "D08C14"), "FFD060", "FFE9A0", ("SmoothPlastic", "SmoothPlastic"), 1), island=("7CC85A", "D08C14", "FFE08A"), cloud="FFF8E0"),
    dict(name="Magic Valley", ground=("4C6AA8", "6484C4", "344C80"), sign="6A48CC", slow=("3ADC8A", "Potion"), look="Cobblestone", peak=("4A3A8C", "FFE45C", "Slate"),
         small=(("shard", ("FFE45C", "8AF0B8", "C8A0FF")), ("flower", ("C8A0FF", "8AF0B8"))), props=(hat, potion, wand), sights=(big(wizard, 2.2), big(hat, 4)),
         block=((potion, 0.8, 7, 7, 10), (hat, 0.8, 8, 8, 10)), walls=(("5A4A9C", "4E408C"), "B8A0F0", "FFE9A8", ("Brick", "SmoothPlastic"), 1.1), island=("6484C4", "4E408C", "FFE45C"), cloud="ECE0FF"),
    dict(name="Storm Valley", ground=("5E6E80", "76889C", "44525F"), sign="F0A83A", slow=("3A5A8A", "Rain"), look="Slate", peak=("3E4A5C", "A8B8CC", "Rock"),
         small=(("tuft", ("5A8A6A", "4A7A5C")), ("pebble", ("8A98AC", "44525F"))), props=(stormcloud, rod, umbrella), sights=(big(stormcloud, 3.8), big(umbrella, 3.6)),
         block=((rod, 0.9, 5, 5, 14), (umbrella, 0.7, 4, 4, 11)), walls=(("4C5A6E", "424E60"), "8A98AC", "FFE45C", ("Slate", "Slate"), 1.2), island=("76889C", "424E60", "BFE8FF"), cloud="8A94A8"),
    dict(name="Husatron Valley", ground=("C88A4C", "E0A868", "9A6430"), sign="C8463A", slow=("7A4A26", "Sawdust"), look="WoodPlanks", peak=("8A5A30", "FFC930", "Wood"),
         small=(("pebble", ("F0D0A0", "A06A3A")), ("tuft", ("5CB85A", "FFC930"))), props=(logman, bats, drum), sights=(big(goldman, 3.2), big(logman, 4)),
         block=((logman, 0.9, 6, 6, 12), (drum, 0.8, 8.4, 8.4, 8)), walls=(("A06A3A", "8E5C30"), "FFC930", "F0D0A0", ("Wood", "WoodPlanks"), 1.2), island=("E0A868", "8E5C30", "FFD93A"), cloud="FFF0D0"),
]
