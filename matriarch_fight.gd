extends RefCounted
## Scripted expedition boss specialist. The roster, terrain, incoming combat,
## snapshots and settlement remain the ordinary world authorities.
const Rules=preload("res://matriarch_moves.gd")
const Hazards=preload("res://matriarch_hazards.gd")
const Support=preload("res://enemy_support.gd")
const Omens=preload("res://oracle_omens.gd")
const Audio=preload("res://event_audio.gd")
const Participation=preload("res://expedition_participation.gd")
const HINT_BASE:=-540000

static func prepare(game:Node)->void:
	game.tactics.boss_phase=Rules.OPENING
	game.tactics.memory.matriarch_version=Rules.VERSION
	game.tactics.memory.nursery_cursor=0
	game.tactics.memory.nursery_bed_cursor=0
	game.tactics.memory.nursery_middle_casts=0

static func count_brood(game:Node)->int:
	var count:=0
	for slot in game.encounter.scout_count():
		if game.encounter.alive(slot) and game.encounter.scout(slot).has("matriarch_sapling"):count+=1
	return count

static func brood_limit(game:Node)->int:return Rules.brood_limit(game.encounter_party_size)

static func safe_hatch(game:Node,at:Vector3)->bool:
	return at.distance_to(game.tactics.position)>Rules.BODY_RADIUS+.75 and Support.hatch_safe(game,at) and game.battlefield.can_spawn(at)

static func sites(game:Node,phase:int)->Array[Dictionary]:
	var budget:=brood_limit(game)-count_brood(game)
	if budget<=0:return []
	var active:=Rules.active_beds(phase);var result:Array[Dictionary]=[]
	var groups:=0
	var count_per_bed:=2 if phase!=Rules.FINAL or budget>=4 else 1
	var max_groups:=2 if phase==Rules.FINAL else 1
	for offset in active.size():
		var slot:=active[posmod(int(game.tactics.memory.nursery_bed_cursor)+offset,active.size())]
		var placed:=0
		var first_side:=-1 if posmod(int(game.tactics.memory.nursery_bed_cursor)+offset,2)==0 else 1
		for side in [first_side,-first_side]:
			var at:=Rules.hatch(slot,side)
			if not safe_hatch(game,at):continue
			result.append({"bed":slot,"side":side,"point":at})
			placed+=1;budget-=1
			if placed>=count_per_bed or budget<=0:break
		if placed>0:groups+=1
		if groups>=max_groups or budget<=0:break
	return result

static func spawn_brood(game:Node,hatches:Array,now:int)->void:
	var spawned:=0
	for site in hatches:
		if count_brood(game)>=brood_limit(game):break
		var at:Vector3=site.point
		if not safe_hatch(game,at):continue
		var slot:int=game.encounter.first_open_scout_slot()
		if slot>=game.EncounterConfig.MAX_SCOUTS:break
		var old_token:int=game.encounter.token(slot)
		var body:Dictionary=game.make_scout(Rules.SAPLING_KIND,at,100+slot,0,0)
		body.summoned=true;body.engaged=true;body.ranged=false;body.variant=""
		body.matriarch_sapling={"bed":site.bed,"side":site.side}
		body.ready=now+600
		if game.encounter.register_scout(body,slot)!=slot:continue
		for event in game.enemy_death_events:
			if int(event.get("source_token",-1))==old_token and old_token>0:event.retired=true
		spawned+=1
		game.emit_combat_event("swing","pulse",at,at,.48,Color("#d6ceb7"),.72,0)
	game.tactics.memory.nursery_bed_cursor+=1
	game.Journal.event("combat","matriarch_hatched",{"floor":game.participation.floor(),"spawned":spawned,"active":count_brood(game),"limit":brood_limit(game)})

static func escape(game:Node,entry:Dictionary,at:Vector3,windup:int)->Vector3:
	if not Hazards.covers(entry,at):return at
	var budget:float=game.WALK_SPEED*windup*.001-.45
	for distance in [1.35,2.25,3.2,4.3,5.5,6.6]:
		if float(distance)>budget:continue
		for index in 24:
			var candidate:=at+Vector3(cos(TAU*index/24.0),0,sin(TAU*index/24.0))*float(distance)
			var margin:=Hazards.covers(entry,candidate,.40)
			if margin or game.battlefield.occupied(candidate,.48) or not game.battlefield.clear_line(at,candidate,game.Battlefield.CLEARANCE):continue
			if entry.kind==Hazards.RIB and Rules.blocked(Rules.raised_mask(entry.slot,entry.get("pattern",0)),candidate,.48):continue
			return candidate
	return Vector3.INF

