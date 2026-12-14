extends Node3D
## Only the body rotates to attack. The world owns the appendage point,
## its sight test and the one real mature crop used while concealed.
const SOURCE = preload("res://assets/enemies/lanternmaw_presentation/split_husk.glb")
const SKIN = preload("res://assets/shaders/lanternmaw.gdshader")
const Catalog = preload("res://enemy_catalog.gd")
const Definitions = preload("res://mob_sim/definitions/definition_loader.gd")
const Lure = preload("res://enemy_lanternmaw.gd")
const Clock = preload("res://combat_clock.gd")
const RISE := Lure.REVEAL_RECOVERY * .001
const KEYS := [1.,30.,34.,37.,40.,54.,97.,103.,172.,178.]
static var meshes := {}
var skin := ShaderMaterial.new()
var stock: MeshInstance3D
var collar := Node3D.new()
var upper := Node3D.new()
var cap: MeshInstance3D
var lower: MeshInstance3D
var concealed := false
var identity := ""
var rising := -1
var pending := ""
var released := -1
var last_move := ""
var heading := 0.
var stem_pose := 54.
var stem_target := 5
var swelling := 0.
var swing := 0.

static func piece(label: String, surface: ShaderMaterial, parent: Node) -> MeshInstance3D:
	if meshes.is_empty():
		var source := SOURCE.instantiate()
		for child in source.get_children():
			if child is MeshInstance3D:meshes[child.name] = child.mesh
		source.free()
	var result := MeshInstance3D.new()
	result.name = label
	result.mesh = meshes[label]
	result.material_override = surface
	parent.add_child(result)
	return result

func install(model: Node3D) -> void:
	name = "PitcherBody"
	model.add_child(self)
	skin.shader = SKIN
	stock = piece("Rootstock",skin,self)
	collar.name = "Mouth"
	add_child(collar)
	upper.name = "JawUpper"
	collar.add_child(upper)
	cap = piece("UpperHusk",skin,upper)
	lower = piece("LowerHusk",skin,collar)
	lower.name = "JawLower"
	sample(1.,0.,0.,-1.,false,0.)

static func make_appendage(crop: Node3D) -> Dictionary:
	var root := Node3D.new()
	root.name = "LanternmawAppendage"
	root.add_child(crop)
	crop.scale = Vector3.ONE*1.25
	var material := ShaderMaterial.new()
	material.shader = SKIN
	var runner := piece("Runner",material,root)
	runner.custom_aabb = AABB(Vector3(-1.6,-.4,-1.6),Vector3(3.2,3.5,4.8))
	var bulb := piece("Lantern",material,root)
	bulb.visible = false
	return {"root":root,"crop":crop,"runner":runner,"bulb":bulb,"skin":material}

static func windup(bite: bool) -> float:
	if bite:return Definitions.shared().ability("lantern_lure_bite").windup_ms*.001
	return float(Catalog.get_kind(Lure.KIND).windup)*.001

func sample(rise: float, pull: float, bite: float, age: float, biting: bool, time: float, hit := false) -> void:
	var open := smoothstep(0.,.72,rise)
	var breathing := sin(time*3.)*.026
	var snap := 1.-smoothstep(.15,1.14,age) if biting and age>=0. else 0.
	var recoil := sin(minf(age/.62,1.)*PI) if not biting and age>=0. else 0.
	var flex := smoothstep(0.,1.,bite)
	var thrust := .36*snap-.076*flex-.06*pull
	var rest := (.59+breathing-.18*pull+.11*recoil)*(1.-snap)
	stock.position = Vector3(0.,0.,-.57+thrust*.48)
	stock.scale = Vector3(.97,.21+.86*open,1.+thrust*.58)
	collar.position = Vector3(0.,-.092+.584*open+.027*snap,-.61+thrust)
	collar.scale = Vector3(1.,.78+.22*open,.91+.09*open+.075*snap)
	# The separate hinge is reserved for the attack tell. The child carries
	# the neutral gape, independent of whether a bite was selected.
	upper.rotation.x = -.68*flex
	cap.rotation.x = -rest*open+.32*flex-.16*sin(PI*rise)
	lower.rotation.x = .043*open+.046*flex-.056*snap
	skin.set_shader_parameter("hidden_husk",1.-open)
	skin.set_shader_parameter("flashing",float(hit))
	swelling = pull
	swing = breathing+.24*flex-.21*recoil-.19*snap
	if rise<1.:stem_pose = lerpf(24.,42.,rise)
	else:
		stem_target = 8 if biting else 6
		if age>=0.:stem_target = 9 if biting else 7
		var amount := flex if biting else pull
		if age>=0.:amount = snap if biting else recoil
		stem_pose = lerpf(54.,KEYS[stem_target],amount)

