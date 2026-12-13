"""Blender 5.2 -b --factory-startup -P tools/author_coilpod.py -- "Coilpod - Ivory Rift.blend" assets/enemies/coilpod_presentation

Use the Extended Lash study. Sample the same longitudinal rings on every
pose so the plates stay articulated and the active whip retains its curl.
One pigmented mesh. No studio, collision, animation clock or texture atlas.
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

parts = sorted((o for o in bpy.data.collections['C     •     Ivory Rift'].all_objects
                if o.type == 'MESH'), key=lambda o: o.name)
samples = {1:'Basis', 30:'Split', 37:'UpperCoil', 41:'UpperLead', 42:'UpperHit',
           44:'UpperCross', 48:'UpperReturn', 55:'Exposed', 99:'MiddleCoil',
           103:'MiddleLead', 104:'MiddleHit', 106:'MiddleCross', 110:'MiddleReturn'}
poses = [[] for _ in samples]
indices, uv, tags, pigments = [], [], [], []
# Surface tags for the single Ivory Rift shader.
ROOT, HUSK, IVORY, RIM, SEED, UPPER, MIDDLE, LOWER = range(8)
scale = .65
radius = 2.4
half_span = 1.35/2


def surface(obj, tag, rows, cols, rings, sides, offset=0, tube=False, foot=0, flip=False):
    colors = np.empty(len(obj.data.vertices)*4, 'f')
    obj.data.color_attributes['Pigment'].data.foreach_get('color', colors)
    colors = colors.reshape(-1, 4)
    which = []
    prev = []
    for r in rings:
        pole = tag == IVORY and r in (0, rows-1)
        row = []
        for c in sides:
            if not row or not pole:
                v = offset+r*cols+(cols//2 if pole else c)
                row.append(len(uv))
                which.append(v)
                pigments.append(colors[v])
                uv.append((.5 if pole else c/(cols-1), r/(rows-1)))
                tags.append(((tag+.5)/8, foot/8))
            else:
                row.append(row[0])
        if prev:
            for i in range(0 if tube else 1, len(row)):
                a, b, c, d = prev[i-1], prev[i], row[i], row[i-1]
                for tri in [(a,b,c), (a,c,d)]:
                    if len(set(tri)) == 3:
                        indices.append(tri[::-1] if flip else tri)
        prev = row
    groups.setdefault(obj, []).append((which, tag))


def steps(last, count):
    return np.linspace(0, last, count).round().astype(int)


groups = {}
for part in parts:
    n = part.name
    left = part.users_collection[0].name.startswith("04")
    if 'Ivory shingle' in n:
        assert len(part.data.vertices) == 37*27
        surface(part, IVORY, 37, 27, [0,3,7,11,15,19,23,27,31,34,36],
                [0,4,9,12,17,22,26], flip=n.startswith("L"))
    elif n.startswith("Suture"):
        surface(part, HUSK, 39, 53, steps(38,12), steps(52,9), flip=left)
    elif n.startswith("Ivory seam"):
        surface(part, RIM, 49, 16, steps(48,15), [0,4,8,12,15], tube=True)
    elif n.startswith("Dorsal hull"):
        surface(part, HUSK, 35, 57, steps(34,10), steps(56,9))
    elif n.startswith("Kernel"):
        surface(part, SEED, 145, 193, steps(144,25), steps(192,31))
    elif n.startswith(("Upper", "Middle", "Lower")):
        tissue = {"Upper":UPPER, "Middle":MIDDLE, "Lower":LOWER}[n.split()[0]]
        surface(part, tissue, 73, 20, range(0,73,3), steps(17,7), tube=True)
    elif n.startswith("Six knotted"):
        for leg in range(6):
            start = leg*2104
            surface(part, ROOT, 47, 17, steps(46,15), steps(14,6), start, True, leg)
            for toe in (0,1):
                surface(part, ROOT, 20, 9, steps(19,6), [0,2,4,6], start+1729+toe*180, True, leg)
assert len(groups) == 24, list(groups)

for f, points in zip(samples, poses):
    scene.frame_set(f)
    deps = bpy.context.evaluated_depsgraph_get()
    for obj, surfaces in groups.items():
        verts = obj.evaluated_get(deps).data.vertices if obj.data.shape_keys else obj.data.vertices
        data = np.empty(len(verts)*3, 'f')
        verts.foreach_get('co', data)
        mat = np.array(obj.matrix_world)
        data = scale*(data.reshape(-1,3) @ mat[:3,:3].T + mat[:3,3])
        if not np.isfinite(data).all():
            raise ValueError(obj.name)
        for which, tag in surfaces:
            if tag >= UPPER:
                tube = data.reshape(73,20,3)
                centers = tube.mean(axis=1, keepdims=True)
                length = np.linspace(0,1,73)[:,None,None]
                # Reinforce the silhouette at normal expedition camera distance.
                tube[:] = centers + (tube-centers)*(1.32+.65*length)
                lead = (41 if tag == UPPER else 103)
                if tag != LOWER and f-lead in (0,1,3):
                    # Register only the attacking vine to the nominal sector.
                    # Godot compensates for the actual warning at runtime.
                    angle = {0:-.88, 1:0., 3:.88}[f-lead]*half_span*(1 if tag == UPPER else -1)
                    end = radius*np.array([np.sin(angle), -np.cos(angle)])
                    tube[:,:,:2] += (end-centers[-1,:,:2])*length
                    assert np.linalg.norm(tube[-1].mean(axis=0)[:2]-end) < .001
            points.extend(data[which].tolist())

mesh = bpy.data.meshes.new('IvoryRift')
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
body = bpy.data.objects.new("CoilpodBody", mesh)
scene.collection.objects.link(body)
body.select_set(True)
bpy.context.view_layer.objects.active = body
for name, pts in zip(samples.values(), poses):
    block = body.shape_key_add(name=name, from_mix=False)
    block.data.foreach_set("co", np.array(pts,dtype='f').ravel())
print(len(uv), "vertices", len(indices), "triangles", flush=True)
path = out/'ivory_rift.glb'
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
