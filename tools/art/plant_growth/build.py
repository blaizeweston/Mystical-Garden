"""Blender 5.2 background script. See docs/PLANT_MODELS.md for build and re-export."""
import json
from math import isfinite
from pathlib import Path
import re
import sys

import bpy

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
sys.path.insert(0, str(HERE))
from species import make, seed_heads

SOURCE = ROOT / 'assets/source/plant_growth.blend'
OUTPUT = ROOT / 'assets/garden/plant_growth.glb'
ARGS = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
IDS = re.findall(r'^  "id": "([a-z_]+)"', (ROOT / 'seed_catalog.gd').read_text(encoding='utf-8'), re.M)


def material():
    mat = bpy.data.materials.new('Orchard pigment')
    mat.use_backface_culling = False
    if not mat.node_tree:
        mat.use_nodes = True
    nodes = mat.node_tree.nodes
    surface = nodes.get('Principled BSDF')
    surface.inputs['Roughness'].default_value = .72
    color = nodes.new('ShaderNodeVertexColor')
    color.layer_name = 'Pigment'
    color.location = (-540, 180)
    mat.node_tree.links.new(color.outputs['Color'], surface.inputs['Base Color'])
    return mat


def sculpt(data, name, parent, offset, paint):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(data.points, [], data.faces)
    if mesh.validate():
        raise ValueError('Invalid geometry in ' + name)
    mesh.polygons.foreach_set('use_smooth', [True]*len(mesh.polygons))
    pigment = mesh.color_attributes.new(name='Pigment', type='BYTE_COLOR', domain='POINT')
    pigment.data.foreach_set('color_srgb', [v for rgba in data.colors for v in rgba])
    mesh.materials.append(paint)
    obj = bpy.data.objects.new(name, mesh)
    parent.objects.link(obj)
    obj.location = offset


def author():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = 'METRIC'
    scene.view_settings.view_transform = 'Standard'
    paint = material()
    # Keep each four-stage study side by side, with unscaled pivots on soil.
    for i, key in enumerate(IDS):
        group = bpy.data.collections.new(key)
        scene.collection.children.link(group)
        for stage in range(4):
            sculpt(make(key, stage), f'{key}_{stage}', group,
                   ((i%3)*6.8 + stage*1.5, -(i//3)*2.1, 0), paint)
    sculpt(seed_heads(), 'seed_heads', scene.collection, (20, 0, 0), paint)
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == 'VIEW_3D':
                space = area.spaces.active
                space.shading.color_type = 'VERTEX'
                space.overlay.show_floor = False
                space.region_3d.view_location = (9, -7, .5)
                space.region_3d.view_distance = 23
    bpy.context.preferences.filepaths.save_version = 0
    bpy.context.preferences.filepaths.file_preview_type = 'NONE'
    bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE), compress=True)


def export():
    expected = {f'{key}_{s}' for key in IDS for s in range(4)} | {'seed_heads'}
    assert set(bpy.data.objects.keys()) == expected
    for obj in bpy.data.objects:
        obj.location = (0, 0, 0)
        mesh = obj.data
        mesh.calc_loop_triangles()
        assert all(t.area > 1e-10 for t in mesh.loop_triangles), obj.name
        assert all(isfinite(x) for v in mesh.vertices for x in v.co), obj.name
        print('CROP', obj.name, len(mesh.loop_triangles), 'tris')
    bpy.context.view_layer.update()
    result = bpy.ops.export_scene.gltf(filepath=str(OUTPUT), export_format='GLB',
        export_yup=True, export_animations=False, export_texcoords=False,
        export_vertex_color='ACTIVE', export_all_vertex_colors=False)
    assert 'FINISHED' in result
    with OUTPUT.open('rb') as glb:
        glb.seek(12)
        size = int.from_bytes(glb.read(4), 'little')
        glb.read(4)
        data = json.loads(glb.read(size))
    assert len(data['materials']) == 1 and data['materials'][0]['doubleSided']
    assert len(data['meshes']) == len(expected)
    for mesh in data['meshes']:
        assert len(mesh['primitives']) == 1
        assert 'COLOR_0' in mesh['primitives'][0]['attributes']


if '--author' in ARGS:
    author()
else:
    # Re-export by default so hand edits to the Blender source survive.
    bpy.ops.wm.open_mainfile(filepath=str(SOURCE))
export()
