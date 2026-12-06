"""Prepare the owner-approved Cinderbole without changing its source GLB.

Blender --background --python this_file -- survey source.glb
Blender --background --python this_file -- source.glb editable.blend runtime.glb heat_mask.png
"""
import bpy
import math
import sys
import numpy as np
from mathutils import Vector, Quaternion

args = sys.argv[sys.argv.index('--')+1:]
survey = args[0] == 'survey'
if survey: args = args[1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=args[0])
body = next(o for o in bpy.data.objects if o.type == 'MESH')
bpy.context.view_layer.objects.active = body
body.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
mesh = body.data
mesh.calc_loop_triangles()
v = np.array([tuple(p.co) for p in mesh.vertices])
print('VERTICES', len(v), 'TRIANGLES', len(mesh.loop_triangles), 'BOUNDS', v.min(0), v.max(0), flush=True)
for z in np.linspace(v[:,2].min(),v[:,2].max(),9):
    sample=v[(v[:,2]>=z)&(v[:,2]<z+(v[:,2].max()-v[:,2].min())/8)]
    if len(sample): print('SLICE',round(z,3),len(sample),'min',sample.min(0),'max',sample.max(0),'mean',sample.mean(0),flush=True)
for m in mesh.materials:
    print('MATERIAL',m.name)
    for n in m.node_tree.nodes:
        if n.type=='TEX_IMAGE':print('IMAGE',n.label,n.image.name,n.image.size[:],n.image.colorspace_settings.name)
if survey:
    albedo=next(n.image for n in mesh.materials[0].node_tree.nodes if n.type=='TEX_IMAGE' and n.image.colorspace_settings.name=='sRGB')
    buf=np.empty(albedo.size[0]*albedo.size[1]*4,dtype=np.float32);albedo.pixels.foreach_get(buf)
    colors=buf.reshape((-1,4))[:,:3]; warm=colors[:,0]-np.maximum(colors[:,1],colors[:,2])
    print('WARM FRACTIONS', [(x,float(np.mean(warm>x))) for x in [.03,.05,.08,.1,.15,.2,.3,.4]],flush=True)
    for x in [.05,.15,.3]:
        c=colors[warm>x];print('WARM RGB',x,np.percentile(c,[10,50,90],axis=0) if len(c) else [])
    # Source orthogonal silhouette maps. The axes are Blender world axes.
    for name,axes in [('FRONT_XZ',(0,2)),('SIDE_YZ',(1,2)),('TOP_XY',(0,1))]:
        p=v[:,axes]; lo=p.min(0); hi=p.max(0); cells=np.zeros((25,50),dtype=int)
        g=np.minimum(((p-lo)/np.maximum(hi-lo,1e-6)*[49,24]).astype(int),[49,24])
        for x,y in g:cells[y,x]+=1
        print(name,lo,hi)
        for line in cells[::-1]:print(''.join('#' if n>1 else '+' if n else ' ' for n in line))
    sys.exit(0)

# Author at a stable ground-centered nominal visual size. Raw source axes are
# Blender x/right, -y/front, z/up. Ground and trunk are the rig origin, not
# the center of the extended bough's bounding box.
origin=Vector((-.39,.045,float(v[:,2].min())))
size=1.72
def point(p):return (Vector(p)-origin)*size
for vert in mesh.vertices:vert.co=point(vert.co)
body.name='CinderboleBody'
mesh.name='Cinderbole_Source_Skinned'

# Source islands are identified using coincident UV-split coordinates. Skin
# every island with its nearest anatomical surface; never discard or weld it.
parent=list(range(len(v)))
def root(i):
    while parent[i]!=i:parent[i]=parent[parent[i]];i=parent[i]
    return i
def unite(a,b):
    a,b=root(a),root(b)
    if a!=b:parent[b]=a
coincident={}
for i,p in enumerate(v):
    key=tuple(np.round(p,6));other=coincident.get(key)
    if other is None:coincident[key]=i
    else:unite(i,other)
