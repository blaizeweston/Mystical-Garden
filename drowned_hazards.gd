extends RefCounted
## One bounded hazard record per committed attack. The existing wave receipt
## owner admits damage, retains a lethal rollback's pending life and prevents
## a rejoining peer from replaying the same contact.
const Rules=preload("res://drowned_moves.gd")
const Wave=preload("res://mob_sim/abilities/expanding_wave.gd")
const Delivery=preload("res://enemy_expanding_waves.gd")
const Hits=preload("res://enemy_attack_hits.gd")
const BREACH:="drowned_breach"
const SWEEP:="drowned_bank_sweep"
const SURGE:="drowned_crossing_surge"
const SLAM:="drowned_crest"
const EBB:="drowned_undertow"
const RAIN:="drowned_rain"
const LASH:="drowned_tidal_lash"
const SEEP:="drowned_seep"
const FLASH:=330

static func owns(entry:Dictionary)->bool:return entry.get("kind","") in [BREACH,SWEEP,SURGE,SLAM,EBB,RAIN,LASH,SEEP]

static func spec(kind:String)->Dictionary:
	match kind:
		BREACH:return {"windup":Rules.BREACH_WINDUP,"life":FLASH,"inner":0.0,"outer":0.0,"radius":Rules.BREACH_RADIUS}
		SWEEP:return {"windup":Rules.SWEEP_WINDUP,"life":FLASH,"inner":0.0,"outer":0.0,"radius":Rules.SWEEP_RADIUS}
		RAIN:return {"windup":Rules.RAIN_WINDUP,"life":520,"inner":0.0,"outer":0.0,"radius":Rules.RAIN_RADIUS}
		LASH:return {"windup":Rules.LASH_WINDUP,"life":Rules.LASH_RECOIL,"inner":0.0,"outer":0.0,"radius":Rules.LASH_HALF}
		SEEP:return {"windup":Rules.SEEP_WINDUP,"life":Rules.SEEP_LIFE,"inner":0.0,"outer":0.0,"radius":Rules.SEEP_RADIUS}
		SURGE:return {"windup":Rules.SURGE_WINDUP,"life":Rules.SURGE_TRAVEL,"inner":0.0,"outer":Rules.CROSSING_HALF_LENGTH*2.0,"radius":Rules.CROSSING_HALF_WIDTH}
		EBB:return {"windup":Rules.EBB_WINDUP,"life":Rules.EBB_TRAVEL,"inner":0.0,"outer":Rules.ARENA_RADIUS-Rules.INNER_WATER_RADIUS,"radius":Rules.ARENA_RADIUS}
		SLAM:return {"windup":Rules.SLAM_WINDUP,"life":Rules.CREST_DURATION,"inner":Rules.SLAM_RADIUS,"outer":Rules.CREST_RADIUS,"radius":Rules.CREST_RADIUS}
	return {}

static func make(game:Node,kind:String,origin:Vector3,point:Vector3,face:Vector3,slot:int,now:int,damage:float)->Dictionary:
	var s:=spec(kind);game.enemy_hazard_serial+=1
	var entry:Dictionary={"id":game.enemy_hazard_serial,"kind":kind,"origin":origin,"point":point,"face":face,"slot":slot,"radius":s.radius,
		"launch":now,"activate":now+int(s.windup),"until":now+int(s.windup)+int(s.life),"next":now+int(s.windup),"started":false,
		"heavy_damage":damage,"damage":damage*.68 if kind==SLAM else damage,"wave":Wave.begin(s.inner,s.outer),
		"source_commitment":{"slot":-1,"token":0,"epoch":game.participation.epoch(),"target":0,"target_life":-1}}
	if kind==SURGE:entry.shoved=[]
	return entry

