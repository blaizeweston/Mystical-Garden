extends Node3D
const Sources = preload("res://enemy_scene_sources.gd")
## Procedural poses on the imported review skin. Only Stage moves and aims the actor.
const ART = "res://assets/enemies/nightbloom_presentation/nightbloom_review.glb"
const FX=preload("res://nightbloom_fx.gd")
const PETALS = "res://assets/enemies/nightbloom_presentation/trailing_petals.res"
# Measured from the imported vine-tip sockets relative to NightbloomRig at
# frames 214 and 251. The import contract fixture independently checks these.
const SOCKETS=[Vector3(-.172717,1.601971,.836397),Vector3(.202751,1.602770,.880460)]
var source:Node3D
var rig:Node3D
var skeleton:Skeleton3D
var timeline:AnimationPlayer
var tips:Array[Node3D]=[]
var orbs:Array[Node3D]=[]
var fx:Node3D
var vine_bones:Array[PackedInt32Array]=[PackedInt32Array(),PackedInt32Array()]
var stalk_bones:=PackedInt32Array()
var selected_side:=-1
var charge_progress:=-1.
var rest: Array[Transform3D]=[]
var roots: Array[int]=[]
var bind_length: Array[float]=[]
var mid_pose: Transform3D

func _ready()->void:
	# The asset loads only when an actual Nightbloom or exhibit is created.
	source=Sources.scene(ART).instantiate();add_child(source)
	rig=source.find_child("NightbloomRig",true,false)
	skeleton=source.find_children("*","Skeleton3D",true,false)[0]
	timeline=source.find_child("AnimationPlayer",true,false)
	for index in skeleton.get_bone_count():
		var name_text:=skeleton.get_bone_name(index)
		if name_text.begins_with("Casting vine L"):vine_bones[0].append(index)
		elif name_text.begins_with("Casting vine R"):vine_bones[1].append(index)
		elif name_text.begins_with("Stalk "):stalk_bones.append(index)
	for name_text in ["VineTipLeft","VineTipRight"]:tips.append(source.find_child(name_text,true,false))
	for name_text in ["OrbLeft","OrbRight","OrbOrbit"]:orbs.append(source.find_child(name_text,true,false))
	timeline.play("NightbloomReview")
	timeline.pause()
	_bind()
	fx=FX.new();fx.name="NightbloomMagic";add_child(fx)
	pose_at(0.,Vector3.ZERO,0.,0.)

static func elite_scale(depth:int)->float:
	return 1.9 if depth==preload("res://encounter_config.gd").BIOME_LENGTH else 1.0 if depth==1 else 1.22

static func emitter(origin:Vector3,target:Vector3,growth:int,side:int=0,body_scale:float=1.0)->Vector3:
	var facing:=Vector3(target.x-origin.x,0,target.z-origin.z).normalized()
	if facing.is_zero_approx():facing=Vector3.BACK
	return origin+Vector3(SOCKETS[clampi(side,0,1)]).rotated(Vector3.UP,atan2(facing.x,facing.z))*(1.+maxi(0,growth)*.07)*body_scale

func _bind()->void:
	for i in skeleton.get_bone_count():
		var base:=skeleton.get_bone_global_rest(i)
		rest.append(base)
		if skeleton.get_bone_name(i).ends_with("| root"): roots.append(i)
	for s in 2:
		var total:=0.
		var ids:=vine_bones[s]
		for j in ids.size()-1:total+=rest[ids[j+1]].origin.distance_to(rest[ids[j]].origin)
		bind_length.append(total+.106)
	assert(roots.size()==10 and stalk_bones.size()==7 and rest.size()==47)
	# The baked hem shares the original body's bind indices and UVs. Keep the
	# mesh immutable between actors and comparison panes, tint each skin locally.
	var body:MeshInstance3D=skeleton.get_node("NightbloomBody")
	var hem:=MeshInstance3D.new()
	hem.name="TrailingPetals"
	hem.mesh=load(PETALS)
	hem.skin=body.skin
	var silk:StandardMaterial3D=body.get_active_material(0).duplicate()
	silk.albedo_color=Color("#c6b2dc")
	hem.material_override=silk
	skeleton.add_child(hem)

