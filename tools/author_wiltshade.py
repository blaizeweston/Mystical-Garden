"""Wiltshade / Widow's Fan. Blender 5.2, source study kept outside the runtime.
blender -b --factory-startup -P tools/author_wiltshade.py -- "Wiltshade - Widows Fan.blend" assets/enemies/wiltshade_presentation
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
parts = {o.name:o for o in scene.objects if o.type=='MESH'}
scene.frame_set(1)
bpy.ops.object.select_all(action='DESELECT')

# Keep the approved rest, gather, flare and trailing flower follow-through.
POSES = [17, 42, 53, 62, 68, 77, 90]
BARK, PLEAT, BELL, IVORY, POLLEN = range(5)
total = 0
root = next(o for o in scene.objects if o.name.startswith('Root  •  original'))
# Thickness was a studio modifier. The two-sided runtime shader only needs
# the source surface and the original, stable point indices on every sample.
for ob in root.children_recursive:
    if ob.type == 'MESH':
        ob.modifiers.clear()


class Part:
    def __init__(self):
        self.patches = []
        self.lookup = {}
        self.faces, self.colors, self.uv, self.tags = [], [], [], []

    def strip(self, name, tag, h, w, rows, cols, count=1, start=0, tube=True, reverse=False):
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
        for strip in range(count):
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
            # Keep strip indices stable. The studio bevel and bract thickness
            # rebuild topology. Only animated shapes need evaluated geometry.
            mesh = ob.evaluated_get(graph).data if ob.data.shape_keys else ob.data
            assert len(mesh.vertices) == len(ob.data.vertices), ob.name
            xyz = np.empty(len(mesh.vertices)*3,'f')
            mesh.vertices.foreach_get('co',xyz)
            p = xyz.reshape(-1,3)[indices]
            m = np.asarray(root.matrix_world.inverted() @ ob.matrix_world)
            coords.append(p @ m[:3,:3].T + m[:3,3])
        p = np.concatenate(coords)
        assert np.isfinite(p).all()
        # Studio front -Y becomes +Z. Keep the root tips on the floor.
        return (p * .85).astype('f')

    def make(self,name,frames=()):
        global total
        scene.frame_set(POSES[0])
        mesh = bpy.data.meshes.new(name)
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
        print(name,len(self.uv),'vertices',len(self.faces),'triangles')
        total += len(self.faces)



p = Part()
trunk = 'Twisted heartwood   •   six strands'
p.strip(trunk, BARK, 59,24,12,9)
for i in range(6):
    p.strip(trunk, BARK, 73,16,14,5, start=59*24+i*(73*16+3*33*6))
for i in range(5):
    name = 'Buttress   /   %02d'%(i+1)
    p.strip(name, BARK, 47,16,12,7)
    p.strip(name, BARK, 15,7,5,4,2, start=47*16+4*33*8)
p.make('Rootstock')

p = Part()
# Replace the dense raised gold piping with growth-coordinate veins.
for j,side in enumerate(('West','Spire','East')):
    p.strip(side+'   /   Pleats', PLEAT, 53,93,13,27, tube=False, reverse=j==2)
    p.strip(side+'   /   Stem and hem', BARK, 25,10,6,5)
p.strip('Fork   /   Empty seat', BARK, 35,12,12,6)
for k in range(6):
    p.strip('Corymb   /   %02d'%k, BARK, 20,9,5,4)
    p.strip('Wilted pennants   /   %02d'%k, BELL, 17,7,5,3,0,tube=False,reverse=True)
    for i in range(4 if k in (0,2) else 3):
        p.strip('Knotted stamens   /   %02d'%k, BARK, 9,6,3,3,start=i*(9*6+6*7))
p.make('Fans', POSES)

# One optional draw for the entire identifying blossom. No lily on echoes.
p = Part()
for i in range(6):
    p.strip('Porcelain  •  %02d'%(i+1), IVORY, 33,17,10,5, tube=False, reverse=True)
p.strip('Pistil and filaments', POLLEN,13,6,4,3,9)
p.strip('Honey pollen', POLLEN,7,8,4,4,9)
p.make('OriginalBloom', POSES)
print("Total triangles", total, flush=True)
assert total < 8200
path = out/'widows_fan.glb'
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
    assert len(primitive.get('targets',[])) == (0 if mesh['name']=='Rootstock' else len(POSES)-1)
