extends RefCounted
const Case=preload("res://tests/support/orchard_case.gd")
const Rules=preload("res://orchard_moves.gd")
const Fight=preload("res://orchard_fight.gd")
const Clock=preload("res://combat_clock.gd")
const Outgoing=preload("res://outgoing_hits.gd")

static func verify(session:Node)->String:
	var arena:Node=session.combat
	if not arena.spawn_selection("Boss",20,1,"Single",false).is_empty() or not Rules.modern(arena):return "Orchard uses its ordinary modern boss setup in practice"
	arena._process(.016)
	if not arena.stage.terrain.has_node("TornOrchard/TornEarth") or arena.stage.terrain.has_node("OrchardRootCage"):return "Orchard practice projects the same open orchard as ordinary expeditions"
	arena.restore_health();arena.set_control("invincible",true);arena.set_control("movement",false);arena.set_control("attacks",true)
	Clock.begin_stepped(Clock.now())
	var error:=exercise(arena)
	Clock.end_stepped()
	if not error.is_empty():return error
	session.rebuild("effects")
	await session.get_tree().process_frame
	await session.get_tree().process_frame
	if is_instance_valid(arena):return "Orchard effects reset must replace the practice world"
	arena=session.combat
	if arena.tactics.boss_phase!=Rules.CAGED_PHASE or not Fight.valid_saved(arena) or Case.wall_slots(arena).size()!=2 or not arena.enemy_hazards.is_empty():return "Orchard effects reset retains the cage and destroyed tendril without old attacks"
	arena._process(.016)
	if not arena.stage.terrain.has_node("TornOrchard/OldPerimeter") or not arena.stage.terrain.has_node("OrchardRootCage") or arena.stage.terrain.has_node("TornOrchard/EmergingRoots"):return "Orchard practice rebuild restores actual cage and old perimeter, not a stale warning"
	arena.set_control("invincible",false);arena.set_control("movement",true);arena.set_control("attacks",true)
	return ""

static func exercise(arena:Node)->String:
	var initial:Vector3=arena.tactics.position
	arena.players[1].pos=Case.at_range(arena,initial,3.6)
	if not Case.lock(arena,"orchard_spin") or arena.tactics.position!=initial:return "Orchard stationary practice permits an ordinary circular spin without moving"
	arena.set_control("attacks",false)
	Case.advance(arena,Clock.now()+100)
	if arena.tactics.winding_up or not arena.enemy_hazards.is_empty():return "Orchard practice attack disable cancels pending effects"
	arena.set_control("movement",true);arena.set_control("attacks",true)
	if not Case.hit_to(arena,1,floori(float(arena.encounter_health())*.29)):return "Orchard practice takes actual threshold damage"
	if not Case.lock(arena,"orchard_cage_rise",7000):return "Orchard practice reaches the ordinary final cage transition"
	arena.players[1].pos=Vector3(0,0,-21.0)
	Case.advance(arena,arena.tactics.strike_at-550);arena._process(.016)
	if Vector3(arena.players[1].pos).length()>=18.0 or arena.battlefield.orchard_cage_radius<=Rules.CAGE_RADIUS or not arena.stage.terrain.has_node("TornOrchard/EmergingRoots"):return "Orchard practice uses actual gradual wall displacement and the moving view"
	Case.advance(arena,arena.tactics.strike_at)
	arena._process(.016)
	if not arena.stage.terrain.has_node("TornOrchard/OldPerimeter") or not arena.stage.terrain.has_node("OrchardRootCage"):return "Orchard practice visual cage follows physical closure"
	var slots:=Case.wall_slots(arena)
	if slots.size()!=3:return "Orchard practice creates three wall tendrils"
	var slot:=slots[0]
	Outgoing.hit_world(arena,1,slot,arena.players[1].pos,{"affinity_hp":arena.encounter.hp(slot),"damage":0.0,"knockback":0.0},Clock.now())
	if Case.wall_slots(arena).size()!=2 or not Fight.valid_saved(arena):return "Orchard practice destroys a real wall tendril without losing cage ownership"
	return ""