static func valid(entry:Dictionary)->bool:
	if not owns(entry):return false
	for key in ["origin","point","face"]:
		if not entry.get(key) is Vector3 or not entry[key].is_finite() or absf(entry[key].y)>.001:return false
	for key in ["id","launch","activate","until","next","slot"]:
		if not entry.get(key) is int:return false
	for key in ["damage","heavy_damage","radius"]:
		if not (entry.get(key) is int or entry.get(key) is float) or not is_finite(float(entry[key])) or entry[key]<=0:return false
	var s:=spec(entry.kind)
	if entry.id<=0 or entry.activate-entry.launch!=s.windup or entry.until-entry.activate!=s.life or entry.next!=entry.activate or not is_equal_approx(float(entry.radius),float(s.radius)):return false
	if not is_equal_approx(float(entry.damage),float(entry.heavy_damage)*(.68 if entry.kind==SLAM else 1.0)):return false
	if not entry.get("started") is bool or not entry.get("wave") is Dictionary or not Wave.valid(entry.wave,s.inner,s.outer):return false
	if entry.wave.pending.size()>4 or entry.wave.contacts.size()>4*(ceili(float(s.life)/16.0)+1):return false
	if not entry.wave.contacts.all(func(life):return life>0) or not entry.wave.pending.all(func(row):return row.life>0):return false
	if not entry.started and (not entry.wave.contacts.is_empty() or not entry.wave.pending.is_empty() or not is_equal_approx(float(entry.wave.front),float(s.inner))):return false
	if not entry.get("source_commitment") is Dictionary:return false
	var source:Dictionary=entry.source_commitment
	for key in ["slot","token","epoch","target","target_life"]:
		if not source.get(key) is int:return false
	if source.slot!=-1 or source.token!=0 or source.epoch<0 or source.target!=0 or source.target_life!=-1:return false
	match entry.kind:
		BREACH:return entry.slot in [0,1,2,3] and entry.point==Rules.lobe(entry.slot) and Rules.LOBES.has(entry.origin)
		SWEEP:return entry.slot==-1 and entry.point==entry.origin and Rules.LOBES.has(entry.point) and entry.face.distance_squared_to(entry.point)>.01
		RAIN,SEEP:
			if entry.slot!=-1 or not Rules.LOBES.has(entry.origin) or entry.face!=entry.point:return false
			var marks=entry.get("marks")
			if not marks is Array or marks.is_empty() or marks.size()>(4 if entry.kind==RAIN else 2):return false
			for mark in marks:
				if not mark is Vector3 or not mark.is_finite() or mark.y!=0 or mark.length()>Rules.ARENA_RADIUS:return false
			return marks[0]==entry.point
		LASH:
			return entry.slot==-1 and Rules.LOBES.has(entry.origin) and entry.face.distance_to(entry.origin)>.1 and entry.face.length()<=Rules.ARENA_RADIUS and entry.point.is_equal_approx(Rules.lash_end(entry.origin,entry.face))
		SURGE:
			return entry.slot in [0,1] and entry.point==Vector3(0,0,Rules.CROSSING_Z[entry.slot]) and Rules.LOBES.has(entry.origin) and entry.get("shoved") is Array and entry.shoved.size()<=entry.wave.contacts.size() and entry.shoved.all(func(life):return life is int and entry.wave.contacts.has(life)) and entry.shoved.size()==entry.shoved.duplicate().filter(func(life):return entry.shoved.count(life)==1).size()
		EBB:return entry.slot==-1 and entry.origin==Vector3.ZERO and entry.point==Vector3.ZERO and is_equal_approx(entry.face.length(),Rules.BODY_RADIUS)
		SLAM:return entry.slot==-1 and entry.origin==Vector3.ZERO and is_equal_approx(entry.point.length(),Rules.BODY_RADIUS) and entry.face==entry.point
	return false

static func valid_saved(game:Node)->bool:
	var seen:Dictionary={}
	for entry in game.enemy_hazards:
		if not owns(entry):continue
		if not Rules.modern(game) or not valid(entry) or not Hits.commitment_is_current(game,entry.source_commitment) or seen.has(entry.kind):return false
		if entry.kind in [SLAM,EBB] and game.tactics.boss_phase!=Rules.FINAL:return false
		if entry.kind==SURGE and game.tactics.boss_phase!=(Rules.OPENING if entry.slot==0 else Rules.FLOODED):return false
		if entry.kind in [BREACH,SWEEP,RAIN,SEEP,LASH] and Rules.final_basin(game.tactics.boss_phase):return false
		if entry.kind in [RAIN,SEEP]:
			for mark in entry.marks:
				if game.battlefield.occupied(mark,.0):return false
		seen[entry.kind]=true
	return true

