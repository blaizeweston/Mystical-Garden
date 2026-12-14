extends RefCounted
## Real sweep and two-part slam through the ordinary/practice shared owners.
const Framework=preload("res://enemy_framework_encounter.gd")
const Clock=preload("res://combat_clock.gd")
const Vitals=preload("res://player_vitals.gd")
const Conditions=preload("res://player_hit_conditions.gd")
const Behaviors=preload("res://enemy_behaviors.gd")
const Attacks=preload("res://enemy_attack.gd")
const Codec=preload("res://expedition_suspend_codec.gd")

static func step(arena: Node) -> void:
	Clock.step()
	arena.tick_enemies(1.0/60.0,Clock.now())
	arena.Bosses.tick_hazards(arena,Clock.now())

static func advance_to(arena: Node,due: int) -> void:
	while Clock.now()<due:step(arena)

static func near(arena: Node,at: Vector3) -> Vector3:
	for i in 12:
		var point:=at+Vector3(cos(i*TAU/12.0),0,sin(i*TAU/12.0))*1.3
		if not arena.battlefield.occupied(point,.4) and arena.battlefield.clear_line(at,point):return point
	return Vector3.INF

static func lock_sweep(arena: Node,scout: Dictionary,player: Dictionary) -> bool:
	for _i in 240:
		var point:=near(arena,scout.pos)
		if point.is_finite():player.pos=point
		step(arena)
		if int(scout.windup)>0:return scout.get("attack",{}).get("framework_release",{}).has("sector")
	return false

static func lock_slam(arena:Node,scout:Dictionary,player:Dictionary) -> bool:
	player.pos=near(arena,scout.pos)
	if not Vector3(player.pos).is_finite():return false
	for _i in 240:
		step(arena)
		if int(scout.windup)>0:return scout.get("attack",{}).get("framework_release",{}).get("ability","")=="colossus_boulder_slam"
	return false


static func outside_center(arena:Node,origin:Vector3,mark:Vector3) -> Vector3:
	for i in 16:
		var point:=origin+Vector3(cos(i*TAU/16.0),0,sin(i*TAU/16.0))*1.3
		if point.distance_to(mark)>1.80 and not arena.battlefield.occupied(point,.4) and arena.battlefield.clear_line(origin,point):return point
	return Vector3.INF


static func center_receipts(arena:Node,since:int,at:Vector3) -> Array:
	return arena.combat_events.filter(func(event):return event.id>since and event.kind=="enemy_release" and event.shape=="boulder_center" and Vector3(event.to[0],0,event.to[2]).is_equal_approx(at) and is_equal_approx(float(event.reach),1.65))

static func verify(arena: Node) -> String:
	if not Framework.available():return "native extension missing for Rootwrought sweep preview"
	var normal:={"kind":7,"variant":""}
	Framework.mark_new(normal)
	if not Framework.marked(normal):return "complete Rootwrought not admitted by ordinary spawn"
	if not arena.PracticeEncounter.entries().any(func(row):return row.type=="Enemy" and row.kind==7 and row.name=="Rootwrought Colossus"):
		return "Rootwrought ordinary practice label"
	if not arena.is_practice_world() or arena.persistence_session.can_write():return "practice authority"
	arena.set_physics_process(false)
	arena.set_control("attacks",true)
	arena.set_control("movement",true)
	arena.set_control("invincible",false)
	if not arena.spawn_selection("Enemy",7,1,"Single",false).is_empty():return "real practice selector for Rootwrought"
	Clock.begin_stepped(10000)
	var result:=exercise(arena)
	if result.is_empty():result=verify_slam_interrupt(arena)
	Clock.end_stepped()
	if not result.is_empty():return result
	return verify_wickerthorn(arena)

