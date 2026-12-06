"""Create editable Thornweft morph animation and a runtime GLB from the untouched source.

Blender --background --python this_file -- source.glb study.blend runtime.glb
"""
import bpy
import sys
import math
from mathutils import Vector

source, study, runtime = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=source)
body = next(o for o in bpy.data.objects if o.type == "MESH")
bpy.context.view_layer.objects.active = body
body.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
mesh = body.data
mesh.calc_loop_triangles()
raw = [v.co.copy() for v in mesh.vertices]
print("Source vertices", len(raw), "triangles", len(mesh.loop_triangles), flush=True)
origin = Vector((0, .10, min(v.z for v in raw)))
scale = .90
for v, p in zip(mesh.vertices, raw):
    v.co = (p - origin) * scale
body.name = "ThornweftBody"
mesh.name = "Thornweft_OneConnectedSurface"
body.shape_key_add(name="Basis", from_mix=False)

def smooth(a, b, x):
    t = max(0., min(1., (x-a)/(b-a)))
    return t*t*(3.-2.*t)

def weights(p):
    x, y, z = p
    front = 1.-smooth(-.33, -.04, y)
    low = 1.-smooth(-.62, -.40, z)
    tip = front * low
    center = 1.-smooth(.16, .39, abs(x))
    mantle = (1.-smooth(-.19, .06, y))*smooth(-.77,-.57,z)*(1.-smooth(-.41,-.21,z))
    crown = smooth(-.22, .63, z)
    return tip, center, mantle, crown

# Local masks are continuous across the source's UV splits. Preserve all
# source triangles and materials, and articulate the connected mantle/tips.
def displacement(p, name):
    x,y,z=p
    tip,center,mantle,crown=weights(p)
    if name=="MantleLift":
        return Vector((0, .028*mantle, .13*mantle))
    if name=="Gather":
        return Vector((-.09*x*tip, .14*tip, .065*tip))
    if name=="Reach":
        return Vector((-x*tip*center*.91, -.105*tip*center, -.045*tip*center))
    if name=="Curl":
        return Vector((.06*tip*math.sin(x*9), .11*tip, .035*tip))
    if name=="CrownLeft":
        return Vector((-.13*crown, .035*crown, -.035*crown))
    if name=="CrownRight":
        return Vector((.13*crown, -.045*crown, -.035*crown))
    return Vector()

names=["MantleLift","Gather","Reach","Curl","CrownLeft","CrownRight"]
keys=[]
for name in names:
    key = body.shape_key_add(name=name, from_mix=False)
    for vertex,p in zip(key.data,raw):
        vertex.co = (p-origin+displacement(p,name))*scale
        # Never drag the planted ground contact below the authored floor.
        vertex.co.z = max(0.,vertex.co.z)
    keys.append(key)
print("Morph coverage", {n:sum(displacement(p,n).length>.015 for p in raw) for n in names},flush=True)

# Editable motion study: anticipation, extension, live hold and recoil. The
# runtime samples these same local shapes from actual encounter phases.
bpy.context.scene.render.fps=60
bpy.context.scene.frame_start=1
bpy.context.scene.frame_end=286
poses=[
    (1, (0,0,0,0,0,0)),
    (25,(.45,.32,0,0,.12,0)),
    (61,(1,1,0,0,.40,0)),
    (73,(.85,.1,1,0,0,.58)),
    (115,(.32,0,1,0,.16,0)),
    (235,(.32,0,1,0,0,.12)),
    (250,(.18,0,.55,.8,.12,0)),
    (274,(0,0,0,.4,0,.08)),
    (286,(0,0,0,0,0,0)),
]
for frame,values in poses:
    for key,value in zip(keys,values):
        key.value=value
        key.keyframe_insert(data_path="value",frame=frame)
bpy.context.scene.frame_set(1)
if body.data.shape_keys.animation_data and body.data.shape_keys.animation_data.action:
    body.data.shape_keys.animation_data.action.name="Thornweft_Opening_Extend_Retract"
bpy.ops.wm.save_as_mainfile(filepath=study)
# The runtime owns phase sampling. Export neutral shapes; do not play a
# parallel Blender timeline or embed an autonomous animation.
body.data.shape_keys.animation_data_clear()
for key in keys:key.value=0
bpy.ops.export_scene.gltf(filepath=runtime,export_format="GLB",export_animations=False,export_morph=True,export_morph_normal=True)
print("Saved",study,runtime,flush=True)