static func append(game:Node,entry:Dictionary)->bool:
	if not game.multiplayer.is_server() or not game.participation.active() or not game.persistence_session.can_simulate() or game.Bosses.free_hazard_slots(game)<=0 or not valid(entry) or not Hits.commitment_is_current(game,entry.source_commitment):return false
	game.enemy_hazards.append(entry);return true

static func covers(entry:Dictionary,at:Vector3,margin:=0.0)->bool:
	match entry.kind:
		BREACH:return at.distance_to(entry.point)<=Rules.BREACH_RADIUS+margin
		SWEEP:return preload("res://boss_lair_fights.gd").inside_sweep({"from":entry.point,"face":entry.face,"radius":Rules.SWEEP_RADIUS,"span":Rules.SWEEP_SPAN,"inner":0.0},at,margin)
		RAIN,SEEP:
			for mark:Vector3 in entry.marks:
				if at.distance_to(mark)<=entry.radius+margin:return true
			return false
		LASH:
			var axis:Vector3=entry.origin.direction_to(entry.point)
			var offset:Vector3=at-entry.origin
			var along:=offset.dot(axis)
			return along>=-margin and along<=entry.origin.distance_to(entry.point)+margin and absf(offset.dot(axis.cross(Vector3.UP)))<=Rules.LASH_HALF+margin
		SURGE:return Rules.crossing(entry.slot).grow(margin).has_point(Delivery.xz(at))
		EBB:
			var radius:=at.length()
			if radius<Rules.INNER_WATER_RADIUS-margin or radius>Rules.ARENA_RADIUS+margin:return false
			var limit:=cos(Rules.EBB_HALF+asin(clampf(margin/radius,0.,1.)))
			var bearing:Vector3=entry.face.normalized()
			for angle:float in Rules.EBB_ANGLES:
				if bearing.rotated(Vector3.UP,angle).dot(at)>=radius*limit:return true
			return false
		SLAM:return at.distance_to(entry.point)<=Rules.SLAM_RADIUS+margin
	return false

static func shove_consumed(game:Node,entry:Dictionary)->void:
	if entry.kind!=SURGE:return
	# A real resolved life may be displaced once, only while on the marked
	# deck. Claim with the wave record before moving; an absent life cannot
	# be shoved on stale delivery or after reconnect. The terrain owner
	# clamps the sweep to legal ground, independent of its damage/defense.
	for life in entry.wave.contacts:
		if entry.shoved.has(life):continue
		entry.shoved.append(life)
		for peer in game.players:
			var actor:Dictionary=game.players[peer]
			if Delivery.eligible(actor,peer,entry.source_commitment)!=int(life) or not covers(entry,actor.pos):continue
			actor.pos=game.battlefield.dash(actor.pos,actor.pos+Vector3.RIGHT*Rules.SURGE_SHOVE);actor.velocity=Vector3.ZERO
			break

# A co-op rain disk can land on the opposite bank. Test sight from the
# impacting disk, never from a different player's mark across the basin.
static func exposed(game:Node,entry:Dictionary,at:Vector3)->bool:
	if entry.kind in [RAIN,SEEP]:
		for mark:Vector3 in entry.marks:
			if mark.distance_to(at)<=entry.radius and game.battlefield.combat_sight(mark,at):return true
		return false
	return game.battlefield.combat_sight(entry.point,at)

