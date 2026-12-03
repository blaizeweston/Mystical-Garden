extends RefCounted
## Incomplete kit: real approved submove, authorized practice only.
const Framework=preload("res://enemy_framework_encounter.gd")
const Clock=preload("res://combat_clock.gd")
const Vitals=preload("res://player_vitals.gd")
const Conditions=preload("res://player_hit_conditions.gd")
const Behaviors=preload("res://enemy_behaviors.gd")

static func step(arena: Node) -> void:
	Clock.step()
	arena.tick_enemies(1.0/60.0,Clock.now())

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

static func verify(arena: Node) -> String:
	if not Framework.available():return "native extension missing for Rootwrought sweep preview"
	var normal:={"kind":7,"variant":""}
	Framework.mark_new(normal)
	if Framework.marked(normal):return "incomplete Rootwrought admitted by ordinary spawn"
	if not arena.is_practice_world() or arena.persistence_session.can_write():return "practice authority"
	arena.set_physics_process(false)
	arena.set_control("attacks",true)
	arena.set_control("movement",true)
	arena.set_control("invincible",false)
	if not arena.spawn_selection("Enemy",7,1,"Single",false).is_empty():return "real practice selector for Rootwrought"
	Clock.begin_stepped(10000)
	var result:=exercise(arena)
	Clock.end_stepped()
	if not result.is_empty():return result
	return verify_wickerthorn(arena)

static func exercise(arena: Node) -> String:
	var scout:Dictionary=arena.encounter.scout(0)
	if scout.get(Framework.MARKER,"")!=Framework.PREVIEW_KIT:return "practice-only preview marker"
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
	hp=Vitals.current_hp(player)
	advance_to(arena,int(scout.ready))
	if not lock_sweep(arena,scout,player):return "independent next sweep"
	sector=scout.attack.framework_release.sector
	from=Vector3(sector.from.x,0,sector.from.y)
	direction=Vector3(sector.facing.x,0,sector.facing.y)
	player.pos=from-direction
	player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
	advance_to(arena,int(scout.windup))
	if Vitals.current_hp(player)!=hp:return "moving behind sweep avoids damage"
	advance_to(arena,int(scout.ready))
	if not lock_sweep(arena,scout,player):return "interruptible third sweep"
	var due:int=scout.windup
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

static func verify_wickerthorn(arena: Node) -> String:
	var normal:={"kind":4,"variant":""}
	Framework.mark_new(normal)
	if Framework.marked(normal):return "incomplete Wickerthorn admitted by ordinary spawn"
	if not arena.PracticeEncounter.entries().any(func(row):return row.type=="Enemy" and row.kind==4 and row.name=="Wickerthorn · ground stab preview"):
		return "ground-only preview label"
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
	if scout.get(Framework.MARKER,"")!=Framework.PREVIEW_KIT:return "Wickerthorn practice-only marker"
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
	arena.stage.animate_enemy(arena.stage.support_models[0],visual,arena.stage.WILD_OFFSET+scout.pos,true,.2,scout.attack)
	var needles:Node3D=visual.model.get_node("Canes/NeedleArms")
	if needles.scale.z>=1.0:return "pre-contact needle retraction tell"
	# A real captured attack remains exact after the ephemeral adapter rebuild.
	arena.enemy_framework.invalidate()
	if not arena.enemy_framework.prepare() or scout.attack.framework_release.sector!=sector:return "stab commitment survives adapter rebuild"
	advance_to(arena,due-20)
	if Vitals.current_hp(player)!=hp:return "no damage before the stab releases"
	advance_to(arena,due)
	if Vitals.current_hp(player)>=hp or scout.pos!=from or scout.get("framework_recovery",0)<=Clock.now():return "one grounded hit and an actual recovery opening, not a leap"
	arena.stage.ensure_enemy(arena.stage.support_models[0],visual,arena.encounter.scout_codes(Clock.now())[0])
	arena.stage.animate_enemy(arena.stage.support_models[0],visual,arena.stage.WILD_OFFSET+scout.pos,false,.2)
	if needles.scale.z<1.4:return "extended, exposed recovery pose"
	hp=Vitals.current_hp(player)
	advance_to(arena,int(scout.ready))
	if not lock_sweep(arena,scout,player):return "independent next needle stab"
	sector=scout.attack.framework_release.sector
	from=Vector3(sector.from.x,0,sector.from.y)
	direction=Vector3(sector.facing.x,0,sector.facing.y)
	player.pos=from+direction.rotated(Vector3.UP,PI/2.0)*.95
	player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
	advance_to(arena,int(scout.windup))
	if Vitals.current_hp(player)!=hp:return "sidestep within radial reach but outside narrow stab avoids contact"
	return ""
