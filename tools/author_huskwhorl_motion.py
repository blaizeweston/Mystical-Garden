"""Split immutable Huskwhorl GLB into three shared-texture articulated parts.

Blender --background --python this_file -- survey input.glb
Blender --background --python this_file -- input.glb editable.blend runtime.glb calibration.json
"""
import bpy
import bmesh
import json
import math
import sys
import numpy as np
from mathutils import Matrix, Quaternion, Vector

args = sys.argv[sys.argv.index("--") + 1:]
survey = args[0] == "survey"
if survey:
    args = args[1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=args[0])
source = next(o for o in bpy.data.objects if o.type == "MESH")
bpy.context.view_layer.objects.active = source
source.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
mesh = source.data
mesh.calc_loop_triangles()

# Reconnect coincident UV-split source positions for component identity only.
# Never weld the actual exported UV/normal vertices or alter topology.
parents = list(range(len(mesh.vertices)))

def root(i):
    while parents[i] != i:
        parents[i] = parents[parents[i]]
        i = parents[i]
    return i

def union(a, b):
    a, b = root(a), root(b)
    if a != b:
        parents[b] = a

seen = {}
for vert in mesh.vertices:
    key = tuple(round(float(i), 5) for i in vert.co)
    if key in seen:
        union(vert.index, seen[key])
    else:
        seen[key] = vert.index
for edge in mesh.edges:
    union(*edge.vertices)
components = {}
for vert in mesh.vertices:
    components.setdefault(root(vert.index), []).append(vert.index)
groups = sorted(components.values(), key=len, reverse=True)
assert len(groups) == 3, "expected exactly three physical source components"
print("TOTAL", len(mesh.vertices), len(mesh.loop_triangles), len(mesh.materials), flush=True)
for index, group in enumerate(groups):
    coords = [mesh.vertices[i].co for i in group]
    lo = Vector(tuple(min(p[a] for p in coords) for a in range(3)))
    hi = Vector(tuple(max(p[a] for p in coords) for a in range(3)))
    center = sum(coords, Vector()) / len(coords)
    faces = set(group)
    triangles = sum(1 for tri in mesh.loop_triangles if tri.vertices[0] in faces)
    print("COMPONENT", index, "vertices", len(group), "triangles", triangles,
          "min", tuple(lo), "max", tuple(hi), "center", tuple(center), flush=True)
for image in bpy.data.images:
    print("TEXTURE", image.name, list(image.size), image.colorspace_settings.name, flush=True)
if survey:
    sys.exit(0)

assert len(args) == 4
seed_group = groups[-1]
seed_lo = Vector(tuple(min(mesh.vertices[i].co[a] for i in seed_group) for a in range(3)))
seed_hi = Vector(tuple(max(mesh.vertices[i].co[a] for i in seed_group) for a in range(3)))
seed_pivot = (seed_lo + seed_hi) * .5
shell_groups = groups[:2]
pix_image = next(im for im in bpy.data.images if im.colorspace_settings.name == "sRGB")
pixels = np.empty(pix_image.size[0] * pix_image.size[1] * 4, dtype=np.float32)
pix_image.pixels.foreach_get(pixels)
pixels = pixels.reshape((pix_image.size[1], pix_image.size[0], 4))
uv = mesh.uv_layers.active.data


def pivot(group):
    return sum([mesh.vertices[i].co for i in group], Vector()) / len(group)


def godot(point):
    return [round(float(point.x), 6), round(float(point.z), 6), round(float(-point.y), 6)]


def nearest_socket(group, outward, is_seed):
    # Choose a real UV-bearing source surface point rather than a floating
    # proxy anchor. Favor teal seams on the seed and the inner fibrous
    # surface at the radial middle of the appropriate crescent.
    members = set(group)
    choices = []
    for poly in mesh.polygons:
        if poly.vertices[0] not in members:
            continue
        p = poly.center.copy()
        radial = Vector((p.x-seed_pivot.x, 0, p.z-seed_pivot.z))
        alignment = radial.normalized().dot(outward) if radial.length > .001 else 0.
        u = sum(uv[i].uv.x for i in poly.loop_indices) / len(poly.loop_indices)
        v = sum(uv[i].uv.y for i in poly.loop_indices) / len(poly.loop_indices)
        r,g,b,_ = pixels[int(v % 1 * pix_image.size[1]) % pix_image.size[1],
                         int(u % 1 * pix_image.size[0]) % pix_image.size[0]]
        if is_seed:
            teal = max(0., min(float(g-r), float(b-r)))
            # Use the front-facing source surface where possible.
            score = teal*5. + alignment*.40 - .08*abs(p.y) + .15*float(g)
        else:
            score = alignment*1.0 - radial.length*1.35 + .15*float(g)
        choices.append((score, p, (float(r), float(g), float(b)), alignment))
    best = max(choices, key=lambda item: item[0])
    print("SOCKET", "seed" if is_seed else "shell", tuple(best[1]), "color", best[2], "alignment", best[3])
    return best[1]


