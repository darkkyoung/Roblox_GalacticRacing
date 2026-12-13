"""Optional Blender 4.3 geometry previews, reading the exact Rojo station model.
Run from the repository root after zenith_station.py. Linux with Noto CJK:
    blender --background --python scripts/zenith_station_view.py
Light/sky, font fitting and materials approximate the game for design review.
These are not Studio screenshots. No external textures or mesh imports.
"""

import json
import math
import os

import bpy as B
import mathutils as M

if not B.app.background:
    raise RuntimeError("Run in a dedicated Blender --background process to keep the current project safe.")
with open("zenith/editor/FlightDeck.model.json", encoding="utf-8") as source:
    parts = json.load(source)["Children"]
B.ops.wm.read_factory_settings(use_empty=True)
sc = B.context.scene
sc.render.engine = "CYCLES"
sc.cycles.samples = int(os.environ.get("SAMPLES", "46"))
sc.cycles.use_denoising = False
sc.cycles.max_bounces = 3
sc.render.resolution_x = int(os.environ.get("W", "1440"))
sc.render.resolution_y = int(sc.render.resolution_x * 9 / 16)
sc.render.resolution_percentage = 100
sc.render.image_settings.file_format = "JPEG"
sc.render.image_settings.quality = 94
sc.view_settings.view_transform = "AgX"
sc.view_settings.look = "AgX - Medium High Contrast"
sc.world = B.data.worlds.new("Bluehour")
sc.world.use_nodes = True
nt = sc.world.node_tree
co = nt.nodes.new("ShaderNodeTexCoord")
sp = nt.nodes.new("ShaderNodeSeparateXYZ")
nt.links.new(co.outputs["Normal"], sp.inputs[0])
amp = nt.nodes.new("ShaderNodeMath")
amp.operation = "MULTIPLY_ADD"
amp.inputs[1].default_value = -1.25
amp.inputs[2].default_value = 0.5
nt.links.new(sp.outputs["Z"], amp.inputs[0])
ramp = nt.nodes.new("ShaderNodeValToRGB")
ramp.color_ramp.elements[0].color = (0.03, 0.061, 0.127, 1)
ramp.color_ramp.elements[1].color = (0.105, 0.31, 0.67, 1)
ramp.color_ramp.elements.new(0.5).color = (0.81, 0.915, 1, 1)
nt.links.new(amp.outputs[0], ramp.inputs[0])
nt.links.new(ramp.outputs[0], nt.nodes["Background"].inputs[0])
nt.nodes["Background"].inputs[1].default_value = 0.92
matcache = {}


def mat(c, kind="Letter", a=0):
    key = (tuple(c), kind, a)
    if key in matcache:
        return matcache[key]
    m = B.data.materials.new(kind)
    m.use_nodes = True
    n = m.node_tree.nodes["Principled BSDF"]
    col = [pow(v, 2.2) for v in c] + [1]
    n.inputs["Base Color"].default_value = col
    if kind in ("Neon", "Letter"):
        n.inputs["Emission Color"].default_value = col
        n.inputs["Emission Strength"].default_value = 3.1 if kind == "Neon" else 1.45
    if kind == "Metal":
        n.inputs["Metallic"].default_value = 0.39
        n.inputs["Roughness"].default_value = 0.43
    if kind == "Glass":
        n.inputs["Metallic"].default_value = 0.35
        n.inputs["Roughness"].default_value = 0.19
    n.inputs["Alpha"].default_value = 1 - a
    matcache[key] = m
    return m


def tr(v):
    x, y, z = v
    return (x, -z, y)


cv = M.Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
mats = {}


def shape(kind):
    if kind in mats:
        return mats[kind]
    if kind == "WedgePart":
        v = [(-1, -1, -1), (1, -1, -1), (1, -1, 1), (-1, -1, 1), (1, 1, 1), (-1, 1, 1)]
        mesh = B.data.meshes.new("wedge")
        mesh.from_pydata(v, [], [(0, 1, 2, 3), (1, 4, 2), (0, 3, 5), (4, 5, 3, 2), (0, 5, 4, 1)])
        mesh.update()
    else:
        if kind == "Cylinder":
            B.ops.mesh.primitive_cylinder_add(vertices=32)
            B.context.object.data.transform(M.Matrix.Rotation(math.pi / 2, 4, "Y"))
        elif kind == "Ball":
            B.ops.mesh.primitive_uv_sphere_add(segments=64, ring_count=48)
        else:
            B.ops.mesh.primitive_cube_add()
        mesh = B.context.object.data
        for poly in mesh.polygons:
            poly.use_smooth = kind == "Ball" or (kind == "Cylinder" and len(poly.vertices) == 4)
        B.data.objects.remove(B.context.object, do_unlink=True)
    mats[kind] = mesh
    return mesh