# Adjustable knots. Interpolate through the release exactly, limit speed using
# nonuniform key spacing and avoid overshoot on the short snap.
func _key(t:float,ks:Array)->Vector3:
	var last:=ks.size()-1
	if t<=ks[0][0]:return ks[0][1]
	for i in last:
		var k0:Array=ks[maxi(i-1,0)]
		var k1:Array=ks[i]
		var k2:Array=ks[i+1]
		var k3:Array=ks[mini(last,i+2)]
		if t>k2[0]:continue
		var span:float=k2[0]-k1[0]
		var u:float=clampf((t-k1[0])/span,0.,1.)
		var a:Vector3=(k2[1]-k0[1])*(span/(k2[0]-k0[0])) if i>0 else Vector3.ZERO
		var b:Vector3=(k3[1]-k1[1])*(span/(k3[0]-k1[0])) if i+1<last else Vector3.ZERO
		return Vector3(k1[1]).lerp(k2[1],u*u*(3.-2.*u))+u*(1.-u)*((1.-u)*a-u*b)
	return ks[last][1]

# Lateral bend, forward bow and axial twist. The lower stalk anticipates the
# crown. First cast sweeps across the plant, second reaches above the flower.
const LOW=[
	[0.,Vector3.ZERO],[.23,Vector3(.12,.18,.13)],
	[.51,Vector3(-.22,-.10,-.45)],[.79,Vector3(-.25,-.19,-.52)],
	[.915,Vector3(-.16,-.08,-.14)],[1.025,Vector3(.16,.29,.36)],
	[1.15,Vector3(.205,.215,.22)],[1.38,Vector3(-.065,-.085,-.08)],
	[1.61,Vector3(.026,.032,.024)],[1.82,Vector3.ZERO]]
const HIGH=[
	[0.,Vector3.ZERO],[.29,Vector3(.21,.26,.37)],
	[.56,Vector3(.11,-.18,.29)],[.75,Vector3(.025,-.255,.14)],
	[.865,Vector3(-.015,-.188,.085)],[1.046,Vector3(-.12,.379,-.19)],
	[1.17,Vector3(-.12,.29,-.17)],[1.43,Vector3(.025,-.129,.075)],
	[1.63,Vector3(-.01,.022,-.015)],[1.8,Vector3.ZERO]]

