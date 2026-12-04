extends RefCounted
const Case=preload("res://tests/support/matriarch_case.gd")
const Common=preload("res://tests/support/orchard_case.gd")
const Rules=preload("res://matriarch_moves.gd")
const Fight=preload("res://matriarch_fight.gd")
const Hazards=preload("res://matriarch_hazards.gd")
const Clock=preload("res://combat_clock.gd")
const Outgoing=preload("res://outgoing_hits.gd")
static func verify(session:Node)->String:
	var arena:Node=session.combat
	if not arena.spawn_selection("Boss",Rules.KIND,1,"Single",false).is_empty() or not Rules.modern(arena) or not Fight.valid_saved(arena):return "Matriarch practice must use the ordinary nursery"
	arena._process(.05)
	if not Case.nursery_view(arena.stage,Rules.OPENING,0):return "Matriarch practice must show the ordinary eight-bed nursery and opening sockets"
	arena.set_control("invincible",true);arena.set_control("movement",false);arena.set_control("attacks",true)
	Clock.begin_stepped(Clock.now())
	var error:=exercise(arena)
	if not error.is_empty():Clock.end_stepped();return error
	var brood:int=Fight.count_brood(arena)
	session.rebuild("effects")
	await session.get_tree().process_frame;await session.get_tree().process_frame
	if is_instance_valid(arena):Clock.end_stepped();return "Matriarch effects reset must replace temporary world"
	arena=session.combat
	if not Fight.valid_saved(arena) or arena.tactics.boss_phase!=Rules.FINAL or Fight.count_brood(arena)!=brood or not arena.enemy_hazards.is_empty() or arena.battlefield.matriarch_mask!=0:Clock.end_stepped();return "Matriarch effects reset retains phase and brood without active rows or attacks"
	arena._process(.05)
	if not Case.nursery_view(arena.stage,Rules.FINAL,0):Clock.end_stepped();return "Matriarch effects reset must show the same awakened nursery with open paths"
	Clock.end_stepped()
	arena.set_control("invincible",false);arena.set_control("movement",true);arena.set_control("attacks",true)
	return ""
static func exercise(arena:Node)->String:
	arena.players[1].pos=Common.at_range(arena,arena.tactics.position,3.3)
	if not Case.lock(arena,"matriarch_rake",Rules.OPENING):return "Matriarch movement disabled still allows a real rake"
	arena.set_control("attacks",false);Common.advance(arena,Clock.now()+150)
	if arena.tactics.winding_up or not arena.enemy_hazards.is_empty():return "Matriarch attacks disabled clears pending cast"
	arena.set_control("attacks",true);arena.players[1].pos=Vector3.ZERO
	if not Case.request_cast(arena,"matriarch_hatch",1):return "Matriarch actual bed hatching in arena"
	Common.advance(arena,arena.tactics.strike_at)
	if Fight.count_brood(arena)!=2:return "Matriarch arena cap is solo"
	arena.players[1].pos=Common.at_range(arena,arena.tactics.position,3.1)
	if not Common.hit_to(arena,1,floori(float(arena.encounter_health())*.29)) or not Case.lock(arena,"matriarch_scream",Rules.MIDDLE):return "Matriarch arena thresholds pass through middle"
	Common.advance(arena,arena.tactics.strike_at)
	arena.players[1].pos=Rules.rib_center(2)
	if not Case.request_cast(arena,"matriarch_ribs",1):return "Matriarch arena final rib commitment"
	var rib:=Case.entry(arena,Hazards.RIB);Common.advance(arena,rib.activate)
	if arena.tactics.boss_phase!=Rules.FINAL or arena.battlefield.matriarch_mask==0 or not Fight.valid_saved(arena):return "Matriarch actual active row in final arena"
	return ""
