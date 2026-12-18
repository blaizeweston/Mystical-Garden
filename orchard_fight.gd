extends RefCounted
## Host-only specialist for the new Orchard encounter. Legacy suspended fights
## keep boss_lair_fights' old plans. No new combat, reward or save authority.
const Rules=preload("res://orchard_moves.gd")
const Hazards=preload("res://orchard_hazards.gd")
const Safety=preload("res://boss_lair_fights.gd")
const Attacks=preload("res://enemy_attack.gd")
const Hits=preload("res://enemy_attack_hits.gd")
const Feedback=preload("res://enemy_move_feedback.gd")
const Participation=preload("res://expedition_participation.gd")
const Omens=preload("res://oracle_omens.gd")
const Audio=preload("res://event_audio.gd")
const HINT_BASE:=-525000
const WALL_KIND:=0 # Existing root body recipe; the cage marker is not a new collectible species.
const WALL_HP_RATIO:=.075

static func prepare(game:Node)->void:
	game.tactics.memory.orchard_version=Rules.VERSION
	game.tactics.memory.orchard_phase_start=0

static func plan_base(game:Node,mode:String,face:Vector3)->Dictionary:
	var origin:Vector3=game.tactics.position
	return {"mode":mode,"variant":"walking_grove","origin":origin,"from":origin,"to":face,"face":face,
		"form":"","cue":"","radius":0.0,"inner":0.0,"span":0.0,"width":0.0,"areas":[],"bank":-1,"anchor":Vector3.INF,
		"open":"uprooting","recovery":1800,"windup":1800}

static func wall_count(game:Node)->int:
	return 3+clampi(int(game.encounter_party_size)-1,0,3)

static func wall_points(game:Node)->Array[Vector3]:
	var result:Array[Vector3]=[]
	for index in wall_count(game):result.append(Rules.ring_point(index,wall_count(game),game.participation.seed()))
	return result

static func active_hazards(game:Node)->bool:
	return game.enemy_hazards.any(func(entry):return Hazards.owns(entry))

static func wall_winding(game:Node)->bool:
	for slot in game.encounter.scout_count():
		if game.encounter.alive(slot) and game.encounter.scout(slot).has("orchard_wall") and int(game.encounter.scout(slot).windup)>0:return true
	return false

static func draft(game:Node,mode:String,target:Vector3,now:int)->Dictionary:
	var phase:int=game.tactics.boss_phase
	var origin:Vector3=game.tactics.position
	var plan:=plan_base(game,mode,target)
	var forward:=Safety.direction(origin,target)
	match mode:
		"orchard_drag":
			var end:=origin.move_toward(target,Rules.DRAG_STEP)
			# This is a heave of the whole body. Commit only a certified stride
			# with its full body clearance, not a point-sized dash to a player.
			end=game.Battlefield.world(game.battlefield.ground.travel(game.Battlefield.planar(origin),game.Battlefield.planar(end),Rules.BODY_RADIUS))
			if end.distance_to(origin)<.35:return {}
			plan.to=end;plan.face=end;plan.anchor=end;plan.form="drag";plan.cue="Roots plant • heave"
			plan.windup=Rules.DRAG_MS;plan.recovery=1900
		"root_sweep":
			plan.form="sweep";plan.cue="Root sweep";plan.radius=Rules.FINAL_SWEEP_RADIUS if phase==Rules.CAGED_PHASE else Rules.SWEEP_RADIUS
			plan.inner=Rules.SWEEP_INNER;plan.span=Rules.sweep_span(phase)
			plan.to=origin+forward*3.0;plan.windup=1500 if phase==Rules.CAGED_PHASE else 2050
			plan.recovery=2100 if phase==Rules.CAGED_PHASE else 2300
			if not Safety.safe_for_party(game,plan,now):return {}
		Rules.FURROW:
			plan.form="sweep";plan.cue="Furrow fan"
			plan.radius=Rules.FURROW_RADIUS;plan.inner=Rules.SWEEP_INNER;plan.span=Rules.FURROW_SPAN
			plan.to=origin+forward*Rules.FURROW_RADIUS;plan.face=plan.to
			plan.windup=Rules.FURROW_WINDUP_MS;plan.recovery=Rules.FURROW_RECOVERY_MS
			if not Safety.safe_for_party(game,plan,now):return {}
		"orchard_spin":
			if phase==Rules.CAGED_PHASE:return {}
			plan.form="sweep";plan.cue="Root spin";plan.radius=Rules.SPIN_RADIUS
			plan.span=TAU;plan.to=origin+forward*3.0;plan.face=plan.to
			plan.windup=Rules.SPIN_WINDUP_MS;plan.recovery=Rules.SPIN_RECOVERY_MS
			if not Safety.safe_for_party(game,plan,now):return {}
		"orchard_slam":
			plan.form="slam";plan.cue="Root slam" if phase==0 else "Root slam • sequence"
			plan.windup=Rules.SLAM_WINDUP_MS if phase==0 else 1300;plan.to=origin+forward*3.5;plan.face=plan.to;plan.radius=Rules.HEAVY_WAVE.inner
			plan.sequence=phase>0
			plan.recovery=(Rules.FINISHER_DELAY_MS if plan.sequence else 0)+int(Rules.HEAVY_WAVE.duration)+1850
			if game.Bosses.free_hazard_slots(game)<(8 if plan.sequence else 1):return {}
		"orchard_cage_rise":
			plan.form="cage_rise";plan.cue="Root Cage • move inside";plan.radius=Rules.CAGE_RADIUS
			plan.from=Vector3.ZERO;plan.to=Vector3.ZERO;plan.sites=wall_points(game)
			plan.windup=Rules.CAGE_MIN_MS;plan.open="";plan.recovery=1300
			for player in game.players.values():
				if game.Life.alive(player):
					var retreat:float=maxf(0.0,Vector3(player.pos).length()-(Rules.CAGE_RADIUS-1.0))
					plan.windup=maxi(int(plan.windup),ceili(retreat/3.5*1000.0)+850)
			if game.encounter.living_scout_count()+plan.sites.size()>game.EncounterConfig.MAX_SCOUTS:return {}
		_:
			return {}
	plan.began=now
	return plan

