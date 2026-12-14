extends Node3D
## Presentation-only units for the Look Lab: Nightbloom wanders and casts at
## random, a traveller walks between spots, two botanical stand-ins drift,
## and scenery props stand still: a few near the arena, plus trees behind it
## and a river down one side (look_lab_scenery.gd). Nothing here creates encounters,
## applies damage, touches saves, networking or the shared simulation.
const Models=preload("res://enemy_redesign_prototype_models.gd")
const Nightbloom=preload("res://nightbloom_presentation.gd")
const FX=preload("res://nightbloom_fx.gd")
const Avatar=preload("res://traveller_avatar.gd")
const Scenery=preload("res://developer_arena/look_lab/look_lab_scenery.gd")
const SEED:=20261206
const ARENA:=6.0
const UNIT_LAYER:=20 # Same render layer as the game's Wilds actor fill.
const BLOOM_SPEED:=.85
const CAST:=1.078 # Same nominal timings as the Enemy Presentation exhibit.
const FLIGHT:=.5
const RELEASE:=.85
const BURST:=.42
const RADIUS:=1.45
const WALKERS:=["orchid","graft_thief"]
const PROPS:=[["res://assets/root_tree.glb",Vector3(8.,0,-3.5),.4],["res://assets/root_stone.glb",Vector3(-4.,0,-6.),2.2],["res://assets/root_snag.glb",Vector3(-6.,0,6.),-1.1],["res://assets/root_stone.glb",Vector3(5.5,0,6.6),.9]]
var rng:=RandomNumberGenerator.new()
var time:=0.
var casts_started:=0
var bloom:Dictionary={}
var traveller:Dictionary={}
var walkers:Array[Dictionary]=[]
var props:Array[Node3D]=[]
var river:MeshInstance3D

func _ready()->void:
	rng.seed=SEED
	for entry in PROPS:
		var prop:Node3D=load(entry[0]).instantiate();prop.position=entry[1];prop.rotation.y=entry[2];add_child(prop);props.append(prop)
	props.append_array(Scenery.build(self))
	river=props.filter(func(node):return node.name=="River")[0]
	traveller=Avatar.build(self);traveller.model.position=Vector3(1.5,0,1.);traveller.goal=_spot();traveller.rest=0.
	var model:=Models.make_model("nightbloom");model.position=Vector3(-1.5,0,-1.);add_child(model)
	var receipt:=FX.new();receipt.name="NightbloomReceipt";add_child(receipt)
	var mark:=MeshInstance3D.new();var torus:=TorusMesh.new();torus.inner_radius=RADIUS-.035;torus.outer_radius=RADIUS+.035;torus.rings=36;torus.ring_segments=6
	var paint:=StandardMaterial3D.new();paint.albedo_color=Color("#dac0f8");paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;torus.material=paint;mark.mesh=torus;mark.hide();add_child(mark)
	bloom={"model":model,"rig":model.get_node("NightbloomPresentation"),"receipt":receipt,"mark":mark,"goal":_spot(),"travelled":0.,"casting":false,"cast_at":0.,"side":0,"landing":Vector3.ZERO,"next_cast":rng.randf_range(1.5,3.)}
	for i in WALKERS.size():
		var walker:=Models.make_model(WALKERS[i]);walker.position=Vector3(-3.+6.*i,0,3.5-7.*i);add_child(walker)
		walkers.append({"model":walker,"goal":_spot(),"rest":0.,"phase":i*1.7})
	# Every mesh under a unit joins the unit layer, so a units-only fill reaches it.
	for unit in units():
		for node in [unit]+unit.find_children("*","VisualInstance3D",true,false):
			if node is VisualInstance3D:node.set_layer_mask_value(UNIT_LAYER,true)
	step(0.)

func _spot()->Vector3:
	return Vector3(rng.randf_range(-ARENA,ARENA),0,rng.randf_range(-ARENA*.75,ARENA*.75))

## Unit and prop surfaces that a look may draw over (spell effects excluded).
func surfaces()->Array[GeometryInstance3D]:
	var result:Array[GeometryInstance3D]=[]
	var skip:Array[Node]=[bloom.rig.fx,bloom.receipt,bloom.mark]
	for root in props+units():
		for node in [root]+root.find_children("*","GeometryInstance3D",true,false):
			if node is GeometryInstance3D and not node in result and not skip.any(func(other):return other==node or other.is_ancestor_of(node)):result.append(node)
	return result

func units()->Array[Node3D]:
	var result:Array[Node3D]=[traveller.model,bloom.model]
	for walker in walkers:result.append(walker.model)
	return result

func set_overlay(material:Material)->void:
	for node in surfaces():node.material_overlay=material

func configure_spells(shader_style:Dictionary,particle_style:Dictionary)->void:
	bloom.rig.configure_styles(shader_style,particle_style);bloom.receipt.configure(shader_style,particle_style)

