"""Blender 5.2 -b --factory-startup -P tools/author_mantlefern.py -- "Mantlefern - Weeping Arch.blend" assets/enemies/mantlefern_presentation

Retopologize the study on corresponding vertices. One linked skin, no
baked time, stage, auxiliary bones or external materials. The two sides
of the crown open together but their leaf tips lag behind the bow.
"""
from pathlib import Path
import json
import struct
import sys

import bpy
import numpy as np

source, out = [Path(x).resolve() for x in sys.argv[sys.argv.index("--")+1:]]
out.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(source), load_ui=False)
scene = bpy.context.scene
parts = sorted((o for o in scene.objects if o.type == 'MESH'), key=lambda o:o.name)
samples = {1:"Basis", 23:"Brace", 29:"Reach", 51:"Screen", 75:"Buckle", 81:"Rebound", 95:"Down", 117:"Gather"}
poses = [[] for _ in samples]
indices, uv, tags, pigments = [], [], [], []
fans = 0
crown = []


def vertex(index, u, v, tissue, phase=0.):
    i = len(uv)
    for dst, key in zip(poses, blocks):
        dst.append(tuple(key[index].co))
    uv.append((u, v))
    tags.append((tissue, phase))
    pigments.append(tuple(color[index].color))
    crown.append(follows_bow)
    return i


def tube(rows, sides, rings, edges, foot=0):
    assert len(mesh.vertices) == rows*sides, (part.name, len(mesh.vertices))
    for j in range(rings+1):
        start = len(uv)
        for i in range(edges):
            v = round(j*(rows-1)/rings)*sides+round(i*sides/edges)
            vertex(v, i/edges, j/rings, .25 if foot else 0., foot/8.)
        if j:
            for i in range(edges):
                a, b = start+i, start+(i+1)%edges
                indices.extend(((a-edges, b-edges, b), (a-edges, b, a)))
        if j == 0 or j == rings:
            for i in range(1, edges-1):
                face = (start, start+i, start+i+1)
                indices.append(face if j else face[::-1])


def leaflet(offset, fine):
    # A pleated fan. Retain the three clefts, and fold each lobe over a
    # raised midrib rather than decimating the leaves as one solid mass.
    def point(r, c):
        return vertex(offset+r*35+c, c/34., (0., .19, .38, .58, .746, .849, .928, .978, 1.)[r], 1.)
    hub = point(3, 17)
    contour = [point(0, 17), point(3, 34)]
    cols = [34,31,28,26,23,19,17,15,11,8,6,3,0] if fine else [34,29,26,21,17,13,8,5,0]
    contour.extend(point(8, c) for c in cols)
    contour.append(point(3, 0))
    for a, b in zip(contour, contour[1:]+contour[:1]):
        indices.append((hub, b, a))


for part in parts:
    name = part.name
    follows_bow = name.startswith(("Fall ", "Understory ", "Leaf spine", "West ", "East "))
    if name.startswith(("Sprout ", "Maidenhair ")):
        follows_bow = 4 <= int(name.split()[-1]) <= 11
    mesh = part.data
    attr = mesh.color_attributes.get("Pigment")
    if not attr:
        continue
    color = attr.data
    if mesh.shape_keys:
        by_frame = {int(k.name.split()[0]): k.data for k in mesh.shape_keys.key_blocks}
        blocks = [by_frame[f] for f in samples]
    else:
        blocks = [mesh.vertices]*len(samples)
    if name.startswith(('Fall ', 'Understory ', 'Maidenhair ')):
        count, remainder = divmod(len(mesh.vertices), 315)
        assert remainder == 0
        fans += count
        for i in range(count):
            leaflet(i*315, name.startswith('Fall '))
    elif name.startswith('Leaf spine'):
        tube(20, 6, 5, 3)
    elif name.startswith('Sprout'):
        tube(17, 6, 4, 3)
    elif name.startswith('Root heart'):
        tube(46, 39, 7, 10)
    elif name.startswith('Rhizome'):
        tube(41, 16, 7, 4)
    elif name.startswith('Striding root'):
        tube(55, 24, 14, 6, int(name.split()[-1]))
    elif name.startswith('Ground curl'):
        tube(38, 10, 7, 3, int(name.split()[-1].split('.')[0]))
    elif name.startswith('S curve'):
        tube(57, 24, 23, 10)
    elif name.startswith('Rising spline') and int(name.split()[-1])%2:
        tube(48, 10, 15, 3)
    elif 'bending bow' in name:
        tube(39, 18, 12, 6)
    elif 'cambium 1' in name:
        tube(37, 9, 9, 3)

