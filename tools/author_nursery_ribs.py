"""Blender 5.2 -b --factory-startup -P tools/author_nursery_ribs.py

Author the Briar Widow's hooked ribs in their contact pose (+Z in Godot).
One mesh per variant, a stationary calyx at the hinge, no physics or transforms.
Pass -- path/to/study.blend to also keep an editable study outside the game.
"""
from math import cos, pi, sin, tau
from pathlib import Path
import re
import sys

import bpy
from mathutils import Vector as V

ROOT = Path(__file__).resolve().parents[1]
RULES = (ROOT / "matriarch_moves.gd").read_text(encoding="utf8")
DEST = ROOT / "assets/enemies/hollow_matriarch/nursery_ribs.glb"


def number(name):
    return float(re.search(r"^const " + name + r":=([\d.]+)", RULES, re.M)[1])


N = int(number("SECTIONS"))
HEEL = -number("RIB_THICKNESS") / 2
TIP = number("RIB_WIDTH")
BASE = number("BASE_HALF")
END = number("TIP_HALF")
bpy.ops.wm.read_factory_settings(use_empty=True)


def clamp(x):
    return max(0., min(1., x))


def smooth(t):
    t = clamp(t)
    return t * t * (3 - 2 * t)


def width(t):
    s = min(t * N, N - 1)
    i = int(s)
    return BASE + (END - BASE) * (i * i + (t * N - i) * (2 * i + 1)) / (N * N)


def pigment(code):
    return V([((int(code[i:i+2], 16) / 255. + .055) / 1.055)**2.4 for i in (0, 2, 4)])


INK, PLUM, BARK, ASH, BUFF, BONE, SILK = map(
    pigment, ("201623", "492739", "714039", "a66d54", "c99671", "ead1af", "fff0cc"))
ICE, SAP = pigment("bceeff"), pigment("2584a3")


class Carving:
    def __init__(self, rib=False):
        self.rib = rib
        self.vertices, self.faces, self.colors, self.mask = [], [], [], []

    def loft(self, steps, sides, profile):
        start = len(self.vertices)
        for j in range(steps + 1):
            for k in range(sides):
                p, c, tag = profile(j / steps, tau * k / sides)
                self.vertices.append((p.x, -p.z, p.y))
                self.colors.append((*c, 1.))
                self.mask.append((tag, p.z))
                if j:
                    a = start + sides * (j - 1) + k
                    b = start + sides * (j - 1) + (k + 1) % sides
                    self.faces.append((a, b, b + sides, a + sides))
        end = start + sides * steps
        self.faces.append(tuple(reversed(range(start, start + sides))))
        self.faces.append(tuple(range(end, end + sides)))

    def strand(self, curve, radii, colors, flat=.6, tag=0., steps=10, sides=7):
        # Thin curling sheaths around the central wood. Use a transported
        # cross section so each tapered splinter can peel back over itself.
        axis = V((1, 0, 0))

        def profile(t, angle):
            nonlocal axis
            point = curve(t)
            tangent = (curve(min(1., t + .001)) - curve(max(0., t - .001))).normalized()
            across = tangent.cross(axis).normalized()
            axis = across.cross(tangent).normalized()
            radius = max(.001, radii(t))
            point += radius * (axis * cos(angle) + across * (flat * sin(angle)))
            # Roll over the outer edge of the plate before the contact
            # rail. The rail itself is part of the unmodified main loft.
            if self.rib:
                limit = width((point.z - HEEL) / (TIP - HEEL))
                excess = abs(point.x) / limit - .78
                if excess > 0:
                    point.x = (1 if point.x > 0 else -1) * limit * (.78 + .21 * excess / (.21 + excess))
            shade = .85 + .14 * cos(3 * angle + t * 2.)
            return point, colors[0].lerp(colors[1], smooth(t * 1.13)) * shade, tag

        self.loft(steps, sides, profile)

    def bake(self, name):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(self.vertices, [], self.faces)
        assert not mesh.validate()
        paint = mesh.color_attributes.new(name="Pigment", type="FLOAT_COLOR", domain="POINT")
        for v, c in zip(paint.data, self.colors):
            v.color = c
        uv = mesh.uv_layers.new(name="Cambium")
        for face in mesh.polygons:
            face.use_smooth = len(face.vertices) == 4
            for i in face.loop_indices:
                uv.data[i].uv = self.mask[mesh.loops[i].vertex_index]
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(obj)
        mesh.calc_loop_triangles()
        print(name, len(mesh.loop_triangles), "triangles")
        return obj


