"""Blender 5.2 -b --factory-startup -P tools/author_nursery_ribs.py

Author the Briar Widow's living roots in their contact pose (+Z in Godot).
One mesh per variant, a flexible spine and a stationary root knot.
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
        # Thin curling fibres around the central wood. Use a transported
        # cross section so each rootlet can peel back over itself.
        axis = V((1, 0, 0))

        def profile(t, angle):
            nonlocal axis
            point = curve(t)
            tangent = (curve(min(1., t + .001)) - curve(max(0., t - .001))).normalized()
            across = tangent.cross(axis).normalized()
            axis = across.cross(tangent).normalized()
            radius = max(.001, radii(t))
            point += radius * (axis * cos(angle) + across * (flat * sin(angle)))
            # Roll over the outer edge of the wood before the contact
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
    phase = 2.17 * index
    hand = (-1, 1, 1)[index]
    rise = (.58, .79, .69)[index]

    def center(t):
        warp = .94 + .17 * cos(pi * t + phase) + .065 * sin(3.8 * pi * t + phase)
        return .019 + .14 * (1 - t) + rise * sin(pi * t) * warp

    def depth(t):
        return .005 + .165 * (1 - t) + .045 * sin(pi * t)**2

    def point(t, x, y):
        return V((width(t) * x, center(t) + depth(t) * y, HEEL + (TIP - HEEL) * t))

    def heartwood(t, a):
        # Both rails still touch the real rule boundary at every section.
        x = cos(a)
        vein = 5 * a + 10 * t + 1.8 * sin(9 * t + phase)
        fibre = .5 + .25 * sin(vein) + .25 * cos(2 * vein + 3 * t)
        bulge = 1. + .22 * sin(21 * t + phase) * sin(pi * t)
        y = sin(a) * (.51 + .38 * fibre) * bulge
        c = BARK.lerp(BUFF, smooth(t)) * (.44 + .56 * fibre)
        return point(t, x, y), c, 0.

    cut.loft(2 * N, 24, heartwood)
    # Different thicknesses of living wood plait over and under each other.
    # Let an occasional strand pull clear and split into seeking rootlets.
    for j in range(6):
        a = j * tau / 6 + phase
        sign = -1 if j % 3 == 1 else 1
        def line(t):
            return a + sign * hand * (4.7 * t + 1.08 * sin(6 * t + a) + .3 * cos(17 * t + phase))

        def cable(s):
            t = .071 + .91 * s
            angle = line(t)
            return point(t, .81 * cos(angle), sin(angle) * (.94 + .26 * sin(13 * t + a)))

        def girth(s):
            return (.103 + .026 * cos(a) + .016 * sin(23 * s + a)) * (1 - s**1.56) * smooth(s * 9)

        cut.strand(cable, girth, (ASH if j % 2 else BARK, SILK if j % 2 else BONE),
                   flat=.84, steps=22, sides=8)
        def grain(s):
            v = cable(s)
            angle = line(.071 + .91 * s)
            v.y += girth(s) * sin(angle) * .86
            v.x += girth(s) * cos(angle)
            return v
        cut.strand(grain, lambda s: .019 * sin(pi * s), (PLUM, ASH), steps=19, sides=4)

    for face in (-1, 1):
        def vein(s):
            t = .16 + .65 * s
            return point(t, .39 * sin(t * 13 + phase), face * (1.1 + .15 * cos(19 * t)))
        cut.strand(vein, lambda s: .023 * sin(pi * s), (SAP, ICE), tag=.75, steps=16, sides=6)

    # A few thick forks, each carrying finer, wandering search tips.
    # The heel and the striking end branch at different heights on each root.
    for j, (start, span, reach) in enumerate((
        [(.12, .26, .42), (.41, .18, .25), (.66, .27, .51)],
        [(.17, .41, .55), (.48, .29, .42), (.76, .16, .20)],
        [(.13, .16, .28), (.31, .37, .55), (.62, .26, .34)]
    )[index]):
        side = hand * (-1 if j % 2 else 1)
        angle = j * 2.7 + phase
        def fork(s):
            t = start + span * s + .048 * sin(1.8 * pi * s) + .019 * sin(9 * s + angle) * s
            v = point(t, side * (.16 + .57 * sin(5 * s + j)), .61)
            v.y += reach * (sin(.86 * pi * s) + .16 * sin(2.4 * pi * s))
            return v
        cut.strand(fork, lambda s: (.092 + .013 * sin(22 * s + angle)) * (1 - s**1.16) * smooth(s * 8),
                   (ASH, SILK), flat=.91, steps=16)
        for k in range(2):
            joint = .24 + .31 * k + .09 * cos(angle)
            def seeker(s):
                p = fork(joint)
                p.z += (.21 * k - .26) * s + .049 * sin(6 * s) - .045 * sin(pi * s + angle) * s
                p.y += (.14 + .07 * cos(angle + k)) * s + .107 * sin(pi * s) + .022 * sin(11 * s)
                p.x += side * .12 * sin((5 + k) * s)
                return p
            cut.strand(seeker, lambda s: (.045 - .01 * k) * (1 - s), (BUFF, BONE),
                       flat=.86, steps=9, sides=5)

    # Break up the smooth inner curve and blunt end with long pale fingers.
    for j in range(3):
        def finger(s):
            t = .48 + (.49 - .047 * j) * s
            angle = 10 * t + phase + 2.1 * j
            v = point(t, .78 * sin(angle), .69 * cos(angle))
            v.y += (1 - j) * sin(pi * s) * (.29 + .09 * sin(angle))
            return v
        cut.strand(finger, lambda s: (.087 + .013 * sin(13 * s)) * (1 - s**1.7) * smooth(s * 8),
                   (BUFF, SILK), flat=.86, steps=14, sides=6)

    for x, z, y in cut.vertices:
        t = (-z - HEEL) / (TIP - HEEL)
        assert -.00001 <= t <= 1.00001 and abs(x) <= width(t) + .00001, (index, x, y, z)
    obj = cut.bake("Ivory%d" % index)
    # Skin in the impact pose. The root and first knuckle share a planted
    # heel. Downstream joints rotate about the local centre of the wood.
    rig = bpy.data.armatures.new("Root%d" % index)
    arm = bpy.data.objects.new(rig.name, rig)
    bpy.context.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='EDIT')
    previous = None
    for i in range(1, N + 1):
        bone = rig.edit_bones.new("Joint%02d" % i)
        bone.head = (0., -HEEL - (TIP - HEEL) * i / N, center(i / N))
        bone.tail = bone.head + V((0., 0., .14))
        bone.parent = previous
        previous = bone
    bpy.ops.object.mode_set(mode='OBJECT')
    obj.parent = arm
    obj.modifiers.new("Flex", 'ARMATURE').object = arm
    groups = [obj.vertex_groups.new(name=b.name) for b in rig.bones]
    for v in obj.data.vertices:
        s = max(0., min(N - 1., (-v.co.y - HEEL) / (TIP - HEEL) * N - 1))
        i = min(N - 2, int(s))
        groups[i].add([v.index], 1 - (s - i), 'REPLACE')
        groups[i + 1].add([v.index], s - i, 'REPLACE')
    return arm


def calyx():
    cut = Carving()
    for i in range(9):
        angle = tau * i / 9
        height = .3 + .13 * sin(1.8 * i)
        def root(s):
            a = angle + 1.65 * s + .32 * sin(8 * s + angle)
            r = .77 - .52 * s + .045 * cos(12 * s + angle)
            return V((.30 * r * cos(a), -.07 + height * s, .19 * r * sin(a)))
        cut.strand(root, lambda s: (.071 + .013 * cos(10 * s)) * (1 - s**2),
                   (INK, ASH if i % 2 else BUFF), flat=.8, steps=11)
    return cut.bake("RootCup")


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    parts = [rib(i) for i in range(3)] + [calyx()]
    bpy.ops.export_scene.gltf(filepath=str(DEST), export_format='GLB', export_yup=True,
                              export_materials='NONE', export_vertex_color='ACTIVE',
                              export_all_vertex_colors=True, export_texcoords=True,
                              export_normals=True, export_animations=False, export_cameras=False)
    if "--" in sys.argv:
        for i, item in enumerate(parts):
            item.location.x = (i - 1) * 1.2
        bpy.ops.wm.save_as_mainfile(filepath=sys.argv[sys.argv.index("--") + 1])
