extends RefCounted
## Real grounded bough and direct spell submoves. Their movement/HP triggers
## and genuine copy identities remain deferred; neither is a full normal kit.
const Framework=preload("res://enemy_framework_encounter.gd")
const Clock=preload("res://combat_clock.gd")
const Vitals=preload("res://player_vitals.gd")
const Conditions=preload("res://player_hit_conditions.gd")
const Sweep=preload("res://tests/support/rootwrought_sweep_case.gd")
const Lob=preload("res://tests/support/nightbloom_lob_case.gd")

static func setup(arena:Node,kind:int,label:String,complete:=false) -> String:
	var ordinary:={"kind":kind,"variant":""}
	Framework.mark_new(ordinary)
	if Framework.marked(ordinary)!=complete:return "wrong ordinary kit admission state"
	if not arena.is_practice_world() or arena.persistence_session.can_write():return "practice authority required"
	if not arena.PracticeEncounter.entries().any(func(row):return row.type=="Enemy" and row.kind==kind and row.name==label):return "explicit preview selection"
	arena.restore_health()
	arena.players[1].pos=Vector3.ZERO
	arena.players[1].facing=Vector3.BACK
	var reason:String=arena.spawn_selection("Enemy",kind,1,"Single",false)
	if not reason.is_empty():return "actual practice placement: "+reason
	arena.set_physics_process(false)
	arena.set_control("movement",false);arena.set_control("attacks",true);arena.set_control("invincible",false)
	if arena.encounter.scout(0).get(Framework.MARKER,"")!=(Framework.KIT if complete else Framework.PREVIEW_KIT):return "incorrect practice kit marker"
	arena.players[1][Conditions.STATE]=arena.players[1][Conditions.STATE].clear_grace()
	arena.encounter.scout(0).engaged=true
	return ""

static func release_events(arena:Node,since:int) -> Array:
	return arena.combat_events.filter(func(event):return event.id>since and event.kind=="enemy_release")

static func verify(arena:Node) -> String:
	var error:=setup(arena,17,"Cinderbole · bough sweep preview")
	if not error.is_empty():return error
	Clock.begin_stepped(36000)
	error=cinderbole(arena)
	Clock.end_stepped()
	if not error.is_empty():return error
	error=setup(arena,18,"Wiltshade · ground spell preview")
	if not error.is_empty():return error
	Clock.begin_stepped(56000)
	error=wiltshade(arena)
	Clock.end_stepped()
	arena.set_control("movement",true);arena.set_control("attacks",true)
	return error

static func cinderbole(arena:Node) -> String:
	var scout:Dictionary=arena.encounter.scout(0)
	var player:Dictionary=arena.players[1]
	if not Sweep.lock_sweep(arena,scout,player):return "Cinderbole real scripted sweep"
	var region:Dictionary=scout.attack.framework_release.sector
	var from:=Vector3(region.from.x,0,region.from.y)
	var direction:=Vector3(region.facing.x,0,region.facing.y)
	if scout.attack.cue!="Burning bough" or not is_equal_approx(float(region.radius),2.60) or not is_equal_approx(float(region.span),2.32):return "Cinderbole committed bough footprint"
	var hints:Array=arena.attack_hints_snapshot().filter(func(h):return h.role=="enemy_sweep" and h.get("cue","")=="Burning bough")
	if hints.size()!=1 or not is_equal_approx(float(hints[0].radius),float(region.radius)) or not is_equal_approx(float(hints[0].span),float(region.span)):return "sweep's actual warning matches captured footprint"
	player.pos=from+direction*1.8
	var hp:float=Vitals.current_hp(player)
	var before:int=arena.combat_event_serial
	var due:int=scout.windup
	var visual:Dictionary=arena.stage.scout_models[0]
	arena.stage.ensure_enemy(arena.stage.support_models[0],visual,arena.encounter.scout_codes(Clock.now())[0])
	if visual.model.get_meta("prototype_enemy_id","")!="ashen_hart":return "Cinderbole actual Stage prototype"
	arena.stage.animate_enemy(arena.stage.support_models[0],visual,arena.stage.WILD_OFFSET+scout.pos,true,.2,scout.attack)
	var bough:Node3D=visual.model.get_node("CharredBole/BurningBough")
	if bough.rotation.y>-.9 or bough.rotation.x>-.3:return "bough visibly winds back and roots brace"
	arena.enemy_framework.invalidate()
	if not arena.enemy_framework.prepare() or scout.attack.framework_release.sector!=region:return "Cinderbole captured sector rebuilt without re-aim"
	Lob.advance_to(arena,due-20)
	if Vitals.current_hp(player)!=hp or not release_events(arena,before).is_empty():return "Cinderbole warns without early contact"
	Lob.advance_to(arena,due)
	if Vitals.current_hp(player)>=hp or scout.pos!=from or scout.get("framework_recovery",0)<=Clock.now() or not arena.enemy_hazards.is_empty():return "real stationary heavy sweep, actual hit and recovery, no fictitious ember pressure"
	var events:=release_events(arena,before)
	if events.size()!=1 or events[0].shape!="sector" or not is_equal_approx(float(events[0].span),2.32) or not is_equal_approx(float(events[0].reach),2.60):return "one accepted sweep release depicts exact authoritative sector"
	arena.stage.ensure_enemy(arena.stage.support_models[0],visual,arena.encounter.scout_codes(Clock.now())[0])
	arena.stage.animate_enemy(arena.stage.support_models[0],visual,arena.stage.WILD_OFFSET+scout.pos,false,.2)
	if bough.rotation.y<.9:return "bough swept through and exposed recovery"
	hp=Vitals.current_hp(player)
	Lob.advance_to(arena,int(scout.ready))
	if not Sweep.lock_sweep(arena,scout,player):return "Cinderbole independent next sweep"
	region=scout.attack.framework_release.sector
	from=Vector3(region.from.x,0,region.from.y)
	direction=Vector3(region.facing.x,0,region.facing.y)
	player.pos=from-direction*1.8
	player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
	Lob.advance_to(arena,int(scout.windup))
	if Vitals.current_hp(player)!=hp:return "Cinderbole sidestep behind sector evades"
	Lob.advance_to(arena,int(scout.ready))
	if not Sweep.lock_sweep(arena,scout,player):return "Cinderbole third cast for attack stop"
	before=arena.combat_event_serial
	due=int(scout.windup)
	arena.set_control("attacks",false)
	Lob.advance_to(arena,due+100)
	if Vitals.current_hp(player)!=hp or not release_events(arena,before).is_empty() or int(scout.windup)!=0:return "cancelled practice action admits no contact or release visual"
	return ""

