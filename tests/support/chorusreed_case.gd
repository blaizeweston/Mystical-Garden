extends RefCounted
## The real visible-escort gate applies at lock and release. This is a
## single direct pulse, not the currently unavailable ally relay.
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
const LABEL:="Chorusreed · pulse + Hookthief escort preview"

static func at_range(arena:Node,origin:Vector3,escort:Vector3,avoid:Vector3=Vector3.INF) -> Vector3:
	for i in 16:
		var dir:=Vector3(cos(i*TAU/16.0),0,sin(i*TAU/16.0))
		var at:=origin+dir*3.0
		var rear:=origin-dir*3.0
		if avoid.is_finite() and at.distance_to(avoid)<2.0:continue
		# Keep out of the escort's independent melee reach, including the
		# evade sample. No artificial fighter disable or cooldown is needed.
		if minf(at.distance_to(escort),rear.distance_to(escort))<2.0:continue
		if not arena.battlefield.occupied(at,.4) and not arena.battlefield.occupied(rear,.4) and arena.battlefield.clear_line(origin,at):return at
	return Vector3.INF

static func hints(arena:Node) -> Array:
	return arena.attack_hints_snapshot().filter(func(h):return h.get("cue","")=="Sonic pulse")

static func pulses(arena:Node,since:int) -> Array:
	return Preview.release_events(arena,since).filter(func(e):return e.shape=="sonic_sector")

static func verify(arena:Node) -> String:
	var reason:=Preview.setup(arena,19,LABEL)
	if not reason.is_empty():return reason
	Clock.begin_stepped(160000)
	reason=exercise(arena)
	Clock.end_stepped()
	arena.set_control("movement",true);arena.set_control("attacks",true)
	return reason

static func next_cast(arena:Node,scout:Dictionary,escort:Dictionary,avoid:Vector3) -> bool:
	var deadline:int=scout.framework_cooldowns.root_choir_pulse
	Lob.advance_to(arena,maxi(deadline,int(scout.ready))-20)
	if int(scout.windup)>0:return false
	var at:=at_range(arena,scout.pos,escort.pos,avoid)
	if not at.is_finite():return false
	arena.players[1].pos=at
	return Cast.lock_attack(arena,scout,"root_choir_pulse")