func step(delta:float)->void:
	time+=delta
	Scenery.flow(river,time)
	_step_traveller(delta)
	_step_bloom(delta)
	for walker in walkers:_step_walker(walker,delta)

func _approach(model:Node3D,goal:Vector3,speed:float,delta:float)->Vector3:
	var offset:=goal-model.position;offset.y=0.
	var move:=offset.limit_length(speed*delta)
	model.position+=move
	return move

func _turn(model:Node3D,direction:Vector3,delta:float,rate:=8.)->void:
	if direction.length_squared()>.000001:model.rotation.y=lerp_angle(model.rotation.y,atan2(direction.x,direction.z),1.-exp(-rate*delta))

func _step_traveller(delta:float)->void:
	var model:Node3D=traveller.model
	var move:=Vector3.ZERO
	if traveller.rest>0.:traveller.rest-=delta
	else:
		move=_approach(model,traveller.goal,2.1,delta)
		if model.position.distance_to(traveller.goal)<.05:traveller.goal=_spot();traveller.rest=rng.randf_range(.6,2.2)
	_turn(model,move,delta)
	traveller.speed=move.length()/maxf(delta,.0001);traveller.pace=1. if move.length()>.0001 else 0.
	traveller.gait_vector=move;traveller.gait_travel=move.length()
	Avatar.animate(traveller,false,0.,"",{},maxf(delta,1./60.))

func _step_walker(walker:Dictionary,delta:float)->void:
	var model:Node3D=walker.model
	var move:=Vector3.ZERO
	if walker.rest>0.:walker.rest-=delta
	else:
		move=_approach(model,walker.goal,.6,delta)
		if model.position.distance_to(walker.goal)<.05:walker.goal=_spot();walker.rest=rng.randf_range(1.,3.)
	_turn(model,move,delta,3.)
	if model.has_node("LowBody"):
		var rig:Node3D=model.get_node("LowBody")
		walker.stride=fposmod(walker.get("stride",0.)+move.length(),rig.STRIDE)
		rig.sample("",0.,-1.,false,time,walker.stride/rig.STRIDE if move.length()>.0001 else -1.)
		return
	model.position.y=.05*maxf(0.,sin(time*5.+walker.phase)) if move.length()>.0001 else 0.

func _step_bloom(delta:float)->void:
	var model:Node3D=bloom.model;var rig:Node3D=bloom.rig;var receipt:Node3D=bloom.receipt
	receipt.begin();receipt.end();bloom.mark.hide()
	if not bloom.casting and time>=bloom.next_cast:
		bloom.casting=true;bloom.cast_at=time;bloom.side=rng.randi_range(0,1);casts_started+=1
		var landing:Vector3=traveller.model.position+Vector3(rng.randf_range(-1.2,1.2),0,rng.randf_range(-1.2,1.2))
		landing.x=clampf(landing.x,-ARENA-1.,ARENA+1.);landing.z=clampf(landing.z,-ARENA,ARENA);landing.y=.055
		if Vector2(landing.x-model.position.x,landing.z-model.position.z).length()<2.5:landing=model.position+Vector3(0,.055,3.)
		bloom.landing=landing
	if bloom.casting:
		var landing:Vector3=bloom.landing;var age:float=time-bloom.cast_at;var side:int=bloom.side
		model.rotation.y=atan2(landing.x-model.position.x,landing.z-model.position.z)
		var progress:=age/CAST if age<=CAST else -1.
		var release_age:=age-CAST if age>CAST and age-CAST<RELEASE else -1.
		rig.pose_at(time,Vector3.ZERO,0.,0.,progress,side,release_age)
		if age<CAST+FLIGHT:bloom.mark.position=landing;bloom.mark.show()
		var origin:=Nightbloom.emitter(model.position,landing,0,side)
		if age>=CAST and age<CAST+FLIGHT:receipt.flight(origin,landing,(age-CAST)/FLIGHT)
		elif age>=CAST+FLIGHT and age<CAST+FLIGHT+BURST:receipt.burst(landing,RADIUS,(age-CAST-FLIGHT)/BURST)
		if age>=CAST+FLIGHT+BURST+.35:bloom.casting=false;bloom.next_cast=time+rng.randf_range(2.5,5.5)
		return
	var move:=_approach(model,bloom.goal,BLOOM_SPEED,delta)
	if model.position.distance_to(bloom.goal)<.05:bloom.goal=_spot()
	var aim:Vector3=traveller.model.position-model.position;aim.y=0.
	if aim.length_squared()>.01:model.rotation.y=lerp_angle(model.rotation.y,atan2(aim.x,aim.z),1.-exp(-4.*delta))
	bloom.travelled+=move.length()
	var local:=Basis(Vector3.UP,-model.rotation.y)*move
	rig.pose_at(time,local.normalized() if local.length()>.0001 else Vector3.ZERO,bloom.travelled/.70,1. if local.length()>.0001 else 0.)
