extends RefCounted
## Actual staggered sections through the existing hazard owner. A continuous
## front with per-pass contact and arbitrary curves remains a shared gap.
const Clock=preload("res://combat_clock.gd")
const Vitals=preload("res://player_vitals.gd")
const Conditions=preload("res://player_hit_conditions.gd")
const Attacks=preload("res://enemy_attack.gd")
const Codec=preload("res://expedition_suspend_codec.gd")
const Terrain=preload("res://tests/support/terrain_case.gd")
const Preview=preload("res://tests/support/cinder_wilt_preview_case.gd")
const Lob=preload("res://tests/support/nightbloom_lob_case.gd")
const Cast=preload("res://tests/support/lanternmaw_case.gd")
const LABEL:="Thornweft · staggered runner sections preview"

static func at_range(arena:Node,origin:Vector3,avoid:Vector3=Vector3.INF) -> Vector3:
	for i in 16:
		var direction:=Vector3(cos(i*TAU/16.0),0,sin(i*TAU/16.0))
		var at:=origin+direction*3.70
		if avoid.is_finite() and at.distance_to(avoid)<2.0:continue
		var clear:=true
		for distance in [1.0,2.35,3.70]:
			var point:=origin+direction*float(distance)
			if arena.battlefield.occupied(point,.56) or not arena.battlefield.clear_line(origin,point,.12):
				clear=false
				break
		if clear:return at
	return Vector3.INF

static func hints(arena:Node) -> Array:
	return arena.attack_hints_snapshot().filter(func(h):return h.get("hazard_kind","")=="thornweft_runner")

static func verify(arena:Node) -> String:
	var reason:=Preview.setup(arena,14,LABEL)
	if not reason.is_empty():return reason
	Clock.begin_stepped(140000)
	reason=exercise(arena)
	Clock.end_stepped()
	arena.set_control("movement",true);arena.set_control("attacks",true)
	return reason

static func cast_again(arena:Node,scout:Dictionary,avoid:Vector3) -> bool:
	arena.set_control("attacks",false)
	var deadline:int=int(scout.get("framework_cooldowns",{}).get("spore_widow_web",0))
	Lob.advance_to(arena,maxi(deadline,int(scout.ready))+40)
	var at:=at_range(arena,scout.pos,avoid)
	if not at.is_finite():return false
	arena.players[1].pos=at
	arena.set_control("attacks",true)
	return Cast.lock_attack(arena,scout,"spore_widow_web")

