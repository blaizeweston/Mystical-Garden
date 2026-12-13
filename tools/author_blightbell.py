"""Blender 5.2 -b --factory-startup -P tools/author_blightbell.py -- "Blightbell - High Cast.blend" assets/enemies/blightbell_presentation

Sample corresponding rows from the authored grids. The two meshes keep the
original pedicel transform and native shape keys. No studio or flight path.
"""
import json
import struct
import sys
from pathlib import Path
import bpy
import numpy as np
from mathutils import Vector

source, folder = [Path(x).resolve() for x in sys.argv[sys.argv.index('--') + 1:]]
folder.mkdir(exist_ok=True, parents=True)
bpy.ops.wm.open_mainfile(filepath=str(source), load_ui=False)
s = bpy.context.scene
s.frame_set(1)
objects = sorted([o for o in s.objects if o.type == 'MESH' and o.parent], key=lambda o: o.name)
pivot = next(o for o in s.objects if o.name.startswith("02   Pedicel"))
# 2:1 slices, equidistant with the rest and furled UVs. Keep the denser throat
# separate on backfaces without duplicating the solidify lining.
atlas = bpy.data.images.new("Veins", width=1024, height=1024, alpha=False)
pixels = []
for name in ("Throat", "Lacquer"):
    tex = bpy.data.images[name + ".png"]
    tex.scale(1024,512)
    pixels.append(np.array(tex.pixels[:], dtype="f"))
atlas.pixels.foreach_set(np.concatenate(pixels))
atlas.filepath_raw = str(folder / "veins.png")
atlas.file_format = "PNG"
atlas.save()

def steps(m,n):
    return [round(m*i/n) for i in range(n+1)]