font = B.data.fonts.load("/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc")


def new(name, mesh):
    o = B.data.objects.new(name, mesh)
    sc.collection.objects.link(o)
    return o


for v in parts:
    p = v["Properties"]
    t = p["CFrame"]
    w, h, d = p["Size"]
    mesh = shape(p.get("Shape", v["ClassName"])).copy()
    o = new(v["Name"], mesh)
    o.data.materials.append(mat(p["Color"], p["Material"], p.get("Transparency", 0)))
    o.location = tr([t[0] - 16000, t[1], t[2]])
    ma = cv @ M.Matrix([t[3:6], t[6:9], t[9:12]])
    o.rotation_euler = ma.to_euler()
    o.scale = (w / 2, h / 2, d / 2)
    if not p.get("CastShadow", True):
        o.visible_shadow = False
    for elem in v.get("Children", []):
        if elem["ClassName"] == "PointLight":
            pr = elem["Properties"]
            li = B.data.lights.new("Gate lamp", "POINT")
            li.color = pr["Color"]
            li.energy = pr["Brightness"] * 160
            li.shadow_soft_size = 2
            ob = new("Light", li)
            ob.location = o.location + M.Vector((0, 0, 0.63))
        if elem["ClassName"] != "SurfaceGui":
            continue
        lv = elem["Children"][0]["Properties"]
        back = elem["Properties"]["Face"] == "Back"
        tx = B.data.curves.new("Display", type="FONT")
        tx.align_x = "CENTER"
        tx.align_y = "CENTER"
        tx.body = lv["Text"]
        tx.font = font
        tx.size = 1
        tx.materials.append(mat(lv["TextColor3"]))
        text = new("Display", tx)
        B.context.view_layer.update()
        tx.size = min(w * 0.91 / max(text.dimensions.x, 0.01), h * 0.68 / max(text.dimensions.y, 0.01))
        text.location = o.location + (ma @ M.Vector([0, 0, (d / 2 + 0.015) * (1 if back else -1)]))
        text.rotation_euler = (ma @ M.Matrix.Rotation(0 if back else math.pi, 3, "Y")).to_euler()
sun = B.data.lights.new("Sun", type="SUN")
sun.energy = 3.2
sun.angle = 0.15
sun.color = (1, 0.88, 0.72)
so = new("Sun", sun)
so.rotation_euler = (0.9, -0.55, 0.7)
cam = new("Camera", B.data.cameras.new("Camera"))
sc.camera = cam
sc.camera.data.clip_end = 1800
sc.use_nodes = True
tree = sc.node_tree
glare = tree.nodes.new("CompositorNodeGlare")
glare.glare_type = "FOG_GLOW"
glare.quality = "HIGH"
glare.threshold = 1.48
glare.size = 7
glare.mix = -0.66
tree.links.new(tree.nodes["Render Layers"].outputs["Image"], glare.inputs["Image"])
tree.links.new(glare.outputs[0], tree.nodes["Composite"].inputs["Image"])
cams = [
    ("Arrival", (0, 9.5, 48), (0, 9, -16), 18),
    ("Apron", (-26, 10, 32), (-5, 11, -19), 19),
    ("Bird", (115, 141, 205), (0, -9, 0), 21),
    ("Gallery", (90, 16, -11), (2, 7, -40), 24),
    ("Service", (-78, 9, -21), (-109, 5, -45), 20),
    ("South", (3, 8, 43), (0, 6, 79), 13),
    ("Upper", (-29, 20, 42), (-3, 11, -19), 23),
]
for k in os.environ.get("SHOTS", "0,2").split(","):
    name, pos, target, lens = cams[int(k)]
    cam.data.lens = lens
    cam.location = tr(pos)
    cam.rotation_euler = (M.Vector(tr(target)) - cam.location).to_track_quat("-Z", "Y").to_euler()
    sc.render.filepath = os.path.abspath("zenith/editor/" + name + ".jpg")

    B.ops.render.render(write_still=True)
