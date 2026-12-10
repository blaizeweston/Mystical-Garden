extends RefCounted
## World integration for ordinary weapon attacks. The queue owns scheduled
## attacks; this port exposes facts and explicit operations, never actor records.
## Collision/damage remain with WeaponContact, OutgoingHits and the terrain API.
const Actions = preload("res://player_weapon_actions.gd")
const Lifecycle = preload("res://player_lifecycle.gd")
const Life = preload("res://expedition_life.gd")
const Motion = preload("res://weapon_motion.gd")
const Contact = preload("res://weapon_contact.gd")
const Hurt = preload("res://enemy_hurtbox.gd")
const Mouse = preload("res://mouse_combat.gd")
const Events = preload("res://combat_action_events.gd")
const Spirit = preload("res://spirit_affinity.gd")
const Outgoing = preload("res://outgoing_hits.gd")
const Frames = preload("res://weapon_frames.gd")
const Classes = preload("res://class_catalog.gd")
const Tether=preload("res://threadbloom_targeting.gd")
var _world: Node

func _init(world: Node) -> void:
	_world = world

func start_facts(peer: int, now: int) -> Dictionary:
	var actor: Dictionary = _world.players.get(peer, {})
	if not _world.multiplayer.is_server() or not Life.alive(actor): return {}
	if not actor[Actions.STATE].ready(now): return {}
	return {"form":Motion.form(actor), "mouse":bool(actor.get("mouse_aim", false))}

func charge_facts(peer: int, now: int) -> Dictionary:
	var actor: Dictionary=_world.players.get(peer,{})
	if not _world.multiplayer.is_server() or not Life.alive(actor) or not _world.persistence_session.can_simulate():return {}
	var form:=Motion.form(actor)
	var facts:Dictionary={"form":form}
	if not preload("res://expedition_participation.gd").is_wild(actor) or now<maxi(int(actor.get("cast_until",0)),int(actor.get("core_cast_until",0))):return {}
	var state: RefCounted=actor[Actions.STATE]
	var step: int=state.next_basic_step(facts.form)
	return {"form":facts.form,"epoch":_world.participation.epoch(),"life":Lifecycle.generation(actor),"binding":_world.network_session.binding(peer),"sequence":state.sequence(),"ready_at":state.ready_at_ms(),"clip":Motion.basic_variant(facts.form,step).get("clip",Motion.profile(facts.form).clip),"reach":_world.combat_build(actor).basic_stats().reach}

func charge_current(peer: int, row: Dictionary, now: int) -> bool:
	if not current(peer,row.epoch,row.life,row.binding) or not _world.persistence_session.can_simulate():return false
	var actor: Dictionary=_world.players[peer]
	return preload("res://expedition_participation.gd").is_wild(actor) and Motion.form(actor)==row.form and actor[Actions.STATE].sequence()==row.sequence and now>=maxi(int(actor.get("cast_until",0)),int(actor.get("core_cast_until",0)))

func charge_origin(peer: int) -> Vector3:
	return _world.players[peer].pos

func maintained_current(peer:int,row:Dictionary,now:int)->bool:
	if not charge_current(peer,row,now):return false
	var input:Dictionary=_world.mouse_controls.states.get(peer,{})
	return bool(input.get("held",false)) and int(input.get("hold_serial",0))==int(row.input_id) and now-int(input.get("at",-1))<=Mouse.MAX_AGE

func maintained_deadline(peer:int)->Dictionary:
	var actor:Dictionary=_world.players[peer]
	var state=actor[Actions.STATE]
	return {"sequence":state.sequence(),"ready_at":state.ready_at_ms(),"reach":_world.combat_build(actor).basic_stats().reach}

func held_reach(peer:int)->float:
	return float(_world.combat_build(_world.players[peer]).basic_stats().reach)

func tether_connection(peer:int,reach:float,previous:Dictionary={}) -> Dictionary:
	var actor:Dictionary=_world.players[peer]
	var input:Dictionary=_world.mouse_controls.states.get(peer,{})
	var aim:Vector3=actor.get("aim_direction",actor.facing) if actor.get("mouse_aim",false) else actor.facing
	return Tether.choose(_world,actor.pos,aim,float(input.get("cursor_distance",-1.0)),reach,previous)

