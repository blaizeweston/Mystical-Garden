extends RefCounted
const Case=preload("res://tests/support/drowned_case.gd")
const Common=preload("res://tests/support/orchard_case.gd")
const Rules=preload("res://drowned_moves.gd")
const Fight=preload("res://drowned_fight.gd")
const Hazards=preload("res://drowned_hazards.gd")
const Clock=preload("res://combat_clock.gd")

static func verify(session:Node)->String:
	var arena:Node=session.combat
	if not arena.spawn_selection("Boss",Rules.KIND,1,"Single",false).is_empty() or not Rules.modern(arena) or not Fight.valid_saved(arena) or arena.battlefield.generated.layout.crossings.size()!=2:return "Drowned practice must admit the ordinary basin and shared life"
	arena.set_control("invincible",true);arena.set_control("movement",false);arena.set_control("attacks",true)
	Clock.begin_stepped(Clock.now());var error:=exercise(arena)
	if not error.is_empty():Clock.end_stepped();return error
	var count:int=Fight.minion_count(arena)
	session.rebuild("effects")
	await session.get_tree().process_frame;await session.get_tree().process_frame
	if is_instance_valid(arena):Clock.end_stepped();return "Drowned effect rebuild replaces practice actors"
	arena=session.combat
	if not Fight.valid_saved(arena) or arena.tactics.boss_phase!=Rules.FINAL or Fight.minion_count(arena)!=count or not arena.enemy_hazards.is_empty() or not arena.battlefield.connected():Clock.end_stepped();return "Drowned effects reset retains stable final phase and minions without old crest"
	Clock.end_stepped()
	arena.set_control("invincible",false);arena.set_control("movement",true);arena.set_control("attacks",true)
	return ""

static func exercise(arena:Node)->String:
	var actor:Dictionary=arena.players[1];actor.pos=Case.melee(arena)
	if not Case.lock(arena,Hazards.SWEEP,Rules.OPENING):return "movement disabled still allows Drowned bank sweep"
	arena.set_control("attacks",false);Common.advance(arena,Clock.now()+100)
	if arena.tactics.winding_up or not arena.enemy_hazards.is_empty():return "Drowned pending danger cancels through ordinary arena controls"
	arena.set_control("attacks",true);actor.pos=Vector3(10,0,0)
	if not Case.cast(arena,Fight.HATCH):return "actual practice minion cast"
	Common.advance(arena,arena.tactics.strike_at)
	if Fight.minion_count(arena)!=2:return "solo cap remains two real minions in practice"
	actor.pos=Vector3(0,0,Rules.CROSSING_Z[0]);Common.reset_hp(actor)
	if not Case.cast(arena,Hazards.SURGE):return "actual practice surge"
	var surge:=Case.entry(arena,Hazards.SURGE);Common.advance(arena,int(surge.until)+25)
	if arena.tactics.boss_phase!=Rules.FLOODED or not arena.battlefield.occupied(Vector3(0,0,Rules.CROSSING_Z[0]),.34):return "practice uses the same route-closing geometry"
	actor.pos=Vector3(-9.0,0,0);Common.reset_hp(actor)
	if not Common.hit_to(arena,1,floori(arena.encounter_health()*.29)) or not Case.lock(arena,Fight.COLLAPSE,Rules.FLOODED):return "practice threshold starts actual collapse"
	Common.advance(arena,arena.tactics.strike_at)
	if arena.tactics.boss_phase!=Rules.WHIRLPOOL:return "practice must enter real vortex"
	Common.advance(arena,arena.tactics.strike_at)
	if arena.tactics.boss_phase!=Rules.FINAL:return "practice must emerge as final body even when movement disabled"
	actor.pos=Vector3(-11.7,0,0)
	if not Case.cast(arena,Hazards.SLAM):return "actual final slam in arena"
	var crest:=Case.entry(arena,Hazards.SLAM);Common.advance(arena,int(crest.activate)+190)
	if arena.enemy_hazards.is_empty() or not Fight.valid_saved(arena):return "active crest at effects reset boundary"
	return ""