static func commit(game:Node,mode:String,target:Vector3,now:int)->bool:
	var plan:=draft(game,mode,target,now)
	if plan.is_empty():return false
	game.tactics.memory.erase("orchard_chase")
	game.tactics.memory.erase("orchard_start_range")
	game.tactics.memory.lair_plan=plan
	game.tactics.attack_mode=mode;game.tactics.landing=plan.to;game.tactics.active_radius=plan.radius
	game.tactics.strike_at=now+int(plan.windup);game.tactics.winding_up=true
	if mode=="orchard_cage_rise":advance_cage(game,plan,now)
	if mode in ["root_sweep","orchard_spin","orchard_slam",Rules.FURROW]:Omens.begin_attack(game,game.tactics.memory,plan,now)
	Audio.enemy(game,plan,false)
	game.tactics.boss_moves+=1
	game.Journal.event("combat","orchard_move",{"move":mode,"phase":game.tactics.boss_phase,"floor":game.participation.floor(),"origin":plan.origin,"windup_ms":plan.windup})
	return true

## Ground movement itself never commits a damaging action. Test movement
## suppression passes zero delta; Frost and roots retain their ordinary authority.
static func walk_toward(game:Node,target:Vector3,delta:float,now:int)->bool:
	if delta<=0.0 or now<game.tactics.rooted_until:return false
	var origin:Vector3=game.tactics.position
	var step:=Rules.WALK_SPEED*delta*preload("res://frost_combat.gd").motion_scale(game.tactics.memory,now,true)
	var end:=origin.move_toward(target,step)
	var reached:Vector3=game.Battlefield.world(game.battlefield.ground.travel(game.Battlefield.planar(origin),game.Battlefield.planar(end),Rules.BODY_RADIUS))
	if reached.distance_squared_to(origin)<.00000001:return false
	game.tactics.position=reached
	return true

