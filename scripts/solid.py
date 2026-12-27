"""Which parts of the map you can walk through. Everything else you can see is solid."""
import re

# Floating signs, plants, water, cloth, light and painted marks
SOFT = re.compile(
    r"Floating|Leaf|Leaves|Ivy|Vine|Flower$|FlowerHeart|FlowerBox|Stem$|Petal|Blade|Bush|Berry|Fruit|Mushroom|Needles|Blossom|Overhang|LilyPad|Lotus|"
    r"Firefly|Flame|Banner|Flag|Crest|Tassel|Streamer|Sail$|Cloud|Mist|Sheet|Stream$|Lip$|Pool|Pond|Veil|Rune|Crack|Scorch|"
    r"Star$|MapLine|Planet|Snowflake|Icicle|Cord$|String$|Rope$|Bubble|Chalk|Towel|Portcullis")
MOVING = {"Weights", "Zones", "Equipment", "Coach"}  # moved by scripts, or not things at all
THIN = {"BridgeRail", "BridgePost", "Rail", "FencePost", "StandRail", "StandPost", "GateBeam", "GateBeamTop", "GatePost", "Bamboo", "LanternPole", "Pole", "StandPole", "BoothPost"}


def height(p):
    turn, size = p["CFrame"]["CFrame"]["orientation"], p["Size"]
    return sum(abs(turn[1][k]) * size[k] for k in range(3))


def should_be_solid(folder, item):
    p = item.get("properties", {})
    if "Size" not in p or "CFrame" not in p or folder in MOVING or p.get("Transparency", 0) >= 0.5 or SOFT.search(item["name"]):
        return False
    if item["name"] == "Root" and folder != "SpiritTree":
        return False  # small roots, so nobody trips
    if item["name"] in THIN:
        return True
    top = p["CFrame"]["CFrame"]["position"][1] + height(p) / 2
    return sorted(p["Size"])[1] >= 0.8 and (height(p) >= 0.35 or top > 2.5)


def solidify(folder, items):
    """Makes them solid, and returns how many changed."""
    changed = 0
    for item in items:
        p = item.get("properties", {})
        if not p.get("CanCollide", True) and should_be_solid(folder, item):
            for key in ("CanCollide", "CanQuery", "CanTouch"):
                p.pop(key, None)
            changed += 1
        changed += solidify(folder, item.get("children", []))
    return changed
