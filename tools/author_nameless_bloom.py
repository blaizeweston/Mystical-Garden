"""Blender 5.2 -b -t 8 --factory-startup -P tools/author_nameless_bloom.py -- "The Nameless Bloom.blend" assets/enemies/nameless_bloom

Resample the approved study's surface grids with shared indices across poses.
The Blender scene, lights, timing tracks, diagnostic garden and cameras stay out.
"""
import json
from pathlib import Path
import struct
import sys

import bpy
import numpy as np

source, out = [Path(arg).resolve() for arg in sys.argv[sys.argv.index("--")+1:]]
out.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(source), load_ui=False)
scene = bpy.context.scene


class Surface:
    def __init__(self, times):
        self.poses = {name: [] for name in times}
        self.faces, self.uv, self.pigment, self.kind = [], [], [], []

    def grid(self, start, rows, columns, steps, across, wrap, tag=0):
        # Keep the thin central stripe at every LOD. Tubes use a shared seam.
        base = len(self.uv)
        x = across if type(across) == list else np.rint(np.linspace(0, columns-int(not wrap), across, endpoint=not wrap)).astype(int)
        y = np.rint(np.linspace(0, rows-1, steps+1)).astype(int)
        ids = np.array([start + int(r)*columns + int(c) for r in y for c in x])
        for key, pose in self.poses.items():
            pose.extend(samples[key][ids])
        self.pigment.extend(colors[ids])
        self.uv.extend(uvs[ids])
        self.kind.extend([(tag, 0.)]*len(ids))
        for r in range(steps):
            for j in range(len(x) if wrap else len(x)-1):
                a = base + r*len(x)+j
                b = base + r*len(x)+(j+1)%len(x)
                c, d = b+len(x), a+len(x)
                self.faces.extend([(a,b,c),(a,c,d)] if wrap else [(a,d,c),(a,c,b)])
        if wrap:
            end = base+steps*len(x)
            for i in range(1,len(x)-1):
                self.faces.extend([(base,base+i+1,base+i),(end,end+i,end+i+1)])
        return start+rows*columns

    def publish(self, name):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(self.poses['Rest'], [], self.faces)
        for key, data in [('Fibre', self.uv), ('Family', self.kind)]:
            layer = mesh.uv_layers.new(name=key)
            indices = np.empty(len(mesh.loops), dtype=np.int32)
            mesh.loops.foreach_get('vertex_index',indices)
            layer.data.foreach_set('uv', np.array(data,dtype='f')[indices].ravel())
        attr = mesh.color_attributes.new(name='Pigment', domain='POINT', type='FLOAT_COLOR')
        attr.data.foreach_set('color', np.array(self.pigment,dtype='f').ravel())
        mesh.polygons.foreach_set("use_smooth",np.ones(len(self.faces),dtype=bool))
        mesh.update()
        obj = bpy.data.objects.new(name, mesh)
        scene.collection.objects.link(obj)
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        for key, points in self.poses.items():
            block = obj.shape_key_add(name=key, from_mix=False)
            block.data.foreach_set('co',np.array(points,dtype='f').ravel())
        print(name, len(self.faces), 'triangles', flush=True)


for small, filename in [(False,'mourning_star'),(True,'bed_guardian')]:
    actors = next(c for c in scene.collection.children if c.name.startswith('02' if small else '01'))
    anchor = next(o for o in actors.objects if o.parent is None)
    times = {'Rest':1,'Gather':228 if small else 375,'Recoil':393,'Answer':236 if small else 231,
             'Breathe':316 if small else 11}
    if small:
        times['Bud'] = 263
    body, veil, core = [Surface(times) for _ in range(3)]
    for obj in actors.objects:
        if obj.type!='MESH':
            continue
        label = obj.name.split('.')[0].split('   /')[0]
        if label in ['Moss cushions','Lichen ladders','Opal fibres','Pollen tips','Sepals']:
            continue
        mesh = obj.data
        colors = np.array([v.color[:] for v in mesh.color_attributes['Pigment'].data])
        uvs = np.zeros((len(colors),2))
        for loop in mesh.loops:
            uvs[loop.vertex_index] = mesh.uv_layers.active.data[loop.index].uv[:]
        samples = {}
        for key, f in times.items():
            scene.frame_set(f)
            evaluated = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
            transform = np.array(anchor.matrix_world.inverted() @ evaluated.matrix_world)
            points = np.empty(len(colors)*3,dtype=np.float32)
            evaluated.data.vertices.foreach_get('co',points)
            samples[key] = points.reshape((-1,3)) @ transform[:3,:3].T + transform[:3,3]
        if label=='Sickle':
            across = [0,10,22,27,30,34,38,42,46,49,54,65,76] if not small else [0,17,26,31,38,45,50,59,76]
            body.grid(0,53,77,14 if small else 21,across,False,.55)
        elif label in ['Veil','Chalice']:
            dest = veil if label=='Veil' else body
            dest.grid(0,33,41,7 if small else 11,6 if small else 9,False,.90)
        elif label=='Radial rootstock':
            stride = 3*23*13+13*8
            for i in range(0,12,2 if small else 1):
                body.grid(i*stride,23,13,5 if small else 8,5 if small else 6,True)
                if not small and i%2==0:
                    body.grid(i*stride+23*13,23,13,7,4,True)
        elif label=='Braided stem':
            for i in range(5 if small else 9):
                body.grid(i*40*(16+7*2),40,16,9 if small else 12,6,True)
        elif label=='Basal rosette':
            for i in range(0,len(colors),20*13*(2 if small else 1)):
                body.grid(i,20,13,4,4,False,.19)
        elif label=='Shepherd hook and stamens':
            body.grid(0,39,12,14 if small else 20,5 if small else 7,True,.28)
            if not small:
                body.grid(39*12,20,8,10,4,True,.28)
        elif label=='Tear of light':
            core.grid(0,20,12,7 if small else 11,8 if small else 12,True)
        elif label=='Sinew':
            body.grid(0,18,8,7,4,True,.27)
        elif label=='Pendant twigs':
            k = body.grid(0,13,8,6,4,True,.27)
            for _ in range(11):
                k = body.grid(k,6,5,2,3,True,.27)
        elif label=='Sleeping flowers':
            for i in range(11):
                body.grid(i*20*12,20,12,4,5,True,.33)
        else:
            raise ValueError(obj.name)
    bpy.ops.object.select_all(action='DESELECT')
    for layer, name in [(body,'Corolla'),(veil,'Moonveil'),(core,'Seed')]:
        layer.publish(filename+'_'+name)
    path = out/(filename+'.glb')
    bpy.ops.export_scene.gltf(filepath=str(path), export_format='GLB', use_selection=True,
        export_yup=True, export_materials='NONE', export_vertex_color='ACTIVE',
        export_all_vertex_colors=True, export_animations=False, export_morph=True,
        export_morph_normal=True, export_texcoords=True, export_normals=True, export_tangents=False)
    raw = path.read_bytes()
    doc = json.loads(raw[20:20+struct.unpack_from('<I',raw,12)[0]])
    assert len(doc['meshes'])==3 and all(x not in doc for x in ('animations','skins','images'))
    for mesh in doc['meshes']:
        prim, = mesh['primitives']
        assert {'COLOR_0','TEXCOORD_0','TEXCOORD_1'} <= prim['attributes'].keys()
        assert mesh['extras']['targetNames']==list(times)[1:]
    print('TOTAL',filename,sum(len(x.faces) for x in [body,veil,core]),len(raw),flush=True)
