extends RefCounted
## Sole owner of pending ordinary attacks, release paths, shared fan hit budgets
## and completion. Receives a narrow world port, never Game or mutable actors.
## Time: absolute combat milliseconds. Distances/radii: metres.
const Motion = preload("res://weapon_motion.gd")
const Life = preload("res://expedition_life.gd")
const Events = preload("res://combat_action_events.gd")
var _pending: Array[Dictionary] = []
var _charges: Dictionary = {}
var _maintained: Dictionary = {}
var _talon_marks: Dictionary = {}
var _serial := 0
var _revision := 0

func try_start(port, peer: int, origin: Vector3, now: int, charge_fraction := 0.0, timed_release := false) -> bool:
	return _admit(port,peer,origin,now,charge_fraction,false,{},timed_release)

func _admit(port, peer: int, origin: Vector3, now: int, charge_fraction: float, maintained_pulse: bool, tether:Dictionary={},timed_release:=false) -> bool:
	if _charges.has(peer) or (_maintained.has(peer) and not maintained_pulse): return false
	var facts: Dictionary = port.start_facts(peer, now)
	if facts.is_empty(): return false
	var form: String = facts.form
	if not Motion.returning_profile(form).is_empty() and disc_pending(peer):return false
	if Motion.is_tether(form):
		if tether.is_empty():tether=port.tether_connection(peer,port.held_reach(peer))
		if tether.is_empty():return false
	var stats: Dictionary = port.capture_attack(peer, now)
	if stats.is_empty(): return false
	if maintained_pulse:stats.maintained_pulse=true
	if Motion.is_tether(form):stats.tether_target=tether.duplicate();stats.targets=1
	var charge := Motion.charge_profile(form)
	if not charge.is_empty():
		var fraction := clampf(charge_fraction,0.0,1.0)
		stats.damage = float(stats.damage) + float(charge.bonus_damage)*fraction
		stats.reach = float(stats.reach) + float(charge.bonus_reach)*fraction
		stats.stagger = int(stats.get("stagger",0)) + roundi(float(charge.bonus_stagger_ms)*fraction)
		stats.charge_fraction = fraction
		stats.charge_start_phase = float(charge.hold_phase)*fraction
		if form=="bow":
			stats.timed_release=timed_release
			stats.damage+=float(charge.get("timed_bonus_damage",0.0)) if timed_release else 0.0
			stats.freeze_aim=true
			stats.targets=preload("res://warden_ranger_cards.gd").bow_targets(stats,timed_release)
			stats.pattern="line"
	Life.Preview.lock_strike(stats, 0)
	var duration: int = port.start_timeline(peer, stats, form, now)
	if duration < 0: return false
	var target := -2
	if not facts.mouse and not Motion.is_tether(form) and not Motion.is_autonomous(form): target = port.aim_at_target(peer, origin, float(stats.reach), form)
	var queued:=schedule(port, peer, origin, stats, now, form, duration, target)
	if queued==0:return false
	if port.has_method("release_mirrors"):port.release_mirrors(peer,stats,form,now,duration)
	if not facts.mouse and target == -2 and not Motion.is_tether(form) and not Motion.is_autonomous(form): port.no_target(peer)
	# A maintained pulse is admitted and delivered at one simulation instant.
	# It must not leave a future primary hit behind after the button is released.
	if maintained_pulse:
		for shot in _pending.duplicate():
			if int(shot.queue_id)==queued:
				_resolve_spatial(port,shot,now,_revision)
				break
	return true

## Reliable held-input owner shared by the charge and maintained contracts.
func begin_held(port,peer:int,now:int,input_id:int)->bool:
	var facts:Dictionary=port.charge_facts(peer,now)
	if facts.is_empty():return false
	if Motion.maintained_profile(str(facts.form)).is_empty():return begin_charge(port,peer,now,input_id)
	if _maintained.has(peer) or _charges.has(peer):return false
	_maintained[peer]=facts.merged({"input_id":input_id,"started":now,"last_pulse":-1,"next":int(facts.ready_at)})
	if Motion.is_tether(str(facts.form)):
		var target:Dictionary=port.tether_connection(peer,float(facts.reach))
		if target.is_empty():_maintained.erase(peer);return false
		_maintained[peer].tether=target
		port.tether_event(peer,"connected",target)
	_advance_maintained(port,peer,now)
	return _maintained.has(peer)

func release_held(port,peer:int,now:int,input_id:int)->bool:
	if _maintained.has(peer):
		if int(_maintained[peer].input_id)!=input_id:return false
		_maintained.erase(peer)
		return true
	return release_charge(port,peer,now,input_id)

