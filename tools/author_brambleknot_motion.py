"""Prepare compatible Brambleknot motion geometry from immutable art inputs.

Blender --background --python this_file -- rolled.glb spread.glb output.blend output.glb
Use -- survey with the two source files to inspect them without exporting.
"""
import bpy
import json
import math
import sys
from mathutils import Vector


def import_mesh(path, name):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    objects = [o for o in bpy.data.objects if o not in before and o.type == "MESH"]
    assert len(objects) == 1, path
    obj = objects[0]
    obj.name = name
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    obj.data.calc_loop_triangles()
    bounds = [(min(v.co[i] for v in obj.data.vertices), max(v.co[i] for v in obj.data.vertices)) for i in range(3)]
    print("SOURCE", name, len(obj.data.vertices), len(obj.data.loop_triangles),
          len(obj.data.materials), "bounds", bounds, flush=True)
    return obj, bounds


args = sys.argv[sys.argv.index("--") + 1:]
survey = args[0] == "survey"
if survey:
    args = args[1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
rolled, rb = import_mesh(args[0], "Brambleknot source roll")
spread, sb = import_mesh(args[1], "Brambleknot source spread")
for image in bpy.data.images:
    print("TEXTURE", image.name, list(image.size), image.colorspace_settings.name, flush=True)
if survey:
    sys.exit(0)

assert len(args) == 5, "rolled, spread, editable blend, GLB, ground-support JSON"
runtime = rolled.copy()
runtime.data = rolled.data.copy()
bpy.context.collection.objects.link(runtime)
runtime.name = "BrambleBody"
runtime.data.name = "OpenWeaveCompatible"
bpy.ops.object.select_all(action="DESELECT")
runtime.select_set(True)
bpy.context.view_layer.objects.active = runtime
dec = runtime.modifiers.new("Approved silhouette reduction", "DECIMATE")
dec.ratio = 8000 / len(rolled.data.loop_triangles)
bpy.ops.object.modifier_apply(modifier=dec.name)
runtime.data.calc_loop_triangles()
triangles = len(runtime.data.loop_triangles)
assert 6000 <= triangles <= 9000, triangles
assert len(runtime.data.uv_layers) and len(runtime.data.materials) == 1

# Keep texture and all paired morph vertices on the same compatible mesh.
# The downloaded flat mesh is a dimensional/art reference, not a crossfade.
center = Vector([(lo + hi) / 2 for lo, hi in rb])
scale = .96 / max(hi - lo for lo, hi in rb)
for v in runtime.data.vertices:
    v.co = (v.co - center) * scale
base = [v.co.copy() for v in runtime.data.vertices]
R = .48
runtime.shape_key_add(name="Basis")
mat_width = 2.12
mat_depth = mat_width * (sb[1][1] - sb[1][0]) / (sb[0][1] - sb[0][0])
mat_thickness = mat_width * (sb[2][1] - sb[2][0]) / (sb[0][1] - sb[0][0])


def mat_point(p):
    # Upper and underside cane courses untwist in opposite directions
    # as the open weave lowers. This is a continuous deformation, not a
    # static squash or topology swap. Keep small irregularity in the rim.
    r = math.hypot(p.x, p.y)
    h = p.z / R
    angle = math.atan2(p.y, p.x)
    angle += .68 * h * (1 - .30 * min(1, r / R))
    radius = r * (1 + .10 * abs(h))
    return Vector((radius * math.cos(angle) * 2.42,
                   radius * math.sin(angle) * 1.48 + .075 * h,
                   p.z * .24 + .018 * math.sin(angle * 3) * min(1, r / R)))


flat = [mat_point(v) for v in base]
extent = [max(p[i] for p in flat) - min(p[i] for p in flat) for i in range(3)]
flat = [Vector((p.x * mat_width / extent[0], p.y * mat_depth / extent[1],
                p.z * mat_thickness / extent[2])) for p in flat]
print("TARGET MAT", mat_width, mat_depth, mat_thickness)


def tighten(p):
    return Vector((p.x * .91, p.y * .91, p.z * .80))


def brake(p):
    # Rim hooks flare as the mass catches. Expand the longest runners
    # preferentially, preserving recognizable surface and interior holes.
    distance = p.length
    rim = max(0., min(1., (distance - .20) / .30))
    splay = .12 * rim * rim
    return Vector((p.x * (1 + splay), p.y * (1 + splay), p.z * (.89 - .06 * rim)))


def bow(p):
    # A low, taut mat arches before release; the rim stays lower than its
    # intertwined middle and the whole mass travels together.
    radial = (p.x / (mat_width / 2)) ** 2 + (p.y / (mat_depth / 2)) ** 2
    return Vector((p.x * .94, p.y * .91, p.z + .16 * max(0., 1 - radial)))


poses = {"Tighten": [tighten(p) for p in base],
         "Brake": [brake(p) for p in base],
         "Unwind": flat,
         "Bow": [bow(p) for p in flat]}
for name, points in poses.items():
    key = runtime.shape_key_add(name=name)
    for vertex, point in zip(key.data, points):
        vertex.co = point

# Support samples: extrema for all authored shapes along 160 evenly
# spaced directions. The selected vertex identities remain compatible
# between morph states. Convert Blender Z-up to GLTF/Godot Y-up.
samples = set()
for shape in [base, *poses.values()]:
    for i in range(160):
        z = 1 - 2 * (i + .5) / 160
        phi = i * math.pi * (3 - math.sqrt(5))
        radial = math.sqrt(1 - z * z)
        direction = Vector((radial * math.cos(phi), radial * math.sin(phi), z))
        samples.add(max(range(len(shape)), key=lambda k: shape[k].dot(direction)))
    samples.add(min(range(len(shape)), key=lambda k: shape[k].z))


def godot(v):
    return [round(v.x, 6), round(v.z, 6), round(-v.y, 6)]


with open(args[4], "w", encoding="utf-8") as file:
    json.dump({"radius": R, "triangles": triangles,
               "morphs": list(poses),
               "samples": [[godot(base[i]), *[godot(shape[i] - base[i]) for shape in poses.values()]]
                           for i in sorted(samples)]}, file, separators=(",", ":"))
print("RUNTIME", len(runtime.data.vertices), triangles, "support points", len(samples), flush=True)

# An editable review timeline uses the very same compatible shape keys.
# Source downloads stay present but hidden, and are never exported.
for ref in (rolled, spread):
    ref.hide_render = True
    ref.hide_set(True)
    ref.select_set(False)
scene = bpy.context.scene
scene.render.fps = 24
scene.frame_start, scene.frame_end = 1, 193
runtime.rotation_mode = "XYZ"
key_names = list(poses)


def animate(frame, weights, travel=0., roll=0., rise=0.):
    for name, weight in zip(key_names, weights):
        shape = runtime.data.shape_keys.key_blocks[name]
        shape.value = weight
        shape.keyframe_insert(data_path="value", frame=frame)
    rotation = mathutils_rotation(roll)
    coords = [base[i] + sum(((poses[n][i] - base[i]) * w for n, w in zip(key_names, weights)), Vector())
              for i in samples]
    low = min((rotation @ p).z for p in coords)
    runtime.location = (0, -travel, -low + rise)
    runtime.rotation_euler = (roll, 0, 0)
    runtime.keyframe_insert(data_path="location", frame=frame)
    runtime.keyframe_insert(data_path="rotation_euler", frame=frame)


def mathutils_rotation(roll):
    from mathutils import Matrix
    return Matrix.Rotation(roll, 3, "X")


# Roll anticipation, actual no-slip roll distance, planted brake; then
# independent large-mat motion study. All gameplay timing is evaluated
# separately by the Godot host; these are the review beats only.
for frame, weights, travel, roll, rise in [
    (1, (0, 0, 0, 0), 0, 0, 0),
    (16, (1, 0, 0, 0), 0, 0, 0),
    (20, (.65, 0, 0, 0), .45, .45 / R, 0),
    (28, (0, 0, 0, 0), 3.0, 3.0 / R, 0),
    (34, (0, 1, 0, 0), 3.0, 3.0 / R, 0),
    (55, (0, 1, 0, 0), 3.0, 3.0 / R, 0),
    (67, (0, 0, 0, 0), 3.0, 3.0 / R, 0),
    (84, (0, 0, 0, 0), 0, 0, 0),
    (100, (0, 0, 1, 0), 0, 0, 0),
    (110, (0, 0, 0, 1), 0, 0, 0),
    (117, (0, 0, 1, 0), .4, 0, .45),
    (123, (0, 0, 1, 0), 1.4, 0, .85),
    (132, (0, 0, 1, 0), 2.8, 0, 0),
    (138, (0, 0, 1, 0), 2.8, 0, 0),
    (156, (0, .25, 0, 0), 2.8, 0, 0),
    (169, (0, 0, 0, 0), 2.8, 0, 0),
    (193, (0, 0, 0, 0), 2.8, 0, 0),
]:
    animate(frame, weights, travel, roll, rise)
for name, frame in [("Roll load", 16), ("Roll brake", 34), ("Spread study", 84),
                    ("Mat tension", 110), ("Mat landing", 132), ("Knot restored", 169)]:
    scene.timeline_markers.new(name, frame=frame)
scene.frame_set(1)
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=args[2])

# Export the mesh/morph data at a centered, neutral transform. The live
# presentation samples the same keys; no authored root movement is used.
runtime.animation_data_clear()
runtime.data.shape_keys.animation_data_clear()
runtime.location = (0, 0, 0)
runtime.rotation_euler = (0, 0, 0)
for name in key_names:
    runtime.data.shape_keys.key_blocks[name].value = 0.
bpy.ops.export_scene.gltf(filepath=args[3], export_format="GLB", use_selection=True,
                          export_animations=False, export_morph=True, export_morph_normal=True)
print("PASS: one compatible optimized roll/mat mesh", flush=True)