static func tick(game:Node,delta:float,now:int)->void:
	if game.encounter.hp(-1)<=0:return
	var memory:Dictionary=game.tactics.memory
	if game.tactics.winding_up:
		var plan:Dictionary=memory.get("lair_plan",{})
		if plan.get("mode","")=="orchard_drag":
			# DEV02's existing movement control deliberately calls with zero
			# delta. Cancel an uncompleted heave rather than later teleporting.
			if delta<=0.0:
				game.tactics.stop_attack();memory.erase("lair_plan");game.tactics.ready_at=now+350;return
			# Reach, plant, then transfer weight. The authored curve advances
			# the authoritative root ball only during the heave interval.
			var progress:=clampf(float(now-int(plan.began))/float(plan.windup),0,1)
			var heave:=smoothstep(.40,.79,progress)
			game.tactics.position=Vector3(plan.origin).lerp(plan.to,heave)
		elif plan.get("mode","")=="orchard_cage_rise":advance_cage(game,plan,now)
		if now>=game.tactics.strike_at:game.tactics.resolve_attack_from(-1,game.Bosses.resolve.bind(game,now))
		return
	game.battlefield.orchard_cage_radius=0.0
	if memory.has("orchard_spin_recovery") and now>=int(memory.orchard_spin_recovery.until):memory.erase("orchard_spin_recovery")
	if memory.has("orchard_recovery_start") and now>=int(memory.orchard_recovery_start):
		if now<game.tactics.ready_at:memory.lair_open={"kind":"uprooting","until":game.tactics.ready_at}
		memory.erase("orchard_recovery_start")
	var launch:Dictionary=memory.get("orchard_rock_launch",{})
	if not launch.is_empty() and now>=int(launch.at):
		memory.erase("orchard_rock_launch")
		var drops:=rocks(game,launch.origin,now,float(launch.damage))
		Hazards.append(game,drops)
	if active_hazards(game) or wall_winding(game) or now<game.tactics.ready_at or now<game.tactics.stagger_until:return
	var target:int=game.Director.target(game,game.tactics.position,memory,now)
	if target==0:return
	var victim:Vector3=game.players[target].pos
	var distance:float=game.tactics.position.distance_to(victim)
	if not game.tactics.engaged and distance>12.0:return
	game.tactics.engaged=true
	var wanted:int=game.Bosses.phase(game)
	if wanted>=1 and game.tactics.boss_phase==0:
		game.tactics.boss_phase=1
		memory.orchard_phase_start=game.tactics.boss_moves
		memory.lair_phase_until=now+1250;game.tactics.ready_at=now+1250
		game.Journal.event("combat","orchard_middle",{"floor":game.participation.floor()})
		return
	if wanted>=2 and game.tactics.boss_phase==1 and memory.get("orchard_middle_slam",false):
		if game.tactics.position.length()>.75:
			if not walk_toward(game,Vector3.ZERO,delta,now):commit(game,"orchard_slam",victim,now)
		else:commit(game,"orchard_cage_rise",Vector3.ZERO,now)
		return
	var phase:int=game.tactics.boss_phase
	var step:int=posmod(int(game.tactics.boss_moves)-int(memory.get("orchard_phase_start",0)),2)
	var move:String="orchard_spin" if step==0 else "orchard_slam"
	if phase==Rules.CAGED_PHASE:move="root_sweep" if step==0 else "orchard_slam"
	if phase==1 and wanted>=2 and not memory.get("orchard_middle_slam",false):move="orchard_slam"
	if phase!=Rules.CAGED_PHASE and distance>Rules.SPIN_RADIUS-.35:
		# Stop a fruitless pursuit, but give a closing grove room to reach a
		# stationary target. Walking itself never deals contact damage.
		var chase:float=memory.get("orchard_chase",0.)
		var limit:=2.45+.4*posmod(game.tactics.boss_moves,3)
		if not memory.has("orchard_start_range"):memory.orchard_start_range=distance
		var closing:bool=float(memory.orchard_start_range)-distance>chase*.7
		if chase<limit or (closing and chase<6.5):
			if walk_toward(game,victim.move_toward(game.tactics.position,Rules.SPIN_RADIUS-.55),delta,now):
				memory.orchard_chase=chase+delta
				return
		if move=="orchard_spin" and distance>Rules.SPIN_RADIUS:move="orchard_slam"
	if move=="root_sweep" and distance>Rules.FINAL_SWEEP_RADIUS:move="orchard_slam"
	# At range the spin/sweep slot used to fall back to yet another full
	# sequence. Keep the opening and mandatory middle slams. A fan needs
	# a target inside its reach and a certified way out for every player.
	if move=="orchard_slam" and game.tactics.attack_mode=="orchard_slam" and distance>Rules.SPIN_RADIUS and distance<=Rules.FURROW_RADIUS:
		if phase!=1 or memory.get("orchard_middle_slam",false):
			if commit(game,Rules.FURROW,victim,now):return
	if not commit(game,move,victim,now):
		if not commit(game,"orchard_slam",victim,now):game.tactics.ready_at=now+350

static func rock_escape(game:Node,at:Vector3,areas:Array,now:int)->Vector3:
	# Check the landing-time retreat for all clustered marks and existing
	# hazards against the actual floor. Wave fronts are timed annuli, not
	# large permanent danger disks. A player can make the intervening dodge.
	var landing:=now+Rules.ROCK_DELAY_MS
	for distance in [2.7,3.8,5.2]:
		for index in 16:
			var direction:=Vector3(cos(TAU*index/16.0),0,sin(TAU*index/16.0))
			var candidate:=at+direction*float(distance)
			if not game.battlefield.clear_line(at,candidate,game.Battlefield.CLEARANCE) or game.battlefield.occupied(candidate,.40):continue
			if areas.any(func(zone):return Vector3(zone.point).distance_to(candidate)<=float(zone.radius)+.35):continue
			var safe:=true
			for hazard in game.enemy_hazards:
				if int(hazard.activate)>landing or int(hazard.until)<landing:continue
				var radial:float=candidate.distance_to(hazard.point)
				if hazard.kind==Hazards.WAVE_KIND:
					var front:float=lerpf(float(hazard.wave.inner),float(hazard.wave.outer),clampf(float(landing-int(hazard.activate))/float(maxi(1,int(hazard.until)-int(hazard.activate))),0,1))
					if absf(radial-front)<.70:safe=false;break
				elif radial<float(hazard.radius)+.35:safe=false;break
			if safe:return candidate
	return Vector3.INF

