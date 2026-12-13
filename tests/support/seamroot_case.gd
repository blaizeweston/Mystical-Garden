extends RefCounted
## Real certified emergence followed by one independent success-gated arc.
const Clock=preload("res://combat_clock.gd")
const Vitals=preload("res://player_vitals.gd")
const Conditions=preload("res://player_hit_conditions.gd")
const Attacks=preload("res://enemy_attack.gd")
const Codec=preload("res://expedition_suspend_codec.gd")
const Terrain=preload("res://tests/support/terrain_case.gd")
const Lob=preload("res://tests/support/nightbloom_lob_case.gd")
const Preview=preload("res://tests/support/cinder_wilt_preview_case.gd")
const Lantern=preload("res://tests/support/lanternmaw_case.gd")

const LABEL:="Seamroot"

static func exit_at(arena:Node,origin:Vector3) -> Vector3:
	for i in 16:
		var at:=origin+Vector3(cos(i*TAU/16.0),0,sin(i*TAU/16.0))*4.0
		if not arena.battlefield.occupied(at,arena.Battlefield.CLEARANCE) and arena.battlefield.dash(origin,at).distance_to(at)<.05:
			return at
	return Vector3.INF

static func verify(arena:Node) -> String:
	var reason:=Preview.setup(arena,13,LABEL,true)
	if not reason.is_empty():return reason
	Clock.begin_stepped(100000)
	reason=exercise(arena)
	Clock.end_stepped()
	arena.set_control("movement",true);arena.set_control("attacks",true)
	return reason

static func fresh_cast(arena:Node,scout:Dictionary) -> bool:
	if scout.framework_sequence!=0:return false
	arena.set_control("attacks",false);arena.set_control("movement",false)
	var deadline:int=int(scout.get("framework_cooldowns",{}).get("seamroot_burrow",0))
	Lob.advance_to(arena,maxi(deadline,int(scout.ready))+40)
	var at:=exit_at(arena,scout.pos)
	if not at.is_finite():return false
	arena.players[1].pos=at
	arena.players[1][Conditions.STATE]=arena.players[1][Conditions.STATE].clear_grace()
	arena.set_control("attacks",true);arena.set_control("movement",true)
	return Lantern.lock_attack(arena,scout,"seamroot_burrow")

