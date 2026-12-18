extends RefCounted
## Blender absolute keys, sampled in encounter time. One material per creature,
## one visible indexed surface. The mesh and three atlases are shared.
const Rules = preload("res://drowned_moves.gd")
const TIDE := "res://assets/enemies/drowned_congregation/congregation.res"
const BROOD := "res://assets/enemies/drowned_congregation/shore_brood.res"
const FILM := "res://assets/shaders/drowned_tide.gdshader"

static func surface(root: Node3D, part: String, mesh: ArrayMesh, skin: ShaderMaterial) -> MeshInstance3D:
	var body := MeshInstance3D.new()
	body.name = part
	body.mesh = mesh
	body.material_override = skin
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(body)
	return body

static func make(minion := false) -> Node3D:
	var root := Node3D.new()
	var mesh: ArrayMesh = load(BROOD if minion else TIDE)
	var skin := ShaderMaterial.new()
	skin.shader = load(FILM)
	for key in ["positions", "normals", "pigment", "stride"]:
		skin.set_shader_parameter(key, mesh.get_meta(key))
	root.set_meta("frames", mesh.get_meta("frames"))
	root.set_meta("skin", skin)
	root.set_meta("minion", minion)
	if minion:
		surface(root,"ShoreBrood",mesh,skin)
		sample(root,750.0)
	else:
		var lobe := surface(root,"SurfaceLobe",mesh,skin)
		# The raised crest and its landing can extend outside the baked poses.
		lobe.custom_aabb = mesh.custom_aabb.expand(Vector3(0,7,Rules.ARENA_RADIUS+Rules.LOBES[0].length()+.5))
		surface(root,"MainCongregation",mesh,skin)
		present_phase(root,Rules.OPENING)
	return root

static func sample(root: Node3D, frame: float) -> void:
	var frames: PackedInt32Array = root.get_meta("frames")
	var high := clampi(frames.bsearch(ceili(frame)),1,frames.size()-1)
	var low := high-1
	var alpha := clampf(inverse_lerp(frames[low],frames[high],frame),0.0,1.0)
	var skin: ShaderMaterial = root.get_meta("skin")
	# The vertex shader always reads the next sample, even on the last key.
	skin.set_shader_parameter("pose",minf(low+alpha,frames.size()-1.001))

static func present_phase(root: Node3D, phase: int) -> void:
	if root.get_meta("minion",false): return
	var full := Rules.final_basin(phase)
	root.get_node("SurfaceLobe").visible = not full
	clear_lash(root)
	var colony: Node3D = root.get_node("MainCongregation")
	colony.visible = full
	colony.scale.y = 1.0
	sample(root,376.0 if full else 70.0)

static func hatch(root: Node3D, progress: float) -> void:
	sample(root,lerpf(570.0,607.0,clampf(progress,0,1)))

static func shore_pose(root: Node3D, mode: String, remaining: float, clock: float, pace: float) -> void:
	if not mode.is_empty():
		root.set_meta("wound_up",true)
		# Brace, gather the legs, and only leave the ground for a real pounce.
		var windup := 1.0-smoothstep(.14,.65,remaining)
		var launch := 1.0-smoothstep(0.0,.14,remaining)
		sample(root,673.0+20.0*windup+launch*(21.0 if mode=="pounce" else 4.0))
		return
	if root.has_meta("wound_up"):
		root.set_meta("landed",clock)
		root.remove_meta("wound_up")
	var since := clock-float(root.get_meta("landed",-10.0))
	if since < 1.6:
		sample(root,714.0+since*16.0)
	elif pace > .12:
		sample(root,622.0+fposmod(clock*.13,1.0)*18.0)
	else:
		sample(root,750.0+9.0*sin(clock*.62))

# Keep the base in its water. Gather, lift, tip the crest over and spread on
# the contact frame. Return along the ground rather than reversing the lift.
static func lash_pose(root:Node3D, skin:ShaderMaterial, cue:Dictionary, t:float) -> float:
	var lane:Vector3=cue.lash
	var landed:bool=cue.mode=="drowned_settle"
	var recoil:float=cue.recoil
	var gather:=0. if landed else sin(PI*smoothstep(0.,.27,t))
	var rise:=1.-smoothstep(.12,.99,recoil) if landed else smoothstep(.14,.64,t)
	var drop:=1. if landed else pow(clampf((t-.635)/.365,0.,1.),1.85)
	if landed or t>.28:
		root.rotation.y=atan2(lane.x,lane.z)
	root.set_meta("lashing",true)
	skin.set_shader_parameter("lash",Vector4(gather,rise,drop,lane.length()))
	return rise