static func exercise(arena: Node) -> String:
	var scout:Dictionary=arena.encounter.scout(0)
	if scout.get(Framework.MARKER,"")!=Framework.KIT:return "ordinary kit marker"
	var player:Dictionary=arena.players[1]
	player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
	scout.engaged=true
	if not lock_sweep(arena,scout,player):return "real scripted sweep selection"
	var sector:Dictionary=scout.attack.framework_release.sector
	if not is_equal_approx(float(sector.span),2.4) or scout.attack.cue!="Log sweep" or scout.attack.role!="enemy_sweep":return "warning matches broad sector"
	var from:=Vector3(sector.from.x,0,sector.from.y)
	var direction:=Vector3(sector.facing.x,0,sector.facing.y)
	player.pos=from+direction
	var hp:float=Vitals.current_hp(player)
	var code:int=arena.encounter.scout_codes(Clock.now())[0]
	arena.stage.ensure_enemy(arena.stage.support_models[0],arena.stage.scout_models[0],code)
	if arena.stage.scout_models[0].model.get_meta("prototype_enemy_id","")!="colossus":return "actual Stage selects Rootwrought prototype"
	advance_to(arena,int(scout.windup))
	if Vitals.current_hp(player)>=hp or scout.get("framework_recovery",0)<=Clock.now():return "real sweep damage and recovery"
	var sweep_damage:float=hp-Vitals.current_hp(player)
	var sweep_ready:int=scout.framework_cooldowns.colossus_stomp
	hp=Vitals.current_hp(player)
	arena.set_control("movement",false)
	advance_to(arena,int(scout.ready)-20)
	if not lock_slam(arena,scout,player) or Clock.now()>=sweep_ready:return "actual special-slot center slam while log sweep cools"
	var circle:Dictionary=scout.attack.framework_release.circle
	var mark:=Vector3(circle.center.x,0,circle.center.y)
	var captured:Dictionary=scout.attack.framework_release.duplicate(true)
	var origin:Vector3=scout.pos
	var due:int=scout.windup
	if not mark.is_equal_approx(player.pos) or scout.attack.cue!="Boulder slam" or scout.attack.role!="slam" or not is_equal_approx(float(circle.radius),1.65):
		return "actual locked target-local center and radius"
	var warnings:Array=arena.attack_hints_snapshot()
	var center_warnings:=warnings.filter(func(h):return h.role=="slam")
	if center_warnings.size()!=1 or not Vector3(center_warnings[0].to[0],0,center_warnings[0].to[2]).is_equal_approx(mark) or not is_equal_approx(float(center_warnings[0].radius),1.65):
		return "one exact center warning"
	var outer_warnings:=warnings.filter(func(h):return h.role=="rootwrought_wave_preview")
	if outer_warnings.size()!=1 or not Vector3(outer_warnings[0].to[0],0,outer_warnings[0].to[2]).is_equal_approx(mark) or not is_equal_approx(float(outer_warnings[0].radius),4.10):return "outer warning projects committed maximum wave extent"
	var visual:Dictionary=arena.stage.scout_models[0]
	arena.stage.ensure_enemy(arena.stage.support_models[0],visual,arena.encounter.scout_codes(Clock.now())[0])
	arena.stage.animate_enemy(arena.stage.support_models[0],visual,arena.stage.WILD_OFFSET+scout.pos,true,.2,Attacks.poses(warnings)[0])
	var rig: Node3D = visual.model.get_node("Windfall")
	var timber: int = rig.skeleton.find_bone("Timber")
	var lifted := Clock.now()+int((due-Clock.now())*.76)
	advance_to(arena,lifted)
	arena.stage.animate_enemy(arena.stage.support_models[0],visual,arena.stage.WILD_OFFSET+scout.pos,true,.2,Attacks.poses(arena.attack_hints_snapshot())[0])
	if rig.skeleton.get_bone_global_pose(rig.stone).origin.y<3.65 or rig.skeleton.get_bone_global_pose(timber).origin.x>-.95:return "real raised boulder tell uses its own arm"
	var encoded:=Codec.new().encode(arena.encounter.savepoint())
	if encoded.is_empty():return "captured circle is value-only encodable"
	scout.attack.framework_release.circle.center+=Vector2(.3,0)
	arena.enemy_framework.invalidate()
	if arena.enemy_framework.prepare():return "retargeted center refuses rebuild"
	arena.encounter.restore_savepoint(Codec.new().decode(encoded))
	arena.enemy_framework.invalidate()
	scout=arena.encounter.scout(0)
	scout.attack.framework_release.wave.outer+=.3
	if arena.enemy_framework.prepare():return "corrupted outer capture refuses rebuild"
	arena.encounter.restore_savepoint(Codec.new().decode(encoded))
	arena.enemy_framework.invalidate()
	scout=arena.encounter.scout(0)
	if not arena.enemy_framework.prepare() or scout.attack.framework_release!=captured:return "exact locked center restores after rebuild"
	var escape:=outside_center(arena,origin,mark)
	if not escape.is_finite():return "reachable center-evade fixture position"
	player.pos=escape
	advance_to(arena,due-20)
	if Vitals.current_hp(player)!=hp or scout.attack.to!=mark:return "no anticipation damage or target tracking after lock"
	player.pos=mark
	player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
	var since:int=arena.combat_event_serial
	var sequence:int=player.get("damage_seq",0)
	advance_to(arena,due)
	if hp-Vitals.current_hp(player)<=sweep_damage or int(player.get("damage_seq",0))!=sequence+1 or scout.pos!=origin or scout.framework_recovery<=Clock.now() or arena.enemy_hazards.size()!=1:
		print("Rootwrought center result ",{"hp_before":hp,"hp_after":Vitals.current_hp(player),"sweep_damage":sweep_damage,"sequence":sequence,"after_sequence":player.get("damage_seq",0),"position":scout.pos,"origin":origin,"recovery":scout.framework_recovery,"now":Clock.now(),"hazards":arena.enemy_hazards,"plan":captured})
		return "actual center heavy damage exactly once, grounded recovery, one expanding band"
	var heavy_damage:float=hp-Vitals.current_hp(player)
	var life:int=preload("res://player_lifecycle.gd").generation(player)
	if not arena.enemy_hazards[0].wave.contacts.has(life) or not is_equal_approx(float(arena.enemy_hazards[0].wave.front),1.65):return "center life receipt and outer wave starts at center edge"
	if center_receipts(arena,since,mark).size()!=1:return "one real center impact projection"
	arena.stage.ensure_enemy(arena.stage.support_models[0],visual,arena.encounter.scout_codes(Clock.now())[0])
	arena.stage.animate_enemy(arena.stage.support_models[0],visual,arena.stage.WILD_OFFSET+scout.pos,false,.2)
	var landing: Transform3D = rig.skeleton.get_bone_global_pose(rig.stone)
	if not landing.basis.get_scale().is_equal_approx(Vector3.ONE):return "retargeting must not stretch the stone"
	var grip: Transform3D = rig.skeleton.get_bone_global_pose(rig.wrist)
	var length: float = rig.skeleton.get_bone_global_rest(rig.stone).origin.distance_to(rig.skeleton.get_bone_global_rest(rig.wrist).origin)
	if (grip*(Vector3.UP*length)).distance_to(landing.origin)>.005:return "roots stay attached at impact"
	if rig.skeleton.to_global(landing.origin-Vector3.UP*rig.LANDING.y).distance_to(arena.stage.WILD_OFFSET+mark)>.05:return "actual boulder lands at the captured ground mark"
	var slam_ready:int=scout.framework_cooldowns.colossus_boulder_slam
	hp=Vitals.current_hp(player)
	player.pos=escape
	player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
	advance_to(arena,due+720)
	if center_receipts(arena,since,mark).size()!=1 or Vitals.current_hp(player)!=hp or not arena.enemy_hazards.is_empty():return "center contact cannot repeat even if the life moves into the expanding wave"
	hp=Vitals.current_hp(player)
	advance_to(arena,int(scout.ready)-20)
	if not lock_sweep(arena,scout,player):return "independent next sweep"
	sector=scout.attack.framework_release.sector
	from=Vector3(sector.from.x,0,sector.from.y)
	direction=Vector3(sector.facing.x,0,sector.facing.y)
	player.pos=from-direction
	player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
	advance_to(arena,int(scout.windup))
	if Vitals.current_hp(player)!=hp:return "moving behind sweep avoids damage"
	advance_to(arena,int(scout.ready)-20)
	if not lock_slam(arena,scout,player) or Clock.now()<slam_ready:return "second separately legal slam after its own cooldown"
	mark=scout.attack.to
	escape=outside_center(arena,scout.pos,mark)
	if not escape.is_finite():return "second reachable center-evade fixture position"
	player.pos=escape
	player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
	since=arena.combat_event_serial
	due=int(scout.windup)
	advance_to(arena,due)
	if Vitals.current_hp(player)!=hp or center_receipts(arena,since,mark).size()!=1 or arena.enemy_hazards.size()!=1:return "outer recipient avoids center and waits for expanding band"
	sequence=int(player.get("damage_seq",0))
	advance_to(arena,due+720)
	var weak_damage:float=hp-Vitals.current_hp(player)
	if weak_damage<=0 or weak_damage>=heavy_damage or int(player.get("damage_seq",0))!=sequence+1 or not arena.enemy_hazards.is_empty():return "outer swept band delivers one weaker actual contact and expires"
	hp=Vitals.current_hp(player)
	advance_to(arena,int(scout.ready)-20)
	if not lock_sweep(arena,scout,player):return "interruptible third sweep"
	due=int(scout.windup)
	if not Behaviors.interrupt(arena,scout,scout.pos,Clock.now()) or int(scout.windup)!=0:return "host interrupt cancels committed sweep"
	advance_to(arena,due)
	if Vitals.current_hp(player)!=hp:return "cancelled sweep cannot deal damage"
	# The preview must also honor the actual independent practice controls.
	arena.set_control("attacks",false)
	arena.set_control("movement",false)
	var at:Vector3=scout.pos
	advance_to(arena,maxi(Clock.now()+500,int(scout.ready)+500))
	if scout.pos!=at or int(scout.windup)!=0 or Vitals.current_hp(player)!=hp:return "disabled practice movement/attacks"
	arena.set_control("attacks",true)
	if not lock_sweep(arena,scout,player) or scout.pos!=at:return "stationary practice sweep"
	due=int(scout.windup)
	arena.set_control("attacks",false)
	advance_to(arena,due+100)
	if scout.pos!=at or int(scout.windup)!=0 or Vitals.current_hp(player)!=hp:return "disabling attacks cancels a committed practice sweep"
	arena.set_control("movement",true)
	arena.set_control("attacks",true)
	return ""

