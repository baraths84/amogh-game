"""Gives every part of the map a real surface: grass, rock, bark, planks, brick,
plaster, clay tiles, cloth. Parts that were built with a material keep it, unless
there's a better one now. The rest get theirs from what they're called."""
import math
import re

# First match wins. Names are the ones in build_map.py, landmarks.py, build_under.py and under_lands.py.
BY_NAME = [(re.compile(pattern), material) for pattern, material in (
    (r"^(GreatRoot|RootTail|HangingTrunk|PadStem|SeedVine|SeedCage|Torii.*|OldBlade|MapTable|LanternBar|Vertebra.*Wood)$", "Wood"),
    (r"^(HouseBase|DojoStep|ClimbStone|ClimbTop|Summit|SummitTop|LanternStep|LanternFoot|Lantern\d|IsleFloor|BeaconFoot|BeaconBowl|DojoPillarFoot|DojoRubble|HangingStone|Gate(Wing|Pillar|Top.*|Crown))$", "Slate"),
    (r"^(Hanging|ThornRock|Spire|Shore)$", "Rock"),
    (r"^(ChainLink|Cage.*)$", "CorrodedMetal"),
    (r"^(IsleTop|HungGrass)$", "Ground"),
    (r"^(GateDoor|GateSeal|GateChain|DiveBell.*|Bell(Cap|Lip|Top)|OldBlade)$", "CorrodedMetal"),
    (r"^(DojoRing.*|PadRim|Snout.*|Jaw|Vertebra.*|EyeHole)$", "Limestone"),
    (r"^(Pad|PadVein)$", "LeafyGrass"),
    (r"^(DojoBack|DojoScreen)$", "Plaster"),
    (r"^(DojoPillar|HouseDoor|DriftBase|LanternTray|ChestBox)$", "WoodPlanks"),
    (r"^(HouseRidge|RoofPiece.*)$", "ClayRoofTiles"),
    (r"^(Tent|TornFlag|Washing|Map)$", "Fabric"),
    (r"^(Cloud|Mist|Water|Deep|Sheet|Pool$|PoolWater|Strand|Glow|Flame|.*Flame$|.*Eye.*|Coin|Pearl|Rune.*|.*Rune|Star.*|MarkStar|MapStar|SunRay|Portal|Planet.*|MarkPlanet|Phase.*|PoolMoon|MarkMoon|Egg.*|SkyRing\d|Berry|Fruit|Flower.*|Lotus|Snowflake.*|TargetRing|RingCircle.*|CourtCircle.*|Line|LaneArrow|StartLine|CourtMark|TeamMark|TeamPad.*|RangeDot|Chalk.*|Dumpling|Tea.*|Cup|Bowl|Plate|Kettle.*|Bell\d+|Blossom\d+|Cooler.*|MedicineBall|Bag\d|Head|Robe|Scale|Spot|Ember)$", None),
    (r"^(Leaves.*|Bush|.*Bush|Ivy|Vine|BambooLeaves|Needles|TreeCrown|PlanterBush|.*Leaf|.*Leaves)$", "LeafyGrass"),
    (r"^(Grass|.*Grass|HillTop|Overhang|IsleTop|Moss.*|.*Moss)$", "Grass"),
    (r"^(Soil|FlowerBed|Bank)$", "Ground"),
    (r"^(Rock.*|DriftRock|FloatingRock.*|BladeRock|ArchRock|Rubble|Stone|StoneTip|Fang.*|Claw|Isle|Hung|Spire|Spike.*|FarRock|.*Rock|Cliff.*|CoverSpike|MarkCrater|Slab|StandingStone)$", "Rock"),
    (r"^(Basalt|Scorch|Coal|Crack|MarkAnvil.*|Anvil.*|MarkStack.*)$", "Basalt"),
    (r"^(Slope|Path|SteppingStone|PlazaStone|Paving|ShrineStone|RingStone|FireStone)$", "Cobblestone"),
    (r"^(Trunk|Bough|Branch|Root|SpiritTrunk|NestTwig|Stem|Bamboo|FireLog|AnvilStump|MushroomStem|BarkMark|Reed|PoolReed|Hang.*Root|RootHang)$", "Wood"),
    (r"^(RoofTiles|RoofTile|Roof|PagodaRoof|FloatingRoof|ShrineRoof|LanternRoof|MillRoof|RoofEave|RoofCorner|TempleRoof|TowerTop|BoothRoof|RoofFan|FloatingRidge|Ridge|FloatingCap|StandRoof|.*Eave|.*Roof|MarkDome)$", "ClayRoofTiles"),
    (r"^(Deck|Bridge|BridgeUnder|Stair|StairTread|TreeStep|HalfWay|Lookout|Booth|BoothBack|Counter.*|Crate|Pier|Floating(Board|Rail|Tip|Post)|Door|MillDoor|LockerDoor|Bench.*|Shelf.*|Desk.*|SignBoard|FloatingBoard|Barrel|Stand|TargetBoard|DojoFloor|Floor|Plank.*|.*Plank|Step|Lid|Chest|Chest(Lid|Band)|.*Deck|Boat.*|Hull|ShrineFloor|MarkDoor)$", "WoodPlanks"),
    (r"^(.*Rail|.*Post|.*Beam|.*Pole|Beam|Pole|Post|Rib|Truss|SignTrim|BoardTrim|PagodaRoom|.*Frame.*|Legs|.*Leg|Rack.*|SailArm|SailLath|Shutter|.*Brace|KiteSpar|Hammer.*|Mullion|Gable|MarkBack.*|MarkSwing.*|MarkRung|MarkLadder|MarkSpine|MarkPier|MarkArm.*|MarkSeat|MarkRoom.*|MarkPost|Sandal|OarHandle|Mast|Strut|.*Sill|Foundation)$", "Wood"),
    (r"^(CourtWall|Wall.*|House|MillWall|Mill|Front(High|Low)|Tower|TowerRoom|GateTower|ArenaTower|RuinWall|Temple.*|Quoin|Chimney.*|Side(Bar|Frame)|MarkHall|MarkDrum|MarkWall|.*Wall|HouseBody)$", "Plaster"),
    (r"^(Buttress|WallPier|GatePier|ArenaPier|RuinPier|RuinArch|RuinCap|GateArch|GateCap.*|Cornice|Battlement|Forge.*|Furnace.*|Broken.*|Well.*|Lip|Skirting|WallTop|CourtEdge)$", "Brick"),
    (r"^(Plaza.*|Arena|ArenaTile|ArenaFloor|ArenaRing|CourtFloor|RingFloor|Lane|Middle|Inner|Ground|PagodaBase|RingUnder|RingFoot|PondEdge|PoolFloor|MarkBase|MarkStep|Base|Cover|CoverFoot|CoverCap|MarkCover|DeckRim|SeatRim|Seat|GuardFloor|HeartFloor|.*Paving|.*Floor|Disc)$", "Slate"),
    (r"^(Pillar.*|Plinth.*|Pedestal.*|Gargoyle.*|Obelisk.*|Stone.*|ShellBase|Skull.*|.*Skull|ShellRib|Bone.*|.*Bone|Rib.*|Mark(Body|Head|Mane|Jaw|Neck|Snout|Horn|LionHead|Tooth|Brow|Nose|LionNose|Whisker|Fin|Mouth.*|Feather|Pillar.*|Band|Block)|Column.*|.*Column.*|Statue.*|GatePost|ArchStep|RingPost|RingCap|Kerb|BridgeKerb|GateFoot|Shrine.*)$", "Limestone"),
    (r"^(Awning.*|Banner.*|Flag.*|.*Cloth|.*Cushion|Cushion.*|Rug.*|Carpet|Hammock|Blanket|Sail.*|Pillow|CampMat|CampBlanket|.*Mat|.*Banner|Towel|MarkHammerWrap|BladeWrap|Kite.*|Runner|Heart|Curtain|PaperCharm|PaperStreamer)$", "Fabric"),
    (r"^(.*Band|Duct.*|TankLid|WaterTank|Rod.*|Locker.*|Dumbbell|.*Steel|Blade.*|Chain.*|MarkChain|Portcullis|RoofUnit|RoofVent|Plate.*|Rig.*|MarkHammer.*|MarkScope.*|Hood|Crest|Spike|FenceSpike|WindowBar|GateSlit)$", "Metal"),
    (r"^(Coral.*|Shell.*|Mushroom.*)$", "Sandstone"),
    (r"^(Book|MarkPages|MarkFlying.*|OpenPage|Scroll\d|DeskBook|MarkBookmark|MapLine)$", "Leather"),
    (r"^(Snow|.*Snow)$", "Snow"),
    (r"^(TreasureSand|.*Sand)$", "Sand"),
)]
# Older materials that have a better one now
BETTER = {"Slate": None, "Concrete": "Plaster", "Marble": "Marble", "DiamondPlate": "Metal", "Rubber": "Rubber"}
COLORFUL = {"Fabric", "Leather", "Neon", "Glass", "ForceField", "SmoothPlastic", "CrackedLava", "Ice"}
# How strongly the paint is worn off each surface, and how much darker it gets
WEAR = {"Grass": (0.3, 0.8), "LeafyGrass": (0.16, 0.92), "Rock": (0.45, 0.96), "Ground": (0.35, 0.88), "Wood": (0.22, 0.95), "WoodPlanks": (0.24, 1),
        "ClayRoofTiles": (0.22, 0.95), "Plaster": (0.3, 1), "Slate": (0.35, 1), "Cobblestone": (0.4, 1), "Brick": (0.3, 0.98), "Limestone": (0.35, 1),
        "Basalt": (0.3, 1), "Sandstone": (0.18, 1), "Metal": (0.3, 0.95), "Marble": (0.25, 1), "Snow": (0.2, 1), "Sand": (0.2, 1)}