func tether_event(peer:int,kind:String,target:Dictionary)->void:
	preload("res://diagnostic_journal.gd").event("combat","threadbloom_connection",{"actor":peer,"transition":kind,"target":target.id,"spawn":target.token,"epoch":_world.participation.epoch()})

func maintained_pose(peer:int,row:Dictionary,now:int)->Dictionary:
	var actor:Dictionary=_world.players[peer]
	var profile:=Motion.profile(row.form)
	var interval:=maxi(1,int(row.next)-maxi(int(row.last_pulse),int(row.started)))
	var result:Dictionary={"active":true,"maintaining":true,"phase":clampf(float(now-maxi(int(row.last_pulse),int(row.started)))/interval,0.0,1.0),"combo":int(row.sequence),"duration":interval,"reach":float(row.reach),"direction":actor.get("aim_direction",actor.facing),"aim_live":true,"clip":row.clip,"delivery":profile.delivery,"span":profile.span,"form":"weapon"}
	if Motion.is_tether(str(row.form)):
		if not Tether.valid(_world,actor.pos,float(row.reach),row.tether):return {}
		result.tether_point=_world.enemy_position(int(row.tether.id))
		result.direction=Vector3(actor.pos).direction_to(result.tether_point)
		result.aim_live=false
		result.tether_pulsed=int(row.last_pulse)>=0
	return result

func charge_pose(peer: int, row: Dictionary, fraction: float) -> Dictionary:
	var actor: Dictionary=_world.players[peer]
	var profile:=Motion.profile(row.form)
	var settings:=Motion.charge_profile(row.form)
	var phase:=float(settings.hold_phase)*fraction
	# Bow draw glows only in the timing window. Once overheld, the projected
	# pose eases slightly out of the ready-highlight range, without losing charge.
	if row.form=="bow" and int(row.get("elapsed_ms",0))>int(settings.get("timed_max_ms",2147483647)):phase=minf(phase,.44)
	return {"active":true,"charging":true,"phase":phase,"combo":int(row.sequence)+1,"duration":int(settings.max_ms),"reach":float(row.reach)+float(settings.bonus_reach)*fraction,"direction":actor.get("aim_direction",actor.facing),"aim_live":true,"clip":row.clip,"delivery":profile.delivery,"span":profile.span,"form":"weapon"}

func capture_attack(peer: int, now: int) -> Dictionary:
	var actor: Dictionary = _world.players[peer]
	var stats: Dictionary = _world.combat_build(actor).basic_stats()
	var weapon_form := Motion.form(actor)
	if weapon_form == "ring":
		stats.reach = preload("res://warden_ranger_cards.gd").disc_reach(stats)
	if Motion.form(actor) == "spear" and _world.developer_tuning != null and _world.developer_tuning.authorized(_world):
		var tuning = _world.developer_tuning
		stats.reach += tuning.applied(tuning.SPEAR) - tuning.baseline(tuning.SPEAR)
	stats.interval = preload("res://basic_attack_timing.gd").interval(int(stats.interval),preload("res://basic_attack_timing.gd").temporary_percent(_world,actor,now))
	var build: Dictionary = stats.get("affinity_build", {})
	if build.is_empty(): return stats
	var refusal := preload("res://affinity_build.gd").refusal(build, "form")
	if not refusal.is_empty():
		_world.tell(peer, refusal)
		return {}
	var form: Dictionary = build.form
	var ready: bool = form.state == "ready"
	var event := Events.begin(_world, peer, "form" if ready else "native_weapon", form if ready else {},
		form.potency_profile.values if ready else {}, ["weapon_contact", "secondary"], now + 15000)
	var grafts = preload("res://native_grafts.gd")
	var captured: Dictionary = grafts.capture(actor, build.improvements.adaptations)
	if not captured.is_empty(): stats[grafts.CONTEXT] = captured
	if int(actor.frame) == Frames.REAPER and not build.class_skills.is_empty():
		preload("res://reaper_combat.gd").commit_melee(_world, actor, build.class_skills[0].get("native_skill", {}), stats, now)
	preload("res://thorn_affinity.gd").capture_attack(_world,actor,stats,now)
	stats[Events.CONTEXT] = event
	stats.erase("affinity_build")
	if int(actor.frame) == Frames.RANGER and Classes.expedition_profile(actor).has(Classes.Ranger.PROFILE_KEY):
		stats.ranger_ordinary = true
	return stats