func cancel_held(peer:int,input_id:=-1)->void:
	if _maintained.has(peer) and (input_id<0 or int(_maintained[peer].input_id)==input_id):_maintained.erase(peer)
	cancel_charge(peer,input_id)

func maintained_input(peer:int)->int:
	return int(_maintained.get(peer,{}).get("input_id",0))

func has_maintained(peer:int)->bool:
	return _maintained.has(peer)

func held_projection(port,peer:int,now:int)->Dictionary:
	var row:Dictionary=_maintained.get(peer,{})
	if not row.is_empty() and port.maintained_current(peer,row,now):return port.maintained_pose(peer,row,now)
	return charge_projection(port,peer,now)

func _advance_maintained(port,peer:int,now:int)->void:
	var row:Dictionary=_maintained.get(peer,{})
	if row.is_empty():return
	if not port.maintained_current(peer,row,now):
		_maintained.erase(peer)
		return
	if Motion.is_tether(str(row.form)):
		var target:Dictionary=port.tether_connection(peer,float(row.reach),row.tether)
		if target.is_empty():
			port.tether_event(peer,"broken",row.tether)
			_maintained.erase(peer);return
		if target!=row.tether:
			row.tether=target
			row.last_pulse=-1 # A new link is unpowered until the existing deadline.
			port.tether_event(peer,"redirected",target)
	if now<int(row.next):return
	var revision:=_revision
	if not _admit(port,peer,port.charge_origin(peer),now,0.0,true,row.get("tether",{})):
		_maintained.erase(peer)
		return
	if revision!=_revision or not _maintained.has(peer):return
	var facts:Dictionary=port.maintained_deadline(peer)
	row.sequence=facts.sequence;row.next=facts.ready_at;row.last_pulse=now
	row.reach=facts.reach


## A hold is preparation only. No roll, Form activation, graft or class
## preparation is consumed until the host accepts the matching release.
func begin_charge(port, peer: int, now: int, input_id: int) -> bool:
	if _charges.has(peer): return false
	var facts: Dictionary = port.charge_facts(peer,now)
	if facts.is_empty(): return false
	var charge := Motion.charge_profile(str(facts.form))
	if charge.is_empty(): return false
	_charges[peer] = facts.merged({"input_id": input_id, "started": maxi(now, int(facts.ready_at))})
	return true

func release_charge(port, peer: int, now: int, input_id: int) -> bool:
	var row: Dictionary = _charges.get(peer,{})
	if row.is_empty() or row.input_id!=input_id: return false
	_charges.erase(peer)
	if now < int(row.started) or not port.charge_current(peer,row,now): return false
	var profile:=Motion.charge_profile(row.form)
	var elapsed:=now-int(row.started)
	var fraction:=clampf(float(elapsed)/float(profile.max_ms),0.0,1.0)
	var timed:=profile.has("timed_min_ms") and elapsed>=int(profile.get("timed_min_ms",0)) and elapsed<=int(profile.get("timed_max_ms",0))
	return try_start(port,peer,port.charge_origin(peer),now,fraction,timed)

func cancel_charge(peer: int, input_id := -1) -> void:
	if _charges.has(peer) and (input_id<0 or _charges[peer].input_id==input_id):_charges.erase(peer)

## A matching idle heartbeat can arrive before the reliable release.
## Discard a hold released during recovery, even if the edge arrives late.
func cancel_waiting_charge(peer: int, input_id: int, now: int) -> void:
	if _charges.has(peer) and now < int(_charges[peer].started):
		cancel_charge(peer, input_id)

func has_charge(peer: int) -> bool:
	return _charges.has(peer)

func charge_projection(port, peer: int, now: int) -> Dictionary:
	var row: Dictionary=_charges.get(peer,{})
	if row.is_empty() or now < int(row.started) or not port.charge_current(peer,row,now):return {}
	var profile:=Motion.charge_profile(row.form)
	var fraction:=clampf(float(now-int(row.started))/float(profile.max_ms),0.0,1.0)
	return port.charge_pose(peer,row.merged({"elapsed_ms":now-int(row.started)}),fraction)

