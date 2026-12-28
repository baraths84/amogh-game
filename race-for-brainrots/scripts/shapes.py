"""The pieces every part of the map is made of, as Rojo wants them in Map.model.json."""
import math
import random

DECOR = random.Random(11)  # looks only, so changing them never moves an obstacle


def hexed(text):
    return [round(int(text[i:i + 2], 16) / 255, 4) for i in (0, 2, 4)]


def turned(x, y, z):
    x, y, z = map(math.radians, (x, y, z))
    cx, sx, cy, sy, cz, sz = math.cos(x), math.sin(x), math.cos(y), math.sin(y), math.cos(z), math.sin(z)
    rows = [[cy * cz, -cy * sz, sy], [cx * sz + sx * sy * cz, cx * cz - sx * sy * sz, -sx * cy], [sx * sz - cx * sy * cz, sx * cz + cx * sy * sz, cx * cy]]
    return [[round(v, 5) for v in row] for row in rows]


def folder(name, children, kind="Folder"):
    return {"name": name, "className": kind, "children": children}


def part(name, at, size, color, turn=(0, 0, 0), shape="Block", material="SmoothPlastic", solid=False, clear=0, shadow=None, kind="Part", children=None, studs=False):
    props = {
        "Anchored": True, "CanCollide": solid, "CanTouch": False, "CanQuery": solid,
        "CFrame": {"CFrame": {"position": [round(v, 3) for v in at], "orientation": turned(*turn)}},
        "Size": [round(max(0.05, v), 3) for v in size], "Color": hexed(color) if isinstance(color, str) else color, "Material": material,
        "TopSurface": "Studs" if studs else "Smooth", "BottomSurface": "Smooth", "CastShadow": (max(size) > 5) if shadow is None else shadow,
    }
    if clear:
        props["Transparency"] = clear
    if shape in ("Cylinder", "Ball") and kind == "Part":
        props["Shape"] = shape
    kids = list(children or [])
    if shape == "Oval":  # a ball that can be stretched
        kids.append({"name": "Mesh", "className": "SpecialMesh", "properties": {"MeshType": "Sphere"}})
    return {"name": name, "className": kind, "properties": props, "children": kids}


def post(name, x, y, z, wide, tall, color, tilt=(0, 0), **more):
    """A round pillar standing on y."""
    return part(name, (x, y + tall / 2, z), (tall, wide, wide), color, (tilt[0], 0, 90 + tilt[1]), "Cylinder", **more)


def oval(name, x, y, z, w, h, d, color, turn=(0, 0, 0), **more):
    return part(name, (x, y, z), (w, h, d), color, turn, "Oval", **more)


def text_face(words, face, color="FFFFFF", scale=30, height=1.0, name="Sign"):
    """Words painted on one side of a part."""
    stroke = {"name": "Line", "className": "UIStroke", "properties": {"Thickness": 5, "Color": [0.05, 0.04, 0.08]}}
    label = {"name": "Words", "className": "TextLabel", "properties": {
        "Size": {"UDim2": [[1, 0], [height, 0]]}, "BackgroundTransparency": 1, "Text": words, "TextScaled": True, "TextColor3": hexed(color),
        "FontFace": {"Font": {"family": "rbxasset://fonts/families/FredokaOne.json", "weight": "Regular", "style": "Normal"}}}, "children": [stroke]}
    return {"name": name, "className": "SurfaceGui", "properties": {"Face": face, "SizingMode": "PixelsPerStud", "PixelsPerStud": scale, "LightInfluence": 0}, "children": [label]}
