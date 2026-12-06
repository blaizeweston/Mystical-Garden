extends RefCounted
## Real air navigation, ground-certified seed drop and overlapping shell
## ring. A successful drop alone enables the stationary follow-up.
const Clock=preload("res://combat_clock.gd")
const Vitals=preload("res://player_vitals.gd")
const Conditions=preload("res://player_hit_conditions.gd")
const Attacks=preload("res://enemy_attack.gd")
const Feedback=preload("res://enemy_move_feedback.gd")
const Codec=preload("res://expedition_suspend_codec.gd")
const Terrain=preload("res://tests/support/terrain_case.gd")
const Shape=preload("res://assets/terrain_m02/terrain_feature_geometry.gd")
const Navigation=preload("res://assets/terrain_m02/wilds_combat_navigation.gd")
const Status=preload("res://combat_status.gd")
const Preview=preload("res://tests/support/cinder_wilt_preview_case.gd")
const Lob=preload("res://tests/support/nightbloom_lob_case.gd")
const Cast=preload("res://tests/support/lanternmaw_case.gd")
const LABEL:="Huskwhorl"

static func clear_ring(arena:Node,at:Vector3) -> bool:
	if not arena.battlefield.can_spawn(at):return false
	for point in Feedback.shell_centers(at,at+Vector3.BACK*1.6):
		if arena.battlefield.occupied(point,.75) or not arena.battlefield.clear_line(at,point,.12):return false
	return true

static func drop_point(arena:Node,origin:Vector3) -> Vector3:
	for i in 16:
		var at:=origin+Vector3(cos(i*TAU/16.0),0,sin(i*TAU/16.0))*3.0
		if clear_ring(arena,at) and arena.battlefield.dash(origin,at).distance_to(at)<.05:return at
	return Vector3.INF

static func verify(arena:Node) -> String:
	var reason:=Preview.setup(arena,8,LABEL,true)
	if not reason.is_empty():return reason
	Clock.begin_stepped(180000)
	reason=flight(arena)
	if reason.is_empty():
		arena.restore_health()
		reason=exercise(arena) if fresh(arena) else "fresh roster after isolated flight surface"
	Clock.end_stepped()
	arena.set_control("movement",true);arena.set_control("attacks",true)
	return reason

static func ring_hints(arena:Node) -> Array:
	return arena.attack_hints_snapshot().filter(func(h):return h.role=="shell_ring")

static func accepted_ring(arena:Node,since:int) -> Array:
	return Preview.release_events(arena,since).filter(func(e):return e.shape=="shell_ring")

static func fresh(arena:Node) -> bool:
	arena.clear_enemies()
	arena.players[1].pos=Vector3.ZERO
	arena.players[1].facing=Vector3.BACK
	if not arena.spawn_selection("Enemy",8,1,"Single",false).is_empty():return false
	arena.encounter.scout(0).engaged=true
	arena.players[1][Conditions.STATE]=arena.players[1][Conditions.STATE].clear_grace()
	return true


## Use the actual normal practice encounter and shared navigation. The
## bounded moat and low rubble force a genuine distinction from walking;
## the connected dry route around them certifies the landing for melee.
static func air_floor(field:RefCounted) -> void:
	var low:=Shape.shape("fixture_low","rock",Terrain.rectangle(-2.8,-4.8,-2.2,4.8))
	low.cover_role=Shape.LOW_RUBBLE
	var tall:=Shape.shape("fixture_tall","wall",Terrain.rectangle(2.0,3.0,4.0,3.6))
	var wet:=Shape.shape("fixture_moat","water",Terrain.rectangle(-.85,-5.0,.85,5.0))
	Terrain.area(field,Terrain.rectangle(-12,-12,12,12),[low,tall],[wet])
	var layout:Dictionary=field.ground.layout
	layout.trail_network.nodes={"arrival":Vector2(-4,0),"exit_gate":Vector2(4,0)}
	var path:=PackedVector2Array([Vector2(-4,0),Vector2(-4,-7),Vector2(4,-7),Vector2(4,0)])
	layout.paths=[Shape.ribbon("dry_route","trail",path,PackedFloat32Array([1.2,1.2,1.2,1.2]))]
	layout.trail_network.edges=[{"id":"dry_route","from":"arrival","to":"exit_gate","width":1.2}]
	field.navigation_graph=Navigation.new(field.ground)