func pose_appendage(parts: Dictionary, offset: Vector3, hidden: bool) -> void:
	var runner: MeshInstance3D = parts.runner
	var bulb: MeshInstance3D = parts.bulb
	parts.crop.visible = hidden
	parts.crop.position = offset
	bulb.visible = not hidden
	var direction := atan2(offset.x,offset.z)
	runner.rotation.y = direction
	var t := 1. if hidden else stem_pose
	var a := 0
	var b := 0
	var weight := 0.
	if t<54.:
		b=1
		while KEYS[b]<t:b+=1
		a=b-1
		weight=inverse_lerp(KEYS[a],KEYS[b],t)
	else:
		a=5
		b=stem_target
		weight=inverse_lerp(54.,KEYS[b],t)
	for i in runner.get_blend_shape_count():
		runner.set_blend_shape_value(i,1.-weight if i+1==a else weight if i+1==b else 0.)
	var tip: Vector3 = TIPS[a].lerp(TIPS[b],weight)
	var socket := Vector3(0.,tip.y,offset.length())
	# The stalk follows the rotating rootstock at its base only. The lure
	# stays on the independently resolved world point even during a turn.
	var socket_base := Vector3(-.336,0.,-.61)
	if runner.is_inside_tree() and stock.is_inside_tree():
		var pivot := runner.to_local(stock.to_global(Vector3(-.25,0.,0.)))
		parts.skin.set_shader_parameter("base_fit",(pivot-socket_base)*Vector3(1.,0.,1.))
	parts.skin.set_shader_parameter("tip_fit",socket-tip)
	parts.skin.set_shader_parameter("charge",swelling)
	bulb.position = offset+Vector3.UP*socket.y
	bulb.rotation = Vector3(swing,direction,0.)
	bulb.scale = Vector3.ONE*(1.+.45*swelling)

# Local centers of the last runner ring, from tools/author_lanternmaw.py.
const TIPS := [Vector3(-.105,.690,1.931),Vector3(-.102,.717,1.927),Vector3(-.060,1.205,1.853),
	Vector3(-.026,1.711,1.766),Vector3(-.004,2.049,1.702),Vector3(-.082,2.037,1.750),
	Vector3(-.029,1.851,1.818),Vector3(-.007,2.185,1.391),Vector3(-.009,2.237,1.587),Vector3(-.037,2.050,1.804)]

func observe(key: String, hidden: bool, offset: Vector3) -> void:
	if key!=identity:
		identity=key
		rising=-1
	elif concealed and not hidden and pending.is_empty():
		rising=Clock.now()
	if hidden:
		rising=-1
		if offset.is_finite():get_parent().rotation.y=atan2(offset.x,offset.z)
		sample(0.,0.,0.,-1.,false,0.)
	elif concealed and pending.is_empty():
		sample(0. if rising>=0 else 1.,0.,0.,-1.,false,0.)
	concealed=hidden

func live(cue: Dictionary, at: Vector3, recovery: bool, brace: float, hit: bool) -> void:
	var now := Clock.now()
	var progress := 0.
	var age := -1.
	if not cue.is_empty():
		pending=cue.get("mode","lure")
		var aim: Vector3 = cue.get("target",cue.get("to",at))-at
		heading=atan2(aim.x,aim.z) if aim.length_squared()>.0001 else get_parent().rotation.y
		var total: float = cue.get("total",windup(pending=="bite"))
		progress=clampf(1.-float(cue.remaining)/maxf(.001,total),0.,1.) if cue.has("remaining") else brace
		released=-1
		rising=-1
	elif recovery:
		if not pending.is_empty():
			last_move=pending
			released=now
		pending=""
		if released>=0:age=maxf(0.,float(now-released)*.001)
	else:
		pending=""
		released=-1
	if not pending.is_empty() or age>=0.:get_parent().rotation.y=heading
	var biting := pending=="bite" or (age>=0. and last_move=="bite")
	var rise := clampf(float(now-rising)*.001/RISE,0.,1.) if rising>=0 else 1.
	sample(rise,0. if biting else progress,progress if biting else 0.,age,biting,now*.001,hit)