static func rocks(game:Node,origin:Vector3,now:int,damage:float)->Array[Dictionary]:
	var result:Array[Dictionary]=[]
	var areas:Array=[]
	for peer in game.players:
		if not game.Life.alive(game.players[peer]):continue
		var at:Vector3=game.players[peer].pos
		if game.battlefield.occupied(at,.45) or result.any(func(entry):return Vector3(entry.point).distance_to(at)<Rules.ROCK_RADIUS*2.1):continue
		areas.append(Safety.area(at,Rules.ROCK_RADIUS,Hazards.ROCK_KIND,0,0))
		# Don't seal a player's only reachable retreat with stacked landings.
		var suitable:=true
		for participant in game.players.values():
			if game.Life.alive(participant) and areas.any(func(zone):return Vector3(zone.point).distance_to(participant.pos)<=float(zone.radius)+.35) and not rock_escape(game,participant.pos,areas,now).is_finite():suitable=false;break
		if not suitable:areas.pop_back();continue
		result.append(Hazards.make(game,"rock",origin,at,now,now+Rules.ROCK_DELAY_MS,damage))
	return result

static func resolve(game:Node,plan:Dictionary,now:int,damage:float)->void:
	if plan.is_empty():return
	match str(plan.mode):
		"orchard_drag":
			game.tactics.position=plan.to
			Audio.enemy(game,plan,true)
		"root_sweep","orchard_spin",Rules.FURROW:
			# Point and span exactly match the committed warning, including the
			# inner gap. Each living participant in the sector can be hit.
			Audio.enemy(game,plan,true)
			var profile:String="furrow" if plan.mode==Rules.FURROW else "spin" if plan.mode=="orchard_spin" else ("final_motion" if is_equal_approx(float(plan.radius),Rules.FINAL_SWEEP_RADIUS) else "final") if game.tactics.boss_phase==Rules.CAGED_PHASE else "middle" if game.tactics.boss_phase==1 else "opening"
			var entry:=Hazards.sector(game,profile,plan,now,damage)
			if Hazards.append(game,[entry]) and not Hazards.tick(game,entry,now):preload("res://enemy_expanding_waves.gd").retire(game,entry)
		"orchard_slam":
			Audio.enemy(game,plan,true)
			var entries:Array[Dictionary]=[]
			if plan.sequence:
				for delay in Rules.SMALL_DELAYS_MS:entries.append(Hazards.make(game,"small",plan.origin,plan.origin,now,now+int(delay),damage))
				entries.append(Hazards.make(game,"finisher",plan.origin,plan.origin,now,now+Rules.FINISHER_DELAY_MS,damage))
			else:entries.append(Hazards.make(game,"heavy",plan.origin,plan.origin,now,now,damage))
			if Hazards.append(game,entries):
				game.tactics.memory.orchard_slam_face=plan.face
				if plan.sequence:game.tactics.memory.orchard_rock_launch={"at":now+int(Rules.SMALL_DELAYS_MS[1]),"origin":plan.origin,"damage":damage}
				if game.tactics.boss_phase==1:game.tactics.memory.orchard_middle_slam=true
				game.tactics.memory.orchard_recovery_start=now+int(Rules.HEAVY_WAVE.duration)+(Rules.FINISHER_DELAY_MS if plan.sequence else 0)
				# First impact is evaluated now, not on a later frame.
				for entry in entries:
					if int(entry.activate)<=now and not Hazards.tick(game,entry,now):preload("res://enemy_expanding_waves.gd").retire(game,entry)
					if not game.persistence_session.can_simulate():return
		"orchard_cage_rise":
			close_cage(game,plan,now)
	if plan.mode=="orchard_spin" and game.participation.active() and game.persistence_session.can_simulate():
		game.tactics.memory.orchard_spin_recovery={"until":now+Rules.SPIN_RECOVERY_MS,"face":plan.face}
		game.tactics.memory.orchard_recovery_start=now+Rules.SPIN_BRAKE_MS
	elif str(plan.open)!="" and plan.mode!="orchard_slam" and game.participation.active() and game.persistence_session.can_simulate():
		game.tactics.memory.lair_open={"kind":plan.open,"until":game.tactics.ready_at}
		if plan.mode in ["root_sweep",Rules.FURROW]:
			game.tactics.memory.lair_open.kind=plan.mode
			game.tactics.memory.lair_open.face=plan.face
			if plan.mode==Rules.FURROW:
				game.tactics.memory.lair_open.origin=plan.from
				game.tactics.memory.lair_open.duration=game.tactics.ready_at-now

static func cage_position(field:RefCounted,at:Vector3,sites:Array)->Vector3:
	var inner:=Rules.inside_final(at,1.0)
	for inset in [0.0,.9,1.8,2.7,4.0]:
		var candidate:=inner.move_toward(Vector3.ZERO,inset)
		if field.occupied(candidate,.48):continue
		if sites.any(func(site):return Vector3(site).distance_to(candidate)<1.25):continue
		return candidate
	return Vector3.ZERO

static func advance_cage(game:Node,plan:Dictionary,now:int)->void:
	var radius:=Rules.closing_radius(plan,now)
	# The active-radius campaign word already travels in every accepted frame.
	# Host collision, guest prediction and the visible wall share this sample.
	game.tactics.active_radius=radius
	game.battlefield.boss_phase=game.tactics.boss_phase
	game.battlefield.orchard_cage_radius=radius
	constrain_players(game)

