"""Blender 5.2 -b --factory-startup -P tools/author_pollenveil.py -- "Pollenveil - Lace Wake.blend" assets/enemies/pollenveil_presentation

Re-sample the study's corresponding grids. Keep one linked body, local
root deformations and hinge space, never the studio, cameras or travel.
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
actor = next(c for c in scene.collection.children if c.name.startswith("03   Slowing"))
parts = sorted((o for o in actor.all_objects if o.type == 'MESH'), key=lambda o:o.name)

# The first row contains the three patterned petals. The bottom row
# supplies two unmarked sails and the cutout lace (alpha kept separately).
atlas = np.zeros((1024, 1024, 4), dtype='f')
for i, name in enumerate(('Malachite Ray','Saffron Ray','Wisteria Ray','Malachite Silk','Wisteria Silk','Reticulum')):
    im = bpy.data.images[name+'.png']
    im.scale(340, 512)
    pixels = np.array(im.pixels[:], dtype='f').reshape(512,340,4)
    y = 0 if i >= 3 else 512
    x = 2+(i%3)*340
    if i == 5:
        # Retain the fine cell structure on the smaller mips. Store coverage
        # as opaque grayscale so the whole mesh uses one opaque depth pass.
        pixels[:,:,:3] = np.sqrt(pixels[:,:,3:4])
    pixels[:,:,3] = 1.
    atlas[y:y+512, x:x+340] = pixels
tex = bpy.data.images.new('Lace Wake',width=1024,height=1024,alpha=False)
tex.pixels.foreach_set(atlas.ravel())
tex.filepath_raw = str(out/'pinnae.png')
tex.file_format = 'PNG'
tex.save()

# Bake contact poses relative to the carrier, shared by all three strains.
samples = {}
for frame in (134, 1, 12, 23):
    scene.frame_set(frame)
    samples[frame] = {o.name:[k.value for k in o.data.shape_keys.key_blocks[1:]]
                      for o in parts if o.data.shape_keys}

def steps(m,n):
    return [round(m*i/n) for i in range(n+1)]

class Lattice:
    def __init__(self, label, keys):
        self.label = label
        self.keys = keys
        self.poses = [[] for _ in range(1+len(keys))]
        self.uv, self.tag, self.colors, self.faces = [], [], [], []

    def grid(self, o, stride, rows, cols, tissue, base=0, reverse=False):
        m = o.data
        uv = {loop.vertex_index:tuple(m.uv_layers.active.data[loop.index].uv) for loop in m.loops}
        color = m.color_attributes.get('Cambium')
        keys = m.shape_keys.key_blocks if m.shape_keys else None
        for j,row in enumerate(rows):
            for i,col in enumerate(cols):
                idx = base+stride*row+col
                vi = len(self.uv)
                v = m.vertices[idx].co
                self.poses[0].append(tuple(v))
                for key,dst in zip(self.keys,self.poses[1:]):
                    q = v.copy()
                    if isinstance(key,int):
                        for block,weight in zip(keys[1:], samples[key][o.name]):
                            q += (block.data[idx].co-v)*weight
                    elif keys:
                        name = "Nest" if key == "Cup for travel" and "Nest" in keys else key
                        if name in keys:
                            q = keys[name].data[idx].co
                    dst.append(tuple(q))
                self.colors.append(tuple(color.data[idx].color) if color else (1.,1.,1.,1.))
                self.uv.append(uv[idx])
                self.tag.append((tissue/16.,0.))
                if j and i:
                    n=len(cols)
                    f=(vi-n-1,vi-1,vi,vi-n)
                    self.faces.append(f[::-1] if reverse else f)

    def finish(self):
        mesh=bpy.data.meshes.new(self.label)
        tris=[t for a,b,c,d in self.faces for t in ((a,b,c),(a,c,d))]
        mesh.from_pydata(self.poses[0],[],tris)
        mesh.update()
        assert not mesh.validate() and all(p.area>1.e-14 for p in mesh.polygons)
        for name,values in (("Grain",self.uv),("Tissue",self.tag)):
            layer=mesh.uv_layers.new(name=name)
            for loop in mesh.loops:
                layer.data[loop.index].uv=values[loop.vertex_index]
        attr=mesh.color_attributes.new(name="Pigment",domain="POINT",type="FLOAT_COLOR")
        attr.data.foreach_set("color",np.array(self.colors,dtype="f").ravel())
        for p in mesh.polygons:p.use_smooth=True
        body=bpy.data.objects.new(self.label,mesh)
        scene.collection.objects.link(body)
        for key,pts in zip(["Basis"]+self.keys,self.poses):
            assert np.isfinite(pts).all()
            block=body.shape_key_add(name="Step"+str(key) if isinstance(key,int) else key.split()[0],from_mix=False)
            block.data.foreach_set("co",np.array(pts,dtype='f').ravel())
        print(self.label,len(self.uv),"vertices",len(tris),"triangles",flush=True)
        return body

roots=Lattice("PlantingRoots",[134,1,12,23])
bloom=Lattice("Corolla",["Cup for travel","Drift","Wake"])
for o in parts:
    if o.name.startswith('Load root'):
        roots.grid(o,37,steps(103,21),steps(36,7),0)
    elif o.name.startswith('Fork'):
        roots.grid(o,15,steps(43,6),steps(14,4),0)
    elif o.name.startswith('Torsion') and o.name.endswith('.1'):
        roots.grid(o,13,steps(79,12),steps(12,4),0)
    elif 'petal_index' in o:
        bloom.grid(o,45,[0,5,10,15,20,25,31,36,41,46,51,55,58,60],steps(44,7),8+o['petal_index'],reverse=True)
    elif o.name.startswith("Reticulum"):
        bloom.grid(o,29,[1,5,9,13,18,23,28,33,38,42,45],steps(28,4),4,reverse=True)
    elif o.name.startswith("Scallop") and "01." in o.name:
        bloom.grid(o,13,steps(18,3),steps(12,3),1,reverse=True)
    elif o.name.startswith("Calyx"):
        bloom.grid(o,13,steps(18,3),steps(12,2),5,reverse=True)
    elif o.name.startswith("Arching stamens"):
        for i in range(0,21,2):
            bloom.grid(o,9,[0,7,14,19,22],steps(8,3),2,i*23*9)
    elif o.name.startswith("21   Pearl"):
        for i in range(0,21,2):
            bloom.grid(o,15,[0,4,7,11],steps(14,5),3,i*12*15)
    elif o.name.startswith("Heart   /"):
        bloom.grid(o,33,steps(18,5),steps(32,9),1)

bpy.ops.object.select_all(action='DESELECT')
for lattice in (roots,bloom):
    body=lattice.finish()
    body.select_set(True)
    bpy.context.view_layer.objects.active=body
scene.frame_set(82)
path=out/'lace_wake.glb'
bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',use_selection=True,
    export_yup=True,export_materials='NONE',export_vertex_color='ACTIVE',
    export_all_vertex_colors=True,export_animations=False,export_morph=True,
    export_morph_normal=True,export_texcoords=True,export_normals=True,export_tangents=False)
raw=path.read_bytes()
doc=json.loads(raw[20:20+struct.unpack_from('<I',raw,12)[0]])
assert len(doc['meshes'])==2 and 'animations' not in doc and 'skins' not in doc
for mesh in doc['meshes']:
    assert len(mesh['primitives'])==1
    pm=mesh['primitives'][0]
    assert {'COLOR_0','TEXCOORD_0','TEXCOORD_1'} <= pm['attributes'].keys()
    assert len(pm['targets']) == (4 if mesh['name']=='PlantingRoots' else 3)