def ring_fit(group, center, index):
    # Fit each rigid crescent in the band shared by all directions of the
    # real eight overlapping spots. A 2.35 m lobe extends beyond this band;
    # that exact scalloped outline is still drawn by the game.
    coord = np.array([[mesh.vertices[i].co.x-seed_pivot.x, mesh.vertices[i].co.z-seed_pivot.z]
                      for i in group], dtype=np.float64)
    direction = np.array([center.x-seed_pivot.x, center.z-seed_pivot.z])
    direction /= np.linalg.norm(direction)
    lookup = {v:k for k,v in enumerate(group)}
    edges = np.array([[lookup[e.vertices[0]], lookup[e.vertices[1]]]
                      for e in mesh.edges if e.vertices[0] in lookup], dtype=np.int32)
    best = None
    # With eight centers at r=1.6, spot r=.75, the continuous intersection
    # reaches [1.045...,1.911...]. Retain margin for the complete mesh.
    for s in np.arange(.60, 2.21, .025):
        scaled = coord*s
        for shift in np.arange(.0, 1.51, .025):
            points = scaled + direction*shift
            squared = np.einsum("ij,ij->i", points, points)
            high = float(np.sqrt(squared.max()))
            if high > 1.902:
                continue
            a, b = points[edges[:,0]], points[edges[:,1]]
            ab = b-a
            t = np.clip(-np.einsum("ij,ij->i", a, ab) / np.maximum(1e-12,np.einsum("ij,ij->i",ab,ab)),0,1)
            near = a + ab*t[:,None]
            low = float(np.sqrt(np.einsum("ij,ij->i",near,near).min()))
            if low < 1.060:
                continue
            score = (low-1.075)**2 + (high-1.895)**2 - s*.0002
            if best is None or score < best[0]:
                best = (score, float(s), float(shift), low, high)
    assert best is not None, "cannot fit source crescent into continuous ring band"
    _,s,shift,low,high = best
    flat = np.array([center.x-seed_pivot.x, center.z-seed_pivot.z])*s + direction*shift
    lower = min(mesh.vertices[i].co.y-center.y for i in group)
    height = -lower*s+.045+index*.065
    data = {"position": [round(float(flat[0]),6),round(height,6),round(float(flat[1]),6)],
            "scale":round(s,6),"min_radius":round(low,6),"max_radius":round(high,6)}
    print("RING FIT", index, data, flush=True)
    return data


def extract(name, group, origin):
    body = source.copy()
    body.data = source.data.copy()
    body.name = name
    body.data.name = name + "Mesh"
    bpy.context.collection.objects.link(body)
    bm = bmesh.new()
    bm.from_mesh(body.data)
    bm.verts.ensure_lookup_table()
    keep = set(group)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.index not in keep], context="VERTS")
    bm.to_mesh(body.data)
    bm.free()
    for vert in body.data.vertices:
        vert.co -= origin
    body.location = origin-seed_pivot
    body.data.calc_loop_triangles()
    assert len(body.data.uv_layers) == 1 and len(body.data.materials) == 1
    return body


rig = bpy.data.objects.new("HuskwhorlRig", None)
bpy.context.collection.objects.link(rig)
seed = extract("Seed", seed_group, seed_pivot)
seed.parent = rig
shells = []
ring_data = []


def socket(name, parent, local):
    obj = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(obj)
    obj.parent = parent
    obj.location = local
    obj.empty_display_size = .04
    return obj


for index, group in enumerate(shell_groups):
    center = pivot(group)
    direction = Vector((center.x-seed_pivot.x, 0, center.z-seed_pivot.z)).normalized()
    suffix = "A" if index == 0 else "B"
    shell = extract("Shell"+suffix, group, center)
    shell.parent = rig
    shells.append(shell)
    socket("SeedSocket"+suffix, seed, nearest_socket(seed_group,direction,True)-seed_pivot)
    socket("ShellSocket"+suffix, shell, nearest_socket(group,direction,False)-center)
    ring_data.append(ring_fit(group,center,index))

