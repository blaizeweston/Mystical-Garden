"""Blender 5.2 -b --factory-startup -P tools/author_gravegraft.py -- "Gravegraft - Pallveil.blend" assets/enemies/gravegraft_presentation

Resample the open studio surfaces along their growth axes. Bake the crook,
pearl and veil together, keeping the bulbous base cheap to compress. Only
the pose-space socket travels with the model. The recipient is live data.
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
scene.frame_set(1)
bpy.ops.object.select_all(action='DESELECT')
BULB, SHELF, STEM, BRACT, VEIL, PEARL, DROP, SILK = range(8)
FRAMES = [1, 25, 46, 60, 66, 74, 82, 100, 118, 136, 150]
# Root on the actual mound center. +X faces Godot +Z, height about 1.85m.
SCALE = .56
CENTER = np.array([-.265, .025, 0])
mound = parts['Hummock   /   plum puffballs'].parent
socket = scene.objects['TetherOrigin']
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
                    self.tags.append(((tag+.5)/8,(strip%7+.5)/8))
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
            p = xyz.reshape(-1,3)[indices]
            if ob.parent != mound:
                transform = np.asarray(ob.matrix_world)
                p = p @ transform[:3, :3].T + transform[:3, 3]
            coords.append((p-CENTER)*SCALE)
        p = np.concatenate(coords)
        assert np.isfinite(p).all()
        # Studio +X becomes Godot +Z. Pivot origins remain local.
        return np.column_stack((p[:,1],-p[:,0],p[:,2])).astype('f')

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
            assert all(np.isfinite(pts.ravel()))
            if name == 'TetherBloom':
                x,y,z = (np.asarray(socket.matrix_world.translation)-CENTER)*SCALE
                sx,sy,sz = mound.scale
                body['pose_%02d' % frames.index(f)] = [float(v) for v in (f,y,z,x,sy,sz,sx)]
        print(name,len(self.uv),'vertices',len(self.faces),'triangles')
        total += len(self.faces)


p = Part()
p.strip('Hummock   /   plum puffballs', BULB, 19,32,6,7,11)
p.strip('Hummock   /   plum puffballs', BULB, 19,32,4,5,19,start=11*19*32)
p.make('EnemyCore')
p = Part()
p.strip('Oysters   /   layered silk caps', SHELF, 17,55,5,14,24,tube=False,reverse=True)
p.make('Shelves',[1,74])

p = Part()
p.strip('Crook   /   heartwood', STEM, 77,36,23,10)
p.strip('Crook   /   shed bracts', BRACT, 18,11,5,4,12,tube=False,reverse=True)
p.strip('Veil   /   seven parted petals', VEIL, 35,27,14,10,7,tube=False,reverse=True)
p.strip('Calyx   /   reflexed scales', BRACT, 17,9,5,3,9,tube=False,reverse=True)
p.strip('Anthers   /   gold tassels', PEARL, 15,24,6,8)
p.strip('Seed   /   opaline heart', PEARL, 17,28,7,9)
p.strip('Nectar   /   falling tear', DROP, 23,20,7,7,reverse=True)
threads = 'Filaments   /   gravity and drag'
p.strip(threads, SILK, 2,7,2,3)
for i in range(6):
    start = 14+i*(15*5+6*5)
    p.strip(threads, SILK, 15,5,7,3,start=start)
    p.strip(threads, DROP, 5,6,3,4,start=start+75)
p.make('TetherBloom',FRAMES)
print('Total triangles',total,flush=True)
path = out/'pallveil.glb'
bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',use_selection=True,
    export_yup=True,export_extras=True,export_materials='NONE',export_vertex_color='ACTIVE',
    export_all_vertex_colors=True,export_animations=False,export_morph=True,
    export_morph_normal=True,export_texcoords=True,export_normals=True,export_tangents=False)
raw = path.read_bytes()
doc = json.loads(raw[20:20+struct.unpack_from('<I',raw,12)[0]])
assert len(doc['meshes'])==3 and 'animations' not in doc and 'skins' not in doc
for mesh in doc['meshes']:
    primitive, = mesh['primitives']
    assert {'COLOR_0','TEXCOORD_0','TEXCOORD_1'} <= primitive['attributes'].keys()
    assert len(primitive.get('targets',[])) == {'TetherBloom':len(FRAMES)-1,'Shelves':1,'EnemyCore':0}[mesh['name']]
