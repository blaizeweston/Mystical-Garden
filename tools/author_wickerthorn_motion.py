"""Author Wickerthorn review poses from the owner-supplied skinned GLB.

Blender --background --python this_file -- source.glb output.blend output.glb face_mask.png
The input is not written. The source stock actions remain in the editable file
as a reference; only the authored NLA tracks and skinned creature are exported.
"""
import math
import sys
import bpy
import numpy as np
from mathutils import Vector, Matrix, Quaternion
from mathutils.bvhtree import BVHTree
from mathutils.geometry import barycentric_transform

source, blend, output, mask_output = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=source)
scene = bpy.context.scene
scene.render.fps = 24
rig = next(o for o in scene.objects if o.type == "ARMATURE")
mesh = next(o for o in scene.objects if o.type == "MESH" and len(o.vertex_groups))
rig.name = "WickerthornRig"
mesh.name = "WickerSkin"
rig.animation_data_clear()
reference = list(bpy.data.actions)
for action in reference:
    action.use_fake_user = True
rig.animation_data_create()
bones = rig.pose.bones
P = "mixamorig:"
V = Vector

# Sample the supplied movement references before authoring the new take.
for name in ["Running", "Walking", "Cautious_Crouch_Walk_Forward", "Dive_Down_and_Land_2"]:
    action = bpy.data.actions.get(name)
    rig.animation_data.action = action
    rig.animation_data.action_slot = action.slots[0]
    for fraction in [0., .25, .5, .75, 1.]:
        f = float(action.frame_range[0]) + fraction * (action.frame_range[1] - action.frame_range[0])
        scene.frame_set(int(f), subframe=f%1)
        print("REFERENCE", name, round(f, 2),
              "hips", tuple(round(x, 3) for x in bones[P+"Hips"].head),
              "feet", [tuple(round(x, 3) for x in bones[P+s+"Foot"].head) for s in ["Left", "Right"]])
rig.animation_data.action = None
for b in bones:
    b.matrix_basis.identity()
bpy.context.view_layer.update()

# Paint a small UV-space mask by projecting the actual visible face fissure
# onto the bind mesh. These points come from the 700x700 front inspection
# at orthographic width .65, centered at (0,0,1.60). Unlike a floating
# sprite, the mask remains on the bark under every skinned pose.
mesh.data.calc_loop_triangles()
mesh.data.update()
deps = bpy.context.evaluated_depsgraph_get()
bvh = BVHTree.FromObject(mesh, deps)
uvw = mesh.data.uv_layers.active.data
head_group = mesh.vertex_groups[P+"Head"].index
size = 2048
pixels = np.zeros((size,size,4),dtype=np.float32)
pixels[:,:,3] = 1.
line = [(378,306),(373,329),(366,351),(360,372),(355,396),(351,415),(348,434)]
hits = 0
for a,b in zip(line,line[1:]):
    length = math.dist(a,b)
    for i in range(max(2,math.ceil(length*3))):
        t=i/max(1,math.ceil(length*3)-1)
        px=a[0]+(b[0]-a[0])*t; py=a[1]+(b[1]-a[1])*t
        for dx in [-1.6,-.8,0.,.8,1.6]:
            x=(px+dx-350.)*.65/700
            z=1.60+(350.-py)*.65/700
            point,normal,poly,_=bvh.ray_cast(V((x,-1,z)),V((0,1,0)),2)
            if point is None:continue
            face=mesh.data.polygons[poly]
            if not all(any(g.group==head_group and g.weight>.45 for g in mesh.data.vertices[v].groups) for v in face.vertices):continue
            if len(face.loop_indices)!=3:continue
            loops=list(face.loop_indices)
            verts=[mesh.data.vertices[mesh.data.loops[li].vertex_index].co for li in loops]
            uv=[V((*uvw[li].uv,0)) for li in loops]
            coord=barycentric_transform(point,*verts,*uv)
            ix,iy=round(coord.x*(size-1)),round(coord.y*(size-1))
            for dy in range(-3,4):
                for du in range(-3,4):
                    if 0<=ix+du<size and 0<=iy+dy<size:
                        value=max(0.,1.-math.hypot(du,dy)/3.5)
                        pixels[iy+dy,ix+du,:3]=max(pixels[iy+dy,ix+du,0],value)
            hits+=1
