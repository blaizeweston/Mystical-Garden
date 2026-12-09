extends RefCounted
## Authored V4 forearm fit and the approved three hooked spectral claws.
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
	var stations:Array[float]=[];var apex:=.67+.33*(PI*.5/2.72)
	for i in 9:stations.append(.67*float(i)/8.)
	for i in range(1,13):stations.append(lerpf(.67,apex,float(i)/12.))
	for i in range(1,11):stations.append(lerpf(apex,1.,float(i)/10.))
	for i in stations.size():
		var t:float=stations[i];vertices.append(Vector3.UP*t-across*.5);vertices.append(Vector3.UP*t+across*.5)
		uv.append(Vector2(0,t));uv.append(Vector2(1,t))
		if i<stations.size()-1:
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

static func _hook_profile(t:float)->Vector2:
	if t<.67:
		var u:=t/.67;return Vector2(.78*u,-smoothstep(0.0,1.0,u))
	var theta:=(t-.67)/.33*2.72;return Vector2(.78+.22*sin(theta),-cos(theta))

static func _fits(starts:Array[Vector3],tips:Array[Vector3],bend:Vector3,extent:float,origin:Vector3,forward:Vector3,reach:float,half_span:float)->bool:
	for i in 3:
		for step in 21:
			var profile:=_hook_profile(float(step)/20.);var p:=starts[i].lerp(tips[i],extent*profile.x)+bend*extent*profile.y
			var delta:=Vector3(p.x-origin.x,0,p.z-origin.z);var radius:=delta.length()
			if radius>reach+.001 or (radius>reach*.53 and delta.normalized().dot(forward)<cos(half_span)-.0001):return false
	return true

static func _bend(starts:Array[Vector3],tips:Array[Vector3],desired:Vector3,extent:float,origin:Vector3,forward:Vector3,reach:float,half_span:float)->Vector3:
	var planar:=Vector3(desired.x,0,desired.z);var vertical:=Vector3(0,desired.y,0)
	for _attempt in 8:
		for sign_value in [1.,-1.]:
			var bend:Vector3=planar*float(sign_value)+vertical
			if _fits(starts,tips,bend,extent,origin,forward,reach,half_span):return bend
		planar*=.70
	return vertical

static func present(actor:Dictionary,phase:float,active:bool,reach:float,action:Dictionary)->void:
	var right:Node3D=actor.get("visual_weapon");var left:Node3D=actor.get("secondary_weapon")
	if not is_instance_valid(right):return
	right.global_transform=mount(actor,false)
	if is_instance_valid(left):left.global_transform=mount(actor,true)
	var profile:=Motion.profile("knives");var contact:=float(profile.release)
	var clip:=str(action.get("clip",Motion.basic_variant("knives",maxi(1,int(action.get("combo",1)))).clip))
	var left_attack:=clip.ends_with("_left");var attack_prop:Node3D=left if left_attack else right
	var extension:=smoothstep(.025,contact*.72,phase);var progress:=smoothstep(.05,contact,phase);var fade:=1.0-smoothstep(contact+.08,.88,phase)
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
			var mat:ShaderMaterial=wake.material_override;mat.set_shader_parameter("direction_sign",sign_side);mat.set_shader_parameter("sweep_progress",progress);mat.set_shader_parameter("fade",fade)
	for prop in [right,left]:
		if not is_instance_valid(prop):continue
		for card in prop.get_meta("talon_cards",[]):
			card.node.hide();card.mat.set_shader_parameter("extension",0.0)
	if not shown:return
	var starts:Array[Vector3]=[];var tips:Array[Vector3]=[]
	var spread:=minf(.24,half_span*.42);var margin:=minf(.12,maxf(0.0,half_span-spread-.04))
	var turn:=lerpf(-half_span+spread+margin,half_span-spread-margin,progress)*sign_side
	for index in 3:
		var angle:=turn+(index-1)*spread*sign_side
		var target:=origin+forward.rotated(Vector3.UP,angle)*(reach*float([.82,1.,.91][index]));target.y=origin.y+float(profile.height)+(index-1)*.035
		tips.append(target);starts.append(attack_prop.to_global(ROOTS[index]))
	var desired:=forward.rotated(Vector3.UP,turn).cross(Vector3.UP).normalized()*sign_side*(reach*.14)+Vector3.DOWN*.12
	var bend:=_bend(starts,tips,desired,extension,origin,forward,reach,half_span)
	for card:Dictionary in attack_prop.get_meta("talon_cards",[]):
		var node:MeshInstance3D=card.node;var material:ShaderMaterial=card.mat;var i:int=card.index
		var to_tip:=tips[i]-starts[i];var longitudinal:=to_tip.normalized()
		if longitudinal.is_zero_approx():longitudinal=forward
		var up:=Vector3.UP-longitudinal*longitudinal.dot(Vector3.UP)
		if up.length()<.01:up=Vector3.BACK-longitudinal*longitudinal.dot(Vector3.BACK)
		up=up.normalized();var lateral:=longitudinal.cross(up).normalized()
		var basis:=Basis(lateral,longitudinal,up).scaled_local(Vector3(reach*.105,maxf(.01,to_tip.length()),reach*.045))
		node.global_transform=Transform3D(basis,starts[i]);node.show()
		material.set_shader_parameter("extension",extension);material.set_shader_parameter("effect_time",phase*float(profile.duration))
		material.set_shader_parameter("opacity",fade*(.63 if card.cross else .89));material.set_shader_parameter("bend_local",basis.inverse()*bend)
		material.set_shader_parameter("attack_origin",origin);material.set_shader_parameter("attack_forward",forward)
		material.set_shader_parameter("attack_reach",reach);material.set_shader_parameter("attack_half_span",half_span)
