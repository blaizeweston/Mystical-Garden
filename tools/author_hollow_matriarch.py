"""Bake the approved Briar Widow object keys to two in-place, single-surface skins.

Blender 5.2 -b "The Briar Widow.blend" --python-exit-code 1 -P tools/author_hollow_matriarch.py
The editable scene and its cameras, guides and second demonstration twin stay intact.
"""
import re
from pathlib import Path

import bpy
from mathutils import Matrix

DEST = Path(__file__).resolve().parents[1] / "assets/enemies/hollow_matriarch"
DEST.mkdir(parents=True, exist_ok=True)
scene = bpy.context.scene
assert scene.render.fps == 30 and scene.frame_end == 564


def rig_name(obj):
    return re.sub(r"[^A-Za-z0-9]+", "_", obj.name).strip("_")


def simplify(source, small):
    # Keep thin silhouettes and the colored face slit independently of timber.
    family = source.active_material.name.split("    /")[0]
    tag = {"Birch": 0, "Fissure": 1, "Seam": 2, "Cradle": 3, "Sap light": 4}[family]
    if small and family == "Fissure" and not source.name.startswith("Open cambium"):
        return None, tag
    factor = (0.038 if small else 0.135)
    if family != "Birch" or source.name.startswith(("Root tress", "Heartwood talon")):
        factor *= 1.45
    if source.name.startswith(("Nape knot", "Rooted toes")):
        factor *= .62
    reduction = source.modifiers.new("Gameplay silhouette", 'DECIMATE')
    reduction.ratio = factor
    reduction.use_collapse_triangulate = True
    graph = bpy.context.evaluated_depsgraph_get()
    mesh = bpy.data.meshes.new_from_object(source.evaluated_get(graph), depsgraph=graph)
    source.modifiers.remove(reduction)
    return mesh, tag


def publish(young):
    origin = bpy.data.objects["Brood center" if young else "Widow center"]
    name = "nursery_sapling" if young else "briar_widow"
    joints = [obj for obj in origin.children_recursive if obj.type == "EMPTY"]
    first, last = (350, 490) if young else (1, 564)
    scene.frame_set(398 if young else 146)
    # Bind at the planted pose. Translation-only rests avoid inheriting scale
    # from the review scene's root, which carries travel and the hatch staging.
    root_inverse = origin.matrix_world.inverted()
    rests = {j: Matrix.Translation((root_inverse @ j.matrix_world).translation) for j in joints}
    bind_inverses = {j: rests[j].inverted() @ rests.get(j.parent, Matrix.Identity(4)) for j in joints}
    vertices, colors, faces, uv, groups = [], [], [], [], {}
    for joint in joints:
        start = len(vertices)
        for source in joint.children:
            if source.type != "MESH":
                continue
            part, tag = simplify(source, young)
            if part is None:
                continue
            pigment = part.color_attributes["Pigment"]
            assert pigment.domain == "POINT"
            base = len(vertices)
            transform = rests[joint] @ source.matrix_local
            for v, paint in zip(part.vertices, pigment.data):
                vertices.append(transform @ v.co)
                colors.append(paint.color[:])
                # U identifies wood, fractures, sap, pearls and the face slit.
                # V carries local length along the grain for the shared shader.
                uv.append((tag / 4, v.co.z))
            part.calc_loop_triangles()
            faces.extend(tuple(base + i for i in tri.vertices) for tri in part.loop_triangles)
            bpy.data.meshes.remove(part)
        groups[rig_name(joint)] = list(range(start, len(vertices)))
    print(name, len(vertices), "vertices", len(faces), "triangles", len(groups), "bones", flush=True)
    assert len(groups) == len(joints) and all(groups.values())
    assert len(faces) < (9000 if young else 35000)
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    pigment = mesh.color_attributes.new(name="Pigment", type="FLOAT_COLOR", domain="POINT")
    pigment.data.foreach_set("color", [c for rgba in colors for c in rgba])
    tex = mesh.uv_layers.new(name="Cambium")
    for poly in mesh.polygons:
        poly.use_smooth = True
        for idx in poly.loop_indices:
            tex.data[idx].uv = uv[mesh.loops[idx].vertex_index]
    skin = bpy.data.objects.new(name, mesh)
    rig = bpy.data.objects.new(name + "_rig", bpy.data.armatures.new(name + "_bones"))
    scene.collection.objects.link(rig)
    scene.collection.objects.link(skin)
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = rig
    rig.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bones = rig.data.edit_bones
    root = bones.new("Anchor")
    root.tail.y = .1
    for joint in joints:
        bone = bones.new(rig_name(joint))
        bone.head = rests[joint].translation
        bone.tail = bone.head.copy()
        bone.tail.y += .1
        bone.parent = root if joint.parent == origin else bones[rig_name(joint.parent)]
    bpy.ops.object.mode_set(mode="OBJECT")
    skin.parent = rig
    skin.modifiers.new("Nursery", "ARMATURE").object = rig
    for label, indices in groups.items():
        skin.vertex_groups.new(name=label).add(indices, 1.0, 'REPLACE')
    previous = {}
    for frame in range(first, last + 1):
        scene.frame_set(frame)
        for joint in joints:
            bone = rig.pose.bones[rig_name(joint)]
            local = bind_inverses[joint] @ joint.matrix_local
            position, rotation, scale = local.decompose()
            if joint in previous and previous[joint].dot(rotation) < 0:
                rotation.negate()
            previous[joint] = rotation
            bone.location, bone.rotation_quaternion, bone.scale = position, rotation, scale
            for key in ("location", "rotation_quaternion", "scale"):
                bone.keyframe_insert(key, frame=frame - first + 1)
    rig.animation_data.action.name = name + "_study"
    scene.frame_start, scene.frame_end = 1, last - first + 1
    scene.frame_set(1)
    skin.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=str(DEST / (name + ".glb")), export_format='GLB', use_selection=True,
        export_yup=True, export_materials='NONE', export_vertex_color='ACTIVE',
        export_all_vertex_colors=True, export_texcoords=True, export_normals=True,
        export_animations=True, export_animation_mode='ACTIVE_ACTIONS',
        export_frame_range=True, export_force_sampling=True, export_optimize_animation_size=True,
        export_skins=True, export_morph=False, export_cameras=False, export_lights=False)
    bpy.data.objects.remove(skin, do_unlink=True)
    bpy.data.objects.remove(rig, do_unlink=True)


publish(False)
publish(True)