if hits<120:raise RuntimeError(f"Face split mask missed head: {hits}")
img=bpy.data.images.new("WickerthornFaceSplit",width=size,height=size,alpha=True)
img.colorspace_settings.name="Non-Color"
img.pixels.foreach_set(pixels.ravel())
img.filepath_raw=mask_output;img.file_format="PNG";img.save();img.pack()
print("FACE MASK",hits,"projected samples",int(np.count_nonzero(pixels[:,:,0])))

def bone(key):
    return bones[P+key]

def update():
    bpy.context.view_layer.update()

def aim(key, direction, length_scale=1.):
    """Set one cane direction in armature space, without moving its joint."""
    b=bone(key)
    axis=b.bone.matrix_local.to_3x3().col[1].normalized()
    desired=V(direction).normalized()
    rot=axis.rotation_difference(desired).to_matrix()@b.bone.matrix_local.to_3x3()
    rot=rot@Matrix.Diagonal((1.,length_scale,1.))
    mat=rot.to_4x4();mat.translation=b.head
    b.matrix=mat
    update()

def foot(side, target, pole=(0,-1,0), toe_roll=0.):
    upper=bone(side+"UpLeg"); lower=bone(side+"Leg")
    start=upper.head.copy()
    direction=V(target)-start
    d=max(.16,min(upper.length+lower.length-.008,direction.length))
    ray=direction.normalized()
    bend=V(pole)-ray*V(pole).dot(ray)
    if bend.length<.001:bend=V((0,-1,0))
    bend.normalize()
    along=(upper.length*upper.length-lower.length*lower.length+d*d)/(2*d)
    knee=start+ray*along+bend*math.sqrt(max(0.,upper.length*upper.length-along*along))
    end=start+ray*d
    aim(side+"UpLeg",knee-start)
    aim(side+"Leg",end-knee)
    b=bone(side+"Foot")
    mat=(Quaternion((1,0,0),toe_roll).to_matrix()@b.bone.matrix_local.to_3x3()).to_4x4()
    mat.translation=b.head;b.matrix=mat;update()

def arm(side,upper,lower,stretch=1.):
    aim(side+"Arm",upper,stretch)
    aim(side+"ForeArm",lower,stretch)
    # The source has human-named fingers, but their actual vertex weights
    # cover a single thorn/root fork. Keep those fork bones coherent.
    aim(side+"Hand",V(lower)*.86+V((0,0,-.12)),stretch)

# Every pose is expressed by actual anatomical cane vectors; the rig
# retains its source skin weights and all 58 joints.
IDLE=dict(hip=(0.,.016,.905),lean=(0.,-.29,1.),head=(0.,-.10,1.),
          left=((.18,-.10,-.27),(.045,-.29,-.14),1.),
          right=((- .20,.015,-.28),(-.075,-.19,-.28),1.),
          lf=(.18,-.14,.161),rf=(-.18,.14,.16))
WRAP=dict(hip=(0.,.028,.976),lean=(0.,.12,1.),head=(0.,.31,.94),
          left=((.16,.09,.23),(-.09,.19,.19),1.),
          right=((- .19,.07,-.23),(.12,.20,-.19),1.),
          lf=(.20,.105,.245),rf=(-.16,.12,.175))
PEEL=dict(WRAP,left=((.18,-.25,.14),(.04,-.27,-.14),1.),
          head=(0.,-.08,1.))
COIL=dict(hip=(0.,.015,.80),lean=(0.,-.54,1.),head=(0.,-.06,1.),
          left=((.16,-.30,.025),(.02,-.31,-.06),1.),
          right=((- .16,.12,-.26),(-.09,-.19,-.25),1.),
          lf=(.20,-.04,.17),rf=(-.21,.23,.16))
SPRING=dict(hip=(0.,-.13,.99),lean=(0.,-.68,1.),head=(0.,-.15,1.),
          left=((.13,-.30,-.04),(.02,-.32,.04),1.),
          right=((- .20,-.055,-.26),(-.02,-.28,-.12),1.),
          lf=(.15,.09,.29),rf=(-.17,.24,.19))