func start_timeline(peer: int, stats: Dictionary, form: String, now: int) -> int:
	var actor: Dictionary = _world.players[peer]
	var started = actor[Actions.STATE].try_start(now, int(stats.interval), roundi(float(Motion.profile(form).duration) * 1000), float(stats.reach), form)
	if started == null: return -1
	actor[Actions.STATE] = started
	if form=="spear" and _world.developer_tuning != null and _world.developer_tuning.authorized(_world):
		var tune = _world.developer_tuning
		tune.last_used[tune.SPEAR] = tune.applied(tune.SPEAR)
	var variant := Motion.basic_variant(form, started.basic_step())
	if not variant.is_empty():
		stats.weapon_variant = variant.clip
		if form == "spear":
			stats.reach = preload("res://warden_ranger_cards.gd").spear_reach(stats, variant.clip)
		stats.reach = Motion.variant_reach(float(stats.reach),variant)
		actor[Actions.STATE] = started.with_reach(float(stats.reach))
	if float(stats.get("charge_start_phase",0.0))>0.0:
		actor[Actions.STATE] = actor[Actions.STATE].from_windup(float(stats.charge_start_phase))
	preload("res://vital_combat.gd").launch(_world,actor,stats,now)
	Spirit.basic_launch(_world,actor,stats,now)
	actor.cast_until = 0
	return started.duration_ms()

func aim_at_target(peer: int, origin: Vector3, reach: float, form: String) -> int:
	var actor: Dictionary = _world.players[peer]
	var ranged := Motion.is_projectile(form)
	var target: int = preload("res://class_ability_targeting.gd").automatic(_world, actor, reach, Motion.profile(form) if ranged else {})
	var aim := origin if target == -2 else Hurt.contact(_world, target, origin, ranged)
	if target == -2 or origin.distance_to(aim) > reach: return -2
	if aim.distance_to(origin) > .001: actor.facing = origin.direction_to(aim)
	return target

func no_target(peer: int) -> void:
	_world.tell(peer, "No enemy within clear weapon reach.")

func prepare_pose(peer: int, form: String, stats: Dictionary, release: int) -> Dictionary:
	var actor: Dictionary = _world.players.get(peer, {})
	if not Life.alive(actor): return {}
	var mouse: bool = actor.get("mouse_aim", false)
	var direction: Vector3 = (actor.get("aim_direction", actor.facing) if mouse else actor.facing).normalized()
	actor.facing = direction
	var shape := Contact.describe(form, stats)
	actor[Actions.STATE] = actor[Actions.STATE].with_pose(direction, shape.clip, shape.pattern, float(shape.span))
	var sequence: int = actor[Actions.STATE].sequence()
	if mouse and not stats.get("freeze_aim",false) and (Motion.is_projectile(form) or Motion.is_autonomous(form)): actor[Actions.STATE] = actor[Actions.STATE].follow_cursor_until(release)
	return {"direction":direction, "mouse":mouse, "sequence":sequence,
		"epoch":_world.participation.epoch(), "life":Lifecycle.generation(actor), "binding":_world.network_session.binding(peer)}

func current(peer: int, epoch: int, life: int, binding: int) -> bool:
	var actor: Dictionary = _world.players.get(peer, {})
	return _world.multiplayer.is_server() and epoch == _world.participation.epoch() \
		and binding == _world.network_session.binding(peer) and Life.alive(actor) and Lifecycle.matches(actor, life)

func release_facts(peer: int, direction: Vector3, sequence: int) -> Dictionary:
	var actor: Dictionary = _world.players[peer]
	if sequence >= 0 and actor.get("mouse_aim", false):
		direction = actor.get("aim_direction", direction)
		actor[Actions.STATE] = actor[Actions.STATE].sample_release(sequence, direction)
	var input:Dictionary=_world.mouse_controls.states.get(peer,{})
	return {"position":Vector3(actor.pos), "direction":direction,"cursor_distance":float(input.get("cursor_distance",-1.0)) if sequence>=0 and actor.get("mouse_aim",false) else -1.0}

