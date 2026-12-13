extends RefCounted
## Actual ordinary two-beat tendrils and conditional shell protection.
const Clock=preload("res://combat_clock.gd")
const Vitals=preload("res://player_vitals.gd")
const Conditions=preload("res://player_hit_conditions.gd")
const Attacks=preload("res://enemy_attack.gd")
const Support=preload("res://enemy_support.gd")
const Status=preload("res://combat_status.gd")
const Outgoing=preload("res://outgoing_hits.gd")
const Codec=preload("res://expedition_suspend_codec.gd")
const Preview=preload("res://tests/support/cinder_wilt_preview_case.gd")
const Lob=preload("res://tests/support/nightbloom_lob_case.gd")
const Sweep=preload("res://tests/support/rootwrought_sweep_case.gd")
const Cast=preload("res://tests/support/lanternmaw_case.gd")
const LABEL:="Coilpod"

static func verify(arena:Node) -> String:
	var reason:=Preview.setup(arena,11,LABEL,true)
	if not reason.is_empty():return reason
	Clock.begin_stepped(120000)
	reason=exercise(arena)
	Clock.end_stepped()
	arena.set_control("movement",true);arena.set_control("attacks",true)
	return reason

static func incoming(arena:Node,slot:int) -> int:
	var result:=Outgoing.affinity_world(arena,1,slot,4,Clock.now(),Color.WHITE)
	return int(result.get("applied_hp",0))

static func forbidden_canopy(arena:Node,scout:Dictionary,point:Vector3) -> bool:
	var escort:Dictionary=arena.make_scout(0,point,2)
	if arena.encounter.register_scout(escort)!=1:return false
	# A companion close to the marked Coilpod must not inherit its old
	# Grazer protection, including accepted HP accounting and status UI.
	var origin:Vector3=arena.players[1].pos
	var empty:=Support.shelter_source(arena,1,point,origin,Clock.now()).is_empty()
	Status.sync(arena,Clock.now())
	var no_status:=not Status.snapshot(arena,Clock.now()).any(func(event):return event.shape=="sheltered" and event.combo==1)
	var no_hint:bool=not arena.attack_hints_snapshot().any(func(h):return h.role in ["canopy","canopy_sector"])
	var applied:=incoming(arena,1)
	# Fixture-only inactive companion, before any shared attack is stepped.
	arena.encounter.set_hp(1,0)
	return empty and no_status and no_hint and applied==4 and not Support.uses_legacy_canopy(scout)

