"""Blender 5.2 -b --factory-startup -P tools/author_nursery_beds.py

Author the Hollow Matriarch's low cradle plants. Local +Z faces away from
the arena centre. Optional -- path/to/study.blend saves a spaced study.
Pigment is linear RGB. Cambium UV stores tissue identity and tip influence.
"""
from math import cos, sin, tau, pi
from pathlib import Path
import sys

import bpy
from mathutils import Vector as V

sys.path.insert(0, str(Path(__file__).resolve().parent))
from author_nursery_ribs import Carving, pigment, smooth, BONE, INK, BUFF, SILK, ASH, PLUM

DEST = Path(__file__).resolve().parents[1] / "assets/enemies/hollow_matriarch/nursery_beds.glb"
DUSK, WINE, ROSE, MOSS, JADE, PALE, LIGHT = map(
    pigment, ("343245", "763f55", "d79588", "43534e", "839882", "b8d1bb", "98ebed"))
UP = V((0, 1, 0))


class Sprout(Carving):
    def loft(self, steps, sides, profile):
        start = len(self.mask)
        super().loft(steps, sides, profile)
        for i in range(start, len(self.mask)):
            # glTF reverses Blender's V. In Godot this must be 1 at the tip.
            self.mask[i] = (self.mask[i][0], 1. - ((i - start) // sides) / steps)


def ray(a):
    return V((sin(a), 0, cos(a)))


def sheath(mesh, curve, angle, width, colors, tag=0., steps=10, sides=10):
    """Fold the leaf along a pale keel and curl its margins toward the stem."""
    def leaf(t, a):
        u = cos(a)
        w = width * (.018 + sin(pi * t)**.78 * (.79 + .46 * t))
        e = ray(angle + .49 * t)
        lateral = e.cross(UP)
        tilt = (e * .85 - UP * .5).normalized()
        v = curve(t) + lateral * w * u + tilt * w * (.20 * sin(a) - .47 * u * u)
        midrib = smooth((.34 - abs(u)) / .29)
        c = colors[0].lerp(colors[1], smooth(t * 1.08))
        c = c.lerp(SILK, (.32 * midrib + .16 * u * u) * smooth(t * 2))
        return v, c * (.82 + .18 * cos(11 * u)), tag
    mesh.loft(steps, sides, leaf)


def cradle():
    mesh = Sprout()
    for j in range(7):
        a = tau * j / 7
        def root(t):
            return ray(a + 1.82 * t) * (.15 + .46 * t) + UP * (-.034 + .133 * sin(pi * t))
        mesh.strand(root, lambda t: .091 * (1 - t**2), (PLUM, BUFF), flat=.91, steps=8, sides=6)
    for j in range(9):
        a = tau * j / 9 + .17 * sin(3 * j)
        def outer(t):
            r = .19 + (.34 + .047 * cos(j * 3.5)) * t
            y = (.16 + .048 * cos(j)) * sin(t * pi * .97) + .06 * t
            return ray(a + .57 * t) * r + UP * y
        sheath(mesh, outer, a, .142, (DUSK, ROSE if j % 2 else BUFF), steps=6, sides=6)
    for j in range(7):
        a = j * tau / 7 + .23
        def inner(t):
            r = .13 + .17 * sin(pi * t) - .042 * t
            return ray(a + .51 * t) * r + UP * (.055 + t * (.39 + .05 * sin(2 * j)))
        sheath(mesh, inner, a, .142, (WINE, BONE), tag=.25, steps=8, sides=8)
    return mesh.bake("Cradle")


def pearl():
    mesh = Sprout()
    for i in range(4):
        a = i * tau / 3
        def seed(t, b):
            r = (.002 + sin(pi * t)**.74 * (1.17 - .44 * t))
            h = (.395 if i == 3 else .196) * t
            c = WINE.lerp(LIGHT, smooth(1.35 * t))
            c = c.lerp(SILK, .43 * smooth(3 * t) * max(0., cos(b * 5 + 2 * t)))
            v = ray(a) * (.0 if i == 3 else .125 + .052 * t)
            v += ray(b) * r * (.123 if i == 3 else .059)
            return v + UP * (.043 + h), c, .75
        mesh.loft(7, 10, seed)
    return mesh.bake("Pith")


def fan(pale):
    mesh = Sprout()
    for j in range(5):
        a = 2.39996 * j
        reach = .32 + .27 * sin(2 * j + .37)**2
        def frond(t):
            return ray(a + .46 * t) * reach * t**1.5 + UP * (.44 + .10 * cos(a)) * sin(t * 2.43)
        sheath(mesh, frond, a, .121, (DUSK, JADE if pale else MOSS), tag=.5, steps=5, sides=6)
    if pale:
        for j in range(2):
            a = .51 + j * pi
            def stem(t):
                return ray(a) * .24 * t**2 + UP * (.91 - j * .21) * sin(1.96 * t)
            mesh.strand(stem, lambda t: .035 - .02 * t, (DUSK, PALE), steps=6, sides=5)
            def drop(t, b):
                v = stem(1.) + ray(a) * .083 * t - UP * t * .266
                v += ray(b) * (.002 + .092 * sin(t * pi)**.81)
                return v, ROSE.lerp(SILK, smooth(t * 1.43)), 0.
            mesh.loft(5, 6, drop)
    return mesh.bake("Bells" if pale else "Underleaf")


def rim():
    mesh = Sprout()
    # Clasp the far side of the bed. The inward approach remains open.
    for j in range(4):
        def stem(t):
            a = -2.29 + t * 4.58 + .1 * cos(j)
            phase = 24 * t + j * 1.57
            radius = 1 + .073 * cos(phase) + .04 * sin(t * 15.)
            h = .12 + .09 * sin(phase) + .058 * cos(t * 25)
            return V((1.95 * radius * sin(a), h * sin(pi * t)**.55 - .023, 1.57 * radius * cos(a)))
        mesh.strand(stem, lambda t: (.115 + .034 * sin(38 * t + j)) * sin(pi * t)**.42,
                    (PLUM if j % 2 else WINE, ASH if j % 2 else BUFF), flat=.83, steps=44, sides=6)
    for j in range(11):
        a = (j - 5) * .37 + .044 * cos(j)
        axis = V((1.95 * sin(a), 0, 1.57 * cos(a)))
        height = .21 + .22 * cos(a * 2.57)**2 + .11 * cos(a)
        def spur(t):
            return axis * (1 + .14 * sin(pi * 1.4 * t)) + UP * t * height + ray(a + pi / 2) * .14 * t
        mesh.strand(spur, lambda t: .127 * (1 - t**1.68), (DUSK, BONE), flat=.88, steps=9)
        def runner(t):
            return axis * (1 + .38 * t) + UP * (.15 - .23 * t) + ray(a + pi / 2) * .14 * sin(6 * t)
        mesh.strand(runner, lambda t: .065 * (1 - t), (ASH, PLUM), steps=8, sides=5)
    return mesh.bake("Bower")


def shelter():
    # A low knot on the wild side of the playable boundary. Its long
    # roots dive into the soil at both ends rather than forming a wall.
    mesh = Sprout()
    for j in range(5):
        def tangle(t):
            x = 2.12 * (2 * t - 1)
            h = (1 - abs(2 * t - 1)**1.55)
            phase = (8 + j * 1.73) * t + 1.8 * j
            return V((x, -.32 + h * (.66 + .23 * sin(phase) + .10 * cos(19 * t - j)),
                      .31 * cos(phase) + .12 * sin(7 * t + j)))
        mesh.strand(tangle, lambda t: (.137 + .039 * cos(18 * t + j)) * (.27 + sin(pi * t)**.7),
                    (DUSK, BUFF if j % 2 else ASH), flat=.92, steps=24, sides=6)
    for j in range(7):
        a = j * 2.4
        x = (j - 3) * .41
        h = .91 + .39 * cos(a) - .19 * abs(x)
        def spine(t):
            return V((x + .25 * sin(5.5 * t + a), -.06 + h * sin(2.23 * t),
                      .08 * sin(a) - .32 * t - .13 * t**3))
        mesh.strand(spine, lambda t: (.172 + .029 * cos(13 * t + j)) * (1 - t**1.45), (INK, BUFF), flat=.87, steps=11)
        for k in range(2):
            def shoot(t):
                tip = spine(.43 + k * .17)
                return tip + V(((1 - 2 * k) * .33 * t, (.22 + .16 * cos(a)) * sin(2.75 * t), -.17 * t))
            mesh.strand(shoot, lambda t: .067 * (1 - t), (WINE, BONE), steps=6, sides=5)
        if j % 2:
            def husk(t, b):
                r = .089 * sin(pi * t)**.66 + .002
                return spine(1.) + ray(b) * r - UP * .29 * t, WINE.lerp(PALE, t), 0.
            mesh.loft(5, 6, husk)
    return mesh.bake("Shelter")


def mulch():
    mesh = Sprout()
    # A cluster of shed scales. Scatter as a single multi-mesh.
    for i in range(5):
        a = i * 2.4
        def flake(t):
            return ray(a) * (.135 + .044 * i + .24 * t) + UP * (.021 + .04 * sin(t * pi))
        sheath(mesh, flake, a, .069, (PLUM, ASH if i % 2 else ROSE), steps=3, sides=4)
    return mesh.bake("Mulch")


bpy.ops.wm.read_factory_settings(use_empty=True)
parts = [cradle(), pearl(), fan(False), fan(True), rim(), shelter(), mulch()]
bpy.ops.export_scene.gltf(filepath=str(DEST), export_format='GLB', export_yup=True,
                          export_materials='NONE', export_vertex_color='ACTIVE',
                          export_all_vertex_colors=True, export_texcoords=True,
                          export_normals=True, export_animations=False, export_cameras=False)
if "--" in sys.argv:
    for i, item in enumerate(parts):
        item.location.x = (i - 1.5) * 1.65 if i < 4 else 0
    parts[4].location.y = -3
    parts[5].location.y = 2.6
    parts[6].location.x = 4.1
    bpy.ops.wm.save_as_mainfile(filepath=sys.argv[sys.argv.index("--") + 1])