func projectile_path(origin: Vector3, direction: Vector3, form: String, reach: float) -> Dictionary:
	var profile:=Motion.profile(form)
	var path:=Mouse.projectile_path(_world.battlefield, origin, direction, profile, reach)
	if not path.muzzle_blocked:
		var contacts:=preload("res://mob_sim/abilities/directional_screen.gd").world_contacts(_world,origin,path.from,float(profile.projectile_radius))
		if not contacts.is_empty():path.from=contacts[0].point
	return path

func projectile_endpoint(origin: Vector3, end: Vector3, radius: float) -> Vector3:
	return _world.battlefield.projectile_endpoint(origin, end, radius)

func target_token(target: int) -> String:
	return Contact.token(_world, target)

func telegraph(peer: int, origin: Vector3, end: Vector3, stats: Dictionary, now: int) -> void:
	_world.emit_weapon_attack(_world.players[peer], origin, end, stats, now)

func sound(peer: int, form: String, origin: Vector3, is_melee: bool) -> void:
	preload("res://event_audio.gd").weapon(_world, form, _world.players[peer].pos if is_melee else origin)

func show_projectile(peer: int, form: String, origin: Vector3, end: Vector3, flight: float, stats: Dictionary, secondary_effect: bool, source_sequence: int = -1, volley_direction := Vector3.ZERO, fan_rim := 1) -> int:
	var color: Color = _world.weapon_effect_color(_world.players[peer])
	if secondary_effect: color = color.lerp(Color("#e6bd69"), .65)
	var description:=Contact.describe(form,stats)
	if form in ["staff","wand","orb","bow","crossbow","ring","fan"] and not stats.get("spirit_replica",false):
		var actor: Dictionary=_world.players[peer]
		var look:=preload("res://character_appearance.gd").normalize(Array(actor.character.get("appearance",[])))
		var variants: Array=Motion.profile(form).basic_variants
		if not variants.any(func(v):return v.clip==description.clip):description.clip=variants[0].clip
		description.owner=peer
		description.weapon_release={"position":[actor.pos.x,actor.pos.y,actor.pos.z],"yaw":atan2((end-origin).x,(end-origin).z),"body":int(look[5]),"height":lerpf(.92,1.08,float(look[6])/100.0)}
		if form=="fan":
			description.weapon_release.rim=fan_rim
			if not volley_direction.is_zero_approx():
				description.weapon_release.yaw=atan2(volley_direction.x,volley_direction.z)
	var shape:=str(Motion.profile(form).shape)
	if form=="ring" and not secondary_effect and not stats.get("spirit_replica",false):shape="briar_disc_primary"
	_world.emit_combat_event("projectile", shape, origin, end, flight, color, float(stats.reach), source_sequence if form in ["staff","wand","orb","bow","crossbow","ring","fan"] else 0, description)
	return _world.combat_event_serial

func end_projectile(event_id: int, origin: Vector3, end: Vector3) -> void:
	_world.emit_combat_event("projectile_end", str(event_id), origin, end, .15, Color.WHITE, 0, 0)

func area_path(facts:Dictionary,stats:Dictionary,profile:Dictionary)->Dictionary:
	var pos:Vector3=facts.position;var forward:Vector3=facts.direction
	if profile.kind=="wave":return {"from":pos,"to":pos}
	var reach:=float(stats.reach)
	if (profile.kind in ["seed","omen"] or profile.get("stationary",false)) and float(facts.get("cursor_distance",-1.0))>=0.0:
		reach=clampf(float(facts.cursor_distance),0.0,reach)
	elif profile.kind=="omen":
		# A directional/controller input without a ground cursor centres on
		# the nearest clear aimed enemy, or the range endpoint when no foe qualifies.
		for target in Contact.candidates(_world,pos):
			var at:Vector3=_world.enemy_position(target)
			var delta:=at-pos
			if delta.length()>reach or delta.normalized().dot(forward)<.85 or not _world.battlefield.combat_sight(pos,at):continue
			if preload("res://mob_sim/abilities/directional_screen.gd").obscures(_world,pos,at,target):continue
			reach=delta.length();forward=delta.normalized();break
	var end:=projectile_endpoint(pos,pos+forward*reach,.12)
	if (profile.kind in ["seed","omen"] or profile.get("stationary",false)) and _world.battlefield.occupied(end,.10):
		end=_world.battlefield.dash(pos,end)
		if _world.battlefield.occupied(end,.10):return {}
	var start:=end if profile.get("stationary",false) else pos.move_toward(end,float(profile.get("start_offset",0.0)))
	return {"from":start,"to":end}

