extends RefCounted
## Actual connected warning, moving contact, settled global pulse and
## non-damaging visual retraction through the existing practice lifecycle.
const Clock=preload("res://combat_clock.gd")
const Vitals=preload("res://player_vitals.gd")
const Conditions=preload("res://player_hit_conditions.gd")
const Attacks=preload("res://enemy_attack.gd")
const Codec=preload("res://expedition_suspend_codec.gd")
const Terrain=preload("res://tests/support/terrain_case.gd")
const Preview=preload("res://tests/support/cinder_wilt_preview_case.gd")
const Lob=preload("res://tests/support/nightbloom_lob_case.gd")
const Cast=preload("res://tests/support/lanternmaw_case.gd")
const Path=preload("res://mob_sim/abilities/runner_path.gd")
const Paths=preload("res://enemy_runner_paths.gd")
const MOVE:="spore_widow_web"
const LABEL:="Thornweft"

static func at_range(arena:Node,origin:Vector3,avoid:Vector3=Vector3.INF,pattern:=0,flip:=false) -> Vector3:
	for i in 24:
		var direction:=Vector3(cos(i*TAU/24.0),0,sin(i*TAU/24.0))
		var at:=origin+direction*3.70
		if avoid.is_finite() and at.distance_to(avoid)<2.0:continue
		var path:=Path.points(Paths.xz(origin),Paths.xz(at),pattern,3.7,flip)
		if Path.fits(path,.56,func(a:Vector2,b:Vector2,w:float):return not arena.battlefield.occupied(Paths.v3(a),w) and not arena.battlefield.occupied(Paths.v3(b),w) and arena.battlefield.clear_line(Paths.v3(a),Paths.v3(b),w)):return at
	return Vector3.INF

static func hints(arena:Node) -> Array:
	return arena.attack_hints_snapshot().filter(func(h):return h.role=="runner_path")

static func entry(arena:Node)->Dictionary:
	for hazard in arena.enemy_hazards:
		if hazard.kind==Paths.KIND:return hazard
	return {}

static func verify(arena:Node) -> String:
	var reason:=Preview.setup(arena,14,LABEL,true)
	if not reason.is_empty():return reason
	Clock.begin_stepped(140000)
	reason=exercise(arena)
	Clock.end_stepped()
	arena.set_control("movement",true);arena.set_control("attacks",true)
	return reason

static func cast_again(arena:Node,scout:Dictionary,avoid:Vector3) -> bool:
	arena.set_control("attacks",false)
	var deadline:int=int(scout.get("framework_cooldowns",{}).get(MOVE,0))
	Lob.advance_to(arena,maxi(deadline,int(scout.ready))+40)
	var at:=at_range(arena,scout.pos,avoid,int(scout.framework_runner_phase))
	if not at.is_finite():return false
	arena.players[1].pos=at
	arena.set_control("attacks",true)
	return Cast.lock_attack(arena,scout,MOVE)

