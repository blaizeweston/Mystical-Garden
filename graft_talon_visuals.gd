extends RefCounted
## Authored V4 forearm fit and the three curved spectral claws.
## Shared meshes; per-instance uniforms; no collision or gameplay timing owner.
const Claw=preload("res://assets/shaders/talon_claw.gdshader")
const Wake=preload("res://assets/shaders/talon_sweep.gdshader")
const Motion=preload("res://weapon_motion.gd")
const ROOTS:=[Vector3(-.035,.069,.02),Vector3(0,.075,.025),Vector3(.035,.069,.02)]
static var cards:Dictionary={}
static var sweep_cache:Dictionary={}

static func _card(cross:bool)->ArrayMesh:
	if cards.has(cross):return cards[cross]
	var across:=Vector3.BACK if cross else Vector3.RIGHT
	var vertices:=PackedVector3Array();var uv:=PackedVector2Array();var indices:=PackedInt32Array()
	# One shared strip per cross section. More samples at the tapered tip.
	for i in 25:
		var t:=1.0-pow(1.0-i/24.0,1.35)
		vertices.append(Vector3.UP*t-across*.5);vertices.append(Vector3.UP*t+across*.5)
		uv.append(Vector2(0,t));uv.append(Vector2(1,t))
		if i<24:
			var k:=i*2;indices.append_array(PackedInt32Array([k,k+2,k+1,k+1,k+2,k+3]))
	var arrays:=[];arrays.resize(Mesh.ARRAY_MAX);arrays[Mesh.ARRAY_VERTEX]=vertices;arrays[Mesh.ARRAY_TEX_UV]=uv;arrays[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);cards[cross]=mesh
	return mesh