## Also used by explicit delivery fixtures. Stats are captured once at admission;
## callers cannot edit the queued attack by later changing their input dictionary.
func schedule(port, peer: int, origin: Vector3, stats: Dictionary, now: int, form: String, duration: int, locked_target := -2, replica_pose: Dictionary = {}) -> int:
	var profile := Motion.profile(form)
	var release := now + roundi(duration * maxf(0.0,float(profile.release)-float(stats.get("charge_start_phase",0.0))))
	var pose: Dictionary = port.prepare_pose(peer, form, stats, release) if replica_pose.is_empty() else replica_pose
	if pose.is_empty(): return 0
	var direction: Vector3 = pose.direction
	var end := origin + direction * float(stats.reach)
	_serial += 1
	var shot := {"queue_id":_serial, "hit_group":_serial, "player":peer, "epoch":pose.epoch, "life":pose.life,
		"binding":pose.binding, "sequence":pose.get("sequence",-1), "replica":not replica_pose.is_empty(),"replica_position":origin, "release":release, "due":release, "form":form, "origin":origin, "aim":end,
		"stats":_freeze(stats.duplicate(true)), "hits":[], "remaining":int(stats.targets)}
	if form=="fan":shot.remaining=1 # One initial note; the resolved budget is for the complete cascade.
	if shot.replica and form == "bow" and stats.get("timed_release", false) and stats.get(preload("res://warden_ranger_cards.gd").CAPTURE, {}).has("bow_twin_barbs"):
		shot.remaining = 1 # Twin Barbs belongs to the owner's arrow.
	if Motion.is_autonomous(form):
		shot.merge({"autonomous":true,"direction":direction,"emitted":false,"projectile":false},true)
		if stats.has(preload("res://weaver_reaper_oracle_cards.gd").CAPTURE) and not shot.replica:
			shot.area_profile = preload("res://weaver_reaper_oracle_cards.gd").area_profile(form, stats, profile.autonomous)
		if pose.mouse:shot.aim_combo=pose.sequence
	elif Motion.is_projectile(form):
		var path: Dictionary = port.projectile_path(origin, direction, form, float(stats.reach))
		shot.merge({"direction":direction, "mouse_ray":true, "emitted":false, "projectile":true,
			"origin":path.from, "aim":path.to, "previous":path.from, "muzzle_blocked":path.muzzle_blocked}, true)
		shot.due = release + _flight_ms(path.from, path.to, profile)
		if pose.mouse and not stats.get("freeze_aim",false): shot.aim_combo = pose.sequence
		if locked_target >= -1:
			shot.locked_target = locked_target
			shot.locked_token = port.target_token(locked_target)
	else:
		if not stats.get("maintained_pulse",false) and not Motion.is_tether(form) and form!="whip":port.telegraph(peer, origin, end, stats, now)
		shot.merge({"melee_shape":true, "emitted":true, "projectile":false})
	_pending.append(shot)
	return _serial

func advance(port, now: int) -> void:
	_prune_talons(port,now)
	for peer in _charges.keys():
		if not port.charge_current(peer,_charges[peer],now):_charges.erase(peer)
	var revision := _revision
	for peer in _maintained.keys():
		_advance_maintained(port,peer,now)
		if revision!=_revision:return
	for shot in _pending.duplicate():
		if revision != _revision: return # A callback reset/restored the world.
		if not _current(port, shot):
			if (shot.get("autonomous",false) or shot.get("weapon_echo",false)) and shot.get("emitted",false):port.retire_area(shot)
			_pending.erase(shot)
			continue
		if shot.get("autonomous",false):
			if not _pending.has(shot):continue
			_advance_area(port,shot,now,revision)
			if revision!=_revision:return
			continue
		if shot.get("resonance_hop",false):
			_advance_resonance(port,shot,now,revision)
			if revision!=_revision:return
			continue
		if shot.get("weapon_echo",false) and not port.scythe_current(shot.player):
			port.retire_area(shot);_pending.erase(shot);continue
		if shot.get("melee_shape", false):
			if now >= int(shot.due):
				_resolve_spatial(port,shot,now,revision)
				if revision!=_revision:return
			continue
		if now < int(shot.release): continue
		var rays: Array = [shot]
		if not shot.emitted:
			_release(port, shot)
			port.sound(shot.player, shot.form, shot.origin, false)
			rays = _volley(port, shot)
			port.claim_spirit(shot.player, shot.stats, rays.size())
			if shot.stats.get("ranger_ordinary", false):
				var grants: Dictionary = port.ranger_grants(shot.player, shot.form, shot.stats, now)
				if grants.has("follow_hp"): shot.ranger_follow_hp = grants.follow_hp
				if grants.has("secondary_stats"):
					_serial += 1
					var extra: Dictionary = shot.duplicate()
					extra.erase("ranger_follow_hp")
					extra.merge({"queue_id":_serial, "hit_group":_serial, "ranger_secondary":true,
						"hits":[], "remaining":1, "stats":_freeze(grants.secondary_stats.duplicate(true))}, true)
					rays.append(extra)
			for ray in rays:
				if not is_same(ray, shot): _pending.append(ray)
				ray.visual_event_id = port.show_projectile(ray.player, ray.form, ray.origin, ray.aim,
					maxf(.03, (int(ray.due) - int(ray.release)) / 1000.0), ray.stats, ray.get("ranger_secondary", false), int(ray.get("sequence",-1)),
					ray.direction, int(ray.get("fan_rim",1)))
		for ray in rays:
			var complete := _advance_ray(port, ray, now, revision)
			if revision != _revision: return
			if complete:
				if ray.has("visual_event_id"): port.end_projectile(ray.visual_event_id, ray.origin, ray.get("visual_stop", ray.aim))
				if not ray.get("ranger_secondary", false): port.finish_spirit(ray.player, ray.stats)
				_pending.erase(ray)