LAND=dict(hip=(0.,-.06,.74),lean=(0.,-.75,1.),head=(0.,-.33,1.),
          left=((.18,-.23,-.17),(.02,-.21,-.26),1.),
          right=((- .25,-.20,-.12),(-.08,-.21,-.24),1.),
          lf=(.20,-.30,.161),rf=(-.20,.21,.16))
REBOUND=dict(IDLE,hip=(0.,-.015,.94),lean=(0.,-.42,1.))
LOAD_R=dict(IDLE,hip=(-.045,.04,.81),lean=(-.04,.07,1.),head=(0.,-.15,1.),
            right=((- .20,.20,-.12),(.055,.13,-.28),1.),
            left=((.13,-.26,-.04),(.015,-.16,-.25),1.),
            lf=(.18,-.17,.16),rf=(-.21,.16,.16))
HIT_R=dict(IDLE,hip=(0.,-.14,.85),lean=(.06,-1.30,1.),head=(0.,-.22,1.),
           right=((- .035,-.32,-.025),(.012,-.32,.015),1.34),
           left=((.22,.10,-.24),(.05,-.08,-.30),1.),
           lf=(.17,-.24,.16),rf=(-.20,.20,.16))
LOAD_L=dict(IDLE,hip=(.04,.045,.83),lean=(.04,.04,1.),head=(0.,-.15,1.),
            left=((.20,.19,-.10),(-.055,.14,-.28),1.),
            right=((- .16,-.24,-.06),(-.01,-.16,-.27),1.),
            lf=(.20,.15,.16),rf=(-.18,-.17,.16))
HIT_L=dict(IDLE,hip=(0.,-.14,.86),lean=(-.05,-1.30,1.),head=(0.,-.18,1.),
           left=((.035,-.32,-.025),(-.012,-.32,.015),1.34),
           right=((- .24,.09,-.23),(-.05,-.09,-.29),1.),
           lf=(.20,.20,.16),rf=(-.17,-.24,.16))

def mix(a,b,t):
    result={}
    for key in a:
        if key in ("left","right"):
            result[key]=(V(a[key][0]).lerp(V(b[key][0]),t),V(a[key][1]).lerp(V(b[key][1]),t),a[key][2]*(1-t)+b[key][2]*t)
        else:result[key]=V(a[key]).lerp(V(b[key]),t)
    return result

def sample(pose):
    for b in bones:b.matrix_basis.identity()
    update()
    hip=bone("Hips")
    mat=hip.bone.matrix_local.copy();mat.translation=V(pose["hip"]);hip.matrix=mat;update()
    for name,amount in [("Spine",.72),("Spine1",1.),("Spine2",1.)]:
        lean=V(pose["lean"]);lean.x*=amount;lean.y*=amount
        aim(name,lean)
    aim("Neck",V(pose["head"])*.6+V((0,0,.4)))
    aim("Head",pose["head"])
    arm("Left",*pose["left"]);arm("Right",*pose["right"])
    foot("Left",pose["lf"]);foot("Right",pose["rf"])

def gait(p):
    """Planted root runners in-place, with short asymmetric cane follow-through."""
    value=dict(IDLE)
    sway=math.sin(2*math.pi*p)
    value["hip"]=(.027*sway,-.035,.87+.025*math.cos(4*math.pi*p))
    value["lean"]=(.13*sway,-.56,1.)
    value["head"]=(-.08*sway,-.14,1.)
    for side,x,offset in [("lf",.18,0.),("rf",-.18,.5)]:
        t=(p+offset)%1.
        if t<.55:
            y=-.352+(.704*t/.55);z=.161
        else:
            u=(t-.55)/.45;y=.352-.704*(u*u*(3-2*u));z=.161+.21*math.sin(math.pi*u)
        value[side]=(x,y,z)
    value["left"]=((.19,-.11+.10*sway,-.26),(.035,-.30,-.14+.05*sway),1.)
    value["right"]=((-.22,.02-.07*sway,-.28),(-.06,-.19,-.28-.04*sway),1.)
    return value