assert sum(len(o.data.loop_triangles) for o in [seed,*shells]) == 3674
assert len(set(o.data.materials[0] for o in [seed,*shells])) == 1
rest = [o.location.copy() for o in shells]
with open(args[3], "w", encoding="utf-8") as file:
    json.dump({"triangles":3674,"ring":ring_data},file,separators=(",",":"))
print("RUNTIME", [(o.name,len(o.data.vertices),len(o.data.loop_triangles),tuple(o.location)) for o in [seed,*shells]])

# Preserve a clean source reference in the editable file. Export the actual
# three independent pivot meshes and four seam/inner-surface sockets only.
source.name="Original source (hidden reference)"
source.hide_set(True)
source.hide_render=True
bpy.ops.object.select_all(action="DESELECT")
for o in [rig,seed,*shells,*seed.children,*shells[0].children,*shells[1].children]:
    o.select_set(True)
bpy.context.view_layer.objects.active=rig
bpy.ops.export_scene.gltf(filepath=args[2],export_format="GLB",use_selection=True,
                          export_animations=False,export_cameras=False,export_lights=False)

# Editable motion reference. Godot samples the exact live host phases
# independently; the rig's source-local pivots/UVs are not animated assets
# that could move a combat body. The review timeline demonstrates the
# staggered orbit, marked drop, stationary pause, low ring, and recovery.
scene=bpy.context.scene
scene.render.fps=24
scene.frame_start,scene.frame_end=1,172
for o in [seed,*shells]:
    o.rotation_mode="QUATERNION"

def rotate_z(angle):
    return Quaternion((0,0,1),-angle)

def tilt(angle):
    return Quaternion((1,0,0),angle)

def sm(a,b,t):
    p=max(0.,min(1.,(t-a)/(b-a)))
    return p*p*(3-2*p)

def key(obj,frame,pos,rot,scale):
    obj.location=pos
    obj.rotation_quaternion=rot
    obj.scale=(scale,)*3
    for path in ["location","rotation_quaternion","scale"]:
        obj.keyframe_insert(data_path=path,frame=frame)

for frame in range(1,173):
    t=(frame-1)/24
    landed=2.25<=t<5.80
    ring=3.55<=t<5.80
    winding=1.20<=t<2.25
    yaw=1.45*t
    q=rotate_z(yaw)*tilt(1.10)
    height=1.18+.08*math.sin(t*4)
    if winding:
        p=(t-1.20)/1.05
        height+=.20*math.sin(math.pi*p)-.18*sm(.6,1,p)
    if landed:
        q=tilt(1.22)
        height=.22
    if t>=5.8:
        height=.22+(height-.22)*sm(5.8,6.15,t)
    travel=0 if t<2.25 else 2.1
    hub=Vector((0,-travel,height))
    key(seed,frame,hub,q,1.0)
    for i,shell in enumerate(shells):
        axis=rotate_z(yaw+(.15 if i==1 else -.15))
        flight_q=axis*tilt(1.04+.18*math.sin(t*2.2+i*math.pi))
        pos=hub+flight_q@rest[i]+Vector((0,0,.15 if i==1 else -.08))
        if landed:
            settle=sm(2.25,2.59,t)
            ground=rotate_z(.3*t)*tilt(math.pi/2)
            pos=hub+(ground@rest[i])*1.35+Vector((0,1.05*(1-settle),.55*(1-settle)))
            flight_q=ground
            if ring:
                widen=sm(3.55,4.40,t)*(1-sm(4.9,5.70,t))
                a=.7*sm(3.55,4.4,t)+math.tau*1.15*sm(4.40,4.85,t)+math.tau*.35*sm(4.85,5.72,t)
                r=ring_data[i]
                at=Vector((r["position"][0],-r["position"][2],r["position"][1]))
                ring_pos=Vector((0,-travel,0))+rotate_z(a)@at
                pos=pos.lerp(ring_pos,widen)
                flight_q=flight_q.slerp(rotate_z(a)*tilt(math.pi/2),widen)
                key(shell,frame,pos,flight_q,1+(r["scale"]-1)*widen)
                continue
        key(shell,frame,pos,flight_q,1)
for name,frame in [("Staggered flight",1),("Committed drop tell",30),("Dry landing",55),
                   ("Grounded opening",60),("Ring warning",86),("Accepted ring",107),
                   ("Recovery",119),("Resume flight",141)]:
    scene.timeline_markers.new(name,frame=frame)
scene.frame_set(1)
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=args[1])
print("PASS: three independently pivoted Huskwhorl pieces and editable motion study",flush=True)