func _resolve_spatial(port,shot:Dictionary,now:int,revision:int)->void:
	if not _current(port,shot):
		_pending.erase(shot)
		return
	if shot.get("weapon_echo",false):
		port.retire_area(shot);port.show_scythe_echo(shot,.28,true)
		port.melee(shot.player,shot.origin,shot.aim,shot.form,shot.stats,now)
		if revision==_revision:_pending.erase(shot)
		return
	var echo_origin:Vector3=shot.origin;var echo_aim:Vector3=shot.aim
	if str(shot.form)=="scythe" and not shot.replica:
		echo_origin=port.charge_origin(shot.player)
		echo_aim=echo_origin+Vector3(shot.origin).direction_to(shot.aim)*float(shot.stats.reach)
	if shot.form=="whip":
		var origin:Vector3=shot.origin if shot.replica else port.charge_origin(shot.player)
		port.show_grave_path(origin,origin+Vector3(shot.origin).direction_to(shot.aim)*float(shot.stats.reach),shot.stats)
	port.sound(shot.player,shot.form,shot.origin,true)
	port.claim_spirit(shot.player,shot.stats,1)
	port.melee(shot.player,shot.origin,shot.aim,shot.form,shot.stats,now)
	if revision!=_revision:return
	port.finish_spirit(shot.player,shot.stats)
	_pending.erase(shot)
	if str(shot.form)=="scythe" and not shot.replica:
		var config:Dictionary=Motion.profile("scythe").echo
		var cards=preload("res://weaver_reaper_oracle_cards.gd")
		var wait_ms:=cards.scythe_delay(shot.stats,config)
		if cards.value(shot.stats,"cross_reap")>0: echo_aim=echo_origin-(echo_aim-echo_origin)
		var hit:=maxi(1,roundi(float(shot.stats.get("preview_strike_hp",Life.Preview.effect_hp(float(shot.stats.damage))))*float(config.damage_fraction)))
		var stats:Dictionary={"damage":0.0,"affinity_hp":hit,"trait_secondary":true,"core_hit":true,"card_secondary":true,"fixed_origin":true,"pattern":shot.stats.pattern,"targets":shot.stats.targets,"reach":shot.stats.reach,"weapon_variant":shot.stats.get("weapon_variant",""),"knockback":-.35}
		_serial+=1
		var echo:Dictionary=shot.merged({"queue_id":_serial,"hit_group":_serial,"weapon_echo":true,"release":now+wait_ms,"due":now+wait_ms,"origin":echo_origin,"aim":echo_aim,"hits":[],"stats":_freeze(stats)},true)
		echo.visual_event_id=port.show_scythe_echo(echo,float(wait_ms)/1000.0,false)
		_pending.append(echo)