static func exercise(arena:Node) -> String:
	var scout:Dictionary=arena.encounter.scout(0)
	var player:Dictionary=arena.players[1]
	arena.set_control("movement",true)
	player.pos=exit_at(arena,scout.pos)
	if not player.pos.is_finite() or not Lantern.lock_attack(arena,scout,"seamroot_burrow"):return "real legal emergence lock"
	var capture:Dictionary=scout.attack.framework_release.duplicate(true)
	var origin:Vector3=scout.attack.from
	var mark:Vector3=scout.attack.to
	if capture.attack!=0 or capture.points.size()!=1 or capture.circle.center!=capture.landing or not is_equal_approx(float(capture.circle.radius),1.0) or not Attacks.landing_is_clear(arena,scout,scout.attack,Clock.now()):
		return "captured reachable one-circle landing"
	var direction:Vector3=(mark-origin).normalized()
	var warnings:Array=arena.attack_hints_snapshot().filter(func(h):return h.get("cue","")=="Marked emergence")
	if warnings.size()!=1 or warnings[0].role!="burrow" or not Lob.world_point(warnings[0].from).is_equal_approx(origin) or not Lob.world_point(warnings[0].to).is_equal_approx(mark) or not is_equal_approx(float(warnings[0].radius),1.0):
		return "actual dashed approach and target-local circle warning"
	var visual:Dictionary=arena.stage.scout_models[0]
	var root:Node3D=arena.stage.support_models[0]
	arena.stage.ensure_enemy(root,visual,arena.encounter.scout_codes(Clock.now())[0])
	if visual.model.get_meta("prototype_enemy_id","")!="seamroot":return "actual Stage selects Seamroot"
	arena.stage.animate_enemy(root,visual,arena.stage.WILD_OFFSET+origin,true,.25,Attacks.poses(warnings)[0])
	var bundle:Node3D=visual.model.get_node("RootBundle")
	if not bundle.pending or bundle.lashing or bundle.landing.distance_to(mark)>.01:return "only the committed emergence is pending"
	var late:Dictionary=Attacks.poses(warnings)[0].duplicate()
	late.remaining=.08
	arena.stage.animate_enemy(root,visual,arena.stage.WILD_OFFSET+origin,true,.25,late)
	if bundle.position.y>-.26 or bundle.body.get_blend_shape_value(7)>0.:return "emergence gathers low; no premature braided lash"
	var hp:float=Vitals.current_hp(player)
	var event_start:int=arena.combat_event_serial
	var due:int=scout.windup
	player.pos=origin.lerp(mark,.45)
	Lob.advance_to(arena,due-20)
	if scout.pos.distance_to(origin)>.05 or Vitals.current_hp(player)!=hp or not Preview.release_events(arena,event_start).is_empty():return "no premature move, lane damage or release"
	# Capture is value-only and retains the exact destination after the
	# participant moves. An invalid/mismatching capture must refuse rebuild.
	var encoded:=Codec.new().encode(arena.encounter.savepoint())
	if encoded.is_empty():return "emergence is serializable"
	scout.attack.framework_release.circle.center+=Vector2(0,1)
	arena.enemy_framework.invalidate()
	if arena.enemy_framework.prepare():return "mismatched circle capture is not admitted"
	arena.encounter.restore_savepoint(Codec.new().decode(encoded))
	arena.enemy_framework.invalidate()
	scout=arena.encounter.scout(0)
	if not arena.enemy_framework.prepare() or scout.attack.framework_release!=capture:return "restored captured exit without retargeting"
	player.pos=mark
	Lob.advance_to(arena,due)
	var events:=Preview.release_events(arena,event_start)
	if scout.pos.distance_to(mark)>.05 or Vitals.current_hp(player)>=hp or scout.framework_sequence!=1 or events.size()!=1 or events[0].shape!="burst" or not Lob.world_point(events[0].to).is_equal_approx(mark) or not is_equal_approx(float(events[0].reach),1.0):
		return "real canonical emergence and one accepted target-local impact"
	var recovery:int=scout.ready
	var deadline:int=scout.framework_cooldowns.seamroot_burrow
	if recovery<=Clock.now() or deadline<=recovery:return "recovery before longer independent emergence cooldown"
	arena.stage.ensure_enemy(root,visual,arena.encounter.scout_codes(Clock.now())[0])
	arena.stage.animate_enemy(root,visual,arena.stage.WILD_OFFSET+scout.pos,false,.25)
	if root.position.distance_to(arena.stage.WILD_OFFSET+mark)>.05 or visual.has("burrow") or bundle.body.get_blend_shape_value(0)<.99 or bundle.lashing:return "actual landing visible immediately without fake post-impact travel"
	hp=Vitals.current_hp(player)
	player.pos=mark+direction*1.8
	arena.set_control("movement",false)
	Lob.advance_to(arena,recovery-20)
	if int(scout.windup)!=0 or Vitals.current_hp(player)!=hp:return "real opening before the separately selected lash"
	if not Lantern.lock_attack(arena,scout,"seamroot_root_arc"):return "actual scripted close slot after emergence"
	var sector:Dictionary=scout.attack.framework_release.sector
	origin=Vector3(sector.from.x,0,sector.from.y)
	direction=Vector3(sector.facing.x,0,sector.facing.y)
	if scout.attack.cue!="Braided root lash" or scout.attack.mode!="lash" or not is_equal_approx(float(sector.radius),2.8) or not is_equal_approx(float(sector.span),2.35):return "separate committed arc"
	warnings=arena.attack_hints_snapshot().filter(func(h):return h.get("cue","")=="Braided root lash")
	if warnings.size()!=1 or warnings[0].role!="enemy_sweep" or warnings[0].pose!="lash" or not is_equal_approx(float(warnings[0].span),2.35):return "distinct exact arc warning"
	arena.stage.ensure_enemy(root,visual,arena.encounter.scout_codes(Clock.now())[0])
	arena.stage.animate_enemy(root,visual,arena.stage.WILD_OFFSET+origin,true,.25,Attacks.poses(warnings)[0])
	# Lock can already be a tick into the blend. Check the weights at the sampled time.
	var elapsed:=clampf(1.-float(warnings[0].remaining)/bundle.windup(true),.001,1.)
	var gather:float=bundle.body.get_blend_shape_value(4)
	if not bundle.lashing or not is_equal_approx(gather,1.-elapsed/.28) or visual.model.basis.z.normalized().distance_to(direction)>.01:
		return "gather at committed lock %s t=%s weight=%s facing=%s expected=%s"%[bundle.lashing,elapsed,gather,visual.model.basis.z,direction]
	player.pos=origin+direction*1.4
	due=int(scout.windup)
	event_start=arena.combat_event_serial
	arena.enemy_framework.invalidate()
	if not arena.enemy_framework.prepare() or scout.attack.framework_release.sector!=sector:return "separately aimed arc capture survives rebuild"
	Lob.advance_to(arena,due-210)
	arena.stage.animate_enemy(root,visual,arena.stage.WILD_OFFSET+origin,true,.25,Attacks.poses(arena.attack_hints_snapshot())[0])
	if bundle.body.get_blend_shape_value(7)<.89:return "braid reaches its raised crown before contact"
	Lob.advance_to(arena,due-20)
	if Vitals.current_hp(player)!=hp:return "no damage before the arc"
	player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
	Lob.advance_to(arena,due)
	events=Preview.release_events(arena,event_start)
	if Vitals.current_hp(player)>=hp or scout.pos.distance_to(origin)>.05 or events.size()!=1 or events[0].shape!="sector" or not is_equal_approx(float(events[0].span),2.35) or scout.framework_cooldowns.seamroot_burrow!=deadline or scout.framework_sequence!=0:return "grounded arc contacts once and completes the emergence sequence without retiming cooldown"
	arena.stage.ensure_enemy(root,visual,arena.encounter.scout_codes(Clock.now())[0])
	arena.stage.animate_enemy(root,visual,arena.stage.WILD_OFFSET+scout.pos,false,.25)
	if bundle.body.get_blend_shape_value(9)<.99:return "extended braided root during real recovery"
	Lob.advance_to(arena,due+125)
	arena.stage.animate_enemy(root,visual,arena.stage.WILD_OFFSET+scout.pos,false,.125)
	if bundle.body.get_blend_shape_value(11)<.55:return "middle of the committed sweep"
	Lob.advance_to(arena,due+500)
	arena.stage.ensure_enemy(root,visual,arena.encounter.scout_codes(Clock.now())[0])
	arena.stage.animate_enemy(root,visual,arena.stage.WILD_OFFSET+scout.pos,false,.25)
	if not arena.stage.scout_models[0].botanical_recovery or bundle.body.get_blend_shape_value(14)<.75 or bundle.body.get_blend_shape_value(11)>0.:return "braided root begins unwinding within actual recovery"
	if arena.enemy_framework.sim.rules.attack_ready(0,3,arena.enemy_framework.sim.clock.tick):return "new lash is never available before another actual emergence"
	# A second settled emergence is avoidable even if a player stands in
	# the dashed approach. The next three casts test actual interruption.
	if not fresh_cast(arena,scout):return "next separately selected emergence"
	origin=scout.attack.from;mark=scout.attack.to
	player.pos=origin.lerp(mark,.4)
	hp=Vitals.current_hp(player);event_start=arena.combat_event_serial
	Lob.advance_to(arena,int(scout.windup))
	if Vitals.current_hp(player)!=hp or scout.pos.distance_to(mark)>.05 or Preview.release_events(arena,event_start).size()!=1 or scout.framework_sequence!=1:return "dashed seam is not a damage lane; actual successful evade still gates follow-up"
	var near:=preload("res://tests/support/wickerthorn_world_case.gd").near(arena,scout.pos,1.4)
	if not near.is_finite():return "reachable second arc approach"
	player.pos=near;arena.set_control("movement",false)
	if not Lantern.lock_attack(arena,scout,"seamroot_root_arc"):return "second successful emergence enables another independent lash"
	sector=scout.attack.framework_release.sector
	origin=Vector3(sector.from.x,0,sector.from.y)
	direction=Vector3(sector.facing.x,0,sector.facing.y)
	player.pos=origin-direction*1.4;player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
	Lob.advance_to(arena,int(scout.windup))
	if Vitals.current_hp(player)!=hp or scout.framework_sequence!=0:return "evading behind arc completes the actual second beat without damage"
	if not fresh_cast(arena,scout):return "movement-toggle cast"
	origin=scout.attack.from;player.pos=scout.attack.to
	hp=Vitals.current_hp(player);event_start=arena.combat_event_serial
	arena.set_control("movement",false)
	Lob.advance_to(arena,int(scout.windup))
	if scout.pos.distance_to(origin)>.05 or Vitals.current_hp(player)!=hp or not Preview.release_events(arena,event_start).is_empty() or scout.framework_sequence!=0:return "disabled movement cancels distant impact and follow-up"
	if not fresh_cast(arena,scout):return "root-control cast"
	origin=scout.attack.from;player.pos=scout.attack.to
	hp=Vitals.current_hp(player);event_start=arena.combat_event_serial
	scout.rooted_until=int(scout.windup)+200
	Lob.advance_to(arena,int(scout.windup))
	if scout.pos.distance_to(origin)>.05 or Vitals.current_hp(player)!=hp or not Preview.release_events(arena,event_start).is_empty() or scout.framework_sequence!=0:return "rooted source cannot strike at an unreachable marked exit or unlock a follow-up"
	if not fresh_cast(arena,scout):return "terrain-altered cast"
	origin=scout.attack.from;mark=scout.attack.to
	player.pos=mark
	var middle:Vector3=origin.lerp(mark,.5)
	Terrain.add_wall(arena.battlefield,Rect2(Vector2(middle.x-.45,middle.z-.45),Vector2(.9,.9)))
	if Attacks.landing_is_clear(arena,scout,scout.attack,Clock.now()):return "fixture truly invalidates canonical approach"
	hp=Vitals.current_hp(player);event_start=arena.combat_event_serial
	Lob.advance_to(arena,int(scout.windup))
	if scout.pos.distance_to(origin)>.05 or Vitals.current_hp(player)!=hp or not Preview.release_events(arena,event_start).is_empty() or scout.framework_sequence!=0:return "no teleport, remote hit or follow-up when actual locked terrain approach fails"
	arena.clear_enemies()
	return ""