func _stem(t:float,dir:Vector3,phase:float,moving:float,cast:float,side:int)->Vector3:
	var rhythm:=phase*TAU
	var left:=Vector3(dir.z,0.,-dir.x)
	var brace:=smoothstep(.0,.32,cast)*(1.-smoothstep(1.28,1.76,cast))
	var crouch:=smoothstep(.06,.35,cast)*(1.-smoothstep(.42,.74,cast))
	var recoil:=smoothstep(.91,1.07,cast)*(1.-smoothstep(1.07,1.42,cast))
	var base_shift:=left*(.021*sin(rhythm-.37)*moving)+dir*(.006*sin(2.*rhythm-.2)*moving)
	base_shift.y=.007*sin(t*2.31)+moving*(.008-.005*cos(2.*rhythm))-.043*crouch-.025*recoil
	var p:=rest[stalk_bones[0]].origin+base_shift
	var cast_keys:=LOW if side==0 else HIGH
	for j in 7:
		var i:=stalk_bones[j]
		var h:=j/6.
		var curve:=_key(cast+.036*minf(1.,cast*6.)-.121*h*h,cast_keys)
		var breath:=t*1.93-1.64*h
		var yaw:=.105*sin(t*1.51-h)+moving*.064*sin(rhythm-1.7*h)
		var lean:=Vector3(.071*sin(breath+.44),0.,.054*cos(breath*1.48)+.022)
		lean+=moving*(dir*(.035+.009*sin(2.*rhythm-2.17*h))+left*.039*sin(rhythm-h*2.61))
		# Following wave and head counter-turn prevent the bud moving like a pole.
		var flex:=.48+.75*sin(PI*h)
		lean.x+=curve.x*flex
		lean.z+=curve.y*flex+brace*.055*cos(PI*h*1.77)
		yaw+=curve.z*sin(h*2.72)
		if j==6:
			lean.x=lean.x*.4-.62*curve.x
			lean.z+=.115*brace+.15*recoil
			yaw=yaw*.5+curve.z*.22
		var rot:=Basis(Vector3.FORWARD,lean.x)*Basis(Vector3.RIGHT,lean.z)*Basis(Vector3.UP,yaw)
		var pose:=Transform3D(rot*rest[i].basis,p)
		# Lower petals fan out over the moving roots. The hem trails the turn.
		if j<4:
			var flare:float=[1.,1.10,1.14,.92][j]
			var hang:float=[.09,1.,.46,0.][j]
			var sweep:=.042*sin(t*1.87-h*5.9)+moving*.023*sin(rhythm-h*6.5)
			var lag:=(Vector3(sweep,0.,0.)-dir*.12*moving)*hang
			var drag:=.121*sin(t*1.53-2.4*h)*hang
			pose.basis=Basis(Vector3.UP,drag)*pose.basis.scaled_local(Vector3(flare,1.,flare))
			pose.origin+=lag
		skeleton.set_bone_pose(i,pose)
		if j==4:mid_pose=pose*rest[i].affine_inverse()
		if j!=6:
			var length:=rest[stalk_bones[j+1]].origin.distance_to(rest[i].origin)
			p+=rot.y*length*(1.+.009*sin(breath)-.056*crouch+.021*brace-.042*recoil)
	return base_shift

# Alternating fans. A planted tip cancels the .70 m of travel each cycle.
# The bend peels upward ahead of the tip, the toe reaches forward and settles.
const STEP_GROUP=[.02,.54,.43,.04,.55,.51,.01,.07,.50,.025]
func _feet(dir:Vector3,phase:float,moving:float,base_shift:Vector3,cast:float,side:int)->void:
	for j in roots.size():
		var a:=roots[j]
		var b:=a+1
		var hip:=rest[a].origin
		var knuckle:=rest[b].origin
		var radial:=Vector3(knuckle.x,0.,knuckle.z).normalized()
		var toe:=knuckle+rest[b].basis.y*(.30 if j in [0,5] else .253)
		var group:float=STEP_GROUP[j]+.068*radial.dot(dir)
		var u:=fposmod(phase+group,1.)
		var stance:=.59
		var air:=clampf((u-stance)/(1.-stance),0.,1.)
		var transfer:=smoothstep(.02,.92,air)
		var lift:=pow(maxf(0.,sin(air*PI)),1.46)
		var push:=dir*(.70*(stance*.5-u+transfer))
		push+=radial*(lift*.061)
		push.y=lift*(.039+.022*maxf(0.,radial.dot(dir)))
		var load_time:=cast-.105*(1.+radial.x*(-1. if side==0 else 1.))
		var open:=smoothstep(.015,.29,load_time)*(1.-smoothstep(1.24,1.73,load_time))
		var step_out:=smoothstep(.015,.29,load_time)*(1.-smoothstep(.015,.29,load_time))*4.
		var offset:=moving*push+radial*(open*(.106+.031*radial.z))+Vector3.UP*step_out*.075
		var knee:=knuckle+offset*.54+base_shift*.51
		knee.y+=moving*(.023*sin(PI*air)+.012*sin(2.*PI*u))+.026*open
		var axis:=Quaternion((knuckle-hip).normalized(),(knee-hip-base_shift).normalized())
		skeleton.set_bone_pose(a,Transform3D(Basis(axis)*rest[a].basis,hip+base_shift))
		var curl:=.124*sin(TAU*air)*moving
		var turn:=Basis(radial.cross(Vector3.UP),curl)
		skeleton.set_bone_pose(b,Transform3D(turn*rest[b].basis,toe+offset+turn*(knuckle-toe)))

