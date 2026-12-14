"""Build Hookthief in Blender 5.2 from the approved Devil's Purse study.
blender -b --factory-startup -P tools/author_hookthief.py -- "Hookthief - Devils Purse.blend" assets/enemies/hookthief_presentation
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

# The first sample is neutral. Walk samples are one complete loaded stride.
POSES = [25, 38, 47, 52, 55, 57, 60, 63, 66, 72, 114, 120, 125, 134]
WALK = list(range(81,90))
CASE, CUP, BARK, CLAW, AMBER, EDGE = range(6)
total = 0
travel = next(o for o in scene.objects if o.name.startswith("Travel"))
low = next(o for o in scene.objects if o.name.startswith("LowBody"))
gem = next(o for o in scene.objects if o.name.startswith("Loose trophy"))
pivot = np.array([.29, 0., .313])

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
            # Keep strip indices stable. The studio bevel and bract thickness
            # rebuild topology. Only animated shapes need evaluated geometry.
            mesh = ob.evaluated_get(graph).data if ob.data.shape_keys else ob.data
            assert len(mesh.vertices) == len(ob.data.vertices), ob.name
            xyz = np.empty(len(mesh.vertices)*3,'f')
            mesh.vertices.foreach_get('co',xyz)
            p = xyz.reshape(-1,3)[indices]
            if self.label == "WalkingRoots":
                transform = np.asarray(travel.matrix_world.inverted() @ ob.matrix_world)
                p = p @ transform[:3,:3].T + transform[:3,3]
            elif self.label == "GrabClaw":
                p = p - pivot
            elif self.label == "EnemyCore":
                p = p - (0,0,.34)
            coords.append(p)
        p = np.concatenate(coords)
        assert np.isfinite(p).all()
        if self.label == "Resin":
            assert np.all(np.ptp(p, axis=0) > .2), "cargo must retain its volume"
        # Rotate studio +X to the game's +Z after glTF axis conversion.
        return np.column_stack((p[:,1],-p[:,0],p[:,2])).astype('f')

    def make(self,name,frames=()):
        global total
        self.label = name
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
            if name == 'WalkingRoots':
                base = travel.matrix_world.inverted()
                m = np.asarray(base @ low.matrix_world)
                x,y,z = m[:3,3]
                # Rotate the local frame as well as its translation.
                axes = np.array([[0,1,0],[0,0,1],[1,0,0]])
                rot = axes @ m[:3,:3] @ axes.T
                a,b,c = base @ gem.matrix_world.translation
                body['pose_%02d' % frames.index(f)] = [float(i) for i in
                    (f,y,z,x,*rot.T.flatten(),b,c,a)]
        print(name,len(self.uv),'vertices',len(self.faces),'triangles')
        total += len(self.faces)


# The studio's material, loose grain, chaff and studio floor are not runtime resources.
# Sweep longitudinal strips instead of decimating across the curved silhouettes.
p = Part()
p.strip("Throat   •   saffron reticulation", CUP, 25,128,7,29, reverse=True)
p.strip("Split hull   •   wavy lip", CASE, 26,128,7,29)
p.strip("Old gold   •   rolled edge", EDGE, 189,7,38,4)
p.strip("Braided rootstock", BARK, 15,32,7,13)
p.strip("Braided rootstock", BARK, 21,9,5,4,19,start=15*32,skip=3)
rosette="Saffron rosette   •   cargo seat"
p.strip(rosette, CUP, 13,9,4,3,12,tube=False,reverse=True,skip=2)
p.strip(rosette, CUP, 9,16,5,8,start=13*9*12)
for side in ['Near','Far']:
    for j in range(1,4):
        p.strip(f"{side}   /   Mantle {j}", CASE, 45,29,13,7,
                tube=False,reverse=side=='Far')
    p.strip(side+"   /   Ochre inner fold", EDGE, 33,15,10,4,tube=False,reverse=True)
    p.strip(side+"   /   Hook sheaths", EDGE, 18,11,5,4,3,tube=False,reverse=True)
p.make("EnemyCore")

p = Part()
for side in ['Near','Far']:
    for end in ['Front','Back']:
        for joint in ['Strut','Runner','Root foot']:
            name = f"{side} {end}   /   {joint}"
            p.strip(name, BARK, 15,12,6,6)
            if joint=='Root foot':
                p.strip(name, BARK, 10,6,4,4,3,start=15*12+5*13*6)
            else:
                p.strip(name, BARK, 7,10,4,5,start=15*12+5*13*6)
p.make("WalkingRoots", POSES + WALK)

p = Part()
for side in ['Near','Far']:
    name=side+"   /   Recurved thorn"
    p.strip(name, CLAW, 53,16,24,8)
    p.strip(name, CLAW, 8,7,4,4,6,start=53*16)
    p.strip(name, CLAW, 5,6,3,4,5,start=53*16+6*8*7)
p.make("GrabClaw", POSES)

p = Part()
p.strip(gem.name, AMBER, 5,9,5,9)
for i in range(1,8):
    p.faces.extend([(0,i+1,i),(36,36+i,37+i)])
p.make("Resin")
print("Total triangles", total, flush=True)
assert total < 6700
path = out/'devils_purse.glb'
bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',use_selection=True,
    export_yup=True,export_extras=True,export_materials='NONE',export_vertex_color='ACTIVE',
    export_all_vertex_colors=True,export_animations=False,export_morph=True,
    export_morph_normal=True,export_texcoords=True,export_normals=True,export_tangents=False)
raw = path.read_bytes()
doc = json.loads(raw[20:20+struct.unpack_from('<I',raw,12)[0]])
assert len(doc['meshes'])==4 and 'animations' not in doc and 'skins' not in doc
for mesh in doc['meshes']:
    primitive, = mesh['primitives']
    assert {'COLOR_0','TEXCOORD_0','TEXCOORD_1'} <= primitive['attributes'].keys()
    assert len(primitive.get('targets',[])) == {'WalkingRoots':22,'GrabClaw':13}.get(mesh['name'],0)
