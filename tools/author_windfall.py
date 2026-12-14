"""Blender 5.2 · Windfall study -> animated, single-surface runtime skin.
blender -b --factory-startup -P tools/author_windfall.py -- <master.blend> assets/enemies/windfall_presentation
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
rig = next(o for o in scene.objects if o.type == 'ARMATURE')
action = rig.animation_data.action
action.name = 'Windfall'
# The host already translates this creature. Leave the two footsteps and
# opposing motion in place and remove the studio dolly from the ground bone.
bag = action.layers[0].strips[0].channelbags[0]
for curve in list(bag.fcurves):
    if '["Ground"]' in curve.data_path:
        bag.fcurves.remove(curve)
rig.pose.bones['Ground'].location = (0,0,0)
scene.frame_set(1)
assert len(rig.pose.bones) == 14
rig.name = 'WindfallRig'
scene.render.fps = 24
# Allocate by silhouette. Drop the modelling fillets, scattered moss,
# individual bark hairs and ground set. Recreate growth rings from disk UVs.
BARK, RING, AMBER, STONE, LEAF, CONK = range(6)
parts = {
    'twisted bole': (490,BARK), 'Pectoral braid': (215,BARK),
    'trapped rubble': (70,STONE), 'Basin girdle': (90,BARK),
    'annular record': (164,RING), 'Dark underbark': (224,BARK),
    'Split checks': (87,BARK), 'torn bark': (674,BARK),
    'right bank': (485,BARK), 'Raised seam banks': (139,BARK),
    'Amber vein': (146,AMBER), 'Charcoal spines': (54,BARK),
    'forks': (482,BARK), 'last leaves': (835,LEAF), 'ivory lips': (231,CONK),
    'folded haunch': (206,BARK), 'descending taproot': (244,BARK),
    'knees': (136,STONE), 'knee stays': (144,BARK),
    'gripping root crown': (487,BARK), 'load-bearing branch': (259,BARK),
    'split bark': (565,BARK), 'Sheared underwood': (186,BARK),
    'Splintered end': (286,BARK), 'Root burl': (155,BARK),
    'lifting yoke': (259,BARK), 'stone cradle': (219,BARK),
    'slam stone': (80,STONE), 'Locking roots': (620,BARK),
}
vertices, faces, uv, tissue, colours = [], [], [], [], []
groups = {}
for obj in sorted(list(scene.objects), key=lambda o:o.name):
    if obj.type != 'MESH' or not obj.vertex_groups:
        continue
    name = obj.name.split('  /  ')[-1].strip()
    obj.modifiers.clear()
    if name not in parts:
        continue
    target, tag = parts[name]
    group = obj.vertex_groups[0].name
    obj.data.calc_loop_triangles()
    dec = obj.modifiers.new('Contour', 'DECIMATE')
    dec.ratio = min(1, target/len(obj.data.loop_triangles))
    dec.use_collapse_triangulate = True
    mesh = obj.evaluated_get(bpy.context.evaluated_depsgraph_get()).data
    mesh.calc_loop_triangles()
    offset = len(vertices)
    used = {}
    seen = set()
    for tri in mesh.loop_triangles:
        if tri.area <= 1.e-10:
            continue
        signature = tuple(sorted(tri.vertices))
        if signature in seen:
            continue
        seen.add(signature)
        face = []
        for i,loop in zip(tri.vertices,tri.loops):
            if i not in used:
                idx = len(vertices)
                used[i] = idx
                groups.setdefault(group,[]).append(idx)
                vertices.append(mesh.vertices[i].co[:])
                color = list(mesh.color_attributes['Pigment'].data[i].color)
                if tag==RING:
                    color = [.67,.328,.13,1]
                colours.append(color)
                uv.append(mesh.uv_layers[0].data[loop].uv[:])
                tissue.append(((tag+.5)/8.,.5))
            face.append(used[i])
        faces.append(tuple(face))
    print(group,name,len(vertices)-offset,len(mesh.loop_triangles))
assert len(groups)==13 and 6800 < len(faces) < 11500
assert np.isfinite(vertices).all() and np.isfinite(colours).all() and np.isfinite(uv).all()
data = bpy.data.meshes.new("Windfall")
data.from_pydata(vertices,[],faces)
data.update()
assert not data.validate(verbose=True)
data.polygons.foreach_set('use_smooth',np.ones(len(faces),dtype=np.bool_))
for name,values in [('Grain',uv),('Tissue',tissue)]:
    layer = data.uv_layers.new(name=name)
    layer.data.foreach_set('uv',np.array(values,dtype='f')[np.array(faces)].ravel())
attr = data.color_attributes.new(name='Pigment',domain='POINT',type='FLOAT_COLOR')
attr.data.foreach_set('color',np.array(colours,dtype='f').ravel())
body = bpy.data.objects.new('Windfall',data)
scene.collection.objects.link(body)
for bone,indices in groups.items():
    body.vertex_groups.new(name=bone).add(indices,1.,'REPLACE')
body.parent = rig
body.modifiers.new('Poses','ARMATURE').object = rig
bpy.ops.object.select_all(action='DESELECT')
for o in [body,rig]:
    o.select_set(True)
bpy.context.view_layer.objects.active = rig
path = out / 'windfall.glb'
bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',use_selection=True,
    export_yup=True,export_materials='NONE',export_vertex_color='ACTIVE',export_all_vertex_colors=True,
    export_animations=True,export_animation_mode='ACTIVE_ACTIONS',export_force_sampling=True,
    export_frame_range=True,export_frame_step=1,export_skins=True,export_morph=False,
    export_texcoords=True,export_normals=True,export_tangents=False)
raw = path.read_bytes()
doc = json.loads(raw[20:20+struct.unpack_from('<I',raw,12)[0]])
skin, = doc['skins']
mesh, = doc['meshes']
motion, = doc['animations']
prim, = mesh['primitives']
assert len(skin['joints'])==14 and {'COLOR_0','TEXCOORD_0','TEXCOORD_1','JOINTS_0','WEIGHTS_0'} <= prim['attributes'].keys()
assert doc['accessors'][prim['indices']]['count']==3*len(faces)
print('Model',len(vertices),'vertices',len(faces),'triangles | Clip',motion['name'],len(motion['channels']),'tracks')