static func verify_slam_interrupt(arena:Node) -> String:
	arena.clear_enemies()
	arena.restore_health()
	arena.players[1].pos=Vector3.ZERO
	if not arena.spawn_selection("Enemy",7,1,"Single",false).is_empty():return "fresh actual slam interruption setup"
	arena.set_control("movement",false)
	var scout:Dictionary=arena.encounter.scout(0)
	var player:Dictionary=arena.players[1]
	scout.engaged=true
	if not lock_sweep(arena,scout,player):return "independent sweep for interruption setup"
	player.pos=outside_center(arena,scout.pos,player.pos)
	if not Vector3(player.pos).is_finite():return "reachable interruption setup evade"
	advance_to(arena,int(scout.windup))
	advance_to(arena,int(scout.ready)-20)
	if not lock_slam(arena,scout,player) or scout.mode!="stomp":return "real heavy combat mode reused by special slam"
	var mark:Vector3=scout.attack.to
	var due:int=scout.windup
	var since:int=arena.combat_event_serial
	var hp:float=Vitals.current_hp(player)
	if not Behaviors.interrupt(arena,scout,scout.pos,Clock.now()) or int(scout.windup)!=0:
		return "existing heavy attack interruption cancels the committed center"
	advance_to(arena,due)
	if Vitals.current_hp(player)!=hp or not center_receipts(arena,since,mark).is_empty() or not arena.enemy_hazards.is_empty() or scout.get("framework_cooldowns",{}).has("colossus_boulder_slam"):
		return "interrupted center must not hit, project a release or commit a cooldown"
	arena.clear_enemies()
	arena.set_control("movement",true)
	return ""