static func flight(arena:Node) -> String:
	var field:RefCounted=arena.battlefield
	var saved_layout:Dictionary=field.generated
	var saved_surface:RefCounted=field.ground
	var saved_navigation:RefCounted=field.navigation_graph
	air_floor(field)
	arena.enemy_framework.invalidate()
	var reason:=exercise_flight(arena)
	arena.clear_enemies()
	field.generated=saved_layout
	field.ground=saved_surface
	field.navigation_graph=saved_navigation
	arena.enemy_framework.invalidate()
	return reason


static func exercise_flight(arena:Node) -> String:
	var field:RefCounted=arena.battlefield
	var scout:Dictionary=arena.encounter.scout(0)
	var player:Dictionary=arena.players[1]
	var bridge=arena.enemy_framework
	var start:=Vector3(-4.2,0,0)
	var goal:=Vector3(6,0,0)
	var land:=Vector3(2.65,0,0)
	if not field.connected() or not field.can_spawn(land) or field.can_spawn(Vector3.ZERO) or field.dash(start,goal).distance_to(goal)<.05:return "flight fixture certifies a dry connected landing but not water travel by foot"
	scout.pos=start
	player.pos=goal
	scout.engaged=true
	arena.set_control("movement",true)
	arena.set_control("attacks",false)
	if not bridge.prepare():return "real marked flight adapter"
	# One actual host tick adopts the actor so the native layer is live.
	Lob.step(arena)
	if not bridge.huskwhorl_air_clear(0,start,goal) or not bridge.huskwhorl_landing_clear(0,Vector3.ZERO,land):return "air sweep across water and low rubble with dry destination"
	if bridge.huskwhorl_landing_clear(0,start,Vector3.ZERO):return "cannot ground a drop in water"
	var isolated:=Vector3(-10,0,9)
	if field.occupied(isolated,.64) or field.can_spawn(isolated) or not bridge.huskwhorl_air_clear(0,start,isolated) or bridge.huskwhorl_landing_clear(0,start,isolated):return "clear airborne floor is not automatically a certified ground landing"
	var wall_start:=Vector3(3,0,1.5)
	var wall_end:=Vector3(3,0,4.9)
	if not bridge.huskwhorl_air_clear(0,wall_start,wall_start) or not bridge.huskwhorl_air_clear(0,wall_end,wall_end) or bridge.huskwhorl_air_clear(0,wall_start,wall_end) or bridge._admit_movement(0,wall_start,wall_end)!=wall_start:return "continuous air admission cannot tunnel through tall cover"
	if bridge.huskwhorl_air_clear(0,Vector3(11,0,0),Vector3(12.5,0,0)):return "air clearance retains the arena edge"
	# Directly applied root holds the marked flyer; ground fields use the
	# separate airborne/grounded state.
	var held:Vector3=scout.pos
	Status.root(arena,0,Clock.now()+220)
	for _i in 10:Lob.step(arena)
	if not Vector3(scout.pos).is_equal_approx(held):return "applied host root cannot be bypassed by air movement"
	arena.set_control("movement",false)
	for _i in 20:Lob.step(arena)
	if not Vector3(scout.pos).is_equal_approx(held):return "disabling movement also holds the marked flyer"
	arena.set_control("movement",true)
	var over_low:=false
	var water_pos:=Vector3.INF
	for _i in 720:
		var prior:Vector3=scout.pos
		Lob.step(arena)
		var at:Vector3=scout.pos
		if not bridge.huskwhorl_air_clear(0,prior,at):return "every admitted native step retains continuous air clearance"
		if at.x>-2.8 and at.x<-2.2 and absf(at.z)<4.8:over_low=field.occupied(at,.34)
		if at.x>0 and at.x<.75 and absf(at.z)<4.5 and field.occupied(at,.34):water_pos=at
		if at.x>1.35:break
	if not over_low or not water_pos.is_finite() or float(scout.pos.x)<=1.35:
		print("HUSKWHORL_FLIGHT_OBSERVED ",scout.pos," rubble=",over_low," water=",water_pos)
		return "real scripted host motion crosses both low rubble and moat"
	print("HUSKWHORL_FLIGHT ",start," via ",water_pos," -> ",scout.pos)
	# Re-create a real airborne pose sampled during the successful chase.
	# No artificial ready/cooldown or selected release is injected.
	scout.pos=water_pos
	player.pos=water_pos+Vector3.RIGHT*3.25
	arena.enemy_framework.invalidate()
	arena.set_control("attacks",true)
	player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
	if not field.can_spawn(player.pos) or not Cast.lock_attack(arena,scout,"wasp_skirmish"):return "normal scripted drop from a real airborne position"
	var capture:Dictionary=scout.attack.framework_release
	var mark:Vector3=scout.attack.to
	var origin:Vector3=scout.attack.from
	if not field.occupied(origin,.34) or not field.can_spawn(mark) or field.dash(origin,mark).distance_to(mark)<.05 or capture.landing!=capture.aim:return "air-to-ground warning captures a point foot travel cannot reach directly"
	var hp:float=Vitals.current_hp(player)
	var since:int=arena.combat_event_serial
	var due:int=scout.windup
	Lob.advance_to(arena,due-20)
	if not Vector3(scout.pos).is_equal_approx(origin) or Vitals.current_hp(player)!=hp:return "airborne approach holds until committed drop"
	player.pos=mark
	Lob.advance_to(arena,due)
	var releases:=Preview.release_events(arena,since)
	if not Vector3(scout.pos).is_equal_approx(mark) or Vitals.current_hp(player)>=hp or releases.size()!=1 or releases[0].shape!="seed_drop":return "actual air-to-ground landing and accepted contact"
	print("HUSKWHORL_LANDING ",origin," -> ",mark," hp=",hp," -> ",Vitals.current_hp(player))
	# The grounded second beat must occur even when the player leaves reach.
	player.pos=Vector3(8,0,-8)
	if not Cast.lock_attack(arena,scout,"huskwhorl_shell_ring"):return "mandatory ground ring after airborne landing"
	if not Vector3(scout.pos).is_equal_approx(mark):return "grounded recovery never follows a retreating player"
	player.pos=mark
	hp=Vitals.current_hp(player)
	Lob.advance_to(arena,int(scout.windup))
	if Vitals.current_hp(player)!=hp:return "safe center after an actual airborne drop"
	# Independently reproduce an obstructed committed air-to-ground path
	# after its genuine cooldown; never force a new legal attack.
	arena.set_control("attacks",false)
	arena.set_control("movement",false)
	player.pos=Vector3(-8,0,-8)
	Lob.advance_to(arena,maxi(int(scout.ready),int(scout.framework_cooldowns.wasp_skirmish)))
	scout.pos=water_pos
	player.pos=water_pos+Vector3.RIGHT*3.25
	arena.enemy_framework.invalidate()
	arena.set_control("movement",true)
	arena.set_control("attacks",true)
	if not Cast.lock_attack(arena,scout,"wasp_skirmish"):return "second actual airborne lock after the real cooldown"
	origin=scout.attack.from
	mark=scout.attack.to
	var middle:Vector3=origin.lerp(mark,.52)
	Terrain.add_wall(field,Rect2(Vector2(middle.x-.14,middle.z-.85),Vector2(.28,1.7)))
	if field.occupied(mark,.64) or not field.can_spawn(mark) or bridge.huskwhorl_air_clear(0,origin,mark):return "changed tall cover blocks the flight path but not the marked dry destination"
	hp=Vitals.current_hp(player)
	player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
	since=arena.combat_event_serial
	Lob.advance_to(arena,int(scout.windup))
	if not Vector3(scout.pos).is_equal_approx(origin) or Vitals.current_hp(player)!=hp or not Preview.release_events(arena,since).is_empty():return "blocked committed air path cannot teleport or deal damage"
	return ""

