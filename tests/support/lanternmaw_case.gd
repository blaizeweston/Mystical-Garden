extends RefCounted
## Actual concealed imitation, contact displacement, and exposed combat.
const Framework=preload("res://enemy_framework_encounter.gd")
const Clock=preload("res://combat_clock.gd")
const Vitals=preload("res://player_vitals.gd")
const Conditions=preload("res://player_hit_conditions.gd")
const Behaviors=preload("res://enemy_behaviors.gd")
const Codec=preload("res://expedition_suspend_codec.gd")
const Lob=preload("res://tests/support/nightbloom_lob_case.gd")
const Preview=preload("res://tests/support/cinder_wilt_preview_case.gd")
const Lure=preload("res://enemy_lanternmaw.gd")
const Outgoing=preload("res://outgoing_hits.gd")
const LABEL="Lanternmaw"

static func lock_attack(arena:Node,scout:Dictionary,ability:String) -> bool:
	for _i in 360:
		if int(scout.windup)>0:return scout.attack.get("framework_release",{}).get("ability","")==ability
		Lob.step(arena)
	return false

static func verify(arena:Node) -> String:
	var reason:=Preview.setup(arena,12,LABEL,true)
	if not reason.is_empty():return reason
	Clock.begin_stepped(80000)
	reason=exercise(arena)
	Clock.end_stepped()
	arena.set_control("movement",true);arena.set_control("attacks",true)
	return reason

