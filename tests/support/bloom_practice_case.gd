extends RefCounted
const Case=preload("res://tests/support/bloom_case.gd")
const Common=preload("res://tests/support/orchard_case.gd")
const Rules=preload("res://bloom_moves.gd")
const Fight=preload("res://bloom_fight.gd")
const Clock=preload("res://combat_clock.gd")
const Outgoing=preload("res://outgoing_hits.gd")

static func verify(session:Node)->String:
	var arena:Node=session.combat
	if not arena.spawn_selection("Boss",Rules.KIND,1,"Single",false).is_empty() or not Rules.modern(arena) or not Fight.valid_saved(arena):return "Bloom practice must use the normal fixed garden and six anchors"
	arena._process(.05)
	if not Case.garden_view(arena.stage,Rules.OPENING) or not range(6).all(func(slot):return Case.bed_state(arena.stage,slot,1)):return "Bloom practice must display the same six planted guardian beds"
	arena.restore_health();arena.set_control("invincible",true);arena.set_control("movement",false);arena.set_control("attacks",true)
	Clock.begin_stepped(Clock.now())
	arena.set_control("attacks",false);arena.players[1].pos=Vector3(0,0,-4)
	Common.step(arena);arena._process(.05)
	if not arena.ui._player_hud.boss_panel.visible:Clock.end_stepped();return "Bloom discovery works while practice attacks are disabled"
	arena.set_control("attacks",true)
	var error:=exercise(arena)
	if not error.is_empty():Clock.end_stepped();return error
	var remaining:int=arena.encounter.scout(0).bloom_guardian.regrow_at-Clock.now()
	session.rebuild("effects")
	await session.get_tree().process_frame
	await session.get_tree().process_frame
	if is_instance_valid(arena):Clock.end_stepped();return "Bloom Clear Effects must replace the temporary combat world"
	arena=session.combat
	if not Fight.valid_saved(arena) or arena.tactics.boss_phase!=Rules.FINAL or arena.encounter.hp(0)!=0 or absi(int(arena.encounter.scout(0).bloom_guardian.regrow_at)-Clock.now()-remaining)>2 or not arena.enemy_hazards.is_empty():Clock.end_stepped();return "Bloom effects reset must keep the final guardian defeat and regrowth timer, without active old attacks"
	arena._process(.05)
	if not arena.ui._player_hud.boss_panel.visible or arena.ui._player_hud.boss_panel.last_reveal!="restored":Clock.end_stepped();return "Clear Effects must restore discovered boss HUD directly"
	if not Case.garden_view(arena.stage,Rules.FINAL) or not Case.bed_state(arena.stage,0,0):Clock.end_stepped();return "Bloom effects reset must restore the empty bed on the same authored floor"
	Clock.end_stepped()
	arena.set_control("invincible",false);arena.set_control("movement",true);arena.set_control("attacks",true)
	return ""

static func exercise(arena:Node)->String:
	arena.players[1].pos=Vector3(0,0,-4)
	if not Case.lock_phase(arena,"bloom_rings",Rules.OPENING) or arena.tactics.position!=Vector3.ZERO:return "Bloom movement disabled still allows rooted ordinary attacks"
	arena.set_control("attacks",false);Common.advance(arena,Clock.now()+120)
	if not arena.enemy_hazards.is_empty() or arena.tactics.winding_up:return "Bloom attack disable cancels all pending rings"
	arena.set_control("attacks",true)
	if not Common.hit_to(arena,1,floori(float(arena.encounter_health())*.29)) or not Case.lock_phase(arena,"bloom_restore",Rules.MIDDLE):return "Bloom threshold damage must lead through middle to final pulse"
	Common.advance(arena,arena.tactics.strike_at)
	if arena.tactics.boss_phase!=Rules.FINAL or arena.encounter.living_scout_count()!=6:return "Bloom final pulse enhances all practice guardians"
	Outgoing.hit_world(arena,1,0,arena.players[1].pos,{"affinity_hp":arena.encounter.hp(0),"damage":0.0,"knockback":3.0},Clock.now())
	if arena.encounter.alive(0) or not Fight.valid_saved(arena):return "Bloom final guardian must be independently destructible in practice"
	return ""
