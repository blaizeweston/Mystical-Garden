extends RefCounted
## The ordinary kit: independently warned direct, charged and light-chain casts.
const Framework=preload("res://enemy_framework_encounter.gd")
const Clock=preload("res://combat_clock.gd")
const Vitals=preload("res://player_vitals.gd")
const Conditions=preload("res://player_hit_conditions.gd")
const Attacks=preload("res://enemy_attack.gd")
const Behaviors=preload("res://enemy_behaviors.gd")
const Outgoing=preload("res://outgoing_hits.gd")
const Codec=preload("res://expedition_suspend_codec.gd")
const Scenarios=preload("res://developer_arena/scenarios.gd")
const Feedback=preload("res://enemy_move_feedback.gd")
const Preview=preload("res://tests/support/cinder_wilt_preview_case.gd")
const Lob=preload("res://tests/support/nightbloom_lob_case.gd")
const Cast=preload("res://tests/support/lanternmaw_case.gd")
const LABEL:="Chorusreed · includes a Hookthief escort"
const BASIC:="root_choir_pulse"
const CHARGED:="root_choir_charged"
const CHAIN:="root_choir_split_chorus"

static func setup_lane(game:Node,origin:Vector3)->Vector3:
	for i in 24:
		var dir:=Vector3(cos(i*TAU/24),0,sin(i*TAU/24))
		var end:=origin+dir*5.5
		if not game.battlefield.occupied(end,.38) and not game.battlefield.occupied(origin+dir*3.1,.45) and game.battlefield.clear_line(origin,end,.38) and game.battlefield.clear_line(origin,origin-dir*2.5,.38):return dir
	return Vector3.INF

static func hints(arena:Node) -> Array:
	return arena.attack_hints_snapshot().filter(func(h):return h.get("cue","") in ["Sonic pulse","Charged chorus","Reed chain","Relay"])

static func pulses(arena:Node,since:int) -> Array:
	return Preview.release_events(arena,since).filter(func(e):return e.shape=="sonic_sector")

static func verify(arena:Node) -> String:
	var reason:=Preview.setup(arena,19,LABEL,true)
	if not reason.is_empty():return reason
	Clock.begin_stepped(160000)
	reason=exercise(arena)
	Clock.end_stepped()
	arena.set_control("movement",true);arena.set_control("attacks",true)
	return reason

static func seek_next(arena:Node,scout:Dictionary,point:Vector3,ability:String)->bool:
	arena.set_control("attacks",false)
	Lob.advance_to(arena,int(scout.ready)+60)
	arena.players[1].pos=point
	arena.players[1][Conditions.STATE]=arena.players[1][Conditions.STATE].clear_grace()
	arena.set_control("attacks",true)
	return Cast.lock_attack(arena,scout,ability)