static func exercise(arena:Node) -> String:
	var scout:Dictionary=arena.encounter.scout(0)
	var player:Dictionary=arena.players[1]
	var origin:Vector3=scout.pos
	if not Lure.concealed(scout):return "actual concealed practice Lanternmaw"
	var lure_point:=Lure.point(arena,scout)
	var outward:Vector3=(lure_point-origin).normalized()
	var id:=Lure.identity(arena,0)
	var carried:Dictionary=player.carried_items.duplicate(true)
	var statistics:Dictionary=arena.expedition_statistics.savepoint()
	player.pos=lure_point+outward*.9
	var before_ambush:Vector3=player.pos
	var ambush_hp:=Vitals.current_hp(player)
	arena.stage.ensure_enemy(arena.stage.support_models[0],arena.stage.scout_models[0],arena.encounter.scout_codes(Clock.now())[0])
	arena.stage.show_lantern_lures(arena.lantern_lures_view(1),player.pos,true)
	if not arena.stage._lantern_visuals.has(id) or not arena.stage._lantern_visuals[id].crop.visible or arena.stage._lantern_visuals[id].bulb.visible:return "same mature crop silhouette at separate lure"
	var parts:Dictionary=arena.stage._lantern_visuals[id]
	var rig:Node3D=arena.stage.scout_models[0].model.get_node("PitcherBody")
	if rig.stock.material_override!=rig.skin or not rig.concealed:return "live rootstock retains its own shader and folded pose"
	if not (parts.root.position+parts.crop.position).is_equal_approx(arena.stage.WILD_OFFSET+lure_point):return "imitation stays at the real lure"
	arena.stage.show_lantern_lures(arena.lantern_lures_view(1),player.pos+Vector3.RIGHT*25.,true)
	if parts.root.visible:return "out-of-sight lure disappears"
	arena.stage.show_lantern_lures(arena.lantern_lures_view(1),player.pos,true)
	if not parts.root.visible or arena.stage._lantern_visuals[id].root!=parts.root:return "same appendage returns with sight"
	if not arena.harvest_wild_flora(1,id) or Lure.concealed(scout) or player.pos.distance_to(before_ambush)<.65 or Vitals.current_hp(player)!=ambush_hp or player.carried_items!=carried or arena.expedition_statistics.savepoint()!=statistics:return "real harvest ambush reveals and pulls without rewards, damage or stats"
	if arena.harvest_wild_flora(1,id):return "same imitation cannot be harvested twice"
	player.pos=lure_point+outward*1.0
	Lob.step(arena)
	player.pos=lure_point
	var contact_expected:Vector3=arena.battlefield.dash(lure_point,lure_point.move_toward(origin,Lure.TOUCH_PULL))
	Lob.step(arena)
	if not player.pos.is_equal_approx(contact_expected) or player.pos.distance_to(lure_point)<1.2 or Vitals.current_hp(player)!=ambush_hp:return "touching the separate real appendage pulls farther without damage"
	var touched:Vector3=player.pos
	Lob.step(arena)
	if player.pos!=touched:return "no repeated pull after leaving contact"
	player.pos=Lob.at_range(arena,origin)
	if not player.pos.is_finite() or not lock_attack(arena,scout,"lantern_lure_pull"):return "Lanternmaw real scripted pull lock"
	var capture:Dictionary=scout.attack.framework_release.duplicate(true)
	var point:Vector3=scout.attack.to
	var direction:Vector3=(point-origin).normalized()
	if capture.attack!=0 or not capture.pull.center.is_equal_approx(Vector2(point.x,point.z)) or not capture.pull.anchor.is_equal_approx(Vector2(origin.x,origin.z)) or not is_equal_approx(float(capture.pull.radius),1.35) or scout.attack.anchor!=origin:
		return "actual pull circle, anchor and committed base slot"
	var warnings:Array=arena.attack_hints_snapshot().filter(func(h):return h.get("cue","")=="Lantern pull")
	if warnings.size()!=1 or warnings[0].role!="lure" or not Lob.world_point(warnings[0].to).is_equal_approx(point) or not Lob.world_point(warnings[0].anchor).is_equal_approx(origin) or not is_equal_approx(float(warnings[0].radius),1.35):
		return "pull's actual warning shows exact circle and direction"
	var visual:Dictionary=arena.stage.scout_models[0]
	arena.stage.ensure_enemy(arena.stage.support_models[0],visual,arena.encounter.scout_codes(Clock.now())[0])
	if visual.model.get_meta("prototype_enemy_id","")!="lantern_lure":return "real Stage chooses Lanternmaw"
	arena.stage.animate_enemy(arena.stage.support_models[0],visual,arena.stage.WILD_OFFSET+scout.pos,true,.2,scout.attack)
	arena.stage.show_lantern_lures(arena.lantern_lures_view(1),player.pos,true)
	var lantern:Node3D=arena.stage._lantern_visuals[id].bulb
	var jaw:Node3D=visual.model.get_node("PitcherBody/Mouth/JawUpper")
	if lantern.scale.y<1.29 or absf(jaw.rotation.x)>.02:return "actual separate bulb gathers energy without preparing the bite"
	var error:Vector3=parts.root.position+lantern.position-arena.stage.WILD_OFFSET-lure_point
	if parts.crop.visible or not lantern.visible or Vector2(error.x,error.z).length()>.001 or parts.skin.get_shader_parameter("charge")<.6:return "pull charges the lamp over the contact point"
	player.pos=Lob.at_range(arena,origin,point)
	if not player.pos.is_finite():return "clear alternate aim point"
	arena.enemy_framework.invalidate()
	if not arena.enemy_framework.prepare() or scout.attack.framework_release!=capture:return "pull capture retains original point and anchor after rebuild"
	player.pos=point
	var before:Vector3=player.pos
	var hp:float=Vitals.current_hp(player)
	var damage_serial:int=int(player.get("damage_seq",0))
	var due:int=scout.windup
	var event_start:int=arena.combat_event_serial
	Lob.advance_to(arena,due-20)
	if player.pos!=before or Vitals.current_hp(player)!=hp or not Preview.release_events(arena,event_start).is_empty():return "no premature pull, damage or bite"
	var expected:Vector3=arena.battlefield.dash(before,before.move_toward(origin,.9))
	Lob.advance_to(arena,due)
	if not player.pos.is_equal_approx(expected) or player.pos.distance_to(before)<.5 or Vitals.current_hp(player)!=hp or int(player.get("damage_seq",0))!=damage_serial or scout.pos!=origin:
		return "real canonical displacement toward body without damage, root or caster movement"
	var events:=Preview.release_events(arena,event_start)
	if events.size()!=2 or events[0].shape!="pull_pulse" or not Lob.world_point(events[0].to).is_equal_approx(point) or events[1].shape!="pulled" or not Lob.world_point(events[1].from).is_equal_approx(before) or not Lob.world_point(events[1].to).is_equal_approx(expected):
		return "actual pulse and applied movement each project once; no fake hit"
	var released:=Clock.now()
	var ready:int=scout.ready
	var cooldown:int=scout.framework_cooldowns.get("lantern_lure_pull",0)
	if cooldown!=released+6500 or ready<=released or ready>=cooldown:return "overall recovery and distinct authored pull cooldown"
	# Rebuild from the real value-only continuation codec. An obsolete key
	# must fail closed, and the legitimate deadline must survive the rebuild.
	var encoded:=Codec.new().encode(arena.encounter.savepoint())
	if encoded.is_empty():return "absolute cooldown capture is serializable"
	scout.framework_cooldowns.obsolete=Clock.now()+4000
	arena.enemy_framework.invalidate()
	if arena.enemy_framework.prepare():return "incompatible saved ability cooldown is not accepted"
	arena.encounter.restore_savepoint(Codec.new().decode(encoded))
	arena.enemy_framework.invalidate()
	scout=arena.encounter.scout(0)
	if not arena.enemy_framework.prepare() or scout.framework_cooldowns.lantern_lure_pull!=cooldown or scout.ready!=ready:return "cooldown and recovery survive real codec/rebuild"
	player.pos=origin+direction*1.10
	Lob.advance_to(arena,ready-20)
	if int(scout.windup)!=0 or Vitals.current_hp(player)!=hp:return "a player has the full real recovery opening before bite"
	if not lock_attack(arena,scout,"lantern_lure_bite"):return "scripted brain chooses close bite while pull cooldown remains unavailable"
	capture=scout.attack.framework_release.duplicate(true)
	var sector:Dictionary=capture.sector
	if capture.attack!=3 or scout.attack.cue!="Pitcher bite" or scout.attack.mode!="bite" or not is_equal_approx(float(sector.radius),1.65) or not is_equal_approx(float(sector.span),1.25):return "separate fourth-slot warning and exact bite sector"
	origin=Vector3(sector.from.x,0,sector.from.y)
	direction=Vector3(sector.facing.x,0,sector.facing.y)
	warnings=arena.attack_hints_snapshot().filter(func(h):return h.get("cue","")=="Pitcher bite")
	if warnings.size()!=1 or warnings[0].role!="enemy_sweep" or warnings[0].pose!="bite" or not is_equal_approx(float(warnings[0].span),1.25):return "actual bite telegraph distinct from lantern pulse"
	arena.stage.animate_enemy(arena.stage.support_models[0],visual,arena.stage.WILD_OFFSET+scout.pos,true,.2,scout.attack)
	arena.stage.show_lantern_lures(arena.lantern_lures_view(1),player.pos,true)
	if jaw.rotation.x>-.5 or not is_equal_approx(lantern.scale.y,1.0):return "open jaw rather than glowing lantern for bite tell"
	player.pos=origin+direction*1.10
	due=int(scout.windup)
	event_start=arena.combat_event_serial
	arena.enemy_framework.invalidate()
	if not arena.enemy_framework.prepare() or scout.attack.framework_release!=capture:return "separate bite captures and rebuilds its own aim"
	Lob.advance_to(arena,due-20)
	if Vitals.current_hp(player)!=hp:return "no premature bite contact"
	Lob.advance_to(arena,due)
	events=Preview.release_events(arena,event_start)
	if Vitals.current_hp(player)>=hp or events.size()!=1 or events[0].shape!="sector" or not is_equal_approx(float(events[0].span),1.25) or scout.framework_cooldowns.lantern_lure_pull!=cooldown:
		return "real separately timed bite damage without extra pull or cooldown restart"
	arena.stage.ensure_enemy(arena.stage.support_models[0],visual,arena.encounter.scout_codes(Clock.now())[0])
	arena.stage.animate_enemy(arena.stage.support_models[0],visual,arena.stage.WILD_OFFSET+scout.pos,false,.2)
	if not is_zero_approx(jaw.rotation.x):return "bite snaps shut and recovers"
	if rig.released!=Clock.now() or absf(rig.cap.rotation.x-rig.lower.rotation.x)>.06:return "both lids meet on witnessed release"
	hp=Vitals.current_hp(player)
	Lob.advance_to(arena,int(scout.ready))
	if not lock_attack(arena,scout,"lantern_lure_bite"):return "another independently warned bite before pull reopens"
	sector=scout.attack.framework_release.sector
	origin=Vector3(sector.from.x,0,sector.from.y)
	direction=Vector3(sector.facing.x,0,sector.facing.y)
	player.pos=origin-direction*1.1
	player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
	Lob.advance_to(arena,int(scout.windup))
	if Vitals.current_hp(player)!=hp:return "leaving bite sector avoids damage"
	# Once the actual deadline and bite recovery have both expired, the basic
	# spell is available again. Its newly marked area may likewise be evaded.
	player.pos=Lob.at_range(arena,origin,point)
	if not player.pos.is_finite():return "clear next pull position"
	Lob.advance_to(arena,maxi(cooldown,int(scout.ready)))
	if not lock_attack(arena,scout,"lantern_lure_pull"):return "original pulse reopens after its actual cooldown"
	var next:Vector3=scout.attack.to
	if next.distance_to(point)<2.0:return "next pulse independently locks changed aim"
	player.pos=point
	event_start=arena.combat_event_serial
	Lob.advance_to(arena,int(scout.windup))
	events=Preview.release_events(arena,event_start)
	if player.pos!=point or Vitals.current_hp(player)!=hp or events.size()!=1 or events[0].shape!="pull_pulse":return "evaded pulse produces no applied movement, no damage and no fake contact"
	var retry_deadline:int=scout.framework_cooldowns.lantern_lure_pull
	arena.set_control("attacks",false)
	Lob.advance_to(arena,maxi(retry_deadline,int(scout.ready)))
	arena.set_control("attacks",true)
	if not lock_attack(arena,scout,"lantern_lure_pull"):return "fresh interruptible pull"
	due=int(scout.windup)
	event_start=arena.combat_event_serial
	before=player.pos
	if not Behaviors.interrupt(arena,scout,scout.pos,Clock.now()):return "existing cast interruption accepts pull"
	Lob.advance_to(arena,due)
	if player.pos!=before or Vitals.current_hp(player)!=hp or not Preview.release_events(arena,event_start).is_empty() or scout.framework_cooldowns.lantern_lure_pull!=retry_deadline:return "interrupt cancels displacement and does not fabricate a release cooldown"
	# An actual accepted hit on the off-center body also reveals the
	# imitation, without any harvest or appendage hitbox.
	arena.clear_enemies()
	if not arena.spawn_selection("Enemy",12,1,"Single",false).is_empty():return "fresh concealed body scenario"
	scout=arena.encounter.scout(0)
	if not Lure.concealed(scout):return "fresh ordinary concealment"
	var body_hp:int=arena.encounter.hp(0);var position:Vector3=scout.pos
	var hit:=Outgoing.hit_world(arena,1,0,position,{"damage":1.0,"knockback":0.0},Clock.now())
	if hit.get("applied_hp",0)<=0 or arena.encounter.hp(0)>=body_hp or Lure.concealed(scout) or player.carried_items!=carried:return "accepted actual body hit reveals without a separate lure target"
	arena.clear_enemies()
	return ""