static func exercise(arena:Node) -> String:
	var scout:Dictionary=arena.encounter.scout(0)
	var player:Dictionary=arena.players[1]
	arena.set_control("movement",true)
	player.pos=drop_point(arena,scout.pos)
	if not Vector3(player.pos).is_finite() or not Cast.lock_attack(arena,scout,"wasp_skirmish"):return "actual legal ground-certified drop"
	var origin:Vector3=scout.attack.from
	var mark:Vector3=scout.attack.to
	var direction:Vector3=(mark-origin).normalized()
	var capture:Dictionary=scout.attack.framework_release.duplicate(true)
	if capture.attack!=0 or capture.points.size()!=1 or capture.points[0]!=capture.landing or capture.circle.center!=capture.landing or not is_equal_approx(float(capture.circle.radius),1.15) or not arena.battlefield.can_spawn(mark):return "exact reachable marked landing"
	var warnings:Array=arena.attack_hints_snapshot().filter(func(h):return h.get("cue","")=="Seed drop")
	if warnings.size()!=1 or warnings[0].role!="pounce" or warnings[0].pose!="husk_drop" or not Lob.world_point(warnings[0].to).is_equal_approx(mark) or not is_equal_approx(float(warnings[0].radius),1.15):return "distinct target-local drop warning"
	var visual:Dictionary=arena.stage.scout_models[0]
	var root:Node3D=arena.stage.support_models[0]
	arena.stage.ensure_enemy(root,visual,arena.encounter.scout_codes(Clock.now())[0])
	if visual.model.get_meta("prototype_enemy_id","")!="wasp":return "Stage selects Huskwhorl"
	arena.stage.animate_enemy(root,visual,arena.stage.WILD_OFFSET+origin,true,.25,Attacks.poses(warnings)[0])
	var art:Node3D=visual.model.get_node("HuskwhorlPresentation")
	if art.mode!="drop_tell" or art.seed.global_position.y-root.global_position.y<1.0:return "seed gathers before the actual drop"
	var hp:float=Vitals.current_hp(player)
	var slow:int=player[Conditions.STATE].slow_until_ms()
	var due:int=scout.windup
	var since:int=arena.combat_event_serial
	player.pos=origin.lerp(mark,.4)
	Lob.advance_to(arena,due-20)
	if Vitals.current_hp(player)!=hp or scout.pos.distance_to(origin)>.05 or not Preview.release_events(arena,since).is_empty():return "no early motion or damage along the approach"
	var saved:=Codec.new().encode(arena.encounter.savepoint())
	if saved.is_empty():return "drop commitment serializes"
	scout.attack.framework_release.circle.radius+=.5
	arena.enemy_framework.invalidate()
	if arena.enemy_framework.prepare():return "altered drop capture fails closed"
	arena.encounter.restore_savepoint(Codec.new().decode(saved))
	arena.enemy_framework.invalidate();scout=arena.encounter.scout(0)
	if not arena.enemy_framework.prepare() or scout.attack.framework_release!=capture:return "exact drop capture rebuild"
	player.pos=mark
	Lob.advance_to(arena,due)
	var events:=Preview.release_events(arena,since)
	if Vitals.current_hp(player)>=hp or player[Conditions.STATE].slow_until_ms()!=slow or scout.pos.distance_to(mark)>.05 or events.size()!=1 or events[0].shape!="seed_drop" or not Lob.world_point(events[0].to).is_equal_approx(mark) or not is_equal_approx(float(events[0].reach),1.15):return "actual target-local seed drop, no new slow or lane hit"
	var drop_recovery:int=scout.ready
	var drop_deadline:int=scout.framework_cooldowns.wasp_skirmish
	if drop_deadline<=drop_recovery or drop_recovery<=Clock.now():return "real recovery before separate ring"
	arena.stage.ensure_enemy(root,visual,arena.encounter.scout_codes(Clock.now())[0])
	arena.stage.animate_enemy(root,visual,arena.stage.WILD_OFFSET+scout.pos,false,.25,Attacks.poses(arena.attack_hints_snapshot()).get(0,{}))
	if root.position.distance_to(arena.stage.WILD_OFFSET+mark)>.05 or art.mode!="drop_land" or art.seed.global_position.y-root.global_position.y>.52:return "accepted body is visibly low at the actual landing"
	hp=Vitals.current_hp(player)
	player.pos=mark+direction*5.0
	Lob.advance_to(arena,drop_recovery-20)
	if int(scout.windup)>0 or Vitals.current_hp(player)!=hp or not Vector3(scout.pos).is_equal_approx(mark):return "full grounded ring opening"
	if not Cast.lock_attack(arena,scout,"huskwhorl_shell_ring"):return "real scripted close ring slot"
	capture=scout.attack.framework_release.duplicate(true)
	var spots:Array=scout.attack.patches.duplicate()
	if capture.attack!=3 or capture.hazard_slots!=0 or spots.size()!=8 or scout.attack.mode!="husk_ring":return "one captured connected ring, no hazard budget"
	for index in spots.size():
		if not is_equal_approx(Vector3(spots[index]).distance_to(mark),1.6) or Vector3(spots[index]).distance_to(spots[(index+1)%spots.size()])>=1.5:return "actual overlapping authored spots leave safe center"
	warnings=ring_hints(arena)
	if warnings.size()!=1 or warnings[0].pose!="husk_ring" or not is_equal_approx(float(warnings[0].width),.75) or not is_equal_approx(float(warnings[0].radius),2.35):return "one distinct exact ring warning"
	var centers:=Feedback.shell_hint_centers(warnings[0])
	for index in spots.size():
		if not centers[index].is_equal_approx(spots[index]):return "warning uses the actual ring points"
	arena.stage.ensure_enemy(root,visual,arena.encounter.scout_codes(Clock.now())[0])
	arena.stage.animate_enemy(root,visual,arena.stage.WILD_OFFSET+scout.pos,true,.25,Attacks.poses(warnings)[0])
	if art.mode!="ring_tell" or art.seed.global_position.y-root.global_position.y>.52:return "two shells prepare low rather than repeating the drop tell"
	due=int(scout.windup);since=arena.combat_event_serial
	# True overlapping lobe midpoint, not an artificial duplicated hit.
	player.pos=Vector3(spots[0]).lerp(spots[1],.5)
	player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
	saved=Codec.new().encode(arena.encounter.savepoint())
	if saved.is_empty():return "ring commitment serializes"
	scout.attack.framework_release.points[2]+=Vector2(.2,0)
	arena.enemy_framework.invalidate()
	if arena.enemy_framework.prepare():return "altered lobe capture refuses rebuild"
	arena.encounter.restore_savepoint(Codec.new().decode(saved))
	arena.enemy_framework.invalidate();scout=arena.encounter.scout(0)
	if not arena.enemy_framework.prepare() or scout.attack.framework_release!=capture:return "exact ring capture survives rebuild"
	Lob.advance_to(arena,due-20)
	if Vitals.current_hp(player)!=hp or not accepted_ring(arena,since).is_empty():return "no early ring contact"
	var seq:int=int(player.get("damage_seq",0))
	Lob.advance_to(arena,due)
	events=accepted_ring(arena,since)
	if Vitals.current_hp(player)>=hp or int(player.get("damage_seq",0))!=seq+1 or events.size()!=1 or not arena.enemy_hazards.is_empty() or int(scout.framework_cooldowns.wasp_skirmish)!=drop_deadline:return "overlapping leaves one accepted hit and distinct cooldown"
	var event:Dictionary=events[0]
	var actual_centers:=Feedback.shell_centers(Lob.world_point(event.from),Lob.world_point(event.to))
	if not is_equal_approx(float(event.width),.75) or not actual_centers.all(func(a):return spots.any(func(b):return Vector3(b).is_equal_approx(a))):return "accepted event reconstructs exact same eight spots"
	var mesh:=ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	Feedback.paint_release(arena.stage.get_node("CombatEffects"),mesh,event,Lob.world_point(event.from),Lob.world_point(event.to),0.0)
	mesh.surface_end()
	if mesh.get_surface_count()!=1:return "nonempty actual phase-zero ring geometry"
	arena.stage.ensure_enemy(root,visual,arena.encounter.scout_codes(Clock.now())[0])
	arena.stage.animate_enemy(root,visual,arena.stage.WILD_OFFSET+scout.pos,false,.25,Attacks.poses(arena.attack_hints_snapshot()).get(0,{}))
	if art.mode!="ring_recovery" or art.seed.global_position.y-root.global_position.y>.52 or art.spread<.99:return "low extended shells during actual recovery"
	var ring_deadline:int=scout.framework_cooldowns.huskwhorl_shell_ring
	hp=Vitals.current_hp(player)
	# Repeat the intended drop -> ring cycle at the real cooldowns. Once
	# both slots are ready, the approved scripted selector prioritizes
	# basic even below its minimum range; do not fake a special intent.
	player.pos=drop_point(arena,scout.pos)
	if not Vector3(player.pos).is_finite():return "second reachable drop point"
	Lob.advance_to(arena,maxi(drop_deadline,int(scout.ready))-20)
	arena.set_control("movement",true)
	if not Cast.lock_attack(arena,scout,"wasp_skirmish"):return "second actual scripted drop"
	origin=scout.attack.from;mark=scout.attack.to
	direction=(mark-origin).normalized()
	player.pos=origin.lerp(mark,.4)
	since=arena.combat_event_serial
	Lob.advance_to(arena,int(scout.windup))
	if Vitals.current_hp(player)!=hp or scout.pos.distance_to(mark)>.05 or Preview.release_events(arena,since).size()!=1:return "evading the second drop's actual landing"
	player.pos=mark+direction*1.60
	var next_ring_at:=maxi(ring_deadline,int(scout.ready))
	if next_ring_at>=int(scout.framework_cooldowns.wasp_skirmish):return "real ring availability within next drop cooldown"
	Lob.advance_to(arena,next_ring_at-20)
	if not Cast.lock_attack(arena,scout,"huskwhorl_shell_ring"):return "second cycle's independent actual ring"
	player.pos=mark
	player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
	since=arena.combat_event_serial
	Lob.advance_to(arena,int(scout.windup))
	if Vitals.current_hp(player)!=hp or accepted_ring(arena,since).size()!=1:return "safe center genuinely evades accepted ring"
	# Actual normal weapon queue, contact owner and temporary enemy HP;
	# a player can strike in the clear center during the real opening.
	player.pos=mark+direction*.60
	player.mouse_aim=true;player.facing=-direction;player.aim_direction=-direction
	var enemy_hp:int=arena.encounter.hp(0)
	if not arena.weapon_attacks.try_start(arena.weapon_attack_world,1,player.pos,Clock.now()):return "melee input admitted inside safe center"
	var limit:=Clock.now()+1000
	while Clock.now()<limit and arena.encounter.hp(0)==enemy_hp:
		Lob.step(arena);arena.weapon_attacks.advance(arena.weapon_attack_world,Clock.now())
	if arena.encounter.hp(0)>=enemy_hp:return "actual melee contact lands from the center"
	if not fresh(arena):return "fresh drop interruption roster"
	scout=arena.encounter.scout(0);arena.set_control("movement",true)
	player.pos=drop_point(arena,scout.pos)
	if not Vector3(player.pos).is_finite() or not Cast.lock_attack(arena,scout,"wasp_skirmish"):return "next drop for disabled movement"
	origin=scout.attack.from;player.pos=scout.attack.to
	hp=Vitals.current_hp(player);since=arena.combat_event_serial
	arena.set_control("movement",false)
	Lob.advance_to(arena,int(scout.windup))
	if scout.pos.distance_to(origin)>.05 or Vitals.current_hp(player)!=hp or not Preview.release_events(arena,since).is_empty():return "movement-disabled drop cannot strike at a distant mark"
	# The blocked drop consumes recovery, but cannot enable a ring.
	if int(scout.get("framework_sequence",0))!=0:return "blocked drop cannot enable a ring"
	arena.set_control("movement",true)
	arena.set_control("attacks",false)
	Lob.advance_to(arena,int(scout.framework_cooldowns.wasp_skirmish)-20)
	arena.set_control("attacks",true)
	player.pos=drop_point(arena,scout.pos)
	if not Vector3(player.pos).is_finite() or not Cast.lock_attack(arena,scout,"wasp_skirmish"):return "fresh accepted drop for obstructed ring"
	mark=scout.attack.to
	player.pos=mark
	Lob.advance_to(arena,int(scout.windup))
	if not Cast.lock_attack(arena,scout,"huskwhorl_shell_ring"):return "fresh grounded ring before obstruction"
	spots=scout.attack.patches.duplicate()
	var blocked:Vector3=spots[0]
	Terrain.add_wall(arena.battlefield,Rect2(Vector2(blocked.x-.25,blocked.z-.25),Vector2(.5,.5)))
	if not arena.battlefield.occupied(blocked,.75):return "actual terrain invalidates one ring lobe"
	player.pos=spots[1]
	hp=Vitals.current_hp(player);since=arena.combat_event_serial
	Lob.advance_to(arena,int(scout.windup))
	if Vitals.current_hp(player)!=hp or not accepted_ring(arena,since).is_empty() or not ring_hints(arena).is_empty():return "obstruction refuses the whole ring rather than unmarked partial contact"
	arena.clear_enemies()
	return ""