def interpolate(keys,frame):
    for (fa,a),(fb,b) in zip(keys,keys[1:]):
        if frame<=fb:
            t=max(0.,min(1.,(frame-fa)/max(1.,fb-fa)));t=t*t*(3-2*t)
            return mix(a,b,t)
    return keys[-1][1]

tracks=[]
def bake(name,end,pose_fn):
    action=bpy.data.actions.new(name)
    rig.animation_data.action=action
    for frame in range(1,end+1):
        scene.frame_set(frame)
        sample(pose_fn(frame))
        for b in bones:
            b.rotation_mode="QUATERNION"
            b.keyframe_insert("location",frame=frame,group=b.name)
            b.keyframe_insert("rotation_quaternion",frame=frame,group=b.name)
            b.keyframe_insert("scale",frame=frame,group=b.name)
        if frame in [1,end]:
            evaluated=mesh.evaluated_get(bpy.context.evaluated_depsgraph_get())
            pts=[evaluated.matrix_world@v.co for v in evaluated.data.vertices]
            print("POSE",name,frame,"height",round(max(p.z for p in pts),3),"minz",round(min(p.z for p in pts),3),"reach",round(-min(p.y for p in pts),3))
    action.use_fake_user=True
    tracks.append((name,action,end))
    rig.animation_data.action=None

bake("WickerIdle",25,lambda f:mix(IDLE,REBOUND,.12*(1-math.cos((f-1)/24*2*math.pi))))
bake("WickerWrap",1,lambda f:WRAP)
bake("WickerPeel",22,lambda f:interpolate([(1,WRAP),(7,PEEL),(15,COIL),(22,SPRING)],f))
bake("WickerLand",25,lambda f:interpolate([(1,LAND),(6,LAND),(13,REBOUND),(25,IDLE)],f))
bake("WickerDart",25,lambda f:gait((f-1)/24))
bake("WickerStabR",16,lambda f:interpolate([(1,IDLE),(10,LOAD_R),(13,LOAD_R),(16,HIT_R)],f))
bake("WickerStabL",16,lambda f:interpolate([(1,IDLE),(9,LOAD_L),(13,LOAD_L),(16,HIT_L)],f))
bake("WickerRecoverR",25,lambda f:interpolate([(1,HIT_R),(5,HIT_R),(13,LOAD_R),(25,IDLE)],f))
bake("WickerRecoverL",25,lambda f:interpolate([(1,HIT_L),(5,HIT_L),(13,LOAD_L),(25,IDLE)],f))
bake("WickerBound",20,lambda f:interpolate([(1,IDLE),(12,COIL),(20,SPRING)],f))

# Blender's single-frame NLA strip does not export a useful animation;
# the wrapped pose is duplicated over two frames to make a valid clip.
wrap=next(row for row in tracks if row[0]=="WickerWrap")
rig.animation_data.action=wrap[1]
scene.frame_set(2);sample(WRAP)
for b in bones:
    for key in ["location","rotation_quaternion","scale"]:b.keyframe_insert(key,frame=2,group=b.name)
rig.animation_data.action=None
tracks=[(n,a,2 if n=="WickerWrap" else end) for n,a,end in tracks]
for name,action,end in tracks:
    track=rig.animation_data.nla_tracks.new();track.name=name
    strip=track.strips.new(name,1,action);strip.action_slot=action.slots[0]
    strip.action_frame_start=1;strip.action_frame_end=end
    strip.frame_start=1;strip.frame_end=end
    strip.blend_type="REPLACE";strip.extrapolation="NOTHING"
scene.frame_start=1;scene.frame_end=25;scene.frame_set(1)
for obj in scene.objects:obj.select_set(False)
rig.select_set(True);mesh.select_set(True);bpy.context.view_layer.objects.active=rig
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=blend)
bpy.ops.export_scene.gltf(filepath=output,export_format="GLB",use_selection=True,
    export_animations=True,export_animation_mode="NLA_TRACKS",export_force_sampling=True,
    export_frame_step=1,export_anim_slide_to_zero=True)