def part(label, driver):
    src = next(o for o in objects if o.name.startswith(driver))
    keys = src.data.shape_keys.key_blocks
    poses = [[] for _ in keys]
    faces, pigment, uv, tags = [], [], [], []

    def grid(o, stride, rows, cols, kind, reverse=False):
        m = o.data
        uvmap = m.uv_layers.active
        coords = {}
        if uvmap:
            for loop in m.loops:
                coords[loop.vertex_index] = tuple(uvmap.data[loop.index].uv)
        color = m.color_attributes["Pigment"]
        for j,row in enumerate(rows):
            for i,col in enumerate(cols):
                idx = stride*row + col
                vi = len(uv)
                for k,dst in zip(keys,poses):
                    block = m.shape_keys.key_blocks.get(k.name) if m.shape_keys else None
                    dst.append(tuple((block.data if block else m.vertices)[idx].co))
                base = color.data[idx].color
                pigment.append((*base[:3],1.))
                uv.append(coords.get(idx,(i/(len(cols)-1),j/(len(rows)-1))))
                tags.append((kind/8,0.))
                if j and i:
                    n = len(cols)
                    face = (vi-n-1,vi-1,vi,vi-n)
                    faces.append(face[::-1] if reverse else face)

    for o in objects:
        name = o.name
        if label == "Bast":
            if name.startswith("Heartstrand"):
                big = int(name[-2:])<=3
                grid(o,25 if big else 11,steps(136,24 if big else 15),steps(24,7) if big else steps(10,4),0,True)
            elif name.startswith("Root heel"):
                grid(o,23,steps(21,6),steps(22,7),0,True)
            elif name.startswith("Wandering root"):
                grid(o,17,steps(56,9),steps(16,5),0,True)
            elif name.startswith("Feeder") and name.endswith(".1"):
                grid(o,10,steps(len(o.data.vertices)//10-1,4),steps(9,3),0,True)
            elif name.startswith("Free bast"):
                grid(o,11,steps(len(o.data.vertices)//11-1,8),steps(10,4),0,True)
            elif name.startswith(("High pennon","Sage")) and "midrib" not in name:
                grid(o,29,steps(52,8),steps(28,4),1)
        elif name.startswith("Corolla"):
            grid(o,217,[0,5,11,19,26,34,41,48,55,61,66,70,73,76],steps(216,54),2)
        elif name.startswith("Silk overskirt"):
            grid(o,23,steps(39,8),steps(22,5),3)
        elif name.startswith("Sepal"):
            grid(o,23,steps(39,7),[0,5,11,17,22],4)
        elif name.startswith("Calyx"):
            grid(o,97,steps(24,3),steps(96,12),4)
        elif name.startswith("Scalloped"):
            grid(o,13,steps(264,54),[0,3,6,9,12],5,True)
        elif name.startswith("Attached drop") and int(name[-2:])<=6:
            # Keep the hanging beads in the flower draw. The tip folds
            # into the lip as it closes. Flight is rendered by the game.
            transform = pivot.matrix_world.inverted() @ o.matrix_world
            for j,row in enumerate([0,4,10,15,18,20]):
                for i,col in enumerate([0,4,8,12,16,20]):
                    vi=len(uv)
                    p=transform @ o.data.vertices[row*21+col].co
                    poses[0].append(tuple(p))
                    for dst in poses[1:]:
                        dst.append(tuple(Vector((0,0,-.08))+p*.005))
                    pigment.append((.45,.025,.94,1.))
                    uv.append((i/5,j/5))
                    tags.append((6/8,0.))
                    if j and i:faces.append((vi-7,vi-1,vi,vi-6))
    mesh = bpy.data.meshes.new(label)
    triangles = [t for a,b,c,d in faces for t in [(a,b,c),(a,c,d)]]
    mesh.from_pydata(poses[0], [], triangles)
    mesh.update()
    assert not mesh.validate() and all(p.area>1e-13 for p in mesh.polygons)
    for name,values in (("Veins",uv),("Tissue",tags)):
        layer=mesh.uv_layers.new(name=name)
        for loop in mesh.loops:
            layer.data[loop.index].uv=values[loop.vertex_index]
    attr=mesh.color_attributes.new(name="Pigment",domain="POINT",type="FLOAT_COLOR")
    attr.data.foreach_set("color",np.array(pigment,dtype="f").ravel())
    for p in mesh.polygons:p.use_smooth=True
    body=bpy.data.objects.new(label,mesh)
    s.collection.objects.link(body)
    for k,coords in zip(keys,poses):
        assert np.isfinite(coords).all()
        block=body.shape_key_add(name=k.name,from_mix=False)
        block.slider_min=k.slider_min
        block.data.foreach_set("co",np.array(coords,dtype="f").ravel())
    print(label,len(uv),"vertices",len(triangles),"triangles",flush=True)
    return body,src

stem,cane=part("Bast","Heartstrand")
bell,corolla=part("Veil","Corolla")
for frame in range(1,121):
    s.frame_set(frame)
    bell.location=pivot.location
    bell.rotation_euler=pivot.rotation_euler
    for prop in ("location","rotation_euler"):
        bell.keyframe_insert(prop,frame=frame)
    for body,src in [(stem,cane),(bell,corolla)]:
        for k in list(body.data.shape_keys.key_blocks)[1:]:
            k.value=src.data.shape_keys.key_blocks[k.name].value
            k.keyframe_insert("value",frame=frame)
s.frame_set(1)
bpy.ops.object.select_all(action="DESELECT")
for node in (stem,bell):node.select_set(True)
bpy.context.view_layer.objects.active=stem
bpy.ops.export_scene.gltf(filepath=str(folder/"widows_veil.glb"),export_format="GLB",
    use_selection=True,export_yup=True,export_materials="NONE",export_vertex_color="ACTIVE",
    export_all_vertex_colors=True,export_animations=True,export_animation_mode="SCENE",
    export_frame_range=True,export_morph=True,export_morph_normal=True,
    export_texcoords=True,export_normals=True,export_tangents=False)

# Blender's scene mode emits one animation per mesh. Pack those synchronized
# tracks into one clip so playback and backward seek use one shared clock.
path = folder/"widows_veil.glb"
raw = path.read_bytes()
size = struct.unpack_from("<I",raw,12)[0]
doc = json.loads(raw[20:20+size])
assert len(doc["meshes"])==2 and all("COLOR_0" in m["primitives"][0]["attributes"] for m in doc["meshes"])
clip = {"name":"HighCast","channels":[],"samplers":[]}
for action in doc["animations"]:
    for channel in action["channels"]:
        channel["sampler"] += len(clip["samplers"])
        clip["channels"].append(channel)
    clip["samplers"].extend(action["samplers"])
assert sorted(c["target"]["path"] for c in clip["channels"])==["rotation","translation","weights","weights"]
doc["animations"]=[clip]
data=json.dumps(doc,separators=(",",":")).encode()
data+=b" "*(-len(data)%4)
path.write_bytes(raw[:8]+struct.pack("<II",len(raw)-size+len(data),len(data))+raw[16:20]+data+raw[20+size:])
