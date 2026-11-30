"""Build the editable Roblox map model used by Rojo."""

from pathlib import Path
from xml.etree import ElementTree as ET


root = ET.Element("roblox", version="4")
next_ref = 0
materials = {
    "Plastic": 256, "SmoothPlastic": 272, "Neon": 288, "Wood": 512,
    "Concrete": 816, "Brick": 848, "Metal": 1088, "Fabric": 1312,
}


def prop(parent, kind, name, value):
    node = ET.SubElement(parent, kind, name=name)
    if isinstance(value, dict):
        for key, number in value.items():
            ET.SubElement(node, key).text = str(number)
    else:
        node.text = str(value).lower() if isinstance(value, bool) else str(value)


def item(parent, class_name, name):
    global next_ref
    next_ref += 1
    node = ET.SubElement(parent, "Item", {"class": class_name, "referent": f"RBX{next_ref}"})
    properties = ET.SubElement(node, "Properties")
    prop(properties, "string", "Name", name)
    return node, properties


def rgb(color):
    return dict(zip("RGB", (int(color[i:i + 2], 16) / 255 for i in (0, 2, 4))))


def part(parent, name, xyz, size, color, material="SmoothPlastic",
         collide=True, invisible=False, class_name="Part", face_wall=False):
    node, p = item(parent, class_name, name)
    prop(p, "Vector3", "size", dict(zip("XYZ", size)))
    transform = dict(zip("XYZ", xyz))
    transform.update({f"R{i}{j}": int(i == j) for i in range(3) for j in range(3)})
    if face_wall:
        transform.update(R00=-1, R22=-1)
    prop(p, "CoordinateFrame", "CFrame", transform)
    prop(p, "Color3", "Color", rgb(color))
    prop(p, "token", "Material", materials[material])
    prop(p, "bool", "Anchored", True)
    prop(p, "bool", "CanCollide", collide)
    prop(p, "bool", "CanQuery", collide)
    prop(p, "bool", "CanTouch", False)
    prop(p, "bool", "CastShadow", collide)
    prop(p, "float", "Transparency", int(invisible))
    for side in ("Top", "Bottom"):
        prop(p, "token", f"{side}Surface", 0)
    if class_name == "SpawnLocation":
        prop(p, "bool", "Neutral", True)
        prop(p, "int", "Duration", 0)
    return node


def sign(parent, name, xyz, size, title, background, ink="F5E6BC", face=5):
    plate = part(parent, name, xyz, (size[0], size[1], .16), background, collide=False)
    gui, g = item(plate, "SurfaceGui", "Sign")
    prop(g, "token", "Face", face)
    prop(g, "float", "LightInfluence", 0)
    prop(g, "float", "PixelsPerStud", 48)
    prop(g, "token", "SizingMode", 1)
    _, p = item(gui, "TextLabel", "Caption")
    prop(p, "UDim2", "Size", {"XS": 1, "XO": 0, "YS": 1, "YO": 0})
    prop(p, "float", "BackgroundTransparency", 1)
    prop(p, "bool", "TextScaled", True)
    prop(p, "string", "Text", title)
    prop(p, "Color3", "TextColor3", rgb(ink))
    prop(p, "token", "Font", 17)
    return plate


def light(parent, name, xyz, color, range_, brightness):
    fixture = part(parent, name, xyz, (3.6, .24, .56), color, "Neon", collide=False)
    _, p = item(fixture, "PointLight", "Glow")
    prop(p, "Color3", "Color", rgb(color))
    prop(p, "float", "Range", range_)
    prop(p, "float", "Brightness", brightness)
    prop(p, "bool", "Shadows", True)
    return fixture


map_, _ = item(root, "Model", "Prison")
shell, _ = item(map_, "Model", "Architecture")
details, _ = item(map_, "Model", "Furnishings")
wall, _ = item(map_, "Model", "Bricks")
markers, _ = item(map_, "Folder", "Markers")

# Cell and inspection hallway.
part(shell, "Cell floor", (0, -.55, 0), (32, 1.1, 23), "626963", "Concrete")
part(shell, "Hall floor", (0, -.55, -17.5), (32, 1.1, 12), "40474A", "Concrete")
part(shell, "Ceiling", (0, 13, -6), (32, 1, 35), "333C40", "Concrete")
for side in (-1, 1):
    x = side * 15.5
    part(shell, "Side concrete", (x, 6.25, -6), (1, 12.5, 35), "526869", "Concrete")
    part(details, "Blue wall band", (side * 14.95, 3, -5), (.12, .42, 32), "79AAA5", collide=False)
    part(shell, "Stone jamb", (side * 12, 6.25, 11.35), (6, 12.5, 1.25), "5C655C", "Concrete")
    part(shell, "Cell front", (side * 12.25, 6.25, -11), (5.5, 12.5, 1), "546463", "Concrete")
    part(details, "Hall pipes", (side * 13.5, 10.9, -17), (.4, .4, 12), "A3854E", "Metal", False)