## Bounded released weapon areas use the ordinary attack queue, captured
## action and rollback/suspension records. Presentation never drives ticks.
func _advance_area(port,shot:Dictionary,now:int,revision:int)->void:
	if now<int(shot.release):return
	var profile:Dictionary=shot.get("area_profile",Motion.autonomous_profile(str(shot.form)))
	if not shot.emitted:
		if not shot.replica:
			var active:Array=_pending.filter(func(row):return not is_same(row,shot) and row.get("autonomous",false) and row.emitted and not row.replica and row.player==shot.player and row.form==shot.form)
			while active.size()>=int(profile.get("max_active",2)):
				var old:Dictionary=active.pop_front();port.retire_area(old);port.finish_spirit(old.player,old.stats);_pending.erase(old)
		var facts:Dictionary={"position":shot.replica_position,"direction":shot.direction} if shot.replica else port.release_facts(shot.player,shot.direction,int(shot.get("aim_combo",-1)))
		var path:Dictionary=port.area_path(facts,shot.stats,profile)
		if path.is_empty():_pending.erase(shot);return
		shot.merge({"emitted":true,"origin":path.from,"aim":path.to,"direction":facts.direction,"launch_position":facts.position,"began":now},true)
		port.sound(shot.player,shot.form,shot.origin,false)
		port.claim_spirit(shot.player,shot.stats,1)
		if profile.kind=="seed":
			var flight_ms:=maxi(100,roundi(Vector3(path.from).distance_to(path.to)/float(profile.flight_speed)*1000.0))
			shot.arrival=now+flight_ms
			shot.due=shot.arrival+int(profile.grow_ms)
			shot.germinating=false
			shot.visual_event_id=port.show_projectile(shot.player,shot.form,shot.origin,shot.aim,float(flight_ms)/1000.0,shot.stats,false,int(shot.sequence))
			return
		if profile.kind=="omen":
			shot.due=now+int(profile.grow_ms)
			shot.visual_event_id=port.show_omen(shot,profile,float(profile.grow_ms)/1000.0,false)
			return
		if profile.kind=="wave":
			shot.due=now+int(profile.lifetime_ms)
			shot.wave_front=0.0;shot.wave_previous={}
			shot.visual_event_id=port.show_area(shot,profile)
		else:
			var life_ms:=mini(int(profile.lifetime_ms),int(profile.pulse_ms)) if shot.replica else int(profile.lifetime_ms)
			shot.due=now+life_ms;shot.next=now
			shot.visual_event_id=port.show_area(shot,profile)
	if profile.kind=="wave":
		_advance_wave(port,shot,profile,now,revision)
		return
	if profile.kind=="omen":
		if now<int(shot.due):return
		port.retire_area(shot)
		if port.omen_ground_valid(shot.aim):
			port.show_omen(shot,profile,.36,true)
			_area_contacts(port,shot,shot.aim,float(profile.radius),now,revision)
		if revision!=_revision:return
		port.finish_spirit(shot.player,shot.stats);_pending.erase(shot)
		return
	if profile.kind=="seed":
		if now<int(shot.arrival):return
		if not shot.germinating:
			port.retire_area(shot)
			shot.germinating=true
			if now<int(shot.due):shot.visual_event_id=port.show_seed_growth(shot,profile,float(shot.due-now)/1000.0,false)
		if now<int(shot.due):return
		port.retire_area(shot)
		port.show_seed_growth(shot,profile,.34,true)
		_area_contacts(port,shot,shot.aim,float(profile.radius),now,revision)
		if revision!=_revision:return
		port.finish_spirit(shot.player,shot.stats);_pending.erase(shot)
		return
	if now>=int(shot.due):
		port.retire_area(shot);port.finish_spirit(shot.player,shot.stats);_pending.erase(shot);return
	if now<int(shot.next):return
	shot.next=now+int(profile.pulse_ms)
	var center:=Vector3(shot.origin).move_toward(shot.aim,float(profile.speed)*(now-int(shot.began))/1000.0)
	_area_contacts(port,shot,center,float(profile.radius),now,revision)

func _advance_wave(port,shot:Dictionary,profile:Dictionary,now:int,revision:int)->void:
	var front:=float(profile.get("reach",shot.stats.reach))*clampf(float(now-int(shot.began))/float(profile.lifetime_ms),0.,1.)
	var contact:Dictionary=port.wave_contacts(shot.origin,float(shot.wave_front),front,float(profile.width),shot.wave_previous)
	shot.wave_front=front;shot.wave_previous=contact.samples
	for entry in contact.entries:
		if revision!=_revision or not _current(port,shot):return
		if shot.hits.has(entry.token):continue
		shot.hits.append(entry.token);port.area_hit(shot,entry,shot.origin,true,now)
		if revision!=_revision:return
	port.finish_encounter(shot.player,shot.origin)
	if revision!=_revision:return
	if now>=int(shot.due):
		port.retire_area(shot);port.finish_spirit(shot.player,shot.stats);_pending.erase(shot)

func _area_contacts(port,shot:Dictionary,center:Vector3,radius:float,now:int,revision:int)->void:
	for entry in port.area_contacts(center,radius):
		if revision!=_revision or not _current(port,shot):return
		var first:bool=not shot.hits.has(entry.token)
		if first:shot.hits.append(entry.token)
		port.area_hit(shot,entry,center,first,now)
		if revision!=_revision:return
	port.finish_encounter(shot.player,center)