static func restore_cage(game:Node,now:int)->void:
	var plan:Dictionary=game.tactics.memory.get("lair_plan",{})
	if Rules.modern(game) and game.tactics.winding_up and plan.get("mode","")=="orchard_cage_rise":advance_cage(game,plan,now)

static func constrain_players(game:Node)->void:
	if not Rules.modern(game):return
	var field:RefCounted=game.battlefield
	for player in game.players.values():
		if not Participation.is_wild(player):continue
		var before:Vector3=player.pos
		var inside:Vector3=field.clamp_orchard_cage(before)
		# Also catch a captured movement ability released after the final
		# terrain swap; the old destination must not strand a player outside.
		if game.tactics.boss_phase==Rules.CAGED_PHASE and field.occupied(inside,.34):
			inside=cage_position(field,inside,wall_points(game))
		if not inside.is_equal_approx(before):
			player.pos=inside;player.velocity=Vector3.ZERO

static func close_cage(game:Node,plan:Dictionary,now:int)->void:
	var field:RefCounted=game.Battlefield.new()
	field.configure(game.participation.route(),game.participation.depth(),game.participation.seed(),game.tactics.boss_kind,Rules.CAGED_PHASE)
	# Only players (including fallen bodies) who would be stranded are moved.
	# There is no hit for the terrain transition. Parked players are checked
	# against these same bounds on rebind. Saved drops outside remain intact.
	var moved:=0
	for player in game.players.values():
		if not Participation.is_wild(player):continue
		if field.occupied(player.pos,.48) or plan.sites.any(func(site):return Vector3(site).distance_to(player.pos)<1.25):
			player.pos=cage_position(field,player.pos,plan.sites);player.velocity=Vector3.ZERO;moved+=1
	for slot in game.encounter.scout_count():
		if not game.encounter.alive(slot):continue
		var scout:Dictionary=game.encounter.scout(slot)
		if field.occupied(scout.pos,.48) or plan.sites.any(func(site):return Vector3(site).distance_to(scout.pos)<1.25):
			scout.pos=cage_position(field,scout.pos,plan.sites);scout.windup=0;scout.erase("attack")
	game.battlefield=field
	game.tactics.boss_phase=Rules.CAGED_PHASE;game.tactics.position=Vector3.ZERO
	game.tactics.memory.orchard_phase_start=game.tactics.boss_moves
	var spawned:=0
	for index in plan.sites.size():
		var at:Vector3=plan.sites[index]
		if field.occupied(at,Rules.WALL_HURT_RADIUS):continue
		var slot:int=game.encounter.first_open_scout_slot(true)
		if slot>=game.EncounterConfig.MAX_SCOUTS:slot=game.encounter.first_open_scout_slot()
		if slot>=game.EncounterConfig.MAX_SCOUTS:continue
		var scout:Dictionary=game.make_scout(WALL_KIND,at,100+index,0,0)
		scout.hp=maxi(20,roundi(float(game.encounter_health())*WALL_HP_RATIO));scout.max_hp=scout.hp
		scout.summoned=true;scout.orchard_wall={"index":index,"anchor":at};scout.variant="";scout.engaged=true
		scout.ready=now+2300+index*300;scout.ranged=false
		if game.encounter.register_scout(scout,slot)>=0:spawned+=1
	game.Journal.event("combat","orchard_cage_closed",{"floor":game.participation.floor(),"moved":moved,"tendrils":spawned})

static func tick_wall(game:Node,slot:int,now:int)->void:
	if game.encounter.hp(-1)<=0 or game.tactics.boss_phase!=Rules.CAGED_PHASE:return
	var scout:Dictionary=game.encounter.scout(slot)
	var from:Vector3=scout.pos
	if int(scout.windup)>0:
		if now<int(scout.windup):return
		var plan:Dictionary=scout.get("attack",{})
		scout.windup=0;scout.ready=now+Rules.WALL_RECOVERY_MS;scout.erase("attack")
		scout.ready=Omens.release_attack(scout,plan,int(scout.ready))
		scout.orchard_lash_released=now
		scout.orchard_lash_face=plan.get("face",Vector3.ZERO)
		if not plan.is_empty():
			var damage:float=game.Director.Balance.boss_hit(game,game.Enemies.get_kind(20),"orchard_wall")*.56
			var entry:=Hazards.sector(game,"wall",plan,now,damage,slot)
			if Hazards.append(game,[entry]) and not Hazards.tick(game,entry,now):preload("res://enemy_expanding_waves.gd").retire(game,entry)
		return
	if now<int(scout.ready) or now<int(scout.get("stagger_until",0)) or now<int(scout.rooted_until) or game.tactics.winding_up or active_hazards(game) or wall_winding(game):return
	var inward:Vector3=-from.normalized()
	var plan:=plan_base(game,"orchard_wall",from+inward*2.0)
	plan.from=from;plan.origin=from;plan.to=from+inward*Rules.WALL_REACH;plan.face=plan.to
	plan.form="sweep";plan.radius=Rules.WALL_REACH;plan.span=Rules.WALL_SPAN;plan.windup=Rules.WALL_WINDUP_MS
	# Keep a straight lash where it reaches. Otherwise the tendril can
	# turn towards a flanking player once, before publishing its warning.
	var found:=false
	for player in game.players.values():
		if not game.Life.alive(player):continue
		var offset:Vector3=player.pos-from
		if offset.length()>Rules.WALL_REACH or offset.length()<.001:continue
		var turn:=inward.signed_angle_to(offset.normalized(),Vector3.UP)
		if absf(turn)>Rules.WALL_TURN+Rules.WALL_SPAN*.5:continue
		if absf(turn)>Rules.WALL_SPAN*.5:
			plan.to=from+inward.rotated(Vector3.UP,clampf(turn,-Rules.WALL_TURN,Rules.WALL_TURN))*Rules.WALL_REACH
			plan.face=plan.to
		found=true
		break
	if not found:return
	if not Safety.safe_for_party(game,plan,now):return
	scout.attack=plan;scout.mode="orchard_wall";scout.blast=plan.to;scout.windup=now+Rules.WALL_WINDUP_MS
	Omens.begin_attack(game,scout,plan,now)
	Audio.enemy(game,plan,false)