static func safe_for_party(game:Node,entry:Dictionary,windup:int)->bool:
	for actor in game.players.values():
		if game.Life.alive(actor) and not escape(game,entry,actor.pos,windup).is_finite():return false
	return true

static func select_rib(game:Node,victim:Vector3,now:int,damage:float)->Dictionary:
	var count:=0
	for slot in Rules.RIB_COUNT:count+=int(Hazards.occupied_slot(game,slot))
	if count>=2:return {}
	var choices: Array[int]=[]
	for slot in Rules.RIB_COUNT:
		if not Hazards.occupied_slot(game,slot):choices.append(slot)
	choices.sort_custom(func(a:int,b:int):
		var da:=Rules.rib_center(a).distance_squared_to(victim)
		var db:=Rules.rib_center(b).distance_squared_to(victim)
		return a<b if is_equal_approx(da,db) else da<db)
	for slot in choices:
		var at:=Rules.rib_center(slot)
		if at.distance_to(victim)>7.5:continue
		var entry:=Hazards.ribs(game,slot,now,damage)
		if safe_for_party(game,entry,Rules.RIB_WINDUP_MS):return entry
	return {}

static func commit(game:Node,mode:String,target:int,now:int)->bool:
	var memory:Dictionary=game.tactics.memory
	var origin:Vector3=game.tactics.position;var victim:Vector3=game.players[target].pos
	var face:=victim if victim.distance_squared_to(origin)>.01 else origin+Vector3.FORWARD
	var plan:Dictionary={"mode":mode,"from":origin,"to":face,"face":face,"began":now,"windup":0,"recovery":0,"areas":[],"hatches":[],"hazard":0}
	var damage:float=game.Director.Balance.boss_hit(game,game.Enemies.get_kind(Rules.KIND),mode)
	var entry:Dictionary={}
	match mode:
		"matriarch_rake":
			entry=Hazards.rake(game,origin,face,now,damage)
			plan.windup=Rules.RAKE_WINDUP_MS;plan.recovery=Rules.RAKE_RECOVERY_MS
			if not safe_for_party(game,entry,plan.windup):return false
		Rules.LANCE,Rules.CRUSH:
			var lance:=mode==Rules.LANCE
			if victim.distance_to(origin)>(Rules.LANCE_REACH if lance else Rules.CRUSH_RADIUS):return false
			entry=Hazards.roots(game,mode,origin,face,now,damage)
			plan.windup=entry.activate-now;plan.recovery=1650 if lance else 2050
			if not safe_for_party(game,entry,plan.windup):return false
		"matriarch_ribs":
			var route:=victim
			if victim.distance_to(origin)>Rules.RAKE_RADIUS-1.:
				var travel:Vector3=game.combat_velocity.get(target,Vector3.ZERO)
				route+=travel.limit_length(game.WALK_SPEED)*1.35
			entry=select_rib(game,route,now,damage)
			if entry.is_empty() and route!=victim:entry=select_rib(game,victim,now,damage)
			if entry.is_empty():return false
			plan.windup=Rules.RIB_WINDUP_MS;plan.recovery=1150 if game.tactics.boss_phase==Rules.FINAL else 1800
			plan.face=entry.point;plan.to=entry.point
		"matriarch_hatch","matriarch_scream":
			plan.hatches=sites(game,Rules.FINAL if mode=="matriarch_scream" else game.tactics.boss_phase)
			if plan.hatches.is_empty() and mode=="matriarch_hatch":return false
			plan.windup=Rules.SCREAM_MS if mode=="matriarch_scream" else Rules.HATCH_MS
			plan.recovery=1350 if game.tactics.boss_phase==Rules.FINAL or mode=="matriarch_scream" else 1700
		_:return false
	if not entry.is_empty():
		if not Hazards.append(game,entry):return false
		plan.hazard=entry.id
	memory.erase("nursery_chase")
	game.tactics.memory.phase_plan=plan
	game.tactics.attack_mode=mode;game.tactics.active_radius=0.0;game.tactics.landing=plan.to
	game.tactics.strike_at=now+int(plan.windup);game.tactics.winding_up=true
	Omens.begin_attack(game,memory,plan,now);Audio.enemy(game,plan,false)
	if mode!="matriarch_scream":
		memory.nursery_cursor+=1
		if game.tactics.boss_phase==Rules.MIDDLE:memory.nursery_middle_casts+=1
	game.tactics.boss_moves+=1
	game.Journal.event("combat","matriarch_cast",{"phase":game.tactics.boss_phase,"mode":mode,"floor":game.participation.floor(),"due":game.tactics.strike_at,"bed_sites":plan.hatches.size(),"rib":entry.get("slot",-1)})
	return true

