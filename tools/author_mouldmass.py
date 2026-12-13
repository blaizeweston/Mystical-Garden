"""Blender 5.2 -b -P tools/author_mouldmass.py -- master.blend assets/enemies/mouldmass_presentation

Read the Rootglass master in memory. Bake the amber beneath the wet reflection,
then sample its ring / lamina grids with the same indices in every pose.
"""
import sys
from pathlib import Path

import bpy
import bmesh

source, destination = map(Path, sys.argv[sys.argv.index("--") + 1:])
destination.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(source.resolve()), load_ui=False)
scene = bpy.context.scene
scene.frame_set(48)
mantle = next(o for o in scene.objects if o.name.startswith("Outer mantle"))
leaves = sorted((o for o in scene.objects if "pleated lamina" in o.name), key=lambda o: o.name)
assert len(mantle.data.vertices) == 2 + 47 * 148 and len(leaves) == 4
# The root fan, bubbles, secondary submerged leaves and leaf veins belong in a
# single projection in rest space. Keep the sun and moving specular in Godot.
for o in scene.objects:
    if o.type == 'LIGHT':
        o.data.specular_factor = 0.
        o.visible_glossy = False
    elif o.name.startswith("Studio slate"):
        o.hide_render = True
for mat in bpy.data.materials:
    if not mat.node_tree:
        continue
    for n in mat.node_tree.nodes:
        if n.type == 'BSDF_PRINCIPLED':
            n.inputs["Coat Weight"].default_value = 0.
            n.inputs["Specular IOR Level"].default_value = .05
scene.camera = next(o for o in scene.objects if o.type == 'CAMERA' and o.name.startswith("B "))
span = 3.08
scene.camera.data.ortho_scale = span
scene.camera.location = (0, 0, 7)
scene.camera.rotation_euler = (0, 0, 0)
scene.render.resolution_x = scene.render.resolution_y = 1024
scene.render.film_transparent = True
scene.render.image_settings.color_mode = "RGB"
scene.render.filepath = str(destination.resolve() / 'rootglass.png')
scene.cycles.samples = 48
scene.cycles.seed = 404
prefs = bpy.context.preferences.addons["cycles"].preferences
prefs.compute_device_type = "OPTIX"
prefs.get_devices()
for device in prefs.devices:
    device.use = device.type == "OPTIX"
scene.cycles.device = "GPU" if any(d.use for d in prefs.devices) else "CPU"
bpy.ops.render.render(write_still=True)

# Continuous outer lip, closed underside and two raised foliage islands.
# All three use the same material and vertex correspondence.
positions = [[] for _ in range(5)]
uv, data, faces = [], [], []

def sample(obj, index, leaf=False):
    p = obj.data.vertices[index].co
    uv.append((.5+p.x/span, .5+p.y/span))
    rim = 0. if leaf else obj.data.attributes["Meniscus"].data[index].value
    data.append((rim, .0 if leaf else 1.))
    for xyz, key in zip(positions, obj.data.shape_keys.key_blocks):
        v = key.data[index].co.copy()
        if leaf and xyz is not positions[1]:
            v.z += .008
        xyz.append(tuple(v))

sample(mantle, 0)
count = 74
rings = [2, 5, 8, 11, 14, 17, 20, 23, 26, 29, 32, 34, 36, 38, 40, 42, 44]
for j, ring in enumerate(rings):
    for i in range(count):
        sample(mantle, 1 + (ring-1)*148 + i*2)
        k = 1+j*count+i
        l = 1+j*count+(i+1)%count
        faces.append((k-count,l-count,l,k) if j else (0,l,k))
sample(mantle, len(mantle.data.vertices)-1)
end = len(uv)-1
for i in range(count):
    faces.append((end,end-count+i,end-count+(i+1)%count))
for leaf in leaves[:2]:
    for j in range(18):
        for i in range(11):
            sample(leaf, j*2*21+i*2, True)
            k = len(uv)-1
            if i and j:
                faces.append((k-12,k-1,k,k-11))

mesh = bpy.data.meshes.new("Rootglass")
mesh.from_pydata(positions[0], [], faces)
mesh.update()
for name, values in (("Rest", uv), ("RimAndLeaf", data)):
    layer = mesh.uv_layers.new(name=name)
    for loop in mesh.loops:
        layer.data[loop.index].uv = values[loop.vertex_index]
for poly in mesh.polygons:
    poly.use_smooth = True
body = bpy.data.objects.new("MouldmassBody", mesh)
scene.collection.objects.link(body)
for name, coords in zip(("Basis","Fold","Buckle","Gather","Rush"),positions):
    key = body.shape_key_add(name=name, from_mix=False)
    for point, co in zip(key.data,coords):
        point.co = co
    key.value = 0
bm = bmesh.new()
bm.from_mesh(mesh)
bmesh.ops.triangulate(bm, faces=list(bm.faces))
assert all(p.calc_area() > 1.e-12 for p in bm.faces)
assert len(bm.faces) <= 3400
print("Rootglass",len(bm.verts),"vertices",len(bm.faces),"triangles")
bm.free()
bpy.ops.object.select_all(action="DESELECT")
body.select_set(True)
bpy.context.view_layer.objects.active = body
bpy.ops.export_scene.gltf(filepath=str(destination.resolve() / "rootglass.glb"),
                          export_format="GLB", use_selection=True, export_yup=True,
                          export_animations=False, export_materials="NONE",
                          export_morph=True, export_morph_normal=True, export_texcoords=True,
                          export_normals=True, export_tangents=False)