for edge in mesh.edges:unite(*edge.vertices)
components={}
for i in range(len(v)):components.setdefault(root(i),[]).append(i)
islands=sorted(components.values(),key=len,reverse=True)
print('CONNECTED COMPONENTS',[(len(a),v[a].mean(0).tolist()) for a in islands],flush=True)

# All six deform bones have a vertical local Y axis, so yaw is stable in
# Blender and Godot. The bough rotates from its heavy joined shoulder.
bpy.ops.object.select_all(action='DESELECT')
arm=bpy.data.armatures.new('CinderboleSkeleton')
rig=bpy.data.objects.new('CinderboleRig',arm);bpy.context.collection.objects.link(rig)
bpy.context.view_layer.objects.active=rig;rig.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')
heads={
    'Trunk':(-.39,.045,-.57),
    'RootLeft':(-.57,-.17,-.51),
    'RootRight':(-.18,-.19,-.51),
    'RootRear':(-.38,.28,-.50),
    'Bough':(.035,.045,-.21),
    'BoughTip':(.57,.025,-.48),
}
for name,raw in heads.items():
    bone=arm.edit_bones.new(name);bone.head=point(raw);bone.tail=bone.head+Vector((0,0,.32 if name.startswith('Root') else .48))
    if name=='BoughTip':bone.parent=arm.edit_bones['Bough']
    elif name=='Bough':bone.parent=arm.edit_bones['Trunk']
bpy.ops.object.mode_set(mode='OBJECT')
rig.show_in_front=True
body.parent=rig
modifier=body.modifiers.new('CinderboleArticulation','ARMATURE');modifier.object=rig
groups={n:body.vertex_groups.new(name=n) for n in heads}
def smooth(a,b,x):
    t=max(0.,min(1.,(x-a)/(b-a)));return t*t*(3.-2.*t)
def weight(raw):
    x,y,z=raw
    # A low bough is a connected appendage, not a duplicate weapon. Blend
    # its shoulder bark before the bend; its distal plume follows the tip.
    branch=smooth(.02,.40,x)*smooth(-.74,-.45,z) if x<.27 else smooth(.10,.46,x)
    if x>.48:branch=1.
    elif z<-.48 and x<.42:branch*=smooth(.19,.42,x)
    tip=smooth(.45,.80,x)*branch
    root_weight=(1.-branch)*(1.-smooth(-.53,-.27,z))
    # Keep the supporting joint fixed while three root lobes articulate.
    root_weight*=smooth(.10,.31,math.hypot(x+.39,y-.045))
    anchors=np.array([[-.73,-.26],[-.15,-.57],[-.30,.58]])
    dist=np.sum((anchors-np.array([x,y]))**2,axis=1)
    shares=np.exp(-dist*13.);shares/=shares.sum()
    scores={'Trunk':1.-branch-root_weight,'Bough':branch-tip,'BoughTip':tip}
    for name,amount in zip(['RootLeft','RootRight','RootRear'],shares):scores[name]=root_weight*amount
    scores=dict(sorted(((n,float(a)) for n,a in scores.items() if a>.0001),key=lambda pair:-pair[1])[:4])
    return {n:a/sum(scores.values()) for n,a in scores.items()}
weights=[weight(p) for p in v]
for island in islands[1:]:
    # Charcoal flecks follow the nearest connected anatomy, not world space.
    main=np.array(islands[0]);nearest=main[np.argmin(np.sum((v[main]-v[island].mean(0))**2,axis=1))]
    for idx in island:weights[idx]=weights[nearest]
for i,scores in enumerate(weights):
    for name,value in scores.items():groups[name].add([i],value,'REPLACE')
print('WEIGHTED TRIANGLES',len(mesh.loop_triangles),'root and shoulder weight coverage', {n:sum(w.get(n,0)>.5 for w in weights) for n in heads},flush=True)

