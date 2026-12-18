extends RefCounted
## Scripted Orchard impacts use the existing floor hazard list and swept-wave
## receipt/delivery owner. Pending life claims survive a checked rollback.
const Orchard=preload("res://orchard_moves.gd")
const Wave=preload("res://mob_sim/abilities/expanding_wave.gd")
const Delivery=preload("res://enemy_expanding_waves.gd")
const Hits=preload("res://enemy_attack_hits.gd")
const WAVE_KIND:="orchard_wave"
const ROCK_KIND:="orchard_rock"
const SECTOR_KIND:="orchard_sector"

static func owns(entry:Dictionary)->bool:
	return entry.get("kind","") in [WAVE_KIND,ROCK_KIND,SECTOR_KIND]

static func sector(game:Node,profile:String,plan:Dictionary,now:int,damage:float,slot:int=-1)->Dictionary:
	game.enemy_hazard_serial+=1
	return {"id":game.enemy_hazard_serial,"kind":SECTOR_KIND,"profile":profile,
		"point":plan.from,"origin":plan.from,"face":plan.face,"inner":plan.inner,"span":plan.span,"radius":plan.radius,
		"launch":now,"activate":now,"until":now,"next":now,"damage":damage,"heavy_damage":damage,
		"wave":Wave.begin(float(plan.radius),float(plan.radius)),"started":false,
		"source_commitment":{"slot":slot,"token":game.encounter.token(slot) if slot>=0 else 0,"epoch":game.participation.epoch(),"target":0,"target_life":-1}}

static func make(game:Node,profile:String,origin:Vector3,point:Vector3,launch:int,activate:int,base_damage:float)->Dictionary:
	var rock:=profile=="rock"
	var spec:=Orchard.wave_spec(profile)
	var inner:float=Orchard.ROCK_RADIUS if rock else spec.inner
	var outer:float=inner if rock else spec.outer
	var duration:int=0 if rock else spec.duration
	var damage:float=base_damage*(Orchard.ROCK_DAMAGE_SCALE if rock else float(spec.scale))
	game.enemy_hazard_serial+=1
	return {"id":game.enemy_hazard_serial,"kind":ROCK_KIND if rock else WAVE_KIND,"profile":profile,
		"point":point,"origin":origin,"radius":outer,"launch":launch,"activate":activate,"until":activate+duration,"next":activate,
		"damage":damage,"heavy_damage":damage,"wave":Wave.begin(inner,outer),"started":false,
		"source_commitment":{"slot":-1,"token":0,"epoch":game.participation.epoch(),"target":0,"target_life":-1}}

static func valid(entry:Dictionary)->bool:
	if not owns(entry) or not entry.get("point") is Vector3 or not entry.point.is_finite() or not entry.get("origin") is Vector3 or not entry.origin.is_finite():return false
	if not entry.get("wave") is Dictionary or not entry.get("source_commitment") is Dictionary or not entry.get("started") is bool:return false
	var rock:bool=entry.kind==ROCK_KIND
	var direct:bool=entry.kind==SECTOR_KIND
	var spec:=Orchard.wave_spec(str(entry.get("profile","")))
	if (rock and entry.get("profile","")!="rock") or (not rock and not direct and spec.is_empty()):return false
	var direct_radius:float=Orchard.FURROW_RADIUS if entry.get("profile")=="furrow" else Orchard.WALL_REACH if entry.get("profile")=="wall" else Orchard.SPIN_RADIUS if entry.get("profile")=="spin" else Orchard.FINAL_SWEEP_RADIUS if entry.get("profile")=="final_motion" else Orchard.SWEEP_RADIUS
	var inner:float=Orchard.ROCK_RADIUS if rock else direct_radius if direct else spec.inner
	var outer:float=inner if rock or direct else spec.outer
	var duration:int=0 if rock or direct else spec.duration
	for key in ["id","launch","activate","until","next"]:
		if not entry.get(key) is int:return false
	if entry.id<=0 or entry.activate<entry.launch or entry.until-entry.activate!=duration:return false
	for key in ["radius","damage","heavy_damage"]:
		if not (entry.get(key) is float or entry.get(key) is int) or not is_finite(float(entry[key])) or entry[key]<=0:return false
	if not is_equal_approx(float(entry.radius),outer) or not is_equal_approx(float(entry.damage),float(entry.heavy_damage)) or not Wave.valid(entry.wave,inner,outer):return false
	var source:Dictionary=entry.source_commitment
	for key in ["slot","token","epoch","target","target_life"]:
		if not source.get(key) is int:return false
	if source.epoch<0 or source.target!=0 or source.target_life!=-1:return false
	if direct:
		if not entry.get("face") is Vector3 or not entry.face.is_finite() or entry.face.distance_to(entry.point)<.01:return false
		for key in ["span","inner"]:
			if not (entry.get(key) is float or entry.get(key) is int) or not is_finite(float(entry[key])):return false
		var expected_span:float=Orchard.FURROW_SPAN if entry.profile=="furrow" else TAU if entry.profile=="spin" else Orchard.WALL_SPAN if entry.profile=="wall" else Orchard.OPENING_SWEEP_SPAN if entry.profile=="opening" else Orchard.MIDDLE_SWEEP_SPAN if entry.profile=="middle" else Orchard.FINAL_SWEEP_SPAN if entry.profile in ["final","final_motion"] else -1.0
		if expected_span<0.0 or not is_equal_approx(float(entry.get("span",-1.0)),expected_span) or not is_equal_approx(float(entry.get("inner",-1.0)),0.0 if entry.profile in ["wall","spin"] else Orchard.SWEEP_INNER):return false
		if entry.profile=="wall":
			if source.slot<0 or source.token<=0:return false
		elif source.slot!=-1 or source.token!=0:return false
	elif source.slot!=-1 or source.token!=0:return false
	if entry.wave.pending.size()>4 or entry.wave.contacts.size()>4*(ceili(float(maxi(16,duration))/16.0)+1):return false
	if not entry.started and (not entry.wave.contacts.is_empty() or not entry.wave.pending.is_empty() or not is_equal_approx(float(entry.wave.front),inner)):return false
	return entry.wave.contacts.all(func(life):return life>0) and entry.wave.pending.all(func(contact):return contact.life>0)