assert fans == 308  # 247 hanging fans and 61 sprig leaves
for f, points in zip(samples, poses):
    data = np.array(points)
    # Ground the body at the centre of the walking roots. In the held pose
    # round the drape about the 0.70 m screen, keeping both leaf layers
    # and the uncompressed volume of the trunk, neck, feet and little shoots.
    x, y, z = data.T
    x *= 1.01
    depth = .345-y
    if f in (29, 51):
        curtain = np.array(crown)
        d = depth[curtain]-.72
        held = .7+.19*np.tanh(3.5*d)
        depth[curtain] += (held-depth[curtain])*(1. if f == 51 else .42)
    depth -= .28*np.maximum(0., depth-1.)
    y[:] = -depth
    z *= 1.24
    if f == 51:
        leaves = curtain & (np.asarray(tags)[:, 0] == 1.)
        assert np.abs(x[leaves]).max() < 1.48
        assert x[leaves].min() < -1.35 and x[leaves].max() > 1.35
        # Test coverage of the projectile line, including both ends.
        nearest = [np.hypot(x[leaves]-p, depth[leaves]-.7).min() for p in np.linspace(-1.35,1.35,55)]
        print("Largest distance to a fan at screen height (plan view)", max(nearest), flush=True)
        assert max(nearest) < .11
    points[:] = data.tolist()
    assert np.isfinite(data).all()
    print(f, "bounds", data.min(axis=0).round(3), data.max(axis=0).round(3), flush=True)

mesh = bpy.data.meshes.new('WeepingArch')
mesh.from_pydata(poses[0], [], indices)
mesh.update()
assert not mesh.validate() and all(p.area>1.e-14 for p in mesh.polygons)
for name, values in (("Grain", uv), ("Tissue", tags)):
    layer = mesh.uv_layers.new(name=name)
    for loop in mesh.loops:
        layer.data[loop.index].uv = values[loop.vertex_index]
attr = mesh.color_attributes.new(name="Pigment", domain="POINT", type="FLOAT_COLOR")
attr.data.foreach_set("color", np.array(pigments, dtype='f').ravel())
for p in mesh.polygons:
    p.use_smooth = True
bpy.ops.object.select_all(action='DESELECT')
body = bpy.data.objects.new("MantlefernBody", mesh)
scene.collection.objects.link(body)
body.select_set(True)
bpy.context.view_layer.objects.active = body
for name, pts in zip(samples.values(), poses):
    block = body.shape_key_add(name=name, from_mix=False)
    block.data.foreach_set("co", np.array(pts,dtype='f').ravel())
print(fans, "leaflets", len(uv), "vertices", len(indices), "triangles", flush=True)
path = out/'weeping_arch.glb'
bpy.ops.export_scene.gltf(filepath=str(path), export_format='GLB', use_selection=True,
    export_yup=True, export_materials='NONE', export_vertex_color='ACTIVE',
    export_all_vertex_colors=True, export_animations=False, export_morph=True,
    export_morph_normal=True, export_texcoords=True, export_normals=True, export_tangents=False)
raw = path.read_bytes()
doc = json.loads(raw[20:20+struct.unpack_from('<I',raw,12)[0]])
assert len(doc['meshes']) == 1 and 'animations' not in doc and 'skins' not in doc
primitives = doc['meshes'][0]['primitives']
assert len(primitives) == 1
assert {'COLOR_0','TEXCOORD_0','TEXCOORD_1'} <= primitives[0]['attributes'].keys()
assert len(primitives[0]['targets']) == len(samples)-1