static func exercise(arena:Node) -> String:
	var scout:Dictionary=arena.encounter.scout(0)
	var player:Dictionary=arena.players[1]
	var origin:Vector3=scout.pos
	player.pos=at_range(arena,origin)
	if not Vector3(player.pos).is_finite():return "reachable whole runner route"
	for _i in 32:arena.Bosses.hazard(arena,Vector3.ZERO,.1,Clock.now(),400,"web",100000)
	for _i in 120:Lob.step(arena)
	if int(scout.windup)>0 or arena.enemy_hazards.size()!=32:return "full existing hazard capacity refuses a new path"
	arena.enemy_hazards.clear()
	if not Cast.lock_attack(arena,scout,MOVE):return "actual scripted runner lock"
	var capture:Dictionary=scout.attack.framework_release.duplicate(true)
	var points:Array=scout.attack.runner_points.duplicate()
	if capture.hazard_slots!=1 or points.size()!=13 or arena.Bosses.free_hazard_slots(arena)!=31 or scout.attack.runner_pattern!=0:return "one exact path reservation"
	var warnings:=hints(arena)
	if warnings.size()!=1 or warnings[0].runner_phase!=0 or warnings[0].runner_points!=Paths.transport(capture.points) or not is_equal_approx(float(warnings[0].width),.56):return "exact complete straight warning"
	var mesh:=ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	if not preload("res://enemy_move_feedback.gd").paint_runner_path(arena.stage.get_node("CombatEffects"),mesh,warnings[0],origin,1.25):return "current visible part of warning remains"
	mesh.surface_end()
	var vertices:PackedVector3Array=mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	if vertices.is_empty():return "visible runner warning produces real mesh geometry"
	for at in vertices:
		if Vector2(at.x-origin.x,at.z-origin.z).length()>1.32:return "hidden runner is clipped without revealing endpoint"
	var visual:Dictionary=arena.stage.scout_models[0]
	var root:Node3D=arena.stage.support_models[0]
	arena.stage.ensure_enemy(root,visual,arena.encounter.scout_codes(Clock.now())[0])
	if visual.model.get_meta("prototype_enemy_id","")!="spore_widow":return "actual Stage selects Thornweft"
	var pose:Dictionary=Attacks.poses(warnings)[0]
	if pose.runner_phase!=0 or pose.runner_heading.dot((points[1]-points[0]).normalized())<.999:return "committed opening uses exact captured heading"
	pose.runner_progress=.8
	arena.stage.animate_enemy(root,visual,arena.stage.WILD_OFFSET+origin,true,.25,pose)
	var art:Node3D=visual.model.get_node("ThornweftPresentation")
	if not art.loaded or art.phase!="warn" or art.weights[0]<.8 or art.weights[1]<.8:return "actual imported mantle and central coils gather at warning"
	var hp:=Vitals.current_hp(player)
	var slow:int=player[Conditions.STATE].slow_until_ms()
	var due:int=scout.windup
	player.pos=points[3]
	Lob.advance_to(arena,due-20)
	if Vitals.current_hp(player)!=hp or not arena.enemy_hazards.is_empty():return "no early activation or damage"
	var saved:=Codec.new().encode(arena.encounter.savepoint())
	scout.attack.framework_release.points[3]+=Vector2(.5,0)
	arena.enemy_framework.invalidate()
	if arena.enemy_framework.prepare():return "malformed captured path refuses rebuild"
	arena.encounter.restore_savepoint(Codec.new().decode(saved));arena.enemy_framework.invalidate();scout=arena.encounter.scout(0)
	if not arena.enemy_framework.prepare() or scout.attack.framework_release!=capture or arena.Bosses.free_hazard_slots(arena)!=31:return "exact capture and capacity retained through codec"
	Lob.advance_to(arena,due)
	var hazard:=entry(arena)
	if hazard.is_empty() or arena.enemy_hazards.size()!=1 or Vitals.current_hp(player)!=hp or hazard.runner_path.front!=0.0 or scout.framework_runner_phase!=1:return "release starts the actual advancing path, no instant whole-lane hit"
	var released:int=hazard.activate
	Lob.advance_to(arena,released+230)
	if Vitals.current_hp(player)>=hp or player[Conditions.STATE].slow_until_ms()!=slow or hazard.runner_path.contacts.size()!=1:return "actual advancing front hits one life without new slow"
	hp=Vitals.current_hp(player)
	player.pos=points[-1];player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
	Lob.advance_to(arena,released+900)
	if Vitals.current_hp(player)!=hp or hazard.runner_path.contacts.size()!=1 or hints(arena)[0].runner_phase!=2:return "same life not hit again along the moving front; complete settled geometry"
	player.pos=points[6];player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
	Lob.advance_to(arena,released+1880)
	if Vitals.current_hp(player)!=hp:return "no early settled pulse"
	Lob.advance_to(arena,released+1900)
	if Vitals.current_hp(player)>=hp or hazard.runner_path.pulse!=1:return "settled actual weaker global pulse"
	hp=Vitals.current_hp(player)
	Lob.advance_to(arena,released+3100)
	if hints(arena).size()!=1 or hints(arena)[0].runner_phase!=3 or hints(arena)[0].active or float(hints(arena)[0].runner_length)>=Path.length(capture.points) or Vitals.current_hp(player)!=hp:return "non-damaging retraction shortens actual visual path"
	Lob.advance_to(arena,int(hazard.until))
	if not hints(arena).is_empty() or not arena.enemy_hazards.is_empty() or arena.Bosses.free_hazard_slots(arena)!=32:return "retirement restores capacity"
	var previous:Vector3=points[-1]
	for pattern in [1,2]:
		if not cast_again(arena,scout,previous):return "next distinct legal runner pattern"
		capture=scout.attack.framework_release.duplicate(true);points=scout.attack.runner_points.duplicate()
		if capture.runner_pattern!=pattern or not Path.valid_path(capture.points,capture.origin,capture.aim,pattern,3.7,false):return "exact independent curved geometry"
		previous=points[-1];player.pos=points[6];player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
		hp=Vitals.current_hp(player)
		Lob.advance_to(arena,int(scout.windup))
		hazard=entry(arena)
		if hazard.is_empty() or hazard.runner_pattern!=pattern or Vitals.current_hp(player)!=hp:return "curved release uses same true front timeline"
		Lob.advance_to(arena,int(hazard.activate)+900)
		if Vitals.current_hp(player)>=hp:return "actual curved front contact"
		player.pos=origin+Vector3.RIGHT*5
		Lob.advance_to(arena,int(hazard.until))
	if scout.framework_runner_phase!=0:return "accepted straight, arc and wave cycle"
	# Independently test cancellation at full legal mana on a fresh life.
	arena.clear_enemies()
	if not arena.spawn_selection("Enemy",14,1,"Single",false).is_empty():return "fresh cancellation roster"
	scout=arena.encounter.scout(0);origin=scout.pos;player.pos=at_range(arena,origin);scout.engaged=true
	if not Vector3(player.pos).is_finite() or not Cast.lock_attack(arena,scout,MOVE):return "actual warning for cancellation"
	due=int(scout.windup)
	arena.set_control("attacks",false)
	Lob.advance_to(arena,due+100)
	if not arena.enemy_hazards.is_empty() or scout.framework_runner_phase!=0:return "cancelled warning gains no pattern advance or hazard"
	arena.clear_enemies()
	if not arena.spawn_selection("Enemy",14,1,"Single",false).is_empty():return "fresh obstruction roster"
	scout=arena.encounter.scout(0);origin=scout.pos
	player.pos=at_range(arena,origin)
	arena.set_control("attacks",true);scout.engaged=true
	if not Vector3(player.pos).is_finite() or not Cast.lock_attack(arena,scout,MOVE):return "terrain-obstruction warning"
	points=scout.attack.runner_points.duplicate()
	var middle:Vector3=points[5].lerp(points[6],.5)
	Terrain.add_wall(arena.battlefield,Rect2(Vector2(middle.x-.25,middle.z-.25),Vector2(.5,.5)))
	hp=Vitals.current_hp(player)
	Lob.advance_to(arena,int(scout.windup))
	if not arena.enemy_hazards.is_empty() or scout.framework_runner_phase!=0 or Vitals.current_hp(player)!=hp:return "changed terrain refuses whole captured path before release"
	arena.clear_enemies()
	return ""