func _release(port, shot: Dictionary) -> void:
	var facts: Dictionary = {"position":shot.replica_position,"direction":shot.direction} if shot.get("replica",false) else port.release_facts(shot.player, shot.direction, int(shot.get("aim_combo", -1)))
	var profile := Motion.profile(shot.form)
	var path: Dictionary = port.projectile_path(facts.position, facts.direction, shot.form, float(shot.stats.reach))
	shot.merge({"emitted":true, "direction":facts.direction, "launch_position":facts.position,
		"origin":path.from, "previous":path.from, "muzzle_blocked":path.muzzle_blocked, "aim":path.to}, true)
	shot.due = int(shot.release) + _flight_ms(path.from, path.to, profile)

func _volley(port, shot: Dictionary) -> Array:
	var profile := Motion.profile(shot.form)
	var count := int(profile.get("projectiles", 1))
	if count == 1 or shot.muzzle_blocked: return [shot]
	count = mini(5, count + maxi(0, int(shot.stats.targets) - 2))
	var rays: Array = [shot]
	for index in range(1, count):
		var fraction := ceilf(index * .5) / ceilf((count - 1) * .5)
		var direction: Vector3 = shot.direction.rotated(Vector3.UP, float(profile.spread) * fraction * (1.0 if index % 2 == 1 else -1.0))
		var end: Vector3 = port.projectile_endpoint(shot.origin, Vector3(shot.launch_position) + direction * float(shot.stats.reach), float(profile.projectile_radius))
		_serial += 1
		var petal: Dictionary = shot.duplicate() # Shared hit group and frozen stats.
		petal.queue_id = _serial
		petal.fan_rim = 2 if index % 2 == 1 else 0
		petal.aim = end
		petal.due = int(shot.release) + _flight_ms(shot.origin, end, profile)
		rays.append(petal)
	for ray in rays: ray.remaining = 1
	return rays

func _advance_ray(port, shot: Dictionary, now: int, revision: int) -> bool:
	var disc:bool=not Motion.returning_profile(str(shot.form)).is_empty() and not shot.get("replica",false) and not shot.get("ranger_secondary",false)
	var returning:bool=disc and shot.get("return_leg",false)
	if disc and not port.disc_current(shot.player):return true
	var previous: Vector3 = shot.previous
	var fraction := clampf((now - int(shot.release)) / float(maxi(1, int(shot.due) - int(shot.release))), 0, 1)
	var at := Vector3(shot.origin).lerp(shot.aim, fraction)
	var blocked:=false
	var catch_at:=Vector3.INF
	if returning:
		var profile:=Motion.returning_profile(str(shot.form))
		if now>=int(shot.release)+int(profile.max_ms):shot.visual_stop=previous;return true
		if now<=int(shot.return_tick):return false
		catch_at=port.disc_owner_position(shot.player)
		var step:=previous.move_toward(catch_at,float(profile.return_speed)*maxf(0.0,(now-int(shot.return_tick))/1000.0))
		at=port.projectile_endpoint(previous,step,float(Motion.profile(shot.form).projectile_radius))
		blocked=not at.is_equal_approx(step)
		shot.return_tick=now
	var contacts: Array = port.swept_contacts(previous, at, float(Motion.profile(shot.form).projectile_radius),
		int(shot.get("locked_target", -3)), str(shot.get("locked_token", "")))
	for entry in contacts:
		if int(shot.remaining) <= 0 or not _current(port, shot): break
		var target: int = entry.id
		var point: Vector3 = entry.point
		var screened:bool=entry.get("screen",false)
		if not port.target_current(target, int(entry.token)) or (screened and not port.screen_current(target)):continue
		if shot.hits.has(port.target_token(target)):
			if screened:shot.visual_stop=point;return true
			continue
		if not shot.hits.is_empty() and shot.form != "fan": port.pierce(previous, point, target)
		shot.hits.append(port.target_token(target))
		shot.remaining -= 1
		var hit: Dictionary = shot.stats.duplicate(true)
		if returning:
			# The return leg is captured native secondary damage, not a second
			# basic action, Form application or a new Ranger/graft opportunity.
			hit={"damage":0.0,"affinity_hp":int(shot.stats.get("preview_strike_hp",Life.Preview.effect_hp(float(shot.stats.damage)))),"core_hit":true,"card_secondary":true,"trait_secondary":true,"knockback":-.35}
		hit.shot_distance = port.target_distance(target, shot.get("launch_position", shot.origin))
		if not returning and not shot.get("ranger_secondary", false):
			hit.ranger_direct_hit = true
			if shot.has("ranger_follow_hp"):
				hit.native_bonus_hp = int(shot.ranger_follow_hp)
				shot.erase("ranger_follow_hp")
		preload("res://warden_ranger_cards.gd").ray_contact(shot, hit, returning, catch_at)
		var receipt:Dictionary=port.hit(shot.player, target, previous if returning else shot.origin, point, previous.direction_to(at) if returning else Vector3(shot.origin).direction_to(shot.aim), hit, now)
		if revision != _revision: return false
		if shot.form=="fan" and not shot.replica and int(receipt.get("applied_hp",0))>0:
			_begin_resonance(shot,receipt.point,now)
		elif not disc and shot.form!="fan" and shot.stats.pattern in ["chain", "splash"]:
			var budget := maxi(0, int(shot.stats.targets) - shot.hits.size()) if shot.form == "fan" else int(shot.remaining)
			var hits: Array = port.secondary(shot.player, shot.stats, point, shot.hits.duplicate(), budget)
			if revision != _revision: return false
			shot.hits.assign(hits)
			shot.remaining = 0
		if int(shot.remaining) <= 0 and not disc: shot.visual_stop = point
		port.finish_encounter(shot.player, point)
		if revision != _revision: return false
		if screened:shot.visual_stop=point;return true
	shot.previous = at
	if disc:
		var profile:=Motion.returning_profile(str(shot.form))
		if returning:
			shot.visual_stop=at
			return blocked or at.distance_to(catch_at)<=float(profile.catch_radius)
		if now>=int(shot.due):
			if now>=int(shot.release)+int(profile.max_ms) or at.distance_to(port.disc_owner_position(shot.player))<=float(profile.catch_radius):return true
			shot.return_leg=true;shot.return_tick=now;shot.hits=[];shot.remaining=int(shot.stats.targets)
		return false
	return now >= int(shot.due) or int(shot.remaining) <= 0

