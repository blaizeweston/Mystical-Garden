"""Bake the approved Catch and Cast study in place, retaining the shared UV body.

Blender 5.2 -b "Brambleknot - Catch and Cast.blend" -P tools/bake_brambleknot_canes.py -- output.glb
The source remains unchanged. Motion Study 04 uses twelve 21-station canes.
"""
import sys
import bpy
from mathutils import Matrix, Vector

scene = bpy.context.scene
src = bpy.data.objects["Open weave • twelve free lengths"]
heart = bpy.data.objects["Heart of the knot"]
skeleton = src.parent
scene.frame_set(0)
assert len(src.data.vertices) == 14784 and len(skeleton.data.bones) == 252

# Resample the authored rings without welding across vines or their UV seams.
vertices, faces, mapping = [], [], []
def tube(first, stride, rows, sides):
    start = len(vertices)
    width = len(sides)
    for r, row in enumerate(rows):
        for c, col in enumerate(sides):
            old = first + row * stride + col
            mapping.append(old)
            vertices.append(src.data.vertices[old].co.copy())
            k = len(vertices) - 1
            if r and c:
                faces.append((k - width - 1, k - 1, k, k - width))
    faces.append(tuple(range(start, start + width - 1)))
    faces.append(tuple(reversed(range(len(vertices) - width, len(vertices) - 1))))

offset = 0
for cane in range(12):
    tube(offset, 10, range(0, 41, 2), [0, 1, 3, 4, 6, 8, 9])
    offset += 410
    # Keep one winding cord, the returning loop, barbs and leaf silhouette.
    tube(offset, 6, [0, 3, 6, 9, 12, 15, 18, 21, 24, 27, 31], [0, 2, 3, 5])
    offset += 384
    tube(offset, 7, range(0, 29, 2), [0, 2, 4, 6])
    offset += 203
    for node in range(5):
        tube(offset, 7, [0, 2, 4], [0, 2, 4, 6])
        offset += 35
        if node == 2 or (node == 0 and cane % 2) or (node == 3 and cane in [4,5,6,7,10,11]):
            for _ in range(2):
                first = len(vertices)
                for i in [1, 6, 7, 8, 13]:
                    mapping.append(offset + i)
                    vertices.append(src.data.vertices[offset+i].co.copy())
                for tri in [(0,2,1), (0,3,2), (1,2,4), (2,3,4)]:
                    faces.append(tuple(first+k for k in tri))
                offset += 15
assert offset == len(src.data.vertices)
mesh = bpy.data.meshes.new("Hooked canes")
mesh.from_pydata(vertices, [], faces)
mesh.update()
mesh.calc_loop_triangles()
for face in mesh.polygons:
    face.use_smooth = True
uvs = {loop.vertex_index: src.data.uv_layers.active.data[loop.index].uv.copy()
       for loop in src.data.loops}
uv = mesh.uv_layers.new(name="Grain")
for loop in mesh.loops:
    uv.data[loop.index].uv = uvs[mapping[loop.vertex_index]]
colors = mesh.color_attributes.new("Bast", "FLOAT_COLOR", "POINT")
for i, index in enumerate(mapping):
    colors.data[i].color = src.data.color_attributes["Bast"].data[index].color
mesh.materials.append(src.data.materials[0])
skin = bpy.data.objects.new("BrambleCanes", mesh)
scene.collection.objects.link(skin)

# Drop every second joint. Split its weight between the adjacent retained ones.
arm = bpy.data.armatures.new("Weave")
rig = bpy.data.objects.new("Twine", arm)
scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")
for bone in skeleton.data.bones:
    if int(bone.name[-2:]) % 2 == 0:
        new = arm.edit_bones.new(bone.name)
        new.head, new.tail = bone.head_local, bone.tail_local
        new.align_roll(bone.matrix_local.col[2].xyz)
bpy.ops.object.mode_set(mode="OBJECT")
skin.parent = rig
skin.modifiers.new("Cane skin", "ARMATURE").object = rig
for bone in arm.bones:
    skin.vertex_groups.new(name=bone.name)
for i, old in enumerate(mapping):
    for group in src.data.vertices[old].groups:
        name = src.vertex_groups[group.group].name
        j = int(name[-2:])
        stations = [j-1,j+1] if j % 2 else [j]
        for n in stations:
            skin.vertex_groups[name[:-2]+f"{n:02}"].add([i], group.weight/len(stations), "ADD")

# Body marker drives only the existing mesh, never the actor or its collider.
pose = bpy.data.objects.new("KnotPose", None)
scene.collection.objects.link(pose)
old_q = {}
def key(node, transform, frame):
    p, q, scale = transform.decompose()
    if node.name in old_q and old_q[node.name].dot(q) < 0:
        q.negate()
    old_q[node.name] = q.copy()
    node.rotation_mode = "QUATERNION"
    node.location, node.rotation_quaternion, node.scale = p, q, scale
    for field in ["location","rotation_quaternion","scale"]:
        node.keyframe_insert(field, frame=frame)

pairs = [(b, b.bone.matrix_local.inverted(), skeleton.pose.bones[b.name]) for b in rig.pose.bones]
for start, length, size in [(0,87,.73), (96,104,1.45), (207,109,1.45)]:
    for f in range(length):
        frame = start + f
        scene.frame_set(frame)
        t = f / 30
        distance = 2.7 * min(1,max(0,(t-1.28)/.78)) - 1.35 if start==207 else 3.6 * min(1,max(0,(t-.75)/.60)) - 1.8
        local = Matrix.Scale(1/size, 4) @ Matrix.Translation(Vector((0,distance,0)))
        key(pose, local @ heart.matrix_world, frame)
        for b, inv, source in pairs:
            key(b, inv @ local @ source.matrix, frame)

bpy.ops.object.select_all(action="DESELECT")
for node in [skin, rig, pose]:
    node.select_set(True)
scene.frame_set(0)
bpy.ops.export_scene.gltf(filepath=sys.argv[-1], export_format="GLB", use_selection=True,
    export_animations=True, export_animation_mode="SCENE", export_anim_scene_split_object=False,
    export_force_sampling=True, export_frame_range=True, export_vertex_color="ACTIVE",
    export_materials="EXPORT", export_yup=True)
print("EXPORTED", len(arm.bones), "joints", len(mesh.loop_triangles), "triangles")