GREEN = (0.36, 0.45, 0.22)


def material_for(name, now):
    if now not in ("SmoothPlastic", "Slate"):
        return BETTER.get(now) or now
    for pattern, material in BY_NAME:
        if pattern.match(name):
            return material or ("SmoothPlastic" if now == "SmoothPlastic" else now)
    return now


def natural(color, material, mix):
    wear, dark = WEAR.get(material, (0, 1))
    grey = sum(c * k for c, k in zip(color, (0.3, 0.55, 0.15)))
    out = [(c + (grey - c) * wear) * dark * (1 + mix * 0.16) for c in color]
    if material == "Grass" and color[1] >= max(color[0], color[2]) and color[1] > 0.5:
        out = [c * 0.35 + g * 0.65 * (1 + mix * 0.12) for c, g in zip(out, GREEN)]
    return [round(min(1, max(0, c)), 4) for c in out]


def soft_cloud(item):
    """Swaps a round puff for a soft one: a picture of smoke that always faces you."""
    props = item["properties"]
    wide, tall = props["Size"][0] * 1.7, props["Size"][1] * 2.2
    grey = sum(props["Color"]) / 3
    tint = [round(grey + (c - grey) * 0.75, 4) for c in props["Color"]]
    picture = {"name": "Puff", "className": "ImageLabel", "properties": {
        "BackgroundTransparency": 1, "Size": {"UDim2": [[1, 0], [1, 0]]}, "Image": "rbxasset://textures/particles/smoke_main.dds",
        "ImageColor3": tint, "ImageTransparency": 0.3}}
    props.update(Size=[1, 1, 1], Transparency=1, Material="SmoothPlastic", CanCollide=False, CanQuery=False, CanTouch=False, CastShadow=False)
    item["children"] = [{"name": "Soft", "className": "BillboardGui", "properties": {
        "Size": {"UDim2": [[round(wide, 1), 0], [round(tall, 1), 0]]}, "LightInfluence": 0, "ClipsDescendants": False}, "children": [picture]}]


def real(items):
    puffs = [item for item in items if item.get("name") == "Cloud"]
    for n, item in enumerate(puffs):
        if n % 8 in (1, 3, 5):  # soft ones overlap, so fewer will do
            items.remove(item)
        else:
            soft_cloud(item)
    for item in items:
        props = item.get("properties", {})
        if "CFrame" in props and "Material" in props and props.get("Transparency") != 1:
            now = material_for(item.get("name", ""), props["Material"])
            props["Material"] = now
            props.pop("MaterialVariant", None)
            if now not in COLORFUL:
                x, y, z = props["CFrame"]["CFrame"]["position"]
                mix = math.sin(x * 12.9 + y * 4.1 + z * 78.2) * 43758.5
                mix = mix - math.floor(mix) - 0.5 if max(props["Size"]) < 30 else 0  # big floors keep one color, so seams don't show
                props["Color"] = natural(props["Color"], now, mix)
        real(item.get("children", []))