part(shell, "Hall back", (0, 6.25, -23), (32, 12.5, 1), "39494C", "Concrete")
part(shell, "Wall lintel", (0, 12.25, 11.35), (18, .5, 1.25), "807C63", "Concrete")

bars, _ = item(map_, "Model", "FrontBars")
gate, _ = item(map_, "Model", "Gate")
for x in range(-9, 10):
    group = gate if abs(x) <= 2 else bars
    part(group, "Iron bar", (x, 6.25, -11), (.2, 12.5, .24), "242D31", "Metal")
for y in (2.2, 7.3, 11.9):
    for x in (-6, 6):
        part(bars, "Iron rail", (x, y, -11.05), (7, .2, .24), "838F86", "Metal")
    part(gate, "Door rail", (0, y, -11.05), (5, .23, .3), "9FA28B", "Metal")
part(gate, "Gate collider", (0, 6.25, -11), (5, 12.5, .25), "242D31", invisible=True)
for x in (-6, 6):
    part(bars, "Bar collider", (x, 6.25, -11), (7, 12.5, .25), "242D31", invisible=True)
sign(details, "Cell number", (0, 9.3, -10.74), (4.8, 1.4), "К А М Е Р А   0 7", "273337", face=2)
sign(details, "Inspection desk", (0, 7.2, -22.42), (10, 1.65), "ПОСТ  /  СЕКТОР Б", "263337", face=2)
part(details, "Patrol door", (0, 3.08, -22.41), (5.4, 6.15, .18), "34474A", "Metal", False)

# The wall is split into individually editable and destructible bricks.
brick_colors = ["A86045", "B46A4D", "AC654A", "BA7554", "99553E", "C07A55"]
for row in range(1, 7):
    for column in range(1, 10):
        part(wall, f"R{row}C{column}", ((column - 5) * 2, row * 2 - 1, 11.35),
             (1.97, 1.97, 1.25), brick_colors[(row * 17 + column * 11 + row * column) % 6], "Brick")
part(details, "Canvas rail", (0, 12.48, 10.42), (19, .17, .21), "293839", "Metal", False)
cover = sign(map_, "Cover", (0, 12.25, 10.17), (18.5, .33), "БЕЛЬЁ    /    СЕКТОР 07",
             "22625F", "FFE1A1")
light(map_, "InspectionLight", (0, 12.16, -8.4), "E1BD72", 26, 1.5)
light(details, "Cell light", (0, 12.12, .7), "FCE5AA", 31, 2.1)
light(details, "Workshop light", (-10, 10.8, 5.7), "84D7BF", 15, 1.15)
light(details, "Hall beacon", (0, 11.8, -20), "FFC36F", 18, 1.1)

# Two bunks, a workshop, and painted markings around interactive areas.
for z in (-6.4, .4):
    for x in (9.1, 13.9):
        for edge_z in (z - 2.4, z + 2.4):
            part(details, "Bunk pole", (x, 3.6, edge_z), (.23, 7.2, .23), "2B3E42", "Metal")
    for y in (1.2, 4.35):
        part(details, "Bed frame", (11.5, y, z), (5, .24, 5.05), "304247", "Metal")
        part(details, "Mattress", (11.5, y + .28, z), (4.65, .36, 4.75), "A69D7B", "Fabric")
        part(details, "Rolled blanket", (11.5, y + .58, z + 1.65), (4.5, .23, 1.1), "497774", "Fabric", False)
        part(details, "Pillow", (11.5, y + .57, z - 1.5), (2.65, .26, .9), "D0BE93", "Fabric", False)
part(details, "Workshop counter", (-10.5, 2.7, 5.6), (7.4, .34, 2.7), "88563F", "Wood")
for x in (-13.9, -7.1):
    part(details, "Counter leg", (x, 1.25, 5.6), (.28, 2.5, 2.25), "293A3A", "Metal")