# An editable three-channel UV heat mask derived from the source's actual
# warm pigmentation. The red channel is the narrow existing coal seam,
# green/blue retain successively less intense warm seam edges. No emissive
# noise is spread over the unpigmented ash or matte outer bark.
albedo=next(n.image for n in mesh.materials[0].node_tree.nodes if n.type=='TEX_IMAGE' and n.image.colorspace_settings.name=='sRGB')
pixels=np.empty(albedo.size[0]*albedo.size[1]*4,dtype=np.float32);albedo.pixels.foreach_get(pixels)
rgb=pixels.reshape((-1,4))[:,:3]
bias=rgb[:,0]-np.maximum(rgb[:,1],rgb[:,2]);ratio=bias/(rgb[:,0]+.03)
def ss(a,b,x):
    t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
red=ss(.095,.165,bias)*ss(.29,.48,ratio)
green=ss(.079,.130,bias)*ss(.255,.42,ratio)
blue=ss(.068,.106,bias)*ss(.23,.37,ratio)
mask=np.ones((len(rgb),4),dtype=np.float32);mask[:,0]=red;mask[:,1]=green;mask[:,2]=blue
height,width=albedo.size[1],albedo.size[0]
atlas=mask.reshape((height,width,4));pigment=rgb.reshape((height,width,3))
# Author two extra hairline splits on the actual rest surface. Project
# selected tapering paths into the source UV triangles, rather than drawing
# detached geometry or exposing broad noise on the bark. Stage 2 has a
# rear/side split so the persistent state reads after the enemy turns.
uv_layer=mesh.uv_layers.active.data
for tri in mesh.loop_triangles:
    coords=v[list(tri.vertices)]
    if coords[:,2].max()<-.47 or coords[:,2].min()>.32 or coords[:,0].min()>.20:continue
    uv=np.array([tuple(uv_layer[index].uv) for index in tri.loops])*[width,height]-.5
    lo=np.maximum(np.floor(uv.min(0)).astype(int),0);hi=np.minimum(np.ceil(uv.max(0)).astype(int),[width-1,height-1])
    if np.any(hi<lo):continue
    xx,yy=np.meshgrid(np.arange(lo[0],hi[0]+1),np.arange(lo[1],hi[1]+1));a,b,c=uv
    determinant=(b[1]-c[1])*(a[0]-c[0])+(c[0]-b[0])*(a[1]-c[1])
    if abs(determinant)<1e-8:continue
    wa=((b[1]-c[1])*(xx-c[0])+(c[0]-b[0])*(yy-c[1]))/determinant
    wb=((c[1]-a[1])*(xx-c[0])+(a[0]-c[0])*(yy-c[1]))/determinant;wc=1-wa-wb
    valid=(wa>=-.003)&(wb>=-.003)&(wc>=-.003)
    if not np.any(valid):continue
    xi=xx[valid];yi=yy[valid];xyz=wa[valid,None]*coords[0]+wb[valid,None]*coords[1]+wc[valid,None]*coords[2]
    x,y,z=xyz.T
    taper=ss(-.46,-.36,z)*(1-ss(.18,.28,z))
    front_x=-.52+.36*((z+.46)/.74)+.022*np.sin(z*24)+.011*np.sin(z*53)
    rear_x=-.57+.31*((z+.46)/.74)+.027*np.sin(z*19+1.5)+.008*np.sin(z*60)
    front=(1-ss(-.08,.03,y))*taper*(1-ss(.005,.014,np.abs(x-front_x)))
    rear=ss(.10,.20,y)*taper*(1-ss(.005,.015,np.abs(x-rear_x)))
    side=(1-ss(-.63,-.51,x))*taper*(1-ss(.005,.013,np.abs(y-(.04+.09*np.sin(z*8)+.018*np.sin(z*37)))))
    matte=1-ss(.48,.73,pigment[yi,xi,0])
    atlas[yi,xi,1]=np.maximum(atlas[yi,xi,1],front*.88*matte)
    atlas[yi,xi,2]=np.maximum(atlas[yi,xi,2],np.maximum(rear,side)*.95*matte)