static func verify_wickerthorn(arena: Node) -> String:
	var normal:={"kind":4,"variant":""}
	Framework.mark_new(normal)
	if not Framework.marked(normal) or normal.framework_perched:return "ordinary Wickerthorn must admit grounded state before terrain-specific perch assignment"
	if not arena.PracticeEncounter.entries().any(func(row):return row.type=="Enemy" and row.kind==4 and row.name=="Wickerthorn · perches on real terrain seeds"):
		return "real terrain perch practice label"
	arena.restore_health()
	if not arena.spawn_selection("Enemy",4,1,"Single",false).is_empty():return "real practice selector for Wickerthorn"
	arena.set_control("movement",false)
	Clock.begin_stepped(15000)
	var result:=exercise_stab(arena)
	Clock.end_stepped()
	arena.set_control("movement",true)
	return result

static func exercise_stab(arena: Node) -> String:
	var scout:Dictionary=arena.encounter.scout(0)
	if scout.get(Framework.MARKER,"")!=Framework.KIT or scout.framework_perched:return "flat practice uses the actual detached ordinary Wickerthorn kit"
	var player:Dictionary=arena.players[1]
	player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
	scout.engaged=true
	if not lock_sweep(arena,scout,player):return "real scripted needle-stab selection"
	var sector:Dictionary=scout.attack.framework_release.sector
	if scout.attack.cue!="Needle stab" or scout.attack.role!="enemy_sweep" or not is_equal_approx(float(sector.span),.72) or not is_equal_approx(float(sector.radius),1.65):
		return "exact narrow warning and committed stab radius"
	var from:=Vector3(sector.from.x,0,sector.from.y)
	var direction:=Vector3(sector.facing.x,0,sector.facing.y)
	var hp:float=Vitals.current_hp(player)
	player.pos=from+direction*1.10
	var due:int=scout.windup
	var code:int=arena.encounter.scout_codes(Clock.now())[0]
	var visual:Dictionary=arena.stage.scout_models[0]
	arena.stage.ensure_enemy(arena.stage.support_models[0],visual,code)
	if visual.model.get_meta("prototype_enemy_id","")!="thornmaw":return "actual Stage selects Wickerthorn prototype"
	advance_to(arena,due-roundi(float(scout.attack.presentation_windup_ms)*.40))
	var pose:Dictionary=Attacks.poses(arena.attack_hints_snapshot())[0]
	arena.stage.animate_enemy(arena.stage.support_models[0],visual,arena.stage.WILD_OFFSET+scout.pos,true,.2,pose)
	var presentation:Node3D=visual.model.get_node("WickerthornPresentation")
	var retracted:Vector3=presentation.thorn_tip(int(pose.wicker_side))
	if presentation.presentation_mode!="stab" or retracted.z>.80:return "pre-contact authored needle retraction tell"
	# A real captured attack remains exact after the ephemeral adapter rebuild.
	arena.enemy_framework.invalidate()
	if not arena.enemy_framework.prepare() or scout.attack.framework_release.sector!=sector:return "stab commitment survives adapter rebuild"
	advance_to(arena,due-20)
	if Vitals.current_hp(player)!=hp:return "no damage before the stab releases"
	advance_to(arena,due)
	if Vitals.current_hp(player)>=hp or scout.pos!=from or scout.get("framework_recovery",0)<=Clock.now():return "one grounded hit and an actual recovery opening, not a leap"
	arena.stage.ensure_enemy(arena.stage.support_models[0],visual,arena.encounter.scout_codes(Clock.now())[0])
	var recovered:Dictionary=Attacks.poses(arena.attack_hints_snapshot())[0]
	arena.stage.animate_enemy(arena.stage.support_models[0],visual,arena.stage.WILD_OFFSET+scout.pos,false,.2,recovered)
	if presentation.presentation_mode!="recover" or presentation.thorn_tip(int(recovered.wicker_side)).z<retracted.z+.6:return "extended, exposed recovery pose"
	hp=Vitals.current_hp(player)
	advance_to(arena,int(scout.ready))
	if not lock_sweep(arena,scout,player):return "independent next needle stab"
	if int(scout.attack.wicker_side)==int(recovered.wicker_side):return "successive accepted stabs use the alternate thorn arm"
	sector=scout.attack.framework_release.sector
	from=Vector3(sector.from.x,0,sector.from.y)
	direction=Vector3(sector.facing.x,0,sector.facing.y)
	player.pos=from+direction.rotated(Vector3.UP,PI/2.0)*.95
	player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
	advance_to(arena,int(scout.windup))
	if Vitals.current_hp(player)!=hp:return "sidestep within radial reach but outside narrow stab avoids contact"
	return ""
