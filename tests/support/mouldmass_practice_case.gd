extends RefCounted
const Mould=preload("res://tests/support/mouldmass_world_case.gd")
const Roll=preload("res://tests/support/brambleknot_world_case.gd")
const Clock=preload("res://combat_clock.gd")
const Fields=preload("res://enemy_motion_fields.gd")
const Scenarios=preload("res://developer_arena/scenarios.gd")

static func verify(session:Node)->String:
	var arena:Node=session.combat
	arena.restore_health();arena.players[1].pos=Vector3.ZERO;arena.players[1].facing=Vector3.BACK
	if not arena.spawn_selection("Enemy",Mould.KIND,3,"Line",false).is_empty() or arena.encounter.scout(0).framework_dormancy!=1:return "Mouldmass selection starts with a deterministic dormant body"
	if arena.encounter.scout(1).framework_dormancy!=0 or arena.encounter.scout(2).framework_dormancy!=0:return "Mouldmass practice variants do not depend on roster allocation history"
	var record:=Scenarios.new(arena).current("Mould rush","Dormant variant and two awake bodies","",arena.session.terrain_seed,arena.session.encounter_depth)
	if not Scenarios.new(arena).inspect(record).error.is_empty():return "Mouldmass scenario must validate ordinary format and formation"
	if not arena.spawn_selection("Enemy",Mould.KIND,1,"Single",false).is_empty():return "Mouldmass single selection"
	arena.set_control("movement",true);arena.set_control("attacks",true)
	var scout:Dictionary=arena.encounter.scout(0)
	arena.players[1].pos=Mould.position_at(arena,scout.pos)
	if not Vector3(arena.players[1].pos).is_finite():return "Mouldmass practice has a real clear lane"
	Clock.begin_stepped(180000)
	for _i in 120:
		Roll.step(arena)
		if scout.framework_dormancy==2:break
	if scout.framework_dormancy!=2:
		Clock.end_stepped();return "Mouldmass practice must wake via actual sensory admission"
	var duration:int=scout.framework_wake_until-Clock.now()
	# Capture/rebuild uses the normal effects reset; it retains the wake
	# phase but never preserves an active movement/damage instance.
	session.rebuild("effects")
	await session.get_tree().process_frame
	await session.get_tree().process_frame
	if is_instance_valid(arena):
		Clock.end_stepped();return "Mouldmass effects reset did not replace the combat world"
	arena=session.combat;scout=arena.encounter.scout(0)
	if scout.framework_dormancy!=2 or absi(scout.framework_wake_until-Clock.now()-duration)>2 or not Fields.body(arena,0).is_empty():
		Clock.end_stepped();return "effects reset must retain interrupted waking body without active combat residue"
	Clock.end_stepped()
	session.rebuild()
	await session.get_tree().process_frame
	await session.get_tree().process_frame
	if is_instance_valid(arena) or session.combat.encounter.scout(0).framework_dormancy!=1:return "clean round must recreate original dormant variant"
	return ""