static func exercise(arena:Node) -> String:
	var scout:Dictionary=arena.encounter.scout(0)
	var player:Dictionary=arena.players[1]
	var origin:Vector3=scout.pos
	player.pos=at_range(arena,origin)
	if not player.pos.is_finite():return "reachable whole runner route"
	# Three reservations must be admitted atomically. A shortage cannot
	# truncate to two sections or change their activation numbering.
	for _i in 30:arena.Bosses.hazard(arena,Vector3.ZERO,.1,Clock.now(),400,"web",100000)
	if arena.Bosses.free_hazard_slots(arena)!=2:return "real capacity fixture"
	for _i in 120:Lob.step(arena)
	if int(scout.windup)>0 or arena.enemy_hazards.size()!=30:return "insufficient capacity never locks a partial runner"
	arena.enemy_hazards.clear()
	if not Cast.lock_attack(arena,scout,"spore_widow_web"):return "actual scripted runner lock"
	var capture:Dictionary=scout.attack.framework_release.duplicate(true)
	var points:Array=scout.attack.patches.duplicate()
	if capture.attack!=0 or capture.hazard_slots!=3 or points.size()!=3 or arena.Bosses.free_hazard_slots(arena)!=29 or scout.attack.mode!="runner":return "three captured and reserved sections"
	var heading:Vector3=(points[0]-origin).normalized()
	for index in points.size():
		if not Vector3(points[index]).is_equal_approx(origin+heading*(1.0+index*1.35)):return "ordered exact authored section positions"
	var warnings:=hints(arena)
	if warnings.size()!=3 or warnings[0].get("cue","")!="Thorn runner sections":return "whole route warned before release"
	for i in warnings.size():
		if warnings[i].active or warnings[i].role!="hazard" or not Lob.world_point(warnings[i].to).is_equal_approx(points[i]) or not Lob.world_point(warnings[i].from).is_equal_approx(points[i]) or not is_equal_approx(float(warnings[i].radius),.56):return "pre-arm circles depict actual per-section radius, not a false continuous damage lane"
	var visual:Dictionary=arena.stage.scout_models[0]
	var root:Node3D=arena.stage.support_models[0]
	arena.stage.ensure_enemy(root,visual,arena.encounter.scout_codes(Clock.now())[0])
	if visual.model.get_meta("prototype_enemy_id","")!="spore_widow":return "actual Stage selects Thornweft"
	arena.stage.animate_enemy(root,visual,arena.stage.WILD_OFFSET+origin,true,.25,Attacks.poses(warnings)[0])
	var runners:Node3D=visual.model.get_node("WeftMass/RunnerCoils")
	if runners.scale.x>.9:return "central runner coils gather during the actual warning"
	var hp:float=Vitals.current_hp(player)
	var slow:int=player[Conditions.STATE].slow_until_ms()
	var due:int=scout.windup
	player.pos=points[2]
	Lob.advance_to(arena,due-20)
	if Vitals.current_hp(player)!=hp or not arena.enemy_hazards.is_empty():return "no early activation or damage"
	var saved:=Codec.new().encode(arena.encounter.savepoint())
	if saved.is_empty():return "runner capture is serializable"
	scout.attack.framework_release.points[1]+=Vector2(.5,0)
	arena.enemy_framework.invalidate()
	if arena.enemy_framework.prepare():return "malformed section capture refuses rebuild"
	arena.encounter.restore_savepoint(Codec.new().decode(saved))
	arena.enemy_framework.invalidate()
	scout=arena.encounter.scout(0)
	if not arena.enemy_framework.prepare() or scout.attack.framework_release!=capture or arena.Bosses.free_hazard_slots(arena)!=29:return "same ordered points and reservation survive actual codec and rebuild"
	player.pos=points[0]
	Lob.advance_to(arena,due)
	var released:=Clock.now()
	var sections:Array=arena.enemy_hazards.duplicate()
	if sections.size()!=3 or Vitals.current_hp(player)!=hp or arena.Bosses.free_hazard_slots(arena)!=29:return "three actual pending hazard records, no release contact"
	for i in sections.size():
		var section:Dictionary=sections[i]
		if section.point!=points[i] or not is_equal_approx(float(section.radius),.56) or int(section.activate)!=released+200+i*300 or int(section.until)!=int(section.activate)+1700 or int(section.runner.segment)!=i or not section.runner.heading.is_equal_approx(heading) or section.get("source_commitment",{}).is_empty():
			return "existing accepted hazard records hold exact staggered deadlines, heading and source"
	# The explicit commitment binds the same actual scout and epoch.
	for section in sections:
		if int(section.source_commitment.token)!=arena.encounter.token(0) or int(section.source_commitment.epoch)!=arena.participation.epoch():return "hazards retain original source identity"
	warnings=hints(arena)
	if warnings.size()!=3 or warnings.any(func(h):return h.active or float(h.runner_phase)>0):return "all sections are visibly pending"
	var first:Dictionary=sections[0]
	var second:Dictionary=sections[1]
	var third:Dictionary=sections[2]
	Lob.advance_to(arena,int(first.activate)-20)
	if Vitals.current_hp(player)!=hp:return "first section never hits before activation"
	Lob.advance_to(arena,int(first.activate))
	if Vitals.current_hp(player)>=hp or player[Conditions.STATE].slow_until_ms()!=slow:return "first actual section hits without inventing Slow"
	warnings=hints(arena)
	if warnings.size()!=3 or not warnings[0].active or warnings[1].active or warnings[2].active:return "only reached first section appears active"
	var life_phase:float=float(warnings[0].runner_phase)
	hp=Vitals.current_hp(player)
	arena.Bosses.tick_hazards(arena,Clock.now())
	if Vitals.current_hp(player)!=hp:return "same tick cannot duplicate section contact"
	player.pos=points[1]
	# Explicit fixture clears only recipient grace to inspect the second
	# geometry separately. Production grace and damage rules are unmodified.
	player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
	Lob.advance_to(arena,int(second.activate)-20)
	if Vitals.current_hp(player)!=hp or float(hints(arena)[0].runner_phase)<=life_phase:return "next section pending while first geometry ages"
	Lob.advance_to(arena,int(second.activate))
	if Vitals.current_hp(player)>=hp:return "second section hits only at its actual activation"
	hp=Vitals.current_hp(player)
	player.pos=Vector3(points[1]).lerp(points[2],.5)
	player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
	Lob.advance_to(arena,int(third.activate))
	if Vitals.current_hp(player)!=hp or hints(arena).size()!=3 or not hints(arena).all(func(h):return h.active):return "gap remains safe even with all three sections active"
	player.pos=points[0]
	Lob.advance_to(arena,int(first.next))
	if Vitals.current_hp(player)>=hp:return "settled section persists on its real ordinary hazard cadence"
	player.pos=Vector3(points[1]).lerp(points[2],.5)
	hp=Vitals.current_hp(player)
	Lob.advance_to(arena,int(first.until))
	if hints(arena).size()!=2 or arena.enemy_hazards.size()!=2:return "first section retracts/expires while later sections persist"
	Lob.advance_to(arena,int(third.until))
	if not hints(arena).is_empty() or not arena.enemy_hazards.is_empty() or arena.Bosses.free_hazard_slots(arena)!=32 or Vitals.current_hp(player)!=hp:return "all expired sections clear exact capacity and cannot hurt the gap"
	if not cast_again(arena,scout,points[2]):return "independent next cast after cooldown"
	var new_points:Array=scout.attack.patches.duplicate()
	if Vector3(new_points[2]).distance_to(points[2])<2.0:return "next cast captures a genuinely changed direction"
	due=int(scout.windup)
	arena.set_control("attacks",false)
	Lob.advance_to(arena,due+40)
	if not arena.enemy_hazards.is_empty() or not hints(arena).is_empty() or arena.Bosses.free_hazard_slots(arena)!=32:return "cancelled warning frees reservation without creating sections"
	# Isolate obstruction from the prior cancellation and depleted native
	# action resource. Use the normal practice spawn/reset boundary, not a
	# fabricated ready time, mana value or force-injected attack.
	arena.clear_enemies()
	if not arena.spawn_selection("Enemy",14,1,"Single",false).is_empty():return "fresh obstruction roster"
	scout=arena.encounter.scout(0)
	origin=scout.pos
	player.pos=at_range(arena,origin)
	if not player.pos.is_finite():return "fresh reachable runner route"
	scout.engaged=true
	arena.set_control("attacks",true)
	if not Cast.lock_attack(arena,scout,"spore_widow_web"):return "terrain-obstruction cast"
	new_points=scout.attack.patches.duplicate()
	var blocked_mid:Vector3=origin.lerp(new_points[0],.5)
	Terrain.add_wall(arena.battlefield,Rect2(Vector2(blocked_mid.x-.25,blocked_mid.z-.25),Vector2(.50,.50)))
	if arena.battlefield.clear_line(origin,new_points[0],.12):return "fixture really blocks locked route"
	Lob.advance_to(arena,int(scout.windup))
	if not arena.enemy_hazards.is_empty() or not hints(arena).is_empty() or arena.Bosses.free_hazard_slots(arena)!=32 or Vitals.current_hp(player)!=hp:return "changed terrain cannot place or reorder sections"
	arena.clear_enemies()
	return ""