static func defeated(game:Node)->void:
	if not Rules.modern(game):return
	if game.battlefield.orchard_cage_radius>0.0:game.tactics.active_radius=0.0
	game.battlefield.orchard_cage_radius=0.0
	for slot in game.encounter.scout_count():
		if game.encounter.scout(slot).has("orchard_wall") and game.encounter.alive(slot):game.encounter.despawn(slot)
	game.enemy_hazards.clear()
	if game.tactics.boss_phase==Rules.CAGED_PHASE:
		# The wall persists for the entire live encounter. On the boss's
		# confirmed defeat reopen the old approach, including untouched loot.
		game.tactics.boss_phase=Rules.RELEASED_PHASE
		var field:RefCounted=game.Battlefield.new()
		field.configure(game.participation.route(),game.participation.depth(),game.participation.seed(),game.tactics.boss_kind,Rules.RELEASED_PHASE)
		game.battlefield=field
	game.tactics.memory.erase("lair_plan")
	game.tactics.memory.erase("lair_open")
	game.tactics.memory.erase("orchard_spin_recovery")

static func valid_lash(anchor:Vector3,attack:Dictionary)->bool:
	var ray:Vector3=attack.face-anchor
	return attack.get("to")==attack.face and attack.get("from")==anchor and is_zero_approx(ray.y) and is_equal_approx(ray.length(),Rules.WALL_REACH) and ray.angle_to(-anchor)<=Rules.WALL_TURN+.0001