func show_area(shot:Dictionary,profile:Dictionary)->int:
	if profile.kind=="wave":
		_world.emit_combat_event("field","bloom_bell_wave",shot.origin,shot.origin,float(shot.due-shot.began)/1000.0,Color("#e4e7bb"),float(profile.get("reach",shot.stats.reach)),shot.queue_id,{"form":shot.form,"owner":shot.player,"width":profile.width,"clip":shot.stats.get("weapon_variant","")})
		return _world.combat_event_serial
	var color:=Color("#dbc5ef")
	var form_part:int=_world.players[shot.player].get("secondary",0)
	if _world.Parts.is_plant(form_part):color=color.lerp(Color(_world.Seeds.DEFINITIONS[_world.Parts.plant_source(form_part)].color),.28)
	_world.emit_combat_event("field","spore_staff_cloud",shot.origin,shot.aim,float(shot.due-shot.began)/1000.0,color,float(profile.radius),shot.queue_id,{"form":shot.form,"owner":shot.player,"width":profile.speed,"contact":float(profile.pulse_ms)/1000.0,"clip":shot.stats.get("weapon_variant","")})
	return _world.combat_event_serial

func retire_area(shot:Dictionary)->void:
	if shot.has("visual_event_id"):_world.emit_combat_event("field_end",str(shot.visual_event_id),shot.origin,shot.aim,.18,Color.WHITE,0,0)

func show_seed_growth(shot:Dictionary,profile:Dictionary,duration:float,burst:bool)->int:
	_world.emit_combat_event("field","seed_focus_burst" if burst else "seed_focus_growth",shot.aim,shot.aim,duration,Color("#dbe99c"),float(profile.radius),shot.queue_id,{"form":shot.form,"owner":shot.player,"clip":shot.stats.get("weapon_variant","")})
	return _world.combat_event_serial

func show_omen(shot:Dictionary,profile:Dictionary,duration:float,burst:bool)->int:
	_world.emit_combat_event("field","omen_bloom" if burst else "omen_sigil",shot.aim,shot.aim,duration,Color("#c7eddf"),float(profile.radius),shot.queue_id,{"form":shot.form,"owner":shot.player,"clip":shot.stats.get("weapon_variant","")})
	return _world.combat_event_serial

func omen_ground_valid(center:Vector3)->bool:
	return not _world.battlefield.occupied(center,.10)

func show_scythe_echo(shot:Dictionary,duration:float,burst:bool)->int:
	var description:=Contact.describe("scythe",shot.stats)
	_world.emit_combat_event("field","scythe_echo_burst" if burst else "scythe_echo_warning",shot.origin,shot.aim,duration,Color("#dfc1ff") if burst else Color("#c2a0f3"),float(shot.stats.reach),shot.queue_id,description)
	return _world.combat_event_serial

func show_grave_path(origin:Vector3,end:Vector3,stats:Dictionary)->void:
	var description:=Contact.describe("whip",stats)
	description.contact=.02
	_world.emit_combat_event("swing","grave_root_path",origin,end,.38,Color("#c4a5e6"),float(stats.reach),0,description)

func area_contacts(center:Vector3,radius:float)->Array:
	var result:Array=[]
	for target in range(-1,_world.encounter.scout_count()):
		if not _world.encounter.alive(target):continue
		var point:Vector3=_world.enemy_position(target)
		if center.distance_to(point)<=radius+Hurt.radius(_world,target) and _world.battlefield.combat_sight(center,point):
			result.append({"id":target,"token":_world.encounter.spawn_identity(target),"point":point})
	return result