static func finish(game:Node,now:int)->void:
	var memory:Dictionary=game.tactics.memory
	var plan:Dictionary=memory.get("phase_plan",{})
	if plan.is_empty():game.tactics.stop_attack();return
	game.tactics.winding_up=false
	game.tactics.ready_at=now+int(plan.recovery)+game.tactics.recovery_bonus
	game.tactics.recovery_bonus=0;memory.erase("phase_plan")
	game.tactics.ready_at=Omens.release_attack(memory,plan,game.tactics.ready_at)
	if plan.mode=="matriarch_scream":
		game.tactics.boss_phase=Rules.FINAL;game.battlefield.boss_phase=Rules.FINAL
		memory.nursery_cursor=1
		game.Journal.event("combat","matriarch_final",{"floor":game.participation.floor(),"limit":brood_limit(game)})
	if plan.mode in ["matriarch_hatch","matriarch_scream"]:spawn_brood(game,plan.hatches,now)
	if plan.mode=="matriarch_rake":memory.lair_open={"kind":"matriarch_braced","until":game.tactics.ready_at}
	Audio.enemy(game,plan,true)

static func tick(game:Node,delta:float,now:int)->void:
	if game.encounter.hp(-1)<=0:return
	var memory:Dictionary=game.tactics.memory
	if game.tactics.winding_up:
		if now>=game.tactics.strike_at:game.tactics.resolve_attack_from(-1,finish.bind(game,now))
		return
	if now<maxi(game.tactics.ready_at,game.tactics.stagger_until):return
	var target:int=game.Director.target(game,game.tactics.position,memory,now)
	if target==0:return
	game.tactics.engaged=true
	if game.has_method("is_practice_world") and game.is_practice_world() and not game.session.settings.attacks:
		if game.tactics.position.distance_to(game.players[target].pos)>1.65:
			game.tactics.position=game.battlefield.nursery_stride(game.tactics.position,game.players[target].pos,float(game.Enemies.get_kind(Rules.KIND).speed)*delta)
		return
	var wanted:int=game.Bosses.phase(game)
	if wanted>=1 and game.tactics.boss_phase==Rules.OPENING:
		game.tactics.boss_phase=Rules.MIDDLE;game.battlefield.boss_phase=Rules.MIDDLE
		memory.nursery_middle_casts=0;game.tactics.ready_at=now+450
		return
	if wanted>=2 and game.tactics.boss_phase==Rules.MIDDLE and int(memory.nursery_middle_casts)>0:
		if not commit(game,"matriarch_scream",target,now):game.tactics.ready_at=now+300
		return
	var victim:Vector3=game.players[target].pos
	var distance:float=game.tactics.position.distance_to(victim)
	var pace:float=float(game.Enemies.get_kind(Rules.KIND).speed)*preload("res://frost_combat.gd").motion_scale(memory,now,true)
	# Do not stop or brace on top of one of her own ribs. The same terrain
	# bounds are used, with only the new temporary rows omitted for her stride.
	if distance>Rules.RAKE_RADIUS-1.0 or game.battlefield.occupied(game.tactics.position,.42):
		# Her rake still needs reach. At range alternate between threatening
		# the route, striking a lane and waking a bed, only from a legal planting position.
		var pursuit:float=memory.get("nursery_chase",0.)+delta
		memory.nursery_chase=pursuit
		if pursuit>=2.1 and not game.battlefield.occupied(game.tactics.position,.42):
			var ranged:=["matriarch_ribs",Rules.LANCE,"matriarch_hatch"]
			for offset in ranged.size():
				var remote:String=ranged[(int(memory.nursery_cursor)+offset)%ranged.size()]
				if commit(game,remote,target,now):return
			memory.nursery_chase=1.6
		if now>=game.tactics.rooted_until:
			var goal:=victim
			if distance<1.0 and game.battlefield.occupied(game.tactics.position,.42):goal=legal_point(game.battlefield,game.tactics.position,.68)
			game.tactics.position=game.battlefield.nursery_stride(game.tactics.position,goal,pace*delta)
		return
	# Mix changes of direction with real melee openings. Beyond the crush
	# radius the same beat becomes a committed, sidesteppable root strike.
	var close:=Rules.CRUSH if distance<=Rules.CRUSH_RADIUS else Rules.LANCE
	var rotation:=["matriarch_rake","matriarch_ribs","matriarch_hatch",close,"matriarch_rake",Rules.LANCE]
	if game.tactics.boss_phase==Rules.FINAL:
		rotation=["matriarch_ribs","matriarch_rake",close,"matriarch_hatch",Rules.LANCE,"matriarch_ribs","matriarch_rake"]
	var mode:String=rotation[posmod(int(memory.nursery_cursor),rotation.size())]
	if commit(game,mode,target,now):return
	# A blocked bed, two already raised strips or a no-escape rake doesn't
	# force a bogus attack or pause pursuit for an entire failed cast.
	memory.nursery_cursor+=1
	if mode!="matriarch_rake" and commit(game,"matriarch_rake",target,now):return
	if now>=game.tactics.rooted_until and distance>1.65:game.tactics.position=game.battlefield.nursery_stride(game.tactics.position,victim,pace*delta)
	game.tactics.ready_at=now+240

