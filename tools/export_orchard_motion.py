"""Export the reviewed Orchard rig, merging matching NLA tracks across rigs.

Run with Blender --background <reviewed .blend> --python <this file> -- <output.glb>.
The loaded project is never saved. The source frame/radius measurements in
the console output are the reference for orchard_moves.gd's world scale.
"""
import bpy
import sys
import math

output = sys.argv[sys.argv.index('--') + 1]
scenes = [(bpy.data.scenes['01 Root coil and spin'], 'OrchardSpin', '', 120),
          (bpy.data.scenes['02 Raise and slam'], 'OrchardSlam', '.001', 105),
          (bpy.data.scenes['04 Walk • in-place loop'], 'OrchardWalk', '.003', 43)]
base = scenes[0][0]
rigs = [obj for obj in base.objects if obj.type == 'ARMATURE']
print('RIGS', [obj.name for obj in rigs])
assert len(rigs) == 11
for scene, clip, suffix, end in scenes:
    bpy.context.window.scene = scene
    rig = scene.objects['Orchard root rig' + suffix]
    mesh = next(obj for obj in rig.children if obj.type == 'MESH')
    group = mesh.vertex_groups.get('Island body')
    for frame in ([1, 46, 65, 86, 120] if clip == 'OrchardSpin' else [1, 43] if clip == 'OrchardWalk' else [1, 49, 62, 105]):
        scene.frame_set(frame)
        evaluated = mesh.evaluated_get(bpy.context.evaluated_depsgraph_get())
        pts = [evaluated.matrix_world @ v.co for v in evaluated.data.vertices]
        body = [p for v,p in zip(mesh.data.vertices,pts) if group and any(g.group == group.index and g.weight > .7 for g in v.groups)]
        print('MEASURE', clip, frame, 'radius', max(math.hypot(p.x,p.y) for p in pts), 'body radius', max((math.hypot(p.x,p.y) for p in body),default=0), 'body min z',min((p.z for p in body),default=0), 'min z',min(p.z for p in pts))

actions = {rig.name: [scene.objects[rig.name + suffix].animation_data.action for scene, _, suffix, _ in scenes] for rig in rigs}
bpy.context.window.scene = base
base.frame_set(1)
for rig in rigs:
    ad = rig.animation_data
    ad.action = None
    for track in list(ad.nla_tracks):
        ad.nla_tracks.remove(track)
    for (_, clip, _, end), action in zip(scenes, actions[rig.name]):
        track = ad.nla_tracks.new()
        track.name = clip
        strip = track.strips.new(clip, 1, action)
        strip.action_slot = action.slots[0]
        strip.action_frame_start = 1
        strip.action_frame_end = end
        strip.frame_start = 1
        strip.frame_end = end
        strip.blend_type = 'REPLACE'
        strip.extrapolation = 'NOTHING'
for obj in base.objects:
    obj.select_set(False)
for rig in rigs:
    rig.select_set(True)
    for child in rig.children_recursive:
        child.select_set(True)
bpy.ops.export_scene.gltf(filepath=output, export_format='GLB', use_selection=True, export_animations=True, export_animation_mode='NLA_TRACKS', export_force_sampling=True, export_frame_step=1, export_anim_slide_to_zero=True)