static func exercise(arena:Node) -> String:
	if arena.encounter.scout_count()!=2:return "paired real preview, not a fabricated ally"
	var scout:Dictionary=arena.encounter.scout(0)
	var escort:Dictionary=arena.encounter.scout(1)
	var player:Dictionary=arena.players[1]
	if int(scout.kind)!=19 or int(escort.kind)!=16 or escort.get(Framework.MARKER,"")!=Framework.KIT or not arena.encounter.alive(1):return "real marked Hookthief escort"
	var origin:Vector3=scout.pos
	var saved_round:Dictionary=arena.capture_round("round")
	var old_token:int=arena.encounter.token(0)
	if arena.spawn_selection("Enemy",19,2,"Line",false).is_empty() or arena.encounter.token(0)!=old_token or arena.encounter.scout_count()!=2:return "invalid pair configuration refuses before mutating practice roster"
	var library:=Scenarios.new(arena)
	var record:=library.current("Sonic pair","One caster and existing escort","",arena.session.terrain_seed,arena.session.encounter_depth)
	if not library.inspect(record).error.is_empty():return "stable scenario selection validates actual pair footprint"
	var invalid:=record.duplicate(true)
	invalid.encounter.count=2;invalid.encounter.formation="Line"
	if library.inspect(invalid).error.is_empty():return "scenario also refuses invalid paired quantity"
	var point:=at_range(arena,origin,escort.pos)
	if not point.is_finite():return "clear pulse lane outside escort reach"
	player.pos=point
	if not Cast.lock_attack(arena,scout,"root_choir_pulse"):return "real scripted pulse with an actual eligible fighter"
	var capture:Dictionary=scout.attack.framework_release.duplicate(true)
	var sector:Dictionary=capture.sector
	var heading:=Vector3(sector.facing.x,0,sector.facing.y)
	if capture.attack!=0 or capture.hazard_slots!=0 or not capture.points.is_empty() or scout.attack.mode!="choir" or not is_equal_approx(float(sector.radius),4.20) or not is_equal_approx(float(sector.span),1.25):return "only the actual directed pulse sector is captured"
	var warnings:=hints(arena)
	if warnings.size()!=1 or warnings[0].role!="enemy_sweep" or not Lob.world_point(warnings[0].from).is_equal_approx(origin) or not Lob.world_point(warnings[0].face).is_equal_approx(point) or not is_equal_approx(float(warnings[0].radius),4.20) or not is_equal_approx(float(warnings[0].span),1.25):return "actual full true warning, no invented relay leg"
	var visual:Dictionary=arena.stage.scout_models[0]
	var root:Node3D=arena.stage.support_models[0]
	arena.stage.ensure_enemy(root,visual,arena.encounter.scout_codes(Clock.now())[0])
	if visual.model.get_meta("prototype_enemy_id","")!="root_choir":return "real Stage selects Chorusreed stand-in"
	arena.stage.animate_enemy(root,visual,arena.stage.WILD_OFFSET+origin,true,.25,Attacks.poses(warnings)[0])
	var bundle:Node3D=visual.model.get_node("ReedBundle")
	if bundle.rotation.x>-.10:return "reeds visibly bend during real warning"
	var hp:float=Vitals.current_hp(player)
	var slow:int=player[Conditions.STATE].slow_until_ms()
	var due:int=scout.windup
	var start:int=arena.combat_event_serial
	# A moved player cannot shift the accepted directional sector. Verify
	# typed value-only capture and canonical reconstruction through codec.
	var saved:=Codec.new().encode(arena.encounter.savepoint())
	if saved.is_empty():return "pulse commitments and escort roster are serializable"
	scout.attack.framework_release.sector.span+=.5
	arena.enemy_framework.invalidate()
	if arena.enemy_framework.prepare():return "altered directional footprint fails closed"
	arena.encounter.restore_savepoint(Codec.new().decode(saved))
	arena.enemy_framework.invalidate()
	scout=arena.encounter.scout(0);escort=arena.encounter.scout(1)
	if not arena.enemy_framework.prepare() or scout.attack.framework_release!=capture:return "exact pulse remains after real roster/codec rebuild"
	Lob.advance_to(arena,due-20)
	if Vitals.current_hp(player)!=hp or not pulses(arena,start).is_empty():return "no pulse or damage before the tell completes"
	Lob.advance_to(arena,due)
	var released:=Clock.now()
	var events:=pulses(arena,start)
	if Vitals.current_hp(player)>=hp or player[Conditions.STATE].slow_until_ms()!=slow or events.size()!=1 or not arena.enemy_hazards.is_empty():return "one real hit and exact release, no root, hazard or phantom relay"
	if not Lob.world_point(events[0].from).is_equal_approx(origin) or not Lob.world_point(events[0].to).is_equal_approx(origin+heading*4.20) or not is_equal_approx(float(events[0].reach),4.20) or not is_equal_approx(float(events[0].span),1.25):return "cosmetic sonic waves depict exact accepted range and direction"
	# The actual mesh owner must be able to finish a surface even on a
	# freshly accepted event at exactly phase zero (not only a later frame).
	var mesh:=ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	Feedback.paint_release(arena.stage.get_node("CombatEffects"),mesh,events[0],origin,origin+heading*4.20,0.0)
	mesh.surface_end()
	if mesh.get_surface_count()!=1:return "newly accepted sonic presentation has nonempty geometry at phase zero"
	if int(scout.framework_cooldowns.root_choir_pulse)!=released+3800 or int(scout.ready)<=released:return "actual shared cooldown and recovery"
	hp=Vitals.current_hp(player)
	if not next_cast(arena,scout,escort,point):return "fresh separately aimed pulse"
	var new_sector:Dictionary=scout.attack.framework_release.sector
	if Vector2(new_sector.facing).dot(sector.facing)>.8:return "next pulse must genuinely choose a fresh direction"
	var new_heading:=Vector3(new_sector.facing.x,0,new_sector.facing.y)
	player.pos=origin-new_heading*3.0
	player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
	start=arena.combat_event_serial
	Lob.advance_to(arena,int(scout.windup))
	if Vitals.current_hp(player)!=hp or pulses(arena,start).size()!=1:return "evading behind warning prevents all actual pulse contact"
	if not next_cast(arena,scout,escort,Vector3.INF):return "third legal pulse before removing escort"
	start=arena.combat_event_serial;due=int(scout.windup)
	# Use the existing applied-outcome owner to defeat the real registered
	# escort while the sound is winding up. Practice reward isolation holds.
	var defeated:=Outgoing.affinity_world(arena,1,1,arena.encounter.hp(1)+100,Clock.now(),Color.WHITE)
	if int(defeated.get("after_hp",-1))!=0 or arena.encounter.alive(1):return "actual escort defeat"
	Lob.advance_to(arena,due)
	if Vitals.current_hp(player)!=hp or not pulses(arena,start).is_empty() or not arena.enemy_hazards.is_empty():return "dying escort suppresses committed pulse at release, never phantom damage"
	# The legacy lone-support attack is intentionally not a redesigned move.
	# Approach within its reach after the real deadline: no substitute.
	player.pos=origin+new_heading
	Lob.advance_to(arena,int(scout.framework_cooldowns.root_choir_pulse)+1500)
	if int(scout.windup)>0 or Vitals.current_hp(player)!=hp or not pulses(arena,start).is_empty():return "no unsupported lone fallback after escort loss"
	# Real round-restoration boundary reconstructs the same pair from its
	# stable single selection, allowing an independent interrupt case.
	arena.clear_enemies()
	arena.restore_round(saved_round)
	if arena.encounter.scout_count()!=2 or not arena.encounter.alive(0) or not arena.encounter.alive(1) or arena.encounter.token(0)==old_token:return "replaying selection rebuilds fresh paired roster"
	scout=arena.encounter.scout(0);escort=arena.encounter.scout(1)
	origin=scout.pos;scout.engaged=true
	player.pos=at_range(arena,origin,escort.pos)
	if not Vector3(player.pos).is_finite() or not Cast.lock_attack(arena,scout,"root_choir_pulse"):return "fresh interruptible pulse"
	due=int(scout.windup);start=arena.combat_event_serial
	if not Behaviors.interrupt(arena,scout,scout.pos,Clock.now()):return "existing actual interrupt accepts directional pulse"
	if int(scout.windup)!=0 or not hints(arena).is_empty():return "interrupted warning clears immediately"
	Lob.advance_to(arena,due)
	if Vitals.current_hp(player)!=hp or not pulses(arena,start).is_empty():return "interrupted warning produces no pulse or damage"
	# The normal interruption recovery (1100 ms) may end before this
	# canceled cast's 1500 ms original deadline. A fresh warning is not
	# the old one: it must have its own full future release boundary.
	if int(scout.windup)>0 and (int(scout.windup)<=due or hints(arena).size()!=1):return "subsequent wind-up has an independent future deadline"
	arena.clear_enemies()
	return ""