static func exercise(arena:Node) -> String:
	var scout:Dictionary=arena.encounter.scout(0)
	var player:Dictionary=arena.players[1]
	var origin:Vector3=scout.pos
	var at:=Sweep.near(arena,origin)
	if not at.is_finite():return "Coilpod reachable fixture"
	player.pos=at
	if not forbidden_canopy(arena,scout,at):return "marked Coilpod has no obsolete ally shelter, reduction, status or canopy warning"
	var visual:Dictionary=arena.stage.scout_models[0]
	var root:Node3D=arena.stage.support_models[0]
	arena.stage.ensure_enemy(root,visual,arena.encounter.scout_codes(Clock.now())[0])
	arena.stage.animate_enemy(root,visual,arena.stage.WILD_OFFSET+origin,false,.25)
	if visual.model.get_meta("prototype_enemy_id","")!="hollowback":return "actual Stage chooses Coilpod prototype"
	var rig:Node3D=visual.model.get_node("IvoryRift")
	var skin:MeshInstance3D=rig.body
	if range(skin.get_blend_shape_count()).any(func(i):return not is_zero_approx(skin.get_blend_shape_value(i))):return "closed resting silhouette"
	var closed:=incoming(arena,0)
	if closed!=preload("res://enemy_balance.gd").armor(4) or closed>=4 or scout.framework_sequence!=0:return "closed shell applies actual armor and only first slot is legal"
	if not Cast.lock_attack(arena,scout,"hollowback_stomp"):return "real scripted first tendril slot"
	var capture:Dictionary=scout.attack.framework_release.duplicate(true)
	var sector:Dictionary=capture.sector
	var direction:=Vector3(sector.facing.x,0,sector.facing.y)
	if capture.attack!=0 or scout.attack.cue!="Left tendril lash" or scout.attack.mode!="coil_lash_left" or not is_equal_approx(float(sector.radius),2.4) or not is_equal_approx(float(sector.span),1.35):
		return "exact captured left-sector warning"
	var warnings:Array=arena.attack_hints_snapshot().filter(func(h):return h.get("cue","")=="Left tendril lash")
	if warnings.size()!=1 or warnings[0].role!="enemy_sweep" or warnings[0].pose!="coil_lash_left" or not is_equal_approx(float(warnings[0].radius),2.4):return "host warning depicts only the actual lash sector"
	arena.stage.ensure_enemy(root,visual,arena.encounter.scout_codes(Clock.now())[0])
	arena.stage.animate_enemy(root,visual,arena.stage.WILD_OFFSET+origin,true,.25,Attacks.poses(warnings)[0])
	if skin.get_blend_shape_value(0)<.65 or rig.middle or not rig.pending or not visual.model.basis.z.normalized().is_equal_approx(direction):return "left tell opens plates toward the locked sector"
	if incoming(arena,0)!=4:return "open shell admits the full ordinary damage"
	var hp:float=Vitals.current_hp(player)
	var event_start:int=arena.combat_event_serial
	var due:int=scout.windup
	player.pos=origin-direction*1.35
	Lob.advance_to(arena,due-20)
	arena.stage.animate_enemy(root,visual,arena.stage.WILD_OFFSET+origin,true,.25,Attacks.poses(arena.attack_hints_snapshot())[0])
	if skin.get_blend_shape_value(1)+skin.get_blend_shape_value(2)<.99 or skin.get_blend_shape_value(7)>0.:return "only the upper coil pulls taut"
	if Vitals.current_hp(player)!=hp or not Preview.release_events(arena,event_start).is_empty():return "no premature lash or pulse"
	var encoded:=Codec.new().encode(arena.encounter.savepoint())
	if encoded.is_empty():return "first lash is a value-only capture"
	scout.attack.framework_release.sector.facing=Vector2.ZERO
	arena.enemy_framework.invalidate()
	if arena.enemy_framework.prepare():return "malformed lash capture refuses rebuild"
	arena.encounter.restore_savepoint(Codec.new().decode(encoded))
	arena.enemy_framework.invalidate()
	scout=arena.encounter.scout(0)
	if not arena.enemy_framework.prepare() or scout.attack.framework_release!=capture:return "captured lash does not retarget during rebuild"
	player.pos=origin+direction*1.35
	Lob.advance_to(arena,due)
	var events:=Preview.release_events(arena,event_start)
	if Vitals.current_hp(player)>=hp or scout.pos.distance_to(origin)>.05 or events.size()!=1 or events[0].shape!="sector" or not is_equal_approx(float(events[0].span),1.35) or scout.framework_sequence!=1:return "one actual left contact and successful gate to next beat"
	var deadline:int=scout.framework_cooldowns.hollowback_stomp
	var ready:int=scout.ready
	if deadline<=ready or ready<=Clock.now():return "left recovery and independent cooldown"
	arena.stage.ensure_enemy(root,visual,arena.encounter.scout_codes(Clock.now())[0])
	arena.stage.animate_enemy(root,visual,arena.stage.WILD_OFFSET+origin,false,.25)
	if skin.get_blend_shape_value(2)<.99 or not rig.fit.is_equal_approx(Vector2.ONE):return "actual release extends the upper vine to the nominal sector"
	rig.live({},true,Vector3.ZERO,0.,Clock.now()+45,false)
	if skin.get_blend_shape_value(3)<.99:return "extended upper contact"
	hp=Vitals.current_hp(player)
	Lob.advance_to(arena,due+500)
	arena.stage.ensure_enemy(root,visual,arena.encounter.scout_codes(Clock.now())[0])
	arena.stage.animate_enemy(root,visual,arena.stage.WILD_OFFSET+origin,false,.25)
	if not visual.botanical_recovery or skin.get_blend_shape_value(6)<.9 or skin.get_blend_shape_value(3)>0. or incoming(arena,0)!=4:return "tendril retracts while actual recovery still holds plates open and vulnerable"
	# Move to the opposite side during the real opening; the second
	# accepted action must aim afresh, not repeat the first geometry.
	player.pos=origin-direction*1.35
	Lob.advance_to(arena,ready-20)
	if int(scout.windup)!=0 or Vitals.current_hp(player)!=hp:return "full first recovery opening, no automatic second contact"
	if not Cast.lock_attack(arena,scout,"hollowback_right_lash"):return "scripted controller selects distinct right slot during left cooldown"
	var other:Dictionary=scout.attack.framework_release.duplicate(true)
	var other_sector:Dictionary=other.sector
	var other_dir:=Vector3(other_sector.facing.x,0,other_sector.facing.y)
	if direction.dot(other_dir)>-.9 or other.attack!=3 or scout.attack.mode!="coil_lash_right" or scout.attack.cue!="Right tendril lash":return "fresh opposite directed right lock"
	warnings=arena.attack_hints_snapshot().filter(func(h):return h.get("cue","")=="Right tendril lash")
	if warnings.size()!=1 or warnings[0].pose!="coil_lash_right" or not is_equal_approx(float(warnings[0].span),1.35):return "independent right warning"
	arena.stage.ensure_enemy(root,visual,arena.encounter.scout_codes(Clock.now())[0])
	arena.stage.animate_enemy(root,visual,arena.stage.WILD_OFFSET+origin,true,.25,Attacks.poses(warnings)[0])
	if not rig.middle or not rig.pending or skin.get_blend_shape_value(0)<.65 or not visual.model.basis.z.normalized().is_equal_approx(other_dir):return "distinct right tendril winds up, no residual left lash"
	arena.enemy_framework.invalidate()
	if not arena.enemy_framework.prepare() or scout.attack.framework_release!=other or scout.framework_cooldowns.hollowback_stomp!=deadline:return "right capture and prior left deadline survive rebuild"
	player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
	due=int(scout.windup);event_start=arena.combat_event_serial
	Lob.advance_to(arena,due-20)
	arena.stage.animate_enemy(root,visual,arena.stage.WILD_OFFSET+origin,true,.25,Attacks.poses(arena.attack_hints_snapshot())[0])
	if skin.get_blend_shape_value(7)+skin.get_blend_shape_value(8)<.99 or skin.get_blend_shape_value(1)>0.:return "only the middle coil pulls taut"
	if Vitals.current_hp(player)!=hp:return "no early right hit"
	Lob.advance_to(arena,due)
	events=Preview.release_events(arena,event_start)
	if Vitals.current_hp(player)>=hp or events.size()!=1 or events[0].shape!="sector" or scout.framework_cooldowns.hollowback_stomp!=deadline or scout.framework_sequence!=0 or incoming(arena,0)!=4:return "right lash contacts once, closes sequence and retains full exposed recovery"
	arena.stage.ensure_enemy(root,visual,arena.encounter.scout_codes(Clock.now())[0])
	arena.stage.animate_enemy(root,visual,arena.stage.WILD_OFFSET+origin,false,.25)
	if skin.get_blend_shape_value(8)<.99:return "right release uses middle vine"
	var second_deadline:int=scout.framework_cooldowns.hollowback_right_lash
	if second_deadline<=int(scout.ready):return "second slot owns separate cooldown"
	# Let left become legal again, keeping the other slot's actual deadline.
	arena.set_control("attacks",false)
	Lob.advance_to(arena,maxi(deadline,int(scout.ready))+20)
	if incoming(arena,0)!=closed:return "fully completed recovery recloses the shell"
	arena.set_control("attacks",true)
	hp=Vitals.current_hp(player)
	if not Cast.lock_attack(arena,scout,"hollowback_stomp"):return "left reopens independently"
	sector=scout.attack.framework_release.sector
	direction=Vector3(sector.facing.x,0,sector.facing.y)
	player.pos=origin-direction*1.35
	player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
	Lob.advance_to(arena,int(scout.windup))
	if Vitals.current_hp(player)!=hp:return "actual evade behind narrow lash"
	arena.set_control("attacks",false)
	Lob.advance_to(arena,maxi(second_deadline,int(scout.ready))+20)
	arena.set_control("attacks",true)
	if not Cast.lock_attack(arena,scout,"hollowback_right_lash"):return "separate next right cast"
	due=int(scout.windup);event_start=arena.combat_event_serial
	arena.set_control("attacks",false)
	Lob.advance_to(arena,due+40)
	if Vitals.current_hp(player)!=hp or not Preview.release_events(arena,event_start).is_empty() or scout.framework_cooldowns.hollowback_right_lash!=second_deadline or scout.framework_sequence!=0 or incoming(arena,0)!=closed:return "cancelled cast recloses the shell and cannot leave a phantom release or second beat"
	arena.stage.ensure_enemy(root,visual,arena.encounter.scout_codes(Clock.now())[0])
	arena.stage.animate_enemy(root,visual,arena.stage.WILD_OFFSET+origin,false,.25)
	if rig.pending or rig.released>=0 or range(skin.get_blend_shape_count()).any(func(i):return not is_zero_approx(skin.get_blend_shape_value(i))):return "cancelled pose cleans up immediately"
	arena.clear_enemies()
	return ""