# Loose crooks become a broad lateral scoop on the left, a high whip on the
# right. The socket is the endpoint of the curve even between keyed poses.
const SCOOP=[
	[0.,Vector3(-.51,.218,.19)],[.215,Vector3(-.37,.31,.44)],
	[.415,Vector3(-.93,.64,.31)],[.635,Vector3(-1.208,1.16,.04)],
	[.80,Vector3(-1.209,1.44,.225)],[.90,Vector3(-1.01,1.45,.705)],
	[1.,SOCKETS[0]],[1.094,Vector3(-.076,1.87,.826)],
	[1.235,Vector3(-.728,1.62,.74)],[1.44,Vector3(-.95,.81,.445)],
	[1.65,Vector3(-.44,.21,.315)],[1.82,Vector3(-.51,.218,.19)]]
const WHIP=[
	[0.,Vector3(.52,.23,.16)],[.21,Vector3(.23,.46,.57)],
	[.425,Vector3(.78,1.19,.69)],[.59,Vector3(.96,1.97,.22)],
	[.74,Vector3(.58,2.162,.005)],[.85,Vector3(.53,2.182,.117)],
	[.937,Vector3(.43,1.974,.669)],[1.,SOCKETS[1]],
	[1.096,Vector3(.205,1.02,1.269)],[1.26,Vector3(.929,1.161,.763)],
	[1.51,Vector3(.56,.329,.424)],[1.66,Vector3(.43,.172,.22)],[1.82,Vector3(.52,.23,.16)]]

# The two forearms nest at different heights. The clasp travels with the waist.
# Lower elbows frame the natural gap between the crown and the petal skirt.
func _gather(points:PackedVector3Array, k:int, t:float, moving:float, phase:float, fold:float, span:float) -> void:
	var sx:=2.*k-1.
	var start:=rest[vine_bones[k][0]].origin
	var float_y:=.013*sin(t*1.87-.32)+.008*moving*sin(phase*TAU-.43)
	var sway:=.014*sin(t*1.61)+moving*.009*cos(TAU*phase-.33)
	var hi:=1.-k
	var shift:=Vector3(sway,float_y,0.)
	var cross_pt:=Vector3(-sx*.027,.933+.087*hi,.362+.039*hi)+shift
	var end:=Vector3(-sx*.237,.844+.078*hi,.301+.061*hi)+shift
	var outer:=Vector3(.382*sx,.816+.029*hi,.112)+shift*.48
	var pose:=[
		[0.,start],
		[.19,Vector3(.265*sx,1.057,.04)],
		[.36,Vector3(.325*sx,.909,.052)+shift*.25],
		[.478,outer],
		[.622,Vector3(.272*sx,.805+hi*.061,.264+hi*.039)+shift*.66],
		[.755,Vector3(.101*sx,.914+.068*hi,.339+.055*hi)+shift],
		[.887,cross_pt],
		[1.,end]]
	var guide:=PackedVector3Array()
	guide.resize(points.size())
	for i in points.size():
		var u:=i/float(points.size()-1)
		var knot:=mid_pose*_key(u,pose)
		# Open to the sides, allowing the top hand to lift clear of the other.
		knot+=4.*(1.-fold)*(Vector3(.042*sx,.102*hi,.006)*smoothstep(.35,.98,u)+Vector3(0.,-.03,.34)*pow(u,3.))
		guide[i]=knot if fold==1. else points[i].lerp(knot,fold)
	# Correct arc length continuously even as the bend reverses on release.
	var total:=0.
	for i in range(1,guide.size()):total+=guide[i].distance_to(guide[i-1])
	var rest_ratio:=lerpf(1.,span/total,smoothstep(0.,.26,fold))
	for i in range(1,guide.size()):points[i]=guide[0]+(guide[i]-guide[0])*rest_ratio

