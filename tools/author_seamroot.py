"""Blender 5.2 -b --factory-startup -P tools/author_seamroot.py -- "Seamroot - Copper and Plum.blend" assets/enemies/seamroot_presentation

Resample the approved study along its growth rings. Keep identical topology
across poses. Drop the studio, travelling soil and fine secondary fibres.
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


parts = {o.name: o for o in scene.objects if o.type == 'MESH' and o.parent}
samples = {1:'Basis', 64:'Break', 67:'Rise', 74:'Curl', 85:'Loosen',
           127:'Gather', 134:'Twine', 139:'Lift', 147:'Crown', 151:'Lean',
           152:'Start', 154:'Cross', 155:'Center', 156:'Pass', 158:'End',
           164:'Recoil', 171:'Unwind', 180:'Fold'}
poses = [[] for _ in samples]
indices, uv, tags, pigments = [], [], [], []
ROOT, BARK, SPROUT, FIBRE, LEADER, SHEATH, THREAD = range(7)
groups = {}


def patch(name, tag, rows, cols, rings, sides, count, tube, skip=1):
    obj = parts[name]
    colors = np.empty(len(obj.data.vertices)*4, 'f')
    obj.data.color_attributes['Pigment'].data.foreach_get('color', colors)
    colors = colors.reshape(-1, 4)
    if count == 0:
        assert len(colors) % (rows*cols) == 0
        count = len(colors)//(rows*cols)
    else:
        assert len(colors) == rows*cols*count + (47*16*3 if tag == ROOT else 0)
    picked = []
    for strip in range(0,count,skip):
        prev = []
        for r in np.linspace(0,rows-1,rings).round().astype(int):
            row = []
            for c in np.linspace(0,cols if tube else cols-1,sides,endpoint=not tube).round().astype(int):
                v = (strip*rows+r)*cols+c
                row.append(len(uv))
                picked.append(v)
                pigments.append(colors[v])
                uv.append((c/(cols if tube else cols-1), r/(rows-1)))
                tags.append(((tag+.5)/8, (strip%9+.5)/10))
            if prev:
                for i in range(0 if tube else 1,len(row)):
                    a,b,c,d = prev[i-1],prev[i],row[i],row[i-1]
                    indices.extend([(a,b,c),(a,c,d)])
            prev = row
    groups[obj] = (picked, tag)


patch("01    Nine walking roots and throat",ROOT,57,28,14,8,9,True)
patch("02    Flaking plum bark",BARK,28,17,9,5,0,False)
patch("03    Anchorage",FIBRE,20,5,7,3,72,True,4)
patch("04    New shoots",SPROUT,14,9,5,3,30,False)
for group in ("A    Honey","B    Elder","C    Ochre"):
    patch(group+"    /    Leader",LEADER,129,32,38,8,1,True)
    patch(group+"    /    Paper bark",SHEATH,28,17,10,4,0,False)
    patch(group+"    /    Filaments",THREAD,20,5,7,3,15,True,4)

for f,points in zip(samples,poses):
    scene.frame_set(f)
    deps = bpy.context.evaluated_depsgraph_get()
    # Keep the planted origin. The encounter already owns world movement.
    for obj,(picked,tag) in groups.items():
        verts = obj.evaluated_get(deps).data.vertices
        data = np.empty(len(verts)*3, 'f')
        verts.foreach_get('co',data)
        p = data.reshape(-1,3)[picked].copy()
        if tag >= LEADER:
            # Keep all three hooks together and within the base sector.
            gain = {151:.92,152:1.,154:1.,155:1.,156:1.,158:1.,164:.93}.get(f,.825)
            p[:,:2] *= gain
            p[:,2] *= .89
            if 152 <= f <= 158:
                a = np.arctan2(p[:,0],-p[:,1])
                r = np.linalg.norm(p[:,:2],axis=1)
                a += {152:.07,154:-.045,155:-.10,156:-.145,158:-.02}[f]
                a = np.where(r>.92,np.clip(a,-1.175,1.175),a)
                p[:,0] = np.minimum(r,2.80)*np.sin(a)
                p[:,1] = -np.minimum(r,2.80)*np.cos(a)
            if f == 1:
                # Do not leave a full-size hidden braid beneath sloped terrain.
                p *= (.42,.42,.15)
                p[:,2] -= .05
        else:
            p[:,:2] *= .79
            p[:,2] *= .89
        assert np.isfinite(p).all(),obj.name
        points.extend(p.tolist())

mesh = bpy.data.meshes.new('CopperPlum')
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
body = bpy.data.objects.new("SeamrootBody", mesh)
scene.collection.objects.link(body)
body.select_set(True)
bpy.context.view_layer.objects.active = body
for name, pts in zip(samples.values(), poses):
    block = body.shape_key_add(name=name, from_mix=False)
    block.data.foreach_set("co", np.array(pts,dtype='f').ravel())
print(len(uv), "vertices", len(indices), "triangles", flush=True)
path = out/'copper_plum.glb'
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