img=bpy.data.images.new('Cinderbole Heat Mask (base, crack 1, crack 2)',width=albedo.size[0],height=albedo.size[1],alpha=False)
img.colorspace_settings.name='Non-Color';img.pixels.foreach_set(mask.ravel());img.filepath_raw=args[3];img.file_format='PNG';img.save();img.pack()
print('MASK CHANNELS',[(float(np.mean(atlas[:,:,i]>.10)),float(np.mean(atlas[:,:,i]>.5))) for i in range(3)],flush=True)

# Authoring sockets are visible as independent empties in the editable rig;
# runtime samples these same named bone-local coordinates from the rest rig.
for name,bone,raw in [('CrownSocket','Trunk',(-.27,.08,.26)),('BoughSocket','BoughTip',(.74,-.05,-.51))]:
    empty=bpy.data.objects.new(name,None);bpy.context.collection.objects.link(empty);empty.empty_display_size=.14
    empty.parent=rig;empty.parent_type='BONE';empty.parent_bone=bone
    empty.matrix_world.translation=point(raw)

# Export only neutral skinned geometry and the six-bone skeleton. No baked
# movement, animation event or collider is shipped. The pose study remains
# editable with its source textures and separate heat mask.
bpy.ops.object.select_all(action='DESELECT');rig.select_set(True);body.select_set(True);bpy.context.view_layer.objects.active=rig
bpy.ops.export_scene.gltf(filepath=args[2],export_format='GLB',use_selection=True,export_animations=False,export_skins=True)

for bone in rig.pose.bones:bone.rotation_mode='QUATERNION'
scene=bpy.context.scene;scene.render.fps=24;scene.frame_start=1;scene.frame_end=169
for frame in range(1,170):
    t=(frame-1)/24
    walk=t<2.8;wind=2.8<=t<4.3;recovery=4.3<=t<5.9;rupture=5.9<=t
    phase=t*math.tau/1.12
    gather=smooth(2.8,3.55,t) if wind else 1. if recovery else 0.
    strike=smooth(3.595,4.3,t) if wind else 1. if recovery else 0.
    settle=1.-smooth(4.45,5.9,t) if recovery else 1.
    amount=gather*settle if wind or recovery else smooth(5.9,7.0,t) if rupture else 0.
    yaw=-1.45*strike*amount if wind or recovery else 0.
    for i,name in enumerate(['RootLeft','RootRight','RootRear']):
        p=rig.pose.bones[name];s=phase+i*2.2
        p.location=Vector((0,0,0));p.rotation_quaternion=Quaternion((1,0,0),.15*math.sin(s) if walk else -.10*amount)
        p.keyframe_insert('rotation_quaternion',frame=frame);p.keyframe_insert('location',frame=frame)
    trunk=rig.pose.bones['Trunk'];trunk.rotation_quaternion=Quaternion((0,1,0),yaw)*Quaternion((1,0,0),.08*math.sin(phase) if walk else .12*amount);trunk.keyframe_insert('rotation_quaternion',frame=frame)
    bough=rig.pose.bones['Bough'];bough.rotation_quaternion=Quaternion((0,1,0),(-.65-.40*strike)*amount if wind or recovery else -.12*amount if rupture else .10*math.sin(phase-.65))*Quaternion((1,0,0),-.055*amount);bough.keyframe_insert('rotation_quaternion',frame=frame)
    tip=rig.pose.bones['BoughTip'];tip.rotation_quaternion=Quaternion((0,1,0),.12*math.sin(phase-1.15) if walk else -.08*strike*amount);tip.keyframe_insert('rotation_quaternion',frame=frame)
for name,frame in [('Heavy root gait',1),('Planted bough warning',68),('Accepted sweep',104),('Heavy recovery',112),('Radial brace study',143)]:scene.timeline_markers.new(name,frame=frame)
scene.frame_set(1);bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=args[1])
print('PASS: source topology, six-bone weighted body, heat mask and editable animation study')
