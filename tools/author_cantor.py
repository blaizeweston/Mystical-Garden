"""Blender 5.2 · Cantor study -> animated, single-surface runtime skin.
blender -b --factory-startup -P tools/author_cantor.py -- <master.blend> assets/enemies/cantor_presentation
"""
from pathlib import Path
import json
import struct
import sys

import bpy
import bmesh
import numpy as np

source, out = [Path(x).resolve() for x in sys.argv[sys.argv.index("--")+1:]]
out.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(source), load_ui=False)
scene = bpy.context.scene
rig = next(o for o in scene.objects if o.type == 'ARMATURE')
action = rig.animation_data.action
action.name = 'Cantor'
# The host already translates this creature. Leave the stepping roots and
# opposing motion in place and remove the studio dolly from the ground bone.
bag = action.layers[0].strips[0].channelbags[0]
for curve in list(bag.fcurves):
    if '["Ground"]' in curve.data_path:
        bag.fcurves.remove(curve)
rig.pose.bones['Ground'].location = (0,0,0)
scene.frame_set(1)
assert len(rig.pose.bones) == 44
rig.name = 'CantorRig'
scene.render.fps = 24
# Three child joints reproduce the master's breath morphs without copying
# every skinned vertex six times. Their local +Y points along the bell.
voices = ['Cantor', 'Alto', 'Bass']
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode='EDIT')
for name in voices:
    stem = rig.data.edit_bones[name]
    lip = rig.data.edit_bones.new(name+'Lip')
    lip.head, lip.tail, lip.roll, lip.parent = stem.head, stem.tail, stem.roll, stem
bpy.ops.object.mode_set(mode='OBJECT')
vertices, faces, uv, tissue, colours = [], [], [], [], []
groups = {}

def vertex(obj, mesh, i, tex, tag, voice=-1, weight=0.):
    v = mesh.vertices[i]
    index = len(vertices)
    vertices.append(tuple(v.co))
    colours.append(tuple(mesh.color_attributes['Pigment'].data[i].color))
    uv.append(tex)
    tissue.append(((tag+.5)/8., (voice+1.5)/4.))
    if voice>=0:
        weights = {voices[voice]:1-weight, voices[voice]+'Lip':weight}
    else:
        weights = {obj.vertex_groups[g.group].name:g.weight for g in v.groups if g.weight>0}
    total = sum(weights.values())
    assert total>0, obj.name
    for n,x in weights.items():
        if x>0:
            groups.setdefault(n,[]).append((index,x/total))
    return index

# Preserve actual curved bell profiles, ruffles and vein coordinates.
# Seam is split for the shader. Only the inner membrane is needed, with
# the underside coloured separately in Godot. Leaves use their folding grid.
def grid(obj, rows, cols, original, tag, voice=-1):
    last = None
    for j,t in enumerate(rows):
        current = []
        for u in cols:
            i = t*original+u%original
            f = t/rows[-1]
            w = min(1.,max(0.,(f-.38)/.60))**1.8
            current.append(vertex(obj,obj.data,i,(u/cols[-1],f),tag,voice,w))
        if last:
            for a,b,c,d in zip(last,last[1:],current,current[1:]):
                faces.extend([(a,c,b),(b,c,d)])
        last=current