## Sweep the radial band across both elapsed time and sampled body movement.
## Tokens prevent replacement actors from inheriting a previous sample.
func wave_contacts(center:Vector3,inner_front:float,outer_front:float,width:float,previous:Dictionary)->Dictionary:
	var entries:Array=[];var samples:Dictionary={}
	for target in range(-1,_world.encounter.scout_count()):
		if not _world.encounter.alive(target):continue
		var point:Vector3=_world.enemy_position(target)
		var distance:=center.distance_to(point)
		var token:int=_world.encounter.spawn_identity(target)
		samples[token]=distance
		var signed:=distance-outer_front
		var prior:=float(previous.get(token,distance))-inner_front if previous.has(token) else signed
		var radius:=Hurt.radius(_world,target)
		if minf(prior,signed)>radius or maxf(prior,signed)<-width-radius:continue
		if not _world.battlefield.combat_sight(center,point):continue
		entries.append({"id":target,"token":token,"point":point})
	return {"entries":entries,"samples":samples}

func area_hit(shot:Dictionary,entry:Dictionary,center:Vector3,first:bool,now:int)->void:
	var stats:Dictionary=shot.stats
	var target:int=entry.id
	if not _world.encounter.alive(target,int(entry.token)):return
	var area_stats:Dictionary=stats.duplicate(true) if first else {"damage":0.0,"affinity_hp":int(stats.get("affinity_hp",stats.get("preview_strike_hp",Life.Preview.effect_hp(float(stats.damage))))),"trait_secondary":true,"core_hit":true,"card_secondary":true}
	area_stats.knockback=float(area_stats.get("knockback",0.0))-Outgoing.NATIVE_PUSH_METRES
	var cards = preload("res://weaver_reaper_oracle_cards.gd")
	if shot.form=="bell": area_stats.knockback += cards.value(stats,"receding_chime") * .01
	area_stats.shot_distance=Vector3(shot.launch_position).distance_to(entry.point)
	var point:=Hurt.contact(_world,target,center,true)
	var receipt:=Outgoing.hit_world(_world,shot.player,target,center,area_stats,now,int(entry.token),point)
	if shot.form=="censer" and cards.value(stats,"votive_light")>0 and not shot.get("votive_spent",false) and int(receipt.get("applied_hp",0))>0:
		shot.votive_spent = true
		cards.lantern_heal(_world,shot.player,center,float(shot.area_profile.radius),stats)
	if shot.form=="orb" and int(receipt.get("applied_hp",0))>0 and _world.encounter.alive(target,int(entry.token)):
		var duration:=cards.value(stats,"toothed_radicle")
		if duration>0: preload("res://combat_status.gd").root(_world,target,now+duration)
	if first and stats.has(Events.CONTEXT) and _world.encounter.spawn_identity(target)==int(entry.token):
		Events.contact(_world,stats,target,now,false,point,shot.direction)

func claim_spirit(peer: int, stats: Dictionary, lanes: int) -> void:
	var actor: Dictionary = _world.players[peer]
	if actor.has(Spirit.FOLLOW) and not stats.get("spirit_replica",false): Spirit.launch(_world, actor, stats, lanes)

func finish_spirit(peer: int, stats: Dictionary) -> void:
	var actor: Dictionary = _world.players.get(peer, {})
	if actor.has(Spirit.FOLLOW) and not stats.get("spirit_replica",false): Spirit.finish(_world, actor, stats)

func ranger_grants(peer: int, form: String, stats: Dictionary, now: int) -> Dictionary:
	return preload("res://ranger_combat.gd").launch_grants(_world, _world.players[peer], peer, form, stats, now)

func melee(peer: int, origin: Vector3, end: Vector3, form: String, stats: Dictionary, now: int) -> void:
	# WeaponContact may update this local packet. It cannot edit queue records.
	Contact.melee(_world, {"player":peer, "origin":origin, "aim":end, "form":form, "stats":stats}, now)

func swept_contacts(previous: Vector3, at: Vector3, radius: float, locked: int, locked_token: String) -> Array:
	var result: Array = []
	for target in range(-1, _world.encounter.scout_count()):
		if not _world.Traits.valid_target(_world, target): continue
		if target == locked and target_token(target) != locked_token: continue
		var collision := Hurt.sweep(_world, target, previous, at, radius)
		if not collision.is_empty(): result.append({"id":target, "token":_world.encounter.token(target), "distance":float(collision.fraction), "point":collision.point})
	for contact in preload("res://mob_sim/abilities/directional_screen.gd").world_contacts(_world,previous,at,radius):
		var target:int=contact.target
		result.append({"id":target,"token":_world.encounter.token(target),"distance":contact.fraction,"point":contact.point,"screen":true})
	result.sort_custom(func(a,b): return a.distance < b.distance or (a.distance == b.distance and (int(a.get("screen",false))>int(b.get("screen",false)) or (a.get("screen",false)==b.get("screen",false) and a.id < b.id))))
	return result