func _open_curve(curve:PackedVector3Array,lengths:PackedFloat32Array,start:Vector3,span:float,k:int,t:float,dir:Vector3,phase:float,moving:float,cast:float,side:int)->void:
	var sign_x:=2.*k-1.
	var rhythm:=TAU*phase+k*PI
	var breath:=t*1.98+.78*k
	var active:=smoothstep(.0,.21,cast)*(1.-smoothstep(1.44,1.822,cast))
	var tip:=Vector3(sign_x*(.514+.089*sin(breath)),.22+.058*sin(breath-.82),.175+.121*cos(1.21*breath))
	if moving>0.:
		# Let the roots carry the stride. The vines hang near the body,
		# dragging a little behind the shoulder rather than pumping in step.
		var hanging:=Vector3(sign_x*(.494+.036*sin(breath)),.244+.021*sin(breath-.82),.189+.044*cos(1.21*breath))
		hanging+=dir*(.058*cos(rhythm-1.08)-.035)+Vector3.UP*.026*sin(rhythm-.73)
		hanging+=(start-rest[vine_bones[k][0]].origin)*.26
		tip=tip.lerp(hanging,moving)
	var arch:=Vector3(sign_x*.89,-.264,.26)
	var wave:=Vector3(.123*sign_x,.016,.046)
	if k==side:
		tip=tip.lerp(_key(cast,SCOOP if k==0 else WHIP),active)
		var raised:=smoothstep(.23,.78,cast)*(1.-smoothstep(1.18,1.65,cast))
		# Swing wide on the first cast. Bring the tip over the crest on the second.
		var aim:=Vector3(-.76,-1.,-.32) if k==0 else Vector3(1.,-.27,-.52)
		arch=arch.lerp(aim,raised)
		wave=wave.lerp(Vector3(.036*sign_x,-.047,.037),raised)
	else:
		# Counterbalance low, without approaching a firing pose.
		tip+=Vector3(.321*sign_x,.325,-.280)*active+Vector3(.084*sign_x,.107,.199)*sin(cast*TAU)*active
		wave.y+=.076*active
	var chord:=tip-start
	var gap:=chord.length()
	if gap>span*.98:
		chord=chord.normalized()*span*.98
	var axis:=chord.normalized()
	arch=(arch-axis*axis.dot(arch)).normalized()
	wave-=axis*axis.dot(wave)
	# Find the bow that uses the vine's length, then re-sample by arc length
	# using the actual lengths of the ten irregular segments.
	var low:=0.
	var high:=.79
	for it in 10:
		var bow:=.5*(low+high)
		curve[0]=start
		for j in range(1,25):
			var u:=j/24.
			curve[j]=start+chord*u+arch*(sin(PI*u)*bow)+wave*sin(TAU*u)
			lengths[j]=lengths[j-1]+curve[j].distance_to(curve[j-1])
		if lengths[24]>span:high=bow
		else:low=bow