## The initial projectile is one ordinary action. Further actual contacts are
## scheduled native secondary receipts, never an additional Form/graft/shot.
func _begin_resonance(shot:Dictionary,point:Vector3,now:int)->void:
	var config:Dictionary=Motion.profile("fan").resonance
	var cards=preload("res://weaver_reaper_oracle_cards.gd")
	var budget:=cards.lyre_contacts(shot.stats,config)-1
	if budget<=0:return
	_serial+=1
	var amount:=maxi(1,roundi(float(shot.stats.get("preview_strike_hp",Life.Preview.effect_hp(float(shot.stats.damage))))*float(config.damage_fraction)))
	var hop:Dictionary=shot.merged({"queue_id":_serial,"hit_group":_serial,"resonance_hop":true,"projectile":false,"due":now+int(config.hop_delay_ms),"origin":point,"hits":shot.hits.duplicate(),"remaining":budget,"hop_hp":amount},true)
	hop.erase("visual_event_id")
	hop.hop_range=cards.lyre_reach(shot.stats,config)
	hop.stats=_freeze({"damage":0.0,"affinity_hp":amount,"core_hit":true,"trait_secondary":true,"card_secondary":true,"knockback":-.35})
	_pending.append(hop)

func _advance_resonance(port,shot:Dictionary,now:int,revision:int)->void:
	if now<int(shot.due):return
	if not port.lyre_current(shot.player):_pending.erase(shot);return
	var config:Dictionary=Motion.profile("fan").resonance
	var next:Dictionary=port.resonance_next(shot.origin,shot.hits,float(shot.get("hop_range",config.hop_range)))
	if next.is_empty():_pending.erase(shot);return
	var receipt:Dictionary=port.resonance_hit(shot.player,next,shot.origin,shot.stats,now)
	if revision!=_revision:return
	if int(receipt.get("applied_hp",0))<=0:_pending.erase(shot);return
	shot.hits.append(next.token_key);shot.remaining-=1
	shot.origin=receipt.point;shot.due=now+int(config.hop_delay_ms)
	port.finish_encounter(shot.player,shot.origin)
	if revision!=_revision:return
	if int(shot.remaining)<=0:_pending.erase(shot)

func disc_pending(peer:int)->bool:
	return _pending.any(func(row):return row.player==peer and not row.get("replica",false) and not row.get("ranger_secondary",false) and not Motion.returning_profile(str(row.form)).is_empty())

func disc_projection(peer:int)->Dictionary:
	for row in _pending:
		if row.player==peer and row.emitted and not row.get("replica",false) and not row.get("ranger_secondary",false) and not Motion.returning_profile(str(row.form)).is_empty():
			return {"disc_away":true,"disc_point":Vector3(row.previous)}
	return {}

