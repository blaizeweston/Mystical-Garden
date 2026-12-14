"""Blender 5.2 / build the two in-place Sporemidden presentation skins.
blender -b --factory-startup -P tools/author_husk.py -- <master.blend> assets/enemies/husk_presentation
"""
import sys
import json
import struct
from pathlib import Path

import bmesh
import bpy
import numpy as np

source, out = [Path(x).resolve() for x in sys.argv[sys.argv.index("--")+1:]]
out.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(source), load_ui=False)
scene=bpy.context.scene
scene.render.fps=24
# The study uses modifier-only binding. Give each source mesh its explicit
# armature parent before the GLB exporter examines the scene.
for item in scene.objects:
    if item.type=='MESH' and item.find_armature():
        item.parent=item.find_armature()


def budget(name, child):
    # Tissue ID, target triangles, minimum connected island size in vertices.
    # Preserve the crown, walking contacts, rim and a few strands of silk.
    # Radial gill pleats are reconstructed in the material.
    if name.endswith('enamel'):
        return 1, 410 if child else 830 if name.startswith('Cradle') else 114, 1
    if name.endswith('blushing silk'):
        return 2 if child or name.startswith('Cradle') else 3, 287 if child else 570 if name.startswith('Cradle') else 70, 1
    if child:
        for key,count,size in [('Spring stalk',320,280),('Flying stipule',78,1),('Seed collar',84,1),
                               ('Forked runner',115,64),('Hooked tips',60,1)]:
            if name.startswith(key):
                return 0,count,size
        return None
    if name.endswith('parchment'):
        return 4, 925 if 'sail' in name else 370, 120
    if name.endswith('midrib'):
        return 5, 95, 250
    if name.startswith('Silk '):
        return 5, 186, 80
    for key,count,size in [('Loam',528,1),('Twisted riser',91,80),('Seizing heel',94,122),
                           ('Forking foot',74,35),('Shed leaves',785,1)]:
        if name.startswith(key):
            return 0,count,size
    return None


def reduce(obj, target, minimum):
    obj.modifiers.clear()
    bm=bmesh.new()
    bm.from_mesh(obj.data)
    pending=set(bm.verts)
    discard=[]
    while pending:
        cluster=[pending.pop()]
        for v in cluster:
            for e in v.link_edges:
                other=e.other_vert(v)
                if other in pending:
                    pending.remove(other)
                    cluster.append(other)
        if len(cluster)<minimum:
            discard.extend(cluster)
    bmesh.ops.delete(bm,geom=discard,context='VERTS')
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.calc_loop_triangles()
    assert obj.data.loop_triangles, obj.name
    dec=obj.modifiers.new('Contour','DECIMATE')
    dec.ratio=min(1,target/len(obj.data.loop_triangles))
    dec.use_collapse_triangulate=True
    return obj.evaluated_get(bpy.context.evaluated_depsgraph_get()).data


def export(rig, label, ground):
    scene.frame_set(1)
    act=rig.animation_data.action
    act.name=label
    bag=act.layers[0].strips[0].channelbags[0]
    for curve in list(bag.fcurves):
        if '["'+ground+'"]' in curve.data_path:
            bag.fcurves.remove(curve)
    rig.pose.bones[ground].scale=(1,1,1)
    rig.pose.bones[ground].location=(0,0,0)
    rig.name=label+'Rig'
    vertices, faces, uv, tissue, colours = [], [], [], [], []
    groups={}
    pieces=[obj for obj in scene.objects if obj.type=='MESH' and obj.find_armature()==rig]
    for obj in sorted(pieces,key=lambda o:o.name):
        limits=budget(obj.name,ground=='Leap')
        if not limits:
            continue
        tag,target,minimum=limits
        mesh=reduce(obj,target,minimum)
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
                    index=len(vertices)
                    used[i]=index
                    v=mesh.vertices[i]
                    vertices.append(tuple(v.co))
                    colours.append(tuple(mesh.color_attributes['Pigment'].data[i].color))
                    uv.append(mesh.uv_layers[0].data[loop].uv[:])
                    tissue.append(((tag+.5)/8.,.5))
                    weights=sorted(((g.weight,obj.vertex_groups[g.group].name) for g in v.groups if g.weight>0),reverse=True)[:4]
                    total=sum(w for w,_ in weights)
                    assert total>0, obj.name
                    for weight,bone in weights:
                        groups.setdefault(bone,[]).append((index,weight/total))
                face.append(used[i])
            faces.append(tuple(face))
    assert len(groups)==len(rig.pose.bones)-1, set(rig.pose.bones.keys())-set(groups)
    assert len(faces)<(14000 if ground=='Travel' else 2450),len(faces)
    pts=np.asarray(vertices)[np.asarray(faces)]
    assert np.all(np.linalg.norm(np.cross(pts[:,1]-pts[:,0],pts[:,2]-pts[:,0]),axis=1)>1.e-10)
    assert np.isfinite(vertices).all() and np.isfinite(colours).all() and np.isfinite(uv).all()
    data = bpy.data.meshes.new(label)
    data.from_pydata(vertices,[],faces)
    data.update()
    assert not data.validate(verbose=True)
    data.polygons.foreach_set('use_smooth',np.ones(len(faces),dtype=np.bool_))
    for name,values in [('Grain',uv),('Tissue',tissue)]:
        layer = data.uv_layers.new(name=name)
        layer.data.foreach_set('uv',np.array(values,dtype='f')[np.array(faces)].ravel())
    attr = data.color_attributes.new(name='Pigment',domain='POINT',type='FLOAT_COLOR')
    attr.data.foreach_set('color',np.array(colours,dtype='f').ravel())
    body = bpy.data.objects.new(label+'Body',data)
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
    path = out / (label.lower()+'.glb')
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
    assert len(skin['joints'])==len(rig.pose.bones) and {'COLOR_0','TEXCOORD_0','TEXCOORD_1','JOINTS_0','WEIGHTS_0'} <= prim['attributes'].keys()
    assert doc['accessors'][prim['indices']]['count']==3*len(faces)
    print('Model',len(vertices),'vertices',len(faces),'triangles | Clip',motion['name'],len(motion['channels']),'tracks')


for label,ground in [('Husk','Travel'),('Stalkling','Leap')]:
    export(next(o for o in scene.objects if o.type=='ARMATURE' and ground in o.pose.bones),label,ground)
