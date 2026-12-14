"""Blender 5.2 -b --factory-startup -P tools/author_lanternmaw.py -- "Lanternmaw - Split Husk.blend" assets/enemies/lanternmaw_presentation

Resample the study's growth rings. Keep the hinged halves independent.
Only the arch deforms. The live game still supplies the actual moss.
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
parts = {o.name:o for o in scene.objects if o.type=='MESH' and o.parent}
scene.frame_set(54)
bpy.ops.object.select_all(action='DESELECT')
BARK, SCALE, GILL, RIDGE, HOOK, STOCK, STEM, LEAF, LAMP, LICHEN = range(10)
total = 0


class Part:
    def __init__(self):
        self.patches = []
        self.lookup = {}
        self.faces, self.colors, self.uv, self.tags = [], [], [], []

    def strip(self, name, tag, h, w, rows, cols, count=1, start=0, tube=True, reverse=False, skip=1):
        ob = parts[name]
        if name not in self.lookup:
            colors = np.empty(len(ob.data.vertices)*4,'f')
            ob.data.color_attributes['Pigment'].data.foreach_get('color',colors)
            self.lookup[name] = colors.reshape(-1,4)
        colors = self.lookup[name]
        if not count:
            count, tail = divmod(len(colors)-start,h*w)
            assert not tail, (name, tail)
        verts = []
        for strip in range(0,count,skip):
            prev = []
            for r in np.linspace(0,h-1,rows).round().astype(int):
                row = []
                for c in np.linspace(0,w if tube else w-1,cols,endpoint=not tube).round().astype(int):
                    v = start+(strip*h+r)*w+c
                    row.append(len(self.uv))
                    verts.append(v)
                    self.colors.append(colors[v])
                    self.uv.append((c/(w if tube else w-1), r/(h-1)))
                    self.tags.append(((tag+.5)/10,(strip%7+.5)/8))
                if prev:
                    for i in range(0 if tube else 1,cols):
                        a,b,c,d = prev[i-1],prev[i],row[i],row[i-1]
                        self.faces.extend([(a,c,b),(a,d,c)] if reverse else [(a,b,c),(a,c,d)])
                prev = row
        self.patches.append((ob,verts))

    def points(self):
        graph = bpy.context.evaluated_depsgraph_get()
        coords = []
        for ob,indices in self.patches:
            mesh = ob.evaluated_get(graph).data
            xyz = np.empty(len(mesh.vertices)*3,'f')
            mesh.vertices.foreach_get('co',xyz)
            coords.append(xyz.reshape(-1,3)[indices])
        p = np.concatenate(coords)
        assert np.isfinite(p).all()
        # Studio +X becomes Godot +Z. Pivot origins remain local.
        return np.column_stack((p[:,1],-p[:,0],p[:,2]))

    def make(self,name,frames=()):
        global total
        mesh = bpy.data.meshes.new(name)
        if frames:
            scene.frame_set(frames[0])
        mesh.from_pydata(self.points().tolist(),[],self.faces)
        mesh.update()
        assert not mesh.validate()
        assert all(p.area>1.e-13 for p in mesh.polygons), name
        for label,data in [('Growth',self.uv),('Tissue',self.tags)]:
            layer = mesh.uv_layers.new(name=label)
            for loop in mesh.loops:
                layer.data[loop.index].uv = data[loop.vertex_index]
        attr = mesh.color_attributes.new(name='Pigment',domain='POINT',type='FLOAT_COLOR')
        attr.data.foreach_set('color',np.array(self.colors,dtype='f').ravel())
        for p in mesh.polygons:
            p.use_smooth = True
        body = bpy.data.objects.new(name,mesh)
        scene.collection.objects.link(body)
        body.select_set(True)
        bpy.context.view_layer.objects.active = body
        for f in frames:
            scene.frame_set(f)
            key = body.shape_key_add(name='Basis' if f==frames[0] else 'Pose%d'%f,from_mix=False)
            pts = self.points()
            key.data.foreach_set('co',pts.ravel())
            print('Runner', f, np.round(pts[:7].mean(axis=0),4), 'tip', np.round(pts[24*7:25*7].mean(axis=0),4))
        print(name,len(self.uv),'vertices',len(self.faces),'triangles')
        total += len(self.faces)


for side in ('Upper','Lower'):
    p = Part()
    stem = side+'  ·  '
    p.strip(stem+'walnut',BARK,45,55,10,9,tube=False,reverse=side=='Upper')
    p.strip(stem+'overlapping scales',SCALE,18,17,4,4,0,tube=False,reverse=side=='Upper')
    p.strip(stem+'velvet pleats',GILL,45,55,10,11,tube=False,reverse=side=='Lower')
    p.strip(stem+'mineral lip',RIDGE,113,14,21,5,2)
    for i in range(2):
        # Each lip includes two rim tubes followed by 14 pairs of cuffs and hooks.
        start = i*(2*113*7+14*(12*9+15*12))+2*113*7
        for j in range(14):
            p.strip(stem+'recurved bracts',HOOK,15,12,5,4,start=start+108)
            start += 12*9+15*12
    p.strip(stem+'lichen',LICHEN,3,9,2,4,0,tube=True,skip=8)
    p.make(side+'Husk')

p = Part()
p.strip('Knotted buttress',STOCK,19,24,8,9)
p.strip('Knotted buttress',STOCK,33,12,8,4,14,19*24)
p.strip('Old sepals',BARK,14,9,5,3,14,tube=False,reverse=True)
p.make('Rootstock')
p = Part()
p.strip('Arching runner',STEM,69,12,25,7)
p.strip('Arching runner',STEM,69,7,26,4,2,69*12)
p.strip('Arching runner',STEM,42,9,17,5,start=69*(12+3*7))
p.strip('Spiral stipules',LEAF,8,7,4,3,22,tube=False,reverse=True)
p.make('Runner',[1,30,34,37,40,54,97,103,172,178])
p = Part()
p.strip('Lantern    /    six folded lobes',LAMP,26,60,10,18,reverse=True)
p.strip('Lantern    /    curling sepals',LICHEN,12,9,5,4,6,tube=False,reverse=True)
p.make('Lantern')
print('Total triangles',total,flush=True)
path = out/'split_husk.glb'
bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',use_selection=True,
    export_yup=True,export_materials='NONE',export_vertex_color='ACTIVE',
    export_all_vertex_colors=True,export_animations=False,export_morph=True,
    export_morph_normal=True,export_texcoords=True,export_normals=True,export_tangents=False)
raw = path.read_bytes()
doc = json.loads(raw[20:20+struct.unpack_from('<I',raw,12)[0]])
assert len(doc['meshes'])==5 and 'animations' not in doc and 'skins' not in doc
for mesh in doc['meshes']:
    primitive, = mesh['primitives']
    assert {'COLOR_0','TEXCOORD_0','TEXCOORD_1'} <= primitive['attributes'].keys()
    assert len(primitive.get('targets',[])) == (9 if mesh['name']=='Runner' else 0)