static func legal_point(field:RefCounted,at:Vector3,clearance:float)->Vector3:
	if not field.occupied(at,clearance):return at
	for distance in [.35,.65,.95,1.25,1.65,2.10,2.65,3.50]:
		for i in 16:
			var candidate:=at+Vector3(cos(i*TAU/16.0),0,sin(i*TAU/16.0))*float(distance)
			if not field.occupied(candidate,clearance):return candidate
	# Central clearing is always open, including with two simultaneously raised strips.
	return Vector3.ZERO

static func refresh_rows(game:Node,nudge:bool)->void:
	var mask:=Hazards.mask(game)
	if game.battlefield.matriarch_mask==mask:return
	var field:RefCounted=game.Battlefield.new()
	field.configure(game.participation.route(),game.participation.depth(),game.participation.seed(),Rules.KIND,Rules.view_word(game.tactics.boss_phase,mask))
	assert(field.connected(),"Temporary nursery ribs cannot seal the floor")
	if nudge:
		for actor in game.players.values():
			if Participation.is_wild(actor) and field.occupied(actor.pos,.40):
				actor.pos=legal_point(field,actor.pos,.40);actor.velocity=Vector3.ZERO
		for slot in game.encounter.scout_count():
			if not game.encounter.alive(slot):continue
			var scout:Dictionary=game.encounter.scout(slot)
			if field.occupied(scout.pos,.64):
				scout.pos=legal_point(field,scout.pos,.64);scout.windup=0;scout.erase("attack")
	game.battlefield=field
	game.Journal.event("combat","matriarch_rows",{"floor":game.participation.floor(),"mask":mask})

static func defeated(game:Node)->void:
	if not Rules.modern(game):return
	game.enemy_hazards.clear()
	for slot in game.encounter.scout_count():
		if game.encounter.alive(slot) and game.encounter.scout(slot).has("matriarch_sapling"):game.encounter.despawn(slot)
	game.tactics.memory.erase("phase_plan");game.tactics.memory.erase("lair_open")
	refresh_rows(game,false)