static func exercise(arena:Node) -> String:
	if arena.encounter.scout_count()!=2:return "one real caster and real escort"
	var scout:Dictionary=arena.encounter.scout(0)
	var escort:Dictionary=arena.encounter.scout(1)
	var player:Dictionary=arena.players[1]
	if int(scout.kind)!=19 or int(escort.kind)!=16 or not Framework.marked(escort):return "real Hookthief escort"
	var origin:Vector3=scout.pos
	var direction:=setup_lane(arena,origin)
	if not direction.is_finite():return "clear real relay lane"
	var saved_round:Dictionary=arena.capture_round("round")
	var old_token:int=arena.encounter.token(0)
	if arena.spawn_selection("Enemy",19,2,"Line",false).is_empty() or arena.encounter.token(0)!=old_token:return "invalid pair denied before roster mutation"
	var library:=Scenarios.new(arena)
	var record:=library.current("Sonic pair","One caster and real escort","",arena.session.terrain_seed,arena.session.encounter_depth)
	if not library.inspect(record).error.is_empty():return "scenario validates actual pair"
	# Delay the escort's own action for this isolated test; its actual
	# position, HP and token still govern the optional relay.
	escort.pos=origin+direction*3.1;escort.ready=Clock.now()+60000
	player.pos=origin+direction*3.8
	if not Cast.lock_attack(arena,scout,BASIC):return "real scripted direct pulse (got %s)"%scout.get("attack",{}).get("framework_release",{}).get("ability","none")
	var capture:Dictionary=scout.attack.framework_release.duplicate(true)
	var sector:Dictionary=capture.sector
	if capture.relay.get("mode","")!="straight" or capture.relay.token!=arena.encounter.token(1) or capture.chain_before!=0 or not is_equal_approx(float(sector.radius),4.2):return "real exact relay identity and direct footprint"
	var warnings:=hints(arena)
	if warnings.size()!=2 or warnings[1].cue!="Relay" or not Lob.world_point(warnings[1].from).is_equal_approx(escort.pos) or not is_equal_approx(float(warnings[1].radius),2.4):return "actual second leg separately warned from ally"
	var visual:Dictionary=arena.stage.scout_models[0]
	var root:Node3D=arena.stage.support_models[0]
	arena.stage.ensure_enemy(root,visual,arena.encounter.scout_codes(Clock.now())[0])
	if visual.model.get_meta("prototype_enemy_id","")!="root_choir":return "actual Stage Chorusreed model"
	arena.stage.animate_enemy(root,visual,arena.stage.WILD_OFFSET+origin,true,.25,Attacks.poses(warnings)[0])
	var rig:Node3D=visual.model.get_node("Cantor")
	if rig.note!=0:return "lead voice anticipates a single pulse"
	var near_release:Dictionary=Attacks.poses(warnings)[0].duplicate()
	near_release.remaining=.21
	arena.stage.animate_enemy(root,visual,arena.stage.WILD_OFFSET+origin,true,.25,near_release)
	if rig.skeleton.get_bone_pose_scale(rig.lips[0]).x>=.72 or rig.skeleton.get_bone_global_pose(rig.heads[0]).origin.distance_to(rig.skeleton.get_bone_global_rest(rig.heads[0]).origin)<.06:return "lead reed bends and gathers during warning"
	var due:int=scout.windup
	var hp:float=Vitals.current_hp(player)
	var start:int=arena.combat_event_serial
	player.pos=origin+direction*5.25
	var saved:=Codec.new().encode(arena.encounter.savepoint())
	scout.attack.framework_release.relay.point+=Vector2(1,0)
	arena.enemy_framework.invalidate()
	if arena.enemy_framework.prepare():return "malformed real relay capture denied"
	arena.encounter.restore_savepoint(Codec.new().decode(saved));arena.enemy_framework.invalidate()
	scout=arena.encounter.scout(0);escort=arena.encounter.scout(1)
	if not arena.enemy_framework.prepare() or scout.attack.framework_release!=capture:return "exact relay restored through roster and codec"
	Lob.advance_to(arena,due-20)
	if Vitals.current_hp(player)!=hp or not pulses(arena,start).is_empty():return "no premature damage"
	Lob.advance_to(arena,due)
	var events:=pulses(arena,start)
	if Vitals.current_hp(player)>=hp or events.size()!=2 or not arena.enemy_hazards.is_empty():return "actual extra-range contact from two released sectors"
	if not Lob.world_point(events[1].from).is_equal_approx(escort.pos) or not is_equal_approx(float(events[1].reach),2.4):return "release VFX matches actual relay"
	var mesh:=ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	Feedback.paint_release(arena.stage.get_node("CombatEffects"),mesh,events[1],escort.pos,escort.pos+direction*2.4,0.0)
	mesh.surface_end()
	if mesh.get_surface_count()!=1:return "immediate sonic presentation nonempty"
	if not seek_next(arena,scout,origin+direction*4.65,CHARGED):return "real scripted charged pulse (got %s)"%scout.get("attack",{}).get("framework_release",{}).get("ability","none")
	if not is_equal_approx(float(scout.attack.framework_release.sector.radius),5.1) or not is_equal_approx(float(scout.attack.framework_release.sector.span),1.8):return "charged broader actual footprint"
	start=arena.combat_event_serial;due=int(scout.windup);hp=Vitals.current_hp(player)
	Outgoing.affinity_world(arena,1,1,arena.encounter.hp(1)+100,Clock.now(),Color.WHITE)
	Lob.advance_to(arena,due)
	if Vitals.current_hp(player)>=hp or pulses(arena,start).size()!=1 or arena.encounter.alive(1):return "lost relay cancels only second leg, charged direct still hits"
	if not seek_next(arena,scout,origin-direction*2.5,CHAIN):return "real scripted first light-chain beat (got %s)"%scout.get("attack",{}).get("framework_release",{}).get("ability","none")
	for remaining in [2,1,0]:
		var before:Dictionary=scout.attack.framework_release
		if int(before.chain_before)!=(0 if remaining==2 else remaining+1) or before.ability!=CHAIN:return "one independently locked light burst"
		var pose:Dictionary=Attacks.poses(hints(arena))[0]
		arena.stage.animate_enemy(root,visual,arena.stage.WILD_OFFSET+origin,true,.25,pose)
		if pose.get("pulse",0)!=3-remaining or rig.note!=3-remaining:return "committed chain position drives high, low, lead"
		start=arena.combat_event_serial;hp=Vitals.current_hp(player)
		Lob.advance_to(arena,int(scout.windup))
		if scout.framework_chorus_remaining!=remaining or pulses(arena,start).size()!=1 or Vitals.current_hp(player)>=hp:return "accepted individual chain does not require an escort"
		if remaining>0:
			var next:=origin+direction*2.5 if remaining==2 else origin-direction*2.5
			if not seek_next(arena,scout,next,CHAIN):return "independent next chain warning"
			if Vector2(scout.attack.framework_release.sector.facing).dot(before.sector.facing)>.8:return "chain independently re-aims"
	arena.clear_enemies()
	arena.restore_round(saved_round)
	if arena.encounter.scout_count()!=2 or arena.encounter.token(0)==old_token:return "scenario rebuilds fresh real roster"
	scout=arena.encounter.scout(0);scout.engaged=true
	origin=scout.pos;direction=setup_lane(arena,origin)
	player.pos=origin+direction*3.8
	if not direction.is_finite() or not Cast.lock_attack(arena,scout,BASIC):return "fresh scripted direct warning"
	due=int(scout.windup);start=arena.combat_event_serial
	if not Behaviors.interrupt(arena,scout,scout.pos,Clock.now()):return "normal interruption"
	if int(scout.windup)!=0:return "warning removed on interruption"
	arena.set_control("attacks",false)
	Lob.advance_to(arena,due)
	if not pulses(arena,start).is_empty():return "interrupted release does not execute"
	arena.clear_enemies()
	return ""