## These are action-lifecycle records only. Targets are keyed by the actual
## occupant identity, not a shared player stack or the reusable encounter slot.
func talon_contact(port,peer:int,target:int,receipt:Dictionary,now:int,stats:Dictionary={})->int:
	if int(receipt.get("applied_hp",0))<=0 or not port.target_current(target,int(receipt.get("token",-1))):return 0
	var identity:Dictionary=port.talon_identity(peer)
	if identity.is_empty():return 0
	var owner:Dictionary=_talon_marks.get(peer,{})
	if owner.get("identity",{})!=identity:owner={"identity":identity,"targets":{}}
	_talon_marks[peer]=owner
	var key:String=port.target_token(target)
	var row:Dictionary=owner.targets.get(key,{})
	var profile:Dictionary=Motion.profile("knives").mark
	var count:=1+int(row.get("count",0)) if int(row.get("until",0))>now else 1
	if count>=int(profile.threshold):owner.targets.erase(key)
	else:owner.targets[key]={"count":count,"until":now+preload("res://weaver_reaper_oracle_cards.gd").talon_window(stats,profile),"target":target,"token":int(receipt.token)}
	return count

func _prune_talons(port,now:int)->void:
	for peer in _talon_marks.keys():
		var owner:Dictionary=_talon_marks[peer]
		if port.talon_identity(peer)!=owner.identity:_talon_marks.erase(peer);continue
		for key in owner.targets.keys():
			var row:Dictionary=owner.targets[key]
			if now>=int(row.until) or not port.target_current(int(row.target),int(row.token)):owner.targets.erase(key)
		if owner.targets.is_empty():_talon_marks.erase(peer)

func _current(port, shot: Dictionary) -> bool:
	return port.current(int(shot.player), int(shot.epoch), int(shot.life), int(shot.binding))

func pending_count() -> int:
	return _pending.size()

func is_empty() -> bool:
	return _pending.is_empty()

func clear() -> void:
	_pending.clear()
	_charges.clear()
	_maintained.clear()
	_talon_marks.clear()
	_revision += 1

## Detached presentation/debug data. Event objects remain owned by their event
## system; views expose only their scalar identity, never a mutable event handle.
func views() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for shot in _pending: result.append(_view(shot))
	result.make_read_only()
	return result

func inspect(queue_id: int) -> Dictionary:
	for shot in _pending:
		if int(shot.queue_id) == queue_id: return _view(shot)
	return {}

func savepoint() -> Dictionary:
	return {"serial":_serial, "pending":_pending.duplicate(true), "charges":_charges.duplicate(true), "maintained":_maintained.duplicate(true),"talon_marks":_talon_marks.duplicate(true)}

## A pressed physical button cannot be restored after a process restart.
## Admitted releases remain in the queue, but uncommitted holds are omitted.
func suspension_savepoint() -> Dictionary:
	var point:=savepoint()
	point.charges={}
	point.maintained={}
	return point

func restore_savepoint(saved: Dictionary) -> void:
	clear()
	_serial = maxi(_serial, int(saved.serial))
	_charges = saved.get("charges",{}).duplicate(true)
	_maintained = saved.get("maintained",{}).duplicate(true)
	_talon_marks = saved.get("talon_marks",{}).duplicate(true)
	var groups := {}
	for source in saved.pending:
		var shot: Dictionary = source.duplicate(true)
		var group: int = shot.hit_group
		if not groups.has(group): groups[group] = shot.hits
		shot.hits = groups[group]
		shot.stats = _freeze(shot.stats)
		_pending.append(shot)

static func _flight_ms(origin: Vector3, end: Vector3, profile: Dictionary) -> int:
	return maxi(30, roundi(origin.distance_to(end) / float(profile.speed) * 1000))

static func _freeze(value: Variant) -> Variant:
	if value is Dictionary:
		for key in value: _freeze(value[key])
		value.make_read_only()
	elif value is Array:
		for child in value: _freeze(child)
		value.make_read_only()
	return value

static func _view(value: Variant) -> Variant:
	if value is Dictionary:
		var result := {}
		for key in value: result[key] = _view(value[key])
		result.make_read_only()
		return result
	if value is Array:
		var result: Array = []
		for child in value: result.append(_view(child))
		result.make_read_only()
		return result
	if value is Events:
		return _freeze({"identity":value.identity, "actor":value.actor, "source":value.source,
			"epoch":value.epoch, "life_generation":value.life_generation})
	return value
