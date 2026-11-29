"""Build the low-poly nature kit (trees, bush, flower, grass, rock) and export it for Godot.

Run headless:
  blender --background --factory-startup --python tools/blender/make_nature.py

Writes art/nature/nature.blend (source) and game/assets/nature/nature.glb (runtime).
Colours live in a per-corner colour attribute "Col". Pure white parts (flower petals) are tinted
per instance in the game; everything else keeps its authored colour.
"""
import math
import pathlib
import random

import bmesh
import bpy
from mathutils import Matrix, Vector

ROOT = pathlib.Path(__file__).resolve().parents[2]
BLEND_OUT = ROOT / "art" / "nature" / "nature.blend"
GLB_OUT = ROOT / "game" / "assets" / "nature" / "nature.glb"

rng = random.Random(7)


def srgb(hex_str, a=0.0):
    h = hex_str.lstrip("#")
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    lin = [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c]
    return (*lin, a)


class Part:
    """Collects faces created by one bmesh op so they can be coloured together."""

    def __init__(self, bm):
        self.bm = bm
        self.before = set(bm.faces)

    def faces(self):
        return [f for f in self.bm.faces if f not in self.before]


def paint(bm, faces, base, top=None, jitter=0.06, z0=0.0, z1=1.0, alpha=0.0):
    layer = bm.loops.layers.float_color.get("Col") or bm.loops.layers.float_color.new("Col")
    lo = Vector(base[:3])
    hi = Vector((top or base)[:3])
    for f in faces:
        k = 1 + rng.uniform(-jitter, jitter)
        for loop in f.loops:
            t = 0.0 if z1 == z0 else max(0.0, min(1.0, (loop.vert.co.z - z0) / (z1 - z0)))
            c = lo.lerp(hi, t) * k
            loop[layer] = (c.x, c.y, c.z, alpha)


def lumpy(bm, faces, amount):
    verts = {v for f in faces for v in f.verts}
    for v in verts:
        v.co += Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))) * amount


def cone(bm, r1, r2, depth, z, segments=7):
    p = Part(bm)
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segments,
                          radius1=r1, radius2=r2, depth=depth,
                          matrix=Matrix.Translation((0, 0, z + depth / 2)))
    return p.faces()


def ico(bm, r, at, subdiv=1):
    p = Part(bm)
    bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=r, matrix=Matrix.Translation(at))
    return p.faces()


def finish(name, bm):
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    for poly in mesh.polygons:
        poly.use_smooth = False
    attr = mesh.color_attributes.get("Col")
    if attr is not None:
        mesh.color_attributes.active_color = attr
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    return obj


BARK = srgb("#6b4a33")


def pine():
    bm = bmesh.new()
    paint(bm, cone(bm, .32, .22, 2.2, 0, 6), BARK)
    tiers = [(2.6, 3.4, 1.4), (2.0, 3.0, 3.6), (1.35, 2.6, 5.6), (.7, 2.0, 7.4)]
    for r, h, z in tiers:
        faces = cone(bm, r, 0.05, h, z, 8)
        lumpy(bm, faces, .12)
        paint(bm, faces, srgb("#2f5a3a"), srgb("#5b8a4f"), .08, z, z + h)
    return finish("Pine", bm)


def broadleaf():
    bm = bmesh.new()
    paint(bm, cone(bm, .34, .2, 3.2, 0, 6), BARK)
    for at, r in [((0, 0, 4.6), 2.3), ((1.1, .4, 4.0), 1.6), ((-.9, -.6, 4.2), 1.7), ((.2, -.2, 5.9), 1.5)]:
        faces = ico(bm, r, at)
        lumpy(bm, faces, .22)
        paint(bm, faces, srgb("#4f7d3a"), srgb("#a2c25f"), .1, at[2] - r, at[2] + r)
    return finish("Broadleaf", bm)


def bush():
    bm = bmesh.new()
    for at, r in [((0, 0, .55), .8), ((.6, .2, .45), .6), ((-.5, -.3, .4), .55)]:
        faces = ico(bm, r, at)
        lumpy(bm, faces, .08)
        paint(bm, faces, srgb("#3e6b34"), srgb("#86ad55"), .1, 0, 1.3)
    return finish("Bush", bm)


def grass():
    bm = bmesh.new()
    layer_faces = []
    for i in range(7):
        a = i / 7 * math.tau + rng.uniform(-.3, .3)
        lean = Vector((math.cos(a), math.sin(a), 0)) * rng.uniform(.12, .3)
        base = Vector((math.cos(a), math.sin(a), 0)) * .06
        h = rng.uniform(.35, .6)
        w = Vector((-math.sin(a), math.cos(a), 0)) * .035
        v = [bm.verts.new(base - w), bm.verts.new(base + w), bm.verts.new(base + lean + Vector((0, 0, h)))]
        layer_faces.append(bm.faces.new(v))
    paint(bm, layer_faces, srgb("#5d8a3c"), srgb("#b5d37a"), .08, 0, .6)
    return finish("Grass", bm)


def flower():
    bm = bmesh.new()
    stem = cone(bm, .025, .02, .32, 0, 4)
    paint(bm, stem, srgb("#4f7d36"))
    petals = []
    for i in range(5):
        a = i / 5 * math.tau
        c = Vector((0, 0, .34))
        p1 = c + Vector((math.cos(a - .45), math.sin(a - .45), .02)) * .11
        p2 = c + Vector((math.cos(a), math.sin(a), .04)) * .17
        p3 = c + Vector((math.cos(a + .45), math.sin(a + .45), .02)) * .11
        petals.append(bm.faces.new([bm.verts.new(c), bm.verts.new(p1), bm.verts.new(p2), bm.verts.new(p3)]))
    paint(bm, petals, srgb("#ffffff"), jitter=.03, alpha=1.0)
    centre = ico(bm, .04, (0, 0, .37), 0)
    paint(bm, centre, srgb("#f2c14e"))
    return finish("Flower", bm)


def rock():
    bm = bmesh.new()
    faces = ico(bm, 1.0, (0, 0, .35), 1)
    lumpy(bm, faces, .18)
    for v in {v for f in faces for v in f.verts}:
        v.co.z *= .6
    paint(bm, faces, srgb("#7d7a72"), srgb("#a8a49a"), .12, -.3, .9)
    return finish("Rock", bm)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objs = [pine(), broadleaf(), bush(), grass(), flower(), rock()]
    for i, obj in enumerate(objs):
        obj.location.x = i * 8.0  # spread out so the .blend is readable; Godot uses mesh data only
    BLEND_OUT.parent.mkdir(parents=True, exist_ok=True)
    GLB_OUT.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(BLEND_OUT))
    opts = dict(filepath=str(GLB_OUT), export_format="GLB", export_apply=True, export_yup=True)
    try:
        bpy.ops.export_scene.gltf(**opts, export_vertex_color="ACTIVE")
    except TypeError:
        bpy.ops.export_scene.gltf(**opts, export_colors=True)
    print("nature kit:", [o.name for o in objs], "->", GLB_OUT)


main()