static func clear_lash(root:Node3D) -> void:
	if root.has_meta("lashing"):
		root.remove_meta("lashing")
		var skin:ShaderMaterial=root.get_meta("skin")
		skin.set_shader_parameter("lash",Vector4.ZERO)
		skin.set_shader_parameter("bank_view",Vector3.ZERO)

static func pose(root: Node3D, cue: Dictionary, clock: float, pace: float, phase: int) -> void:
	var mode: String = cue.get("mode","")
	var t := clampf(float(cue.get("elapsed",0.0)),0,1)
	var remaining := float(cue.get("remaining",0.0))
	root.rotation.x = 0
	root.rotation.z = 0
	root.position.y = 0
	var skin: ShaderMaterial = root.get_meta("skin")
	skin.set_shader_parameter("gleam",clock)
	if root.get_meta("minion",false):
		shore_pose(root,mode,remaining,clock,pace)
		return
	var small: Node3D = root.get_node("SurfaceLobe")
	var full := Rules.final_basin(phase)
	small.visible = not full
	var colony: Node3D = root.get_node("MainCongregation")
	colony.visible = full
	colony.scale.y = 1.
	small.position.y = 0
	small.scale = Vector3.ONE
	var frame := 375.0+14.0*sin(clock*.55) if full else 69.0+10.0*sin(clock*.64)
	var last: String = root.get_meta("casting","")
	if mode != "drowned_settle" and mode != last:
		root.set_meta("casting",mode)
	if not full and cue.has("lash") and mode in ["drowned_tidal_lash","drowned_settle"]:
		var rise:=lash_pose(root,skin,cue,t)
		frame=lerpf(frame,74.,rise)
		sample(root,frame)
		return
	clear_lash(root)
	if phase == Rules.WHIRLPOOL:
		frame = lerpf(286.0,343.0,t)
	elif phase == Rules.FINAL:
		if mode == "drowned_undertow":
			colony.scale.y = 1.0-.24*smoothstep(.0,1.,t)
		elif mode == "drowned_settle" and last == "drowned_undertow":
			colony.scale.y = .76+.24*smoothstep(0.,1.,t)
		elif mode == "drowned_crest":
			var aim: Vector3 = cue.get("target",Vector3.BACK)
			if aim.length_squared() > .01:
				root.rotation.y = atan2(aim.x,aim.z)
			frame = lerpf(396.0,459.0,t)
		elif mode == "drowned_settle" and last == "drowned_crest" and t < .67:
			frame = 459.0+t*88.5
		elif mode == "drowned_settle" and last == "drowned_whirlpool":
			frame = clampf(343.0+(2.35-remaining)*30.0,343.0,384.0)
	else:
		match mode:
			"drowned_rain":
				small.scale.y=1.-.18*sin(PI*smoothstep(.0,.14,t))+.34*sin(PI*smoothstep(.14,.57,t))
			"drowned_seep":
				small.scale.y=1.-.33*smoothstep(.0,.83,t)
			"drowned_breach":
				small.scale.y = lerpf(1.0,.30,smoothstep(.0,.80,t))
				small.position.y = -.22*t
			"drowned_bank_sweep":
				frame = lerpf(85.0,142.0,t)
			"drowned_collapse":
				frame = lerpf(168.0,235.0,t)
				small.position.y = -.82*smoothstep(.64,1.0,t)
			"drowned_settle":
				if last == "drowned_seep":
					small.scale.y=.67+.33*smoothstep(.0,1.,2.9-remaining)
				elif last == "drowned_breach":
					frame = clampf(35.0+(2.35-remaining)*30.0,35.0,77.0)
				elif last == "drowned_bank_sweep":
					frame = clampf(142.0+(2.10-remaining)*30.0,142.0,168.0)
	sample(root,frame)