static func valid_saved(game:Node)->bool:
	if not Rules.modern(game):return game.tactics.boss_kind!=Rules.KIND or game.tactics.boss_phase<=2
	if not Rules.modern_phase(Rules.KIND,game.tactics.boss_phase) or not game.tactics.position.is_finite() or not game.battlefield.inside_floor(game.tactics.position,game.Battlefield.CLEARANCE):return false
	var memory:Dictionary=game.tactics.memory
	if not memory.get("nursery_chase",0.) is float or not is_finite(memory.get("nursery_chase",0.)) or memory.get("nursery_chase",0.)<0.:return false
	for key in ["nursery_cursor","nursery_bed_cursor","nursery_middle_casts"]:
		if not memory.get(key) is int or memory[key]<0:return false
	if game.encounter_party_size<1 or game.encounter_party_size>4 or count_brood(game)>brood_limit(game):return false
	for slot in game.encounter.scout_count():
		var scout:Dictionary=game.encounter.scout(slot)
		if not scout.get("matriarch_sapling") is Dictionary or scout.kind!=Rules.SAPLING_KIND or not scout.get("summoned",false):return false
		var tag:Dictionary=scout.matriarch_sapling
		if not tag.get("bed") is int or tag.bed<0 or tag.bed>=Rules.BED_COUNT or tag.get("side") not in [-1,1]:return false
	if game.tactics.winding_up:
		var plan:Dictionary=memory.get("phase_plan",{})
		if plan.get("mode","")!=game.tactics.attack_mode or not plan.get("began") is int or not plan.get("windup") is int or not plan.get("recovery") is int or plan.began+plan.windup!=game.tactics.strike_at or not plan.get("from") is Vector3 or plan.from!=game.tactics.position or not plan.get("face") is Vector3 or not plan.face.is_finite() or not plan.get("hatches") is Array:return false
		if plan.mode in ["matriarch_rake","matriarch_ribs",Rules.LANCE,Rules.CRUSH]:
			if not game.enemy_hazards.any(func(entry):return entry.kind==plan.mode and entry.id==plan.get("hazard") and entry.activate==game.tactics.strike_at and entry.launch==plan.began and (entry.kind==Hazards.RIB or (entry.point==plan.from and entry.face==plan.face))):return false
		elif plan.mode in ["matriarch_scream","matriarch_hatch"]:
			if plan.windup!=(Rules.SCREAM_MS if plan.mode=="matriarch_scream" else Rules.HATCH_MS) or plan.hatches.size()>4:return false
			if plan.mode=="matriarch_scream" and game.tactics.boss_phase!=Rules.MIDDLE:return false
			for site in plan.hatches:
				if not site is Dictionary or not site.get("bed") is int or site.bed not in Rules.active_beds(Rules.FINAL if plan.mode=="matriarch_scream" else game.tactics.boss_phase) or site.get("side") not in [-1,1] or site.get("point")!=Rules.hatch(site.bed,site.side):return false
		else:return false
	refresh_rows(game,false)
	return true

static func hints(game:Node,now:int)->Array:
	var result:Array=[]
	if game.encounter.hp(-1)<=0:return result
	var memory:Dictionary=game.tactics.memory
	var plan:Dictionary=memory.get("phase_plan",{})
	if game.tactics.winding_up and not plan.is_empty():
		var remaining:=maxf(0.0,float(game.tactics.strike_at-now)*.001)
		result.append({"id":HINT_BASE,"role":"matriarch_pose","actor":-1,"pose":plan.mode,"from":Rules.pack(plan.from),"to":Rules.pack(plan.to),"face":Rules.pack(plan.face),"radius":Rules.BODY_RADIUS,"remaining":remaining,"elapsed":clampf(1.0-remaining*1000.0/float(plan.windup),0,1)})
		if plan.mode=="matriarch_scream":
			result.append({"id":HINT_BASE-1,"role":"matriarch_scream","from":Rules.pack(plan.from),"to":Rules.pack(plan.from),"radius":2.0,"remaining":remaining,"elapsed":clampf(1.0-remaining*1000.0/Rules.SCREAM_MS,0,1),"cue":"The nursery wakes"})
		for index in plan.hatches.size():
			var site:Dictionary=plan.hatches[index]
			result.append({"id":HINT_BASE-10-index,"role":"matriarch_hatch","from":Rules.pack(plan.from),"to":Rules.pack(site.point),"radius":.72,"remaining":remaining,"elapsed":clampf(1.0-remaining*1000.0/float(plan.windup),0,1),"cue":"Saplings rising","bed":site.bed})
	var exposure:Dictionary=memory.get("lair_open",{})
	if now<int(exposure.get("until",0)):
		var remaining:=float(exposure.until-now)*.001
		result.append({"id":HINT_BASE-2,"role":"matriarch_pose","actor":-1,"pose":"matriarch_braced","from":Rules.pack(game.tactics.position),"to":Rules.pack(game.tactics.position),"radius":Rules.BODY_RADIUS,"remaining":remaining,"elapsed":clampf(1.0-remaining*1000.0/Rules.RAKE_RECOVERY_MS,0,1)})
	return result