static func wiltshade(arena:Node) -> String:
	var scout:Dictionary=arena.encounter.scout(0)
	var player:Dictionary=arena.players[1]
	var origin:Vector3=scout.pos
	player.pos=Lob.at_range(arena,origin)
	if not player.pos.is_finite() or not Lob.lock_lob(arena,scout):return "Wiltshade real scripted marked spell"
	var point:Vector3=scout.attack.patches[0]
	var commitment:Dictionary=scout.attack.framework_release.duplicate(true)
	if scout.attack.cue!="Wilt spell" or not is_equal_approx(float(scout.attack.radius),1.25) or commitment.hazard_slots!=0 or arena.Bosses.free_hazard_slots(arena)!=32:return "direct spell captures one ground circle, not a hazard reservation"
	if scout.has("glass_feint"):return "obsolete phantom copies must not masquerade as the new spell"
	var hints:Array=arena.attack_hints_snapshot().filter(func(h):return h.get("cue","")=="Wilt spell")
	if hints.size()!=1 or not Lob.world_point(hints[0].to).is_equal_approx(point) or not is_equal_approx(float(hints[0].radius),1.25):return "direct spell's actual warning matches captured circle"
	var visual:Dictionary=arena.stage.scout_models[0]
	arena.stage.ensure_enemy(arena.stage.support_models[0],visual,arena.encounter.scout_codes(Clock.now())[0])
	if visual.model.get_meta("prototype_enemy_id","")!="glasscap":return "Wiltshade actual Stage prototype"
	arena.stage.animate_enemy(arena.stage.support_models[0],visual,arena.stage.WILD_OFFSET+scout.pos,true,.2,scout.attack)
	var charge:Node3D=visual.model.get_node("TwistedTree/WiltCrown/SpellCharge")
	if not charge.visible:return "actual crown charge visual"
	player.pos=Lob.at_range(arena,origin,point)
	if not player.pos.is_finite():return "alternate target position while spell winds"
	arena.enemy_framework.invalidate()
	if not arena.enemy_framework.prepare() or scout.attack.framework_release!=commitment:return "direct circle reconstructs the same capture despite target movement"
	var hp:float=Vitals.current_hp(player)
	var due:int=scout.windup
	var before:int=arena.combat_event_serial
	player.pos=point
	Lob.advance_to(arena,due-20)
	if Vitals.current_hp(player)!=hp or not release_events(arena,before).is_empty():return "no early direct spell damage"
	Lob.advance_to(arena,due)
	if Vitals.current_hp(player)>=hp or scout.pos!=origin or scout.has("glass_feint") or not arena.enemy_hazards.is_empty() or int(scout.framework_recovery)<=Clock.now():return "real direct spell hit/recovery, no fake copy, swap or field"
	var events:=release_events(arena,before)
	if events.size()!=1 or events[0].shape!="burst" or not Lob.world_point(events[0].to).is_equal_approx(point) or not is_equal_approx(float(events[0].reach),1.25):return "one release depicts actual locked circle"
	arena.stage.ensure_enemy(arena.stage.support_models[0],visual,arena.encounter.scout_codes(Clock.now())[0])
	arena.stage.animate_enemy(arena.stage.support_models[0],visual,arena.stage.WILD_OFFSET+scout.pos,false,.2)
	if charge.visible:return "cast charge clears on release"
	hp=Vitals.current_hp(player)
	Lob.advance_to(arena,int(scout.ready))
	# Fill the actual generic hazard owner with not-yet-active entries. A
	# direct spell is still legal even when persistent hazard capacity is full.
	for _i in 32:arena.Bosses.hazard(arena,Vector3.ZERO,.2,Clock.now(),200,"web",100000)
	if arena.Bosses.free_hazard_slots(arena)!=0 or arena.enemy_hazards.size()!=32:return "full hazard owner fixture"
	player.pos=Lob.at_range(arena,origin,point)
	if not player.pos.is_finite() or not Lob.lock_lob(arena,scout):return "direct spell is not blocked by full unrelated hazard owner"
	var next:Vector3=scout.attack.patches[0]
	if next.distance_to(point)<2.0 or scout.attack.framework_release.hazard_slots!=0:return "independent next aim and no reservation"
	player.pos=point
	player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
	Lob.advance_to(arena,int(scout.windup))
	if Vitals.current_hp(player)!=hp or arena.enemy_hazards.size()!=32 or scout.has("glass_feint"):return "evade of changed mark, unrelated hazards unchanged"
	arena.clear_enemies()
	if not arena.enemy_hazards.is_empty() or arena.encounter.scout_count()!=0:return "practice clear retires unfinished round state"
	return ""