static func valid_saved(game:Node)->bool:
	if not Rules.modern(game):
		return game.tactics.boss_kind!=20 or game.tactics.boss_phase<=2
	if game.tactics.boss_phase not in [0,1,Rules.CAGED_PHASE,Rules.RELEASED_PHASE]:return false
	for key in ["orchard_chase","orchard_start_range"]:
		var value:Variant=game.tactics.memory.get(key,0.)
		if not value is float or not is_finite(value) or value<0.:return false
	var plan:Dictionary=game.tactics.memory.get("lair_plan",{})
	if game.tactics.winding_up:
		if plan.get("mode","") not in ["orchard_drag","root_sweep","orchard_spin","orchard_slam","orchard_cage_rise",Rules.FURROW] or not plan.get("origin") is Vector3 or not plan.origin.is_finite() or not plan.get("to") is Vector3 or not plan.to.is_finite() or not plan.get("began") is int or not plan.get("windup") is int or not plan.get("recovery") is int:return false
		if plan.mode==Rules.FURROW:
			if game.tactics.attack_mode!=Rules.FURROW or plan.get("form")!="sweep" or plan.get("from")!=plan.origin or plan.get("face")!=plan.to:return false
			if plan.windup!=Rules.FURROW_WINDUP_MS or plan.recovery!=Rules.FURROW_RECOVERY_MS or plan.get("radius")!=Rules.FURROW_RADIUS or plan.get("span")!=Rules.FURROW_SPAN or plan.get("inner")!=Rules.SWEEP_INNER:return false
			if not is_equal_approx(plan.to.y,plan.origin.y) or not is_equal_approx(plan.to.distance_to(plan.origin),Rules.FURROW_RADIUS):return false
		if plan.mode=="orchard_spin" and (game.tactics.boss_phase==Rules.CAGED_PHASE or plan.get("form")!="sweep" or not is_equal_approx(float(plan.get("radius",-1.0)),Rules.SPIN_RADIUS) or plan.get("inner")!=0.0 or not is_equal_approx(float(plan.get("span",-1.0)),TAU)):return false
		if plan.mode=="orchard_cage_rise" and plan.get("sites",[])!=wall_points(game):return false
	if game.tactics.boss_phase==Rules.CAGED_PHASE and not game.tactics.position.is_equal_approx(Vector3.ZERO):return false
	var launch:Dictionary=game.tactics.memory.get("orchard_rock_launch",{})
	if not launch.is_empty() and (not launch.get("at") is int or not launch.get("origin") is Vector3 or not launch.origin.is_finite() or not (launch.get("damage") is float or launch.get("damage") is int) or not is_finite(float(launch.damage)) or launch.damage<=0.0):return false
	var opening:Dictionary=game.tactics.memory.get("lair_open",{})
	if opening.get("kind","")==Rules.FURROW:
		if not opening.get("until") is int or not opening.get("duration") is int or opening.duration<=0:return false
		if not opening.get("origin") is Vector3 or not opening.origin.is_finite() or not opening.get("face") is Vector3 or not opening.face.is_finite():return false
		if not is_equal_approx(opening.origin.distance_to(opening.face),Rules.FURROW_RADIUS):return false
	var spin:Dictionary=game.tactics.memory.get("orchard_spin_recovery",{})
	if not spin.is_empty() and (not spin.get("until") is int or not spin.get("face") is Vector3 or not spin.face.is_finite()):return false
	var seen:Dictionary={}
	var sites:=wall_points(game)
	for slot in game.encounter.scout_count():
		var scout:Dictionary=game.encounter.scout(slot)
		if not scout.has("orchard_wall"):continue
		var wall:Dictionary=scout.orchard_wall
		var index:int=int(wall.get("index",-1))
		if index<0 or index>=sites.size() or seen.has(index) or wall.get("anchor")!=sites[index] or scout.pos!=wall.anchor or not scout.get("summoned",false):return false
		if game.encounter.alive(slot) and game.tactics.boss_phase!=Rules.CAGED_PHASE:return false
		if game.encounter.alive(slot) and int(scout.windup)>0:
			var attack:Dictionary=scout.get("attack",{})
			if attack.get("mode","")!="orchard_wall" or attack.get("from")!=wall.anchor or not attack.get("face") is Vector3 or not valid_lash(wall.anchor,attack) or not is_equal_approx(float(attack.get("radius",0.0)),Rules.WALL_REACH) or not is_equal_approx(float(attack.get("span",0.0)),Rules.WALL_SPAN):return false
		seen[index]=true
	return game.tactics.boss_phase!=Rules.CAGED_PHASE or seen.size()==sites.size()

static func point(at:Vector3)->Array:
	return [at.x,0,at.z]

static func pose_hint(id:int,plan:Dictionary,remaining:float)->Dictionary:
	var hint:=Attacks.warning(id,"orchard_pose",plan.origin,plan.face,0.0,0.0,remaining)
	hint.actor=-1;hint.pose="orchard_slam_small" if plan.mode=="orchard_slam" and plan.get("sequence",false) else plan.mode;hint.face=point(plan.face);hint.elapsed=maxf(0.0,float(plan.windup)*.001-remaining);hint.total=float(plan.windup)*.001
	if hint.pose=="orchard_slam_small":hint.pulse=1
	return hint