static func _sweep(span:float)->ArrayMesh:
	var key:=roundi(span*1000.)
	if sweep_cache.has(key):return sweep_cache[key]
	var vertices:=PackedVector3Array();var uv:=PackedVector2Array();var indices:=PackedInt32Array()
	for i in 33:
		var direction:=Vector3.BACK.rotated(Vector3.UP,lerpf(-span*.5,span*.5,float(i)/32.))
		for radius in [.025,1.0]:
			vertices.append(direction*float(radius)+Vector3.UP*float(Motion.profile("knives").height));uv.append(Vector2(float(i)/32.,radius))
		if i<32:
			var k:=i*2;indices.append_array(PackedInt32Array([k,k+2,k+1,k+1,k+2,k+3]))
	var arrays:=[];arrays.resize(Mesh.ARRAY_MAX);arrays[Mesh.ARRAY_VERTEX]=vertices;arrays[Mesh.ARRAY_TEX_UV]=uv;arrays[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	if sweep_cache.size()>=8:sweep_cache.erase(sweep_cache.keys()[0])
	sweep_cache[key]=mesh;return mesh

static func attach(prop:Node3D,left:bool)->void:
	var list:Array=[]
	for index in 3:
		for cross in [false,true]:
			var node:=MeshInstance3D.new();node.mesh=_card(cross);node.extra_cull_margin=.55
			var material:=ShaderMaterial.new();material.shader=Claw;material.set_shader_parameter("cross_card",cross)
			node.material_override=material;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;node.set_meta("talon_effect",true);prop.add_child(node);node.hide()
			list.append({"node":node,"mat":material,"index":index,"cross":cross})
	prop.set_meta("talon_cards",list)
	if not left:
		var sweep:=MeshInstance3D.new();sweep.name="TalonWake";sweep.mesh=_sweep(float(Motion.profile("knives").span));sweep.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var material:=ShaderMaterial.new();material.shader=Wake;sweep.material_override=material;sweep.set_meta("talon_effect",true);prop.add_child(sweep);sweep.top_level=true;sweep.hide()

static func mount(actor:Dictionary,left:bool)->Transform3D:
	var rig:Skeleton3D=actor.field_rig.skeleton
	var suffix:="l" if left else "r"
	var bone:=rig.find_bone("lowerarm_"+suffix);var wrist:=rig.find_bone("hand_"+suffix)
	var frame:=rig.global_transform*rig.get_bone_global_pose(bone)
	var end:=rig.to_global(rig.get_bone_global_pose(wrist).origin)
	var oriented:=frame.basis.orthonormalized()*Basis(Vector3.UP,-PI*.5 if left else PI*.5)
	var bracers:bool=bool(actor.get("talon_bracers",true));var male:bool=int(actor.get("rig_kind",0))==0
	var radial:=.058 if male and bracers else .043 if male else .055 if bracers else .035
	return Transform3D(oriented,frame.origin.lerp(end,.52)+oriented.z*radial*frame.basis.x.length())

static func striking_left(action:Dictionary)->bool:
	var clip:=str(action.get("clip",""))
	if clip.is_empty():clip=Motion.basic_variant("knives",maxi(1,int(action.get("combo",1)))).clip
	return clip.ends_with("_left")

static func swipe_span(action:Dictionary)->float:
	var span:=float(action.get("span",0.))
	return span if span>0. else float(Motion.profile("knives").span)

# Use the reviewed elbow motion to carry the swipe. Turn the forearm and
# fist together before mounting the cuffs. The claw shader never aims the arm.
static func lead_swipe(actor:Dictionary,phase:float,action:Dictionary)->void:
	var weight:=smoothstep(0.,.13,phase)*(1.-smoothstep(.74,.97,phase))
	if weight<=0.:return
	var profile:=Motion.profile("knives")
	var left:=striking_left(action)
	var rig:Skeleton3D=actor.field_rig.skeleton
	var wrist:=rig.find_bone("hand_l" if left else "hand_r")
	var elbow:=rig.get_bone_parent(wrist)
	var frame:=rig.get_bone_global_pose(elbow)
	var shaft:=frame.origin.direction_to(rig.get_bone_global_pose(wrist).origin)
	var span:=swipe_span(action)
	var yaw:=float(action.get("aim_yaw",actor.model.rotation.y))
	var progress:=swipe_progress(phase)
	# The elbow starts wide of the body. Leave room for the outside
	# claw at half reach, especially on the deeper second pair of swipes.
	var angle:=lerpf(-.115,.265,progress)*span*(-1. if left else 1.)
	var distance:=float(action.get("reach",Motion.Classes.DEFINITIONS[3].weapons[0].reach))
	if distance<=0.:return
	var target:Vector3=actor.model.get_parent_node_3d().global_position+Vector3.BACK.rotated(Vector3.UP,yaw+angle)*distance
	target.y+=float(profile.height)+lerpf(.34,.05,progress)
	var desired:=frame.origin.direction_to(rig.to_local(target))
	var turn:=Quaternion.IDENTITY.slerp(Quaternion(shaft,desired),weight)
	var parent:=rig.get_bone_global_pose(rig.get_bone_parent(elbow)).basis.orthonormalized()
	var local:=parent.transposed()*Basis(turn)*frame.basis.orthonormalized()
	rig.set_bone_pose_rotation(elbow,local.get_rotation_quaternion().normalized())

static func swipe_progress(phase:float)->float:
	var contact:=float(Motion.profile("knives").release)
	return smoothstep(contact-.25,contact+.23,phase)

static func present(actor:Dictionary,phase:float,active:bool,reach:float,action:Dictionary)->void:
	var right:Node3D=actor.get("visual_weapon");var left:Node3D=actor.get("secondary_weapon")
	if not is_instance_valid(right):return
	right.global_transform=mount(actor,false)
	if is_instance_valid(left):left.global_transform=mount(actor,true)
	var profile:=Motion.profile("knives");var contact:=float(profile.release)
	var left_attack:=striking_left(action);var attack_prop:Node3D=left if left_attack else right
	var extension:=smoothstep(.025,contact*.72,phase);var progress:=swipe_progress(phase);var fade:=1.0-smoothstep(contact+.08,.83,phase)
	var shown:bool=active and reach>0.0 and bool(action.get("equipped",true)) and not action.get("ability",false) and bool(actor.get("living_in_wilds",true)) and extension>.001 and fade>.001 and is_instance_valid(attack_prop)
	var origin:Vector3=actor.model.get_parent_node_3d().global_position
	var yaw:=float(action.get("aim_yaw",actor.model.rotation.y));var forward:=Vector3.BACK.rotated(Vector3.UP,yaw)
	var span:=float(action.get("span",profile.span))
	if span<=0.0:span=float(profile.span)
	var half_span:=span*.5;var sign_side:=-1.0 if left_attack else 1.0
	var wake:MeshInstance3D=right.get_node_or_null("TalonWake")
	if wake!=null:
		wake.visible=shown and progress>.001
		if wake.visible:
			wake.mesh=_sweep(span);wake.global_transform=Transform3D(Basis(Vector3.UP,yaw).scaled_local(Vector3(reach,1,reach)),origin)
			var mat:ShaderMaterial=wake.material_override;mat.set_shader_parameter("direction_sign",sign_side);mat.set_shader_parameter("sweep_progress",progress);mat.set_shader_parameter("fade",fade*.44)
	for prop in [right,left]:
		if not is_instance_valid(prop):continue
		for card in prop.get_meta("talon_cards",[]):
			card.node.hide();card.mat.set_shader_parameter("extension",0.0)
	if not shown:return
	# Each shaft leaves its cuff parallel to the forearm. Fan the tips only
	# after they clear the fist. Trim each ray against the captured radius.
	var shaft:=attack_prop.global_basis.y.normalized()
	var flat:=Vector3(shaft.x,0.,shaft.z)
	var across:=Vector3.UP.cross(flat).normalized() if flat.length_squared()>.001 else Vector3.UP.cross(forward)
	var bend:=(Vector3.UP*.19-across*sign_side*.047)*reach
	for card:Dictionary in attack_prop.get_meta("talon_cards",[]):
		var node:MeshInstance3D=card.node;var material:ShaderMaterial=card.mat;var i:int=card.index
		var start:=attack_prop.to_global(ROOTS[i])
		var fan:=(across*sign_side*.109+Vector3.UP*.051)*reach*(i-1)
		var radial:=start+fan-bend-origin
		radial.y=0.
		var radius:=reach*float([.938,.995,.958][i])
		var a:=flat.length_squared()
		var b:=radial.dot(flat)
		var c:=radial.length_squared()-radius*radius
		var length:=clampf((sqrt(maxf(0.,b*b-a*c))-b)/maxf(.001,a),.01,reach*1.15)
		var basis:=attack_prop.global_basis.orthonormalized().scaled_local(Vector3(reach*.062,length,reach*.049))
		node.global_transform=Transform3D(basis,start);node.show()
		material.set_shader_parameter("fan_local",basis.inverse()*fan)
		material.set_shader_parameter("extension",extension);material.set_shader_parameter("effect_time",phase*float(profile.duration))
		material.set_shader_parameter("opacity",fade*(.83 if card.cross else .96));material.set_shader_parameter("bend_local",basis.inverse()*bend)
		material.set_shader_parameter("attack_origin",origin);material.set_shader_parameter("attack_forward",forward)
		material.set_shader_parameter("attack_reach",reach);material.set_shader_parameter("attack_half_span",half_span)