sign(details, "Workshop", (-10.5, 6.1, 7), (7.3, 1.35), "МАСТЕРСКАЯ", "243F3D")
sign(details, "Crowbar", (-12.35, 3.75, 5.45), (2.8, .64), "ЛОМ", "376B60")
sign(details, "Hammer", (-8.65, 3.75, 5.45), (2.8, .64), "КУВАЛДА", "6E5437")
for x, color in ((-12.35, "909D9B"), (-8.65, "D3974E")):
    part(details, "Tool shaft", (x, 3.05, 5.6), (.18, .18, 1.35), color, "Metal", False)
    part(details, "Tool head", (x, 3.15, 6.17), (.52, .27, .3), color, "Metal", False)
part(details, "Laundry crate", (11.5, 1.28, 8), (3.3, 2.55, 2.75), "3A7771", "Metal")
sign(details, "Laundry badge", (11.5, 1.47, 6.54), (2.85, .73), "БЕЛЬЁ", "264A48")
for x in range(-8, 9, 2):
    part(details, "Wall floor markings", (x, .012, 9.31), (.95, .02, .22), "CB995A", collide=False)
part(details, "Cross aisle tape", (0, .012, -7.65), (17.8, .02, .12), "9D8B59", collide=False)
part(map_, "Cell spawn", (0, .03, -5.5), (5, .05, 3), "65736D",
     invisible=True, collide=False, class_name="SpawnLocation", face_wall=True)

# Maintenance tunnel. The right turn keeps the exit out of the cell's sightline.
part(shell, "Tunnel floor", (4, -.55, 19.5), (39.5, 1.1, 16), "3F4840", "Concrete")
part(shell, "Tunnel roof", (4, 6.84, 19.25), (39.5, .75, 16.5), "313A36", "Concrete")
part(shell, "Upper tunnel seal", (0, 9.48, 12.36), (30, 7.04, .9), "444F43", "Concrete")
part(map_, "PassageLock", (0, 3.03, 12.1), (18, 6.06, .2), "444F43", invisible=True)
part(shell, "Tunnel left", (-15.35, 4.5, 19.5), (1, 9, 16), "444F43", "Concrete")
part(shell, "Tunnel right", (23.3, 4.5, 19.5), (1, 9, 16), "444F43", "Concrete")
part(shell, "Tunnel end", (4, 4.5, 27), (39.5, 9, 1), "444F43", "Concrete")
part(shell, "Tunnel divider", (19.2, 4.5, 13.2), (9, 9, 4), "4B5547", "Concrete")
for x in (-11, -3, 5, 13, 21):
    part(details, "Escape stripe", (x, .02, 22.25), (3, .035, .12), "71AA76", "Neon", False)
for x in (-9, 6, 20):
    light(details, "Tunnel light", (x, 6.24, 22.5), "A6F6AF", 18, 1.35)
sign(details, "Exit board", (20.9, 5.95, 26.43), (4, .85), "ВЫХОД", "315D49", "B5FFD1")
part(details, "Escape door", (20.9, 2.57, 26.4), (4, 5.15, .16), "37594E", "Metal", False)
part(details, "Exit threshold", (20.9, .03, 24.52), (4, .06, 2.05), "81D49D", "Neon", False)

# The team waits here after reaching the exit, then returns for the next round.
part(shell, "Yard floor", (40, -.5, 19), (21, 1, 15), "697968", "Concrete")
part(shell, "Yard back", (40, 4.5, 26.4), (21, 9, .4), "445848", "Metal")
part(shell, "Yard front", (40, 4.5, 11.6), (21, 9, .4), "445848", "Metal")
for x in (29.65, 50.35):
    part(shell, "Yard sides", (x, 4.5, 19), (.4, 9, 15), "445848", "Metal")
sign(details, "Yard board", (40, 6, 26.1), (12, 1.65), "НА СВОБОДЕ", "305647", "C2FFD5")
light(details, "Yard light", (40, 8.2, 23.5), "BCFBB3", 19, 2.1)

for name, position in {
    "Crowbar": (-12.35, 3, 4.25), "Hammer": (-8.65, 3, 4.25),
    "Laundry": (11.5, 3.2, 8), "Exit": (20.9, 2.8, 24.5),
    "Yard": (40, 3.2, 18), "Cell": (0, 3.2, -5.5),
}.items():
    part(markers, name, position, (.15, .15, .15), "FFFFFF", collide=False, invisible=True)

destination = Path(__file__).resolve().parents[1] / "generated" / "Prison.rbxmx"
destination.parent.mkdir(exist_ok=True)
ET.indent(root)
ET.ElementTree(root).write(destination, encoding="utf-8", xml_declaration=True)