static func tick(game:Node,entry:Dictionary,now:int)->bool:
	if not Rules.modern(game) or not valid(entry) or not Delivery.current(game,entry):return false
	if now<int(entry.activate):return true
	var state:Dictionary=entry.wave;var at:Vector3=entry.point
	var release:bool=not entry.started
	# The pool stays dangerous for late entrants. Retrying a pending delivery
	# and sampling a second patch both use the same life receipt.
	if release or (entry.kind==SEEP and now<entry.until):
		entry.started=true
		for peer in game.players:
			var actor:Dictionary=game.players[peer];var life:=Delivery.eligible(actor,peer,entry.source_commitment)
			var contact:bool=entry.kind!=EBB and covers(entry,actor.pos)
			if entry.kind==SURGE:contact=contact and actor.pos.x<=-Rules.CROSSING_HALF_LENGTH+.03
			if life>0 and contact and Wave.is_new(state,life) and exposed(game,entry,actor.pos):Wave.queue(state,life,true)
	if release:
		game.Journal.event("combat","drowned_release",{"kind":entry.kind,"floor":game.participation.floor(),"hazard":entry.id,"scheduled_ms":entry.activate})
	if not Delivery.deliver_pending(game,entry,now):return true
	shove_consumed(game,entry)
	if entry.kind in [BREACH,SWEEP,RAIN,SEEP,LASH]:return now<int(entry.until)
	var front:=Wave.next_front(state,float(now-int(entry.activate))/float(maxi(1,int(entry.until)-int(entry.activate))))
	if front>float(state.front):
		for peer in game.players:
			var actor:Dictionary=game.players[peer];var life:=Delivery.eligible(actor,peer,entry.source_commitment)
			if life<=0 or not Wave.is_new(state,life):continue
			var contact:=false
			if entry.kind==SURGE:
				var along:float=actor.pos.x+Rules.CROSSING_HALF_LENGTH
				contact=covers(entry,actor.pos) and along>=float(state.front) and along<=front
			elif entry.kind==EBB:
				var inward:float=Rules.ARENA_RADIUS-actor.pos.length()
				contact=inward>=float(state.front) and inward<=front and covers(entry,actor.pos)
			else:contact=Wave.intersects(state,Delivery.xz(at),Delivery.xz(actor.pos),front)
			if contact and game.battlefield.combat_sight(at,actor.pos):Wave.queue(state,life,entry.kind==SURGE)
		state.front=front
		if not Delivery.deliver_pending(game,entry,now):return true
		shove_consumed(game,entry)
	if float(state.front)<float(state.outer) or not state.pending.is_empty():return true
	if entry.kind==SURGE and entry.slot==0 and game.tactics.boss_phase==Rules.OPENING:
		preload("res://drowned_fight.gd").change_basin(game,Rules.FLOODED,true)
	return false

static func hint(entry:Dictionary,now:int)->Dictionary:
	var result:Dictionary={"id":-1000-int(entry.id),"role":entry.kind,"from":Rules.pack(entry.origin),"to":Rules.pack(entry.point),"face":Rules.pack(entry.face),"radius":entry.radius,"active":entry.started,"slot":entry.slot,
		"remaining":maxf(0.0,float((entry.until if entry.started else entry.activate)-now)*.001),"elapsed":clampf(float(now-int(entry.launch))/float(int(entry.activate)-int(entry.launch)),0,1),"decay":clampf(float(now-int(entry.activate))/float(int(entry.until)-int(entry.activate)),0,1)}
	match entry.kind:
		BREACH:result.cue="Breaching colony" if not entry.started else ""
		SWEEP:result.cue="Bank sweep" if not entry.started else "";result.span=Rules.SWEEP_SPAN
		RAIN,SEEP:
			result.marks=[]
			for mark in entry.marks:result.marks.append(Rules.pack(mark))
			result.cue=("Drowning Rain" if entry.kind==RAIN else "Seeping Ground") if not entry.started else ""
		LASH:result.cue="Tidal Lash" if not entry.started else ""
		SURGE:
			result.cue=("Causeway breaking" if entry.slot==0 else "Crossing surge") if not entry.started else ""
			result.front=entry.wave.front
		EBB:
			result.cue="Undertow" if not entry.started else ""
			result.front=Rules.ARENA_RADIUS-float(entry.wave.front)
		SLAM:result.cue="Stretching slam" if not entry.started else "";result.inner=Rules.SLAM_RADIUS;result.front=entry.wave.front
	return result