static func valid_saved(game:Node)->bool:
	for entry in game.enemy_hazards:
		if owns(entry) and (not Orchard.modern(game) or not valid(entry) or not Hits.commitment_is_current(game,entry.source_commitment)):return false
	return true

static func append(game:Node,entries:Array[Dictionary])->bool:
	if not game.multiplayer.is_server() or not game.participation.active() or not game.persistence_session.can_simulate() or entries.size()>game.Bosses.free_hazard_slots(game):return false
	if not entries.all(func(entry):return valid(entry) and Hits.commitment_is_current(game,entry.source_commitment)):return false
	game.enemy_hazards.append_array(entries)
	return true

static func tick(game:Node,entry:Dictionary,now:int)->bool:
	if not valid(entry) or not Orchard.modern(game) or not Delivery.current(game,entry):return false
	if now<int(entry.activate):return true
	var state:Dictionary=entry.wave
	var commitment:Dictionary=entry.source_commitment
	var at:Vector3=entry.point
	if not entry.started:
		entry.started=true
		for peer in game.players:
			var actor:Dictionary=game.players[peer]
			var life:=Delivery.eligible(actor,peer,commitment)
			var inside:bool=actor.pos.distance_to(at)<=float(state.inner)
			if entry.kind==SECTOR_KIND:
				inside=preload("res://boss_lair_fights.gd").inside_sweep({"from":at,"face":entry.face,"radius":entry.radius,"inner":entry.inner,"span":entry.span},actor.pos)
			if life>0 and inside and game.battlefield.combat_sight(at,actor.pos):Wave.queue(state,life,true)
		game.Journal.event("combat","orchard_impact",{"profile":entry.profile,"hazard":entry.id,"floor":game.participation.floor(),"scheduled_ms":entry.activate})
		if entry.kind==SECTOR_KIND:
			# The fan breaks the whole marked sector simultaneously in the recovery hint.
			if entry.profile!="furrow":preload("res://enemy_move_feedback.gd").release(game,"orchard_spin" if entry.profile=="spin" else "orchard_sweep",at,entry.face,float(entry.radius),Color("#dc9a61"),float(entry.inner),float(entry.span))
		elif entry.kind==ROCK_KIND:
			preload("res://enemy_move_feedback.gd").release(game,"boulder_center",entry.origin,at,float(entry.radius),Color("#c6a986"))
		else:
			preload("res://enemy_move_feedback.gd").release(game,"boulder_center",entry.origin,at,float(state.inner),Color("#d6a56b"))
			if entry.activate>entry.launch:preload("res://event_audio.gd").enemy(game,{"mode":"orchard_slam","from":at},true)
	if not Delivery.deliver_pending(game,entry,now):return true
	if entry.kind in [ROCK_KIND,SECTOR_KIND]:return not state.pending.is_empty()
	var front:=Wave.next_front(state,float(now-int(entry.activate))/float(maxi(1,int(entry.until)-int(entry.activate))))
	if front>float(state.front):
		for peer in game.players:
			var actor:Dictionary=game.players[peer]
			var life:=Delivery.eligible(actor,peer,commitment)
			if life>0 and Wave.is_new(state,life) and Wave.intersects(state,Delivery.xz(at),Delivery.xz(actor.pos),front) and game.battlefield.combat_sight(at,actor.pos):Wave.queue(state,life,false)
		state.front=front
		if not Delivery.deliver_pending(game,entry,now):return true
	return float(state.front)<float(state.outer) or not state.pending.is_empty()

static func hint(entry:Dictionary,now:int)->Dictionary:
	if entry.kind==SECTOR_KIND:return {} # already-released direct impact, not a second warning
	var at:Vector3=entry.point
	var origin:Vector3=entry.origin
	var result:Dictionary={"id":-1000-int(entry.id),"from":[at.x,0,at.z],"to":[at.x,0,at.z],"lair":"root","profile":entry.profile}
	if entry.kind==ROCK_KIND:
		result.role="orchard_rockfall";result.radius=entry.radius;result.remaining=maxf(0.0,float(entry.activate-now)*.001)
		result.launch=[origin.x,0,origin.z];result.flight=clampf(float(now-int(entry.launch))/float(maxi(1,int(entry.activate)-int(entry.launch))),0,1)
		result.cue="Rockfall"
	else:
		result.role="orchard_wave" if entry.started else "orchard_wave_pending"
		result.future=not entry.started
		result.radius=entry.wave.front if entry.started else entry.wave.outer
		result.inner=entry.wave.inner;result.outer=entry.wave.outer;result.remaining=maxf(0.0,float((entry.until if entry.started else entry.activate)-now)*.001)
		if not entry.started and entry.profile=="finisher":result.cue="Finishing slam"
	return result
