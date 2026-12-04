extends RefCounted
const Outgoing = preload("res://outgoing_hits.gd")
const Incoming = preload("res://incoming_player_hit.gd")
const Lifecycle = preload("res://player_lifecycle.gd")
const Cooldowns = preload("res://player_cooldowns.gd")
const Aim = preload("res://ability_aim.gd")

static func key(arena: Node, code: int, pressed: bool) -> void:
	var event:=InputEventKey.new()
	event.physical_keycode=code
	event.pressed=pressed
	# Exercise the outer viewport's actual forwarding into the arena.
	arena.get_tree().root.push_input(event,true)

static func verify_initial_casts(arena: Node) -> String:
	var actor: Dictionary=arena.players[1]
	if arena.encounter_cleared() or not arena.practice_targets or arena.encounter.scout_count()!=1 or not arena.encounter.inexhaustible:
		return "fresh arena needs a live practice target"
	if not arena.combat_build(actor).refusal("catalyst").is_empty() or not arena.combat_build(actor).refusal("core").is_empty():
		return "fresh temporary build needs a legal focus and Core"
	arena.workbench.toggle()
	for index in 3:
		var code: int=[KEY_Q,KEY_R,KEY_B][index]
		var deadline: int=maxi(int(actor.get("cast_until",0)),int(actor.get("core_cast_until",0)))
		while arena.CombatClock.now()<deadline:
			await arena.get_tree().process_frame
		key(arena,code,true)
		var preview=Aim.active(arena)
		if preview==null or preview.slot!=index: return "practice skill input did not start aiming: %d"%index
		key(arena,code,false)
		var ready: int=actor.get("core_ready_at",0) if index==2 else actor[Cooldowns.STATE].deadline(Cooldowns.Q if index==0 else Cooldowns.R)
		if preview.slot!=-1 or ready<=arena.CombatClock.now(): return "practice skill release did not cast: %d"%index
	if arena.effect_timeline.core_records().is_empty(): return "Core input did not schedule the real ability"
	arena.workbench.toggle()
	return ""