static func hints(game:Node,now:int)->Array:
	var result:Array=[]
	if game.encounter.hp(-1)<=0:return result
	var memory:Dictionary=game.tactics.memory
	var plan:Dictionary=memory.get("lair_plan",{})
	if game.tactics.winding_up and not plan.is_empty():
		var remaining:=maxf(0.0,float(game.tactics.strike_at-now)*.001)
		result.append(pose_hint(HINT_BASE,plan,remaining))
		var role:String={"sweep":"orchard_sweep","drag":"orchard_drag","slam":"orchard_wave_pending","cage_rise":"orchard_cage_rise"}.get(plan.form,"")
		var main:=Attacks.warning(HINT_BASE-1,role,plan.from,plan.to,float(plan.radius),0.0,remaining)
		main.face=point(plan.face);main.inner=plan.inner;main.span=plan.span;main.lair="root";main.cue=plan.cue
		main.interior_escape=plan.form=="sweep" and plan.inner>0.0
		if plan.mode==Rules.FURROW:main.role=Rules.FURROW
		if plan.form=="drag":main.radius=Rules.BODY_RADIUS;main.lair="open"
		if plan.form=="slam":
			var spec:=Rules.SMALL_WAVE if plan.sequence else Rules.HEAVY_WAVE
			main.from=point(plan.origin);main.to=main.from;main.inner=spec.inner;main.outer=spec.outer;main.radius=spec.outer;main.profile="small" if plan.sequence else "heavy"
		if plan.form=="cage_rise":main.sites=plan.sites.map(func(at):return point(at))
		result.append(main)
	elif active_hazards(game):
		var waves:Array=game.enemy_hazards.filter(func(entry):return entry.get("kind","")==Hazards.WAVE_KIND)
		waves.sort_custom(func(a,b):return int(a.activate)<int(b.activate))
		if not waves.is_empty():
			var next:Dictionary=waves[0]
			for entry in waves:
				if entry.started:next=entry
				elif now-int(next.activate)>450:next=entry;break
				else:break
			var face:Vector3=memory.get("orchard_slam_face",game.tactics.position+Vector3.FORWARD)
			var cue:=Attacks.warning(HINT_BASE,"orchard_pose",game.tactics.position,face,0,0,maxf(0.0,float(next.activate-now)*.001))
			cue.actor=-1;cue.pose="orchard_wave_"+str(next.profile);cue.elapsed=float(now-int(next.activate))*.001;cue.total=1.0;cue.face=point(face)
			# A root pair is fixed before the first impact and stays the same
			# at release; later pulses use their committed sequence ordinal.
			cue.pulse=Rules.SMALL_DELAYS_MS.find(int(next.activate)-int(next.launch))+1 if next.profile=="small" else int(next.id)
			result.append(cue)
	elif int(memory.get("lair_open",{}).get("until",0))>now:
		var opened:=Attacks.warning(HINT_BASE-2,"lair_open",game.tactics.position,game.tactics.position,Rules.BODY_RADIUS,0,maxf(0.0,float(memory.lair_open.until-now)*.001))
		opened.actor=-1;opened.pose="uprooting";opened.lair="open";opened.cue="Roots exposed";result.append(opened)
		if memory.lair_open.kind==Rules.FURROW:
			var elapsed:=maxf(0.,float(memory.lair_open.duration)*.001-float(opened.remaining))
			var target:Vector3=memory.lair_open.face
			var pose:=Attacks.warning(HINT_BASE,"orchard_pose",game.tactics.position,target,0,0,opened.remaining)
			pose.actor=-1;pose.pose="orchard_furrow_recover";pose.elapsed=elapsed;pose.total=Rules.FURROW_RECOVERY_MS*.001
			result.append(pose)
			if elapsed<.86:
				var fan:=Attacks.warning(HINT_BASE-1,Rules.FURROW,memory.lair_open.origin,target,Rules.FURROW_RADIUS,0,.86-elapsed)
				fan.elapsed=elapsed;fan.inner=Rules.SWEEP_INNER;fan.span=Rules.FURROW_SPAN
				result.append(fan)
		if memory.lair_open.kind=="root_sweep":
			var recovery:float=2.1 if game.tactics.boss_phase==Rules.CAGED_PHASE else 2.3
			var face:Vector3=memory.lair_open.get("face",game.tactics.position+Vector3.BACK)
			var cue:=Attacks.warning(HINT_BASE,"orchard_pose",game.tactics.position,face,0,0,opened.remaining)
			cue.actor=-1;cue.pose=memory.lair_open.kind+"_recover";cue.elapsed=maxf(0.0,recovery-opened.remaining);cue.total=recovery;cue.face=point(face);result.append(cue)
	elif int(memory.get("lair_phase_until",0))>now:
		var middle:=Attacks.warning(HINT_BASE-3,"lair_phase",game.tactics.position,game.tactics.position,Rules.BODY_RADIUS,0,float(memory.lair_phase_until-now)*.001)
		middle.cue="Roots deepen";middle.lair="root";result.append(middle)
	var spin:Dictionary=memory.get("orchard_spin_recovery",{})
	if not game.tactics.winding_up and int(spin.get("until",0))>now:
		var remaining:float=float(int(spin.until)-now)*.001
		var cue:=Attacks.warning(HINT_BASE,"orchard_pose",game.tactics.position,spin.face,0,0,remaining)
		cue.actor=-1;cue.pose="orchard_spin_recover";cue.total=Rules.SPIN_RECOVERY_MS*.001;cue.elapsed=cue.total-remaining;cue.face=point(spin.face);result.append(cue)
	for slot in game.encounter.scout_count():
		if not game.encounter.alive(slot):continue
		var scout:Dictionary=game.encounter.scout(slot)
		if not scout.has("orchard_wall"):continue
		var lash:Dictionary=scout.get("attack",{})
		if int(scout.windup)<=0 or lash.is_empty():
			var elapsed:float=float(now-int(scout.get("orchard_lash_released",-100000)))*.001
			if elapsed>=0.0 and elapsed<.72:
				var recoil:=Attacks.warning(HINT_BASE-40-slot,"orchard_pose",scout.pos,scout.get("orchard_lash_face",Vector3.ZERO),0.0,0.0,.72-elapsed)
				recoil.actor=slot;recoil.pose="orchard_wall_recover";recoil.elapsed=elapsed;recoil.total=.72;result.append(recoil)
			continue
		var cue:=Attacks.warning(HINT_BASE-40-slot,"orchard_sweep",scout.pos,lash.to,Rules.WALL_REACH,0,maxf(0.0,float(scout.windup-now)*.001))
		cue.actor=slot;cue.pose="orchard_wall";cue.face=point(lash.face);cue.inner=0.0;cue.span=Rules.WALL_SPAN;cue.cue="Wall tendril";cue.lair="root"
		result.append(cue)
	return result
