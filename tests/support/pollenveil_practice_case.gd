extends RefCounted
const Fields=preload("res://enemy_support_fields.gd")
const Clock=preload("res://combat_clock.gd")
const Scenarios=preload("res://developer_arena/scenarios.gd")
const Roll=preload("res://tests/support/brambleknot_world_case.gd")

static func matches(arena:Node)->bool:
	if arena.encounter.scout_count()!=4 or not arena.encounter.alive(3):return false
	return Fields.strain(arena.encounter.scout(0))==0 and Fields.strain(arena.encounter.scout(1))==1 and Fields.strain(arena.encounter.scout(2))==2 and int(arena.encounter.scout(3).kind)==0

static func verify(session:Node)->String:
	var arena:Node=session.combat
	arena.restore_health()
	arena.players[1].pos=Vector3.ZERO
	arena.players[1].facing=Vector3.BACK
	if not arena.spawn_selection("Enemy",3,3,"Line",false).is_empty() or not matches(arena):return "Pollenveil practice selection must include all three stable strains and real escort"
	var record:=Scenarios.new(arena).current("Pollen fields","Three strains and one escort","",arena.session.terrain_seed,arena.session.encounter_depth)
	if not Scenarios.new(arena).inspect(record).error.is_empty():return "Pollenveil scenario validates real escort formation"
	if arena.spawn_selection("Enemy",3,arena.EncounterConfig.MAX_SCOUTS,"Line",false).is_empty() or not matches(arena):return "Pollenveil selector reserves escort slot without modifying roster on rejection"
	arena.set_control("movement",false);arena.set_control("attacks",true)
	Clock.begin_stepped(180000);Roll.step(arena)
	var active:=Fields.active_strains(arena)
	if active.size()!=3:
		Clock.end_stepped();return "three active real fields in practice"
	arena.set_control("attacks",false)
	Roll.step(arena)
	if not Fields.active_strains(arena).is_empty():
		Clock.end_stepped();return "practice attacks off must disable actual support"
	arena.set_control("attacks",true);Roll.step(arena)
	Clock.end_stepped()
	session.rebuild("effects")
	await session.get_tree().process_frame
	await session.get_tree().process_frame
	if is_instance_valid(arena) or not matches(session.combat) or Fields.active_strains(session.combat).size()!=3:return "effects rebuild must preserve living strain identities and rederive membership"
	session.combat.set_control("movement",true)
	return ""