func screen_current(target:int)->bool:
	return preload("res://mob_sim/abilities/directional_screen.gd").current(_world,target)

func target_current(target: int, token: int) -> bool:
	return _world.encounter.alive(target, token)

func target_distance(target: int, origin: Vector3) -> float:
	return origin.distance_to(_world.enemy_position(target))

func disc_owner_position(peer:int)->Vector3:
	return _world.players[peer].pos

func disc_current(peer:int)->bool:
	var actor:Dictionary=_world.players.get(peer,{})
	return Life.alive(actor) and Motion.form(actor)=="ring" and preload("res://expedition_participation.gd").is_wild(actor)

func scythe_current(peer:int)->bool:
	var actor:Dictionary=_world.players.get(peer,{})
	return Life.alive(actor) and Motion.form(actor)=="scythe" and preload("res://expedition_participation.gd").is_wild(actor)

func talon_identity(peer:int)->Dictionary:
	var actor:Dictionary=_world.players.get(peer,{})
	if not Life.alive(actor) or Motion.form(actor)!="knives" or not preload("res://expedition_participation.gd").is_wild(actor):return {}
	return {"epoch":_world.participation.epoch(),"life":Lifecycle.generation(actor),"binding":_world.network_session.binding(peer)}

func pierce(previous: Vector3, point: Vector3, target: int) -> void:
	preload("res://combat_status.gd").proc(_world, "pierce", previous, point, target)

func hit(peer: int, target: int, origin: Vector3, point: Vector3, forward: Vector3, stats: Dictionary, now: int) -> Dictionary:
	var receipt:=Outgoing.hit_world(_world, peer, target, origin, stats, now, -1, point)
	preload("res://warden_ranger_cards.gd").confirm(_world, target, stats, receipt, now)
	if stats.has(Events.CONTEXT):
		Events.contact(_world, stats, target, now, false, point, forward)
	return receipt

func lyre_current(peer:int)->bool:
	var actor:Dictionary=_world.players.get(peer,{})
	return Life.alive(actor) and Motion.form(actor)=="fan" and preload("res://expedition_participation.gd").is_wild(actor)

func resonance_next(origin:Vector3,hits:Array,reach:float)->Dictionary:
	var best:Dictionary={};var distance:=INF
	for target in range(-1,_world.encounter.scout_count()):
		if not _world.encounter.alive(target) or hits.has(target_token(target)):continue
		var point:=Hurt.contact(_world,target,origin,true)
		var gap:=origin.distance_to(point)
		if gap>reach or gap>=distance or not _world.battlefield.projectile_clear(origin,point):continue
		best={"id":target,"token":_world.encounter.spawn_identity(target),"token_key":target_token(target),"point":point,"center":_world.enemy_position(target)}
		distance=gap
	return best

func resonance_hit(peer:int,entry:Dictionary,origin:Vector3,stats:Dictionary,now:int)->Dictionary:
	var receipt:=Outgoing.hit_world(_world,peer,int(entry.id),origin,stats,now,int(entry.token),entry.point)
	if int(receipt.get("applied_hp",0))>0:
		_world.emit_combat_event("link","chorus_arc",origin,entry.center,.20,Color("#d8ebc3"),0,0)
	return receipt

func secondary(peer: int, stats: Dictionary, point: Vector3, hits: Array, budget: int) -> Array:
	# The queue supplies a detached contact list, not its authoritative shared set.
	Contact.secondary(_world, _world.players[peer], stats, point, hits, budget)
	return hits

func finish_encounter(peer: int, point: Vector3) -> void:
	if _world.encounter_cleared(): _world.finish_combat(peer, point)


func release_mirrors(peer: int, stats: Dictionary, form: String, now: int, duration: int) -> void:
	load("res://spirit_replicas.gd").weapon(_world,peer,stats,form,now,duration)