static func verify(arena: Node) -> String:
	var actor: Dictionary=arena.players[1]
	if not arena.spawn_selection("Target",0,3,"Line",true).is_empty(): return "target arrangement"
	var before: int=arena.encounter.hp(0)
	var hit:=Outgoing.hit_world(arena,1,0,actor.pos,{"damage":1.0,"knockback":-.35},arena.CombatClock.now())
	if hit.applied_hp<=0 or arena.encounter.hp(0)!=before or arena.round_stats().party.damage!=hit.applied_hp: return "real damage and inexhaustible target"
	arena.set_control("invincible",true)
	var life := Lifecycle.generation(actor)
	var incoming:=Incoming.resolve_world(arena,1,life,arena.CombatClock.now(),1)
	if incoming.applied_hp!=0 or arena.round_stats().players[0].prevented!=0: return "invincibility manufactured prevention"
	arena.set_control("invincible",false)
	incoming=Incoming.resolve_world(arena,1,life,arena.CombatClock.now(),1)
	if incoming.applied_hp<=0: return "real incoming damage"
	arena.restore_health()
	if actor[arena.PlayerVitals.STATE].hp()!=arena.PlayerVitals.maximum_hp(actor): return "restore health"
	actor[Cooldowns.STATE]=actor[Cooldowns.STATE].with_deadline(Cooldowns.Q,9999999)
	actor.core_cast_until=500
	actor.card_active_state={"actions":{"singularity":{"sequence":11,"ready":1234}}}
	arena.set_control("no_cooldowns",true)
	if actor[Cooldowns.STATE].deadline(Cooldowns.Q)!=0 or actor.core_cast_until!=500 or actor.card_active_state.actions.singularity!={"sequence":11,"ready":0}: return "cooldown isolation"
	arena.reset_statistics()
	if arena.round_stats().party.damage!=0: return "statistics reset"
	# Hookthief has a stationary basic; Brambleknot now needs real movement
	# for its roll. Exercise independent controls on the applicable move.
	if not arena.spawn_selection("Enemy",16,2,"Ring",false).is_empty(): return "ordinary roster"
	arena.set_control("movement",false)
	arena.set_control("attacks",false)
	var point: Vector3=arena.encounter.position(0)
	arena.tick_enemies(0.1,arena.CombatClock.now())
	if arena.encounter.position(0)!=point or arena.encounter.scout(0).windup!=0: return "enemy controls"
	arena.set_control("movement",true)
	var body: Dictionary=arena.encounter.scout(0)
	body.pos=actor.pos+Vector3(4,0,0)
	body.engaged=true
	var distance: float=body.pos.distance_to(actor.pos)
	# The shared native controller advances one tick per call, not the old
	# frame delta. Give its actual scheduled decision a chance to move.
	for _i in 60:
		arena.tick_enemies(1.0/60,arena.CombatClock.now())
		if body.pos.distance_to(actor.pos)<distance:break
	if body.pos.distance_to(actor.pos)>=distance or body.windup>0: return "enemy movement without attacks"
	arena.set_control("attacks",true)
	arena.set_control("movement",false)
	body.pos=actor.pos+Vector3(.72,0,0)
	point=body.pos
	body.ready=0
	for _i in 120:
		arena.tick_enemies(1.0/60,arena.CombatClock.now()+5000)
		if body.windup>0:break
	if body.pos!=point or body.windup==0: return "stationary enemy attack"
	arena.set_control("movement",true)
	var roll_error:=verify_roll_controls(arena,actor)
	if not roll_error.is_empty():return roll_error
	if not arena.spawn_selection("Elite",0,1,"Single",false).is_empty() or not arena.encounter.leader_tactics().get("gate_elite",false): return "elite owner"
	for row in arena.PracticeEncounter.entries():
		if row.type=="Boss":
			if not arena.spawn_selection("Boss",row.kind,1,"Single",false).is_empty() or arena.tactics.boss_kind!=row.kind: return "dedicated boss setup"
	arena.clear_enemies()
	if not arena.encounter.cleared(): return "clear roster"
	var experience: Array=actor.character.xp.duplicate()
	var trophies: Array=actor.carried_parts.duplicate()
	var archive: Dictionary=arena.progress.archive.garden.duplicate(true)
	if not arena.spawn_selection("Enemy",0,1,"Single",false).is_empty(): return "ordinary defeat fixture"
	arena.encounter.set_hp(0,1)
	Outgoing.hit_world(arena,1,0,actor.pos,{"damage":1.0,"knockback":0.0},arena.CombatClock.now())
	arena.finish_combat(1,actor.pos)
	if arena.round_stats().party.kills!=1 or actor.character.xp!=experience or actor.carried_parts!=trophies or arena.progress.archive.garden!=archive or not actor.carried_seeds.is_empty():
		return "practice defeat or reward isolation"
	return ""


static func verify_roll_controls(arena:Node,actor:Dictionary)->String:
	const Roll=preload("res://tests/support/brambleknot_world_case.gd")
	if not arena.spawn_selection("Enemy",Roll.KIND,1,"Single",false).is_empty():return "ordinary Brambleknot practice roster"
	var scout:Dictionary=arena.encounter.scout(0)
	scout.pos=actor.pos+Vector3(0,0,2)
	scout.engaged=true
	var point:Vector3=scout.pos
	arena.set_control("movement",false)
	var now:int=arena.CombatClock.now()
	arena.CombatClock.begin_stepped(now)
	for _i in 60:Roll.step(arena)
	var error:=""
	if scout.pos!=point or int(scout.windup)>0 or not Roll.motion(scout).is_empty():error="disabled movement must not manufacture a stationary roll"
	if error.is_empty():
		arena.set_control("movement",true)
		if not Roll.lock(arena,0):error="movement restores real roll admission"
	if error.is_empty():
		Roll.advance(arena,int(scout.windup))
		Roll.step(arena)
		if Roll.motion(scout).is_empty() or scout.pos==point:error="real practice roll did not begin movement"
	if error.is_empty():
		point=scout.pos
		var hp:float=arena.PlayerVitals.current_hp(actor)
		arena.set_control("attacks",false)
		Roll.step(arena)
		if scout.pos!=point or arena.PlayerVitals.current_hp(actor)!=hp or int(Roll.motion(scout).get("brake_left",-1))<0:error="attack disable must stop the active roll without a hit"
	arena.set_control("attacks",true);arena.set_control("movement",true)
	now=arena.CombatClock.now()
	arena.CombatClock.end_stepped();arena.CombatClock.resume_at(now)
	return error