def rib(index):
    cut = Carving(rib=True)
    phase = 1.9 * index
    hand = (-1, 1, 1)[index]
    rise = (.65, .82, .74)[index]

    def center(t):
        return .019 + .14 * (1 - t) + rise * sin(pi * t) * (.77 + .47 * t + .15 * hand * cos(pi * t + phase))

    def depth(t):
        return .016 + .16 * (1 - t) + .075 * sin(pi * t)**2

    def bias(t):
        return .33 * sin(5 * t + phase) * sin(pi * t)

    def point(t, x, y):
        return V((width(t) * x, center(t) + depth(t) * y, HEEL + (TIP - HEEL) * t))

    def heartwood(t, a):
        # Both side rails touch the real rule boundary at every section.
        x = cos(a)
        d = x - bias(t)
        split = smooth((.56 - abs(d)) / .36) * sin(pi * t)
        flute = cos(16 * d + 3 * t + phase)
        y = sin(a) * (.95 - .31 * split + .05 * flute)
        c = PLUM.lerp(BONE, smooth((t + .04) * 1.18))
        c = c.lerp(INK, .93 * split) * (.76 + .12 * flute + .12 * abs(x))
        return point(t, x, y), c, 0.

    cut.loft(2 * N, 24, heartwood)
    for face in [-1, 1]:
        # Both banks are visible from above. Carry the recessed blue sap
        # between overlapping pale shanks on the inner and outer faces.
        for side in [-1, 1]:
            span = .865 + .088 * hand * side * face
            def plate(s):
                t = .032 + span * s
                offset = side * (.59 - .32 * s + .09 * sin(pi * s))
                return point(t, bias(t) + offset, face * (.71 + .35 * sin(pi * s)))
            cut.strand(plate, lambda s: (.038 + .079 * sin(pi * s)**.65) * (1 - s**3),
                       (ASH, SILK), flat=.62, steps=17, sides=9)

        # Dark crescent-shaped splits along the outside of each pale sheath.
        for side in [-1, 1]:
            def groove(s):
                t = .32 + s * .47
                return point(t, side * (.87 + .08 * sin(s * pi)), face * (.36 + .13 * cos(s * pi)))
            cut.strand(groove, lambda s: .018 * sin(pi * s), (INK, BARK), steps=9, sides=5)

        def kernel(s):
            t = .24 + s * .51
            return point(t, bias(t), face * 1.0)
        cut.strand(kernel, lambda s: .053 * sin(pi * s)**1.2, (SAP, ICE),
                   tag=.75, steps=12)

        for j in range(3):
            side = hand * (-1 if j % 2 == 0 else 1) * face
            start = .035 + j * .12 + .023 * sin(phase + j)
            def husk(s):
                t = start + (.32 - .05 * j) * s
                x = side * (.16 + .64 * s) + bias(t) * .3
                return point(t, x, face * (.71 + .48 * sin(s * pi) + .29 * s))
            cut.strand(husk, lambda s: (.075 + .056 * sin(pi * s)) * (1 - s**1.6),
                       (PLUM, BUFF if j < 2 else BONE), steps=9)

    # Short backward-facing barbs break the silhouette. Keep the full
    # projection, including every barb, within the same contact envelope.
    for j in range(3):
        t = .44 + .136 * j + .047 * sin(phase)
        side = hand * (-1 if j % 2 == 0 else 1)
        def thorn(s):
            p = point(t + .057 * s - .171 * s * s, bias(t) + side * (.35 + .26 * s), .77)
            p.y += (.39 - .055 * j) * s
            return p
        cut.strand(thorn, lambda s: .077 * (1 - s**1.4), (BARK, SILK), flat=.88, steps=7)
    for x, z, y in cut.vertices:
        t = (-z - HEEL) / (TIP - HEEL)
        assert -.00001 <= t <= 1.00001 and abs(x) <= width(t) + .00001, (index, x, y, z)
    return cut.bake("Ivory%d" % index)


def calyx():
    cut = Carving()
    for i in range(9):
        angle = tau * i / 9
        height = .31 + .115 * cos(3.7 * i)
        def root(s):
            a = angle + .92 * s
            r = .78 - .58 * s**1.55
            return V((.32 * r * cos(a), -.08 + height * s, .2 * r * sin(a)))
        cut.strand(root, lambda s: .085 * (1 - s**2), (INK, ASH if i % 2 else BUFF),
                   flat=.77, steps=8)
    return cut.bake("RootCup")


parts = [rib(i) for i in range(3)] + [calyx()]
bpy.ops.export_scene.gltf(filepath=str(DEST), export_format='GLB', export_yup=True,
                          export_materials='NONE', export_vertex_color='ACTIVE',
                          export_all_vertex_colors=True, export_texcoords=True,
                          export_normals=True, export_animations=False, export_cameras=False)
if "--" in sys.argv:
    for i, item in enumerate(parts):
        item.location.x = (i - 1) * 1.2
    bpy.ops.wm.save_as_mainfile(filepath=sys.argv[sys.argv.index("--") + 1])