func _arm(k:int,t:float,dir:Vector3,phase:float,moving:float,cast:float,side:int)->void:
	var ids:=vine_bones[k]
	var start:=mid_pose*rest[ids[0]].origin
	var span:=bind_length[k]
	var curve:=PackedVector3Array()
	var lengths:=PackedFloat32Array()
	curve.resize(25)
	lengths.resize(25)
	curve[0]=start
	var fold:=1.-smoothstep(.0,.355,cast)+smoothstep(1.38,1.842,cast)
	# During idle and travel only the clasp is needed. Skip the cast bow search.
	if fold<1.:
		_open_curve(curve,lengths,start,span,k,t,dir,phase,moving,cast,side)
	if fold>0.:
		_gather(curve,k,t,moving,phase,fold,span)
		for j in range(1,25):lengths[j]=lengths[j-1]+curve[j].distance_to(curve[j-1])
	var cursor:=1
	var target:=0.
	var point:=start
	var orient:=mid_pose.basis
	for j in ids.size():
		var bone:=ids[j]
		var bind:=rest[bone]
		var len_now:=bind.origin.distance_to(rest[ids[j+1]].origin) if j<9 else .106
		target+=len_now*lengths[24]/span
		while cursor<24 and target>lengths[cursor]:cursor+=1
		var v:=inverse_lerp(lengths[cursor-1],lengths[cursor],target)
		var end:=curve[cursor-1].lerp(curve[cursor],v)
		if j==9:end=curve[24]
		# Carry twist along the vine. Independent shortest-arc rotations at
		# each joint can flip the skin when the tip turns back overhead.
		var align:=Quaternion((orient*bind.basis.y).normalized(),(end-point).normalized())
		orient=Basis(align)*orient
		skeleton.set_bone_pose(bone,Transform3D(orient*bind.basis,point))
		point=end
	tips[k].position=point

func pose_at(time:float,local_travel:Vector3,travel_phase:float,move_weight:float,progress:float=-1.,side:int=0,release_age:float=-1.)->void:
	if not is_instance_valid(timeline):return
	rig.transform=Transform3D.IDENTITY
	charge_progress=progress
	selected_side=clampi(side,0,1) if progress>=0. or release_age>=0. else -1
	# The warning is normalized, recovery uses seconds since the actual release.
	var cast:=clampf(progress,0.,1.) if progress>=0. else (1.+release_age if release_age>=0. else 0.)
	var dir:=local_travel.normalized()
	var weight:=move_weight if selected_side<0 and not dir.is_zero_approx() else 0.
	var shift:=_stem(time,dir,travel_phase,weight,cast,side)
	_feet(dir,travel_phase,weight,shift,cast,side)
	for k in 2:_arm(k,time,dir,travel_phase,weight,cast,side)
	skeleton.force_update_all_bone_transforms()
	for i in 3:
		var angle:=time*1.45+i*TAU/3.
		var orbit:=Vector3(sin(angle)*.514,1.27+.222*sin(angle+.85),cos(angle)*.493)
		orbit=orbit.lerp(mid_pose*orbit,.69)
		orbs[i].position=orbit
		orbs[i].rotation=Vector3(0,angle,0)
		orbs[i].scale=Vector3.ONE
		orbs[i].show()
		if i==selected_side and progress>=0.:
			var grasp:=smoothstep(.18,.594,progress)
			var arc:=Vector3((2.*i-1.)*.18,.207,.23)*sin(grasp*PI)
			orbs[i].position=orbit.lerp(tips[i].position,grasp)+arc
			orbs[i].scale=Vector3.ONE*(1.+.5*smoothstep(.4,1.,progress))
		elif i==selected_side and release_age>=0.:
			orbs[i].visible=release_age>=.50
			orbs[i].scale=Vector3.ONE*maxf(.0001,smoothstep(.50,.85,release_age))
	var stalk:=PackedVector3Array([Vector3(0,.045,0)])
	var vine:=PackedVector3Array()
	if selected_side>=0 and progress>0.:
		for i in 5:stalk.append(skeleton.get_bone_global_pose(stalk_bones[i]).origin)
		stalk.append(skeleton.get_bone_global_pose(vine_bones[side][0]).origin)
		for bone in vine_bones[side]:vine.append(skeleton.get_bone_global_pose(bone).origin)
		vine.append(tips[side].position)
		vine.append(orbs[side].position)
	fx.body(time,maxf(0.,progress),stalk,vine,orbs[side].position)


func configure_styles(shader_style:Dictionary,particle_style:Dictionary)->void:
	fx.configure(shader_style,particle_style)