for obj in sorted(list(scene.objects),key=lambda o:o.name):
    if obj.type!='MESH' or not obj.vertex_groups:
        continue
    name = obj.name
    obj.modifiers.clear()
    if name.endswith('pleated silk'):
        voice=voices.index(name.split()[0])
        n=288 if not voice else 162
        rows=[0,7,14,21,28,34,39,43,47,50,52,54,55] if not voice else [0,6,12,17,22,27,31,34,36,37]
        grid(obj,rows,range(0,n+1,4 if not voice else 6),n,2,voice)
        continue
    if name.endswith('blade'):
        grid(obj,[0,4,8,11,14,17,20,23,26,30,34],[0,4,8,12,16],17,1)
        continue
    # Drop isolated tiny fibres first so collapse spends its budget on
    # the root and leaf silhouettes. Keep the original flex weights.
    target=next((n for label,n in [('Storage corm',68),('Braided foundation',630),
        ('Knuckle',140),('Split arch',137),('Grounding tips',63),('S-curved',596),
        ('vascular stalk',214),('clasp',184),('light well',124)] if label in name),0)
    if not target or name.endswith('clasp edges'):
        continue
    tag=0
    voice=-1
    if name.endswith('light well'):
        voice=voices.index(name.split()[0])
        tag=3
    elif name.endswith('clasp'):
        tag=4
    if obj.data.shape_keys:
        obj.shape_key_clear()
    bm=bmesh.new()
    bm.from_mesh(obj.data)
    pending=set(bm.verts)
    discard=[]
    while pending:
        first=pending.pop()
        cluster=[first]
        for v in cluster:
            for e in v.link_edges:
                other=e.other_vert(v)
                if other in pending:
                    pending.remove(other)
                    cluster.append(other)
        if len(cluster)<(380 if name=='Braided foundation' else 195 if name.startswith(('Split arch','Knuckle','S-curved','Cantor   /   vascular','Alto   /   vascular','Bass   /   vascular')) else 1):
            discard.extend(cluster)
    bmesh.ops.delete(bm,geom=discard,context='VERTS')
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.calc_loop_triangles()
    dec=obj.modifiers.new('Contour','DECIMATE')
    dec.ratio=min(1,target/len(obj.data.loop_triangles))
    dec.use_collapse_triangulate=True
    mesh=obj.evaluated_get(bpy.context.evaluated_depsgraph_get()).data
    mesh.calc_loop_triangles()
    used={}
    seen=set()
    for tri in mesh.loop_triangles:
        sig=tuple(sorted(tri.vertices))
        if tri.area<=1.e-10 or sig in seen:
            continue
        seen.add(sig)
        face=[]
        for i,loop in zip(tri.vertices,tri.loops):
            if i not in used:
                used[i]=vertex(obj,mesh,i,mesh.uv_layers[0].data[loop].uv[:],tag,voice)
            face.append(used[i])
        faces.append(tuple(face))
    print(name,len(used),len(mesh.loop_triangles))
assert len(groups)==46 and 7800<len(faces)<12500, (groups.keys(),len(faces))
pts=np.asarray(vertices)[np.asarray(faces)]
assert np.all(np.linalg.norm(np.cross(pts[:,1]-pts[:,0],pts[:,2]-pts[:,0]),axis=1)>1.e-10)
assert np.isfinite(vertices).all() and np.isfinite(colours).all() and np.isfinite(uv).all()
data = bpy.data.meshes.new("Cantor")
data.from_pydata(vertices,[],faces)
data.update()
assert not data.validate(verbose=True)
data.polygons.foreach_set('use_smooth',np.ones(len(faces),dtype=np.bool_))
for name,values in [('Grain',uv),('Tissue',tissue)]:
    layer = data.uv_layers.new(name=name)
    layer.data.foreach_set('uv',np.array(values,dtype='f')[np.array(faces)].ravel())
attr = data.color_attributes.new(name='Pigment',domain='POINT',type='FLOAT_COLOR')
attr.data.foreach_set('color',np.array(colours,dtype='f').ravel())
body = bpy.data.objects.new('CantorBody',data)
scene.collection.objects.link(body)
for bone,indices in groups.items():
    group = body.vertex_groups.new(name=bone)
    for index,weight in indices:
        group.add([index],weight,'REPLACE')
body.parent = rig
body.modifiers.new('Poses','ARMATURE').object = rig
bpy.ops.object.select_all(action='DESELECT')
for o in [body,rig]:
    o.select_set(True)
bpy.context.view_layer.objects.active = rig
path = out / 'cantor.glb'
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
assert len(skin['joints'])==47 and {'COLOR_0','TEXCOORD_0','TEXCOORD_1','JOINTS_0','WEIGHTS_0'} <= prim['attributes'].keys()
assert doc['accessors'][prim['indices']]['count']==3*len(faces)
print('Model',len(vertices),'vertices',len(faces),'triangles | Clip',motion['name'],len(motion['channels']),'tracks')
