extends RefCounted
## One bounded hazard record owns a captured Thornweft front, settled
## capsule chain and non-damaging retraction. IncomingPlayerHit remains
## the HP/defense/statistics/persistence outcome authority.
const Runner=preload("res://mob_sim/abilities/runner_path.gd")
const Wave=preload("res://enemy_expanding_waves.gd")
const Hits=preload("res://enemy_attack_hits.gd")
const Incoming=preload("res://incoming_player_hit.gd")
const Definitions=preload("res://mob_sim/definitions/definition_loader.gd")
const KIND:="thornweft_path"

static func config()->Dictionary:return Definitions.shared().ability("spore_widow_web").runner
static func v3(at:Vector2)->Vector3:return Vector3(at.x,0,at.y)
static func xz(at:Vector3)->Vector2:return Vector2(at.x,at.z)
static func transport(path:PackedVector2Array)->Array:
	var result:Array=[]
	for at in path:result.append([at.x,0,at.y])
	return result

static func admit(game:Node,origin:Vector2,aim:Vector2,pattern:int,path:PackedVector2Array,now:int,damage:float,source:Dictionary)->bool:
	if not game.multiplayer.is_server() or not game.participation.active() or not game.persistence_session.can_simulate() or game.Bosses.free_hazard_slots(game)<=0:return false
	if source.is_empty() or not Hits.commitment_is_current(game,source):return false
	var spec=Definitions.shared().ability("spore_widow_web")
	var entry:Dictionary={"id":game.enemy_hazard_serial+1,"kind":KIND,"point":v3(origin),"radius":float(spec.shape.width),"activate":now,"until":now+Runner.total_ms(spec.runner),"next":now,"damage":damage,"source_commitment":source.duplicate(),"runner_path":Runner.begin(path),"runner_pattern":pattern,"runner_aim":aim}
	if not valid(entry):return false
	game.enemy_hazard_serial+=1
	game.enemy_hazards.append(entry)
	game.Journal.event("combat","thornweft_path_released",{"actor":source.token,"floor":game.participation.floor(),"hazard":entry.id,"pattern":Runner.PATTERNS[pattern]})
	return true

static func valid(entry:Dictionary)->bool:
	if entry.get("kind")!=KIND or not entry.get("point") is Vector3 or not entry.point.is_finite() or not entry.get("runner_aim") is Vector2 or not entry.runner_aim.is_finite() or not entry.get("runner_pattern") is int or not entry.get("runner_path") is Dictionary or not entry.get("source_commitment") is Dictionary:return false
	var spec=Definitions.shared().ability("spore_widow_web")
	var source:Dictionary=entry.source_commitment
	for key in ["slot","token","epoch","target","target_life"]:
		if not source.get(key) is int:return false
	if source.slot<0 or source.token<=0 or source.epoch<0:return false
	for key in ["id","activate","until","next"]:
		if not entry.get(key) is int:return false
	if entry.id<=0 or entry.until-entry.activate!=Runner.total_ms(spec.runner) or not is_equal_approx(float(entry.get("radius",0)),spec.shape.width) or not (entry.get("damage") is int or entry.get("damage") is float) or not is_finite(float(entry.damage)) or float(entry.damage)<=0:return false
	if not Runner.valid(entry.runner_path,spec.runner) or not Runner.valid_path(entry.runner_path.path,xz(entry.point),entry.runner_aim,entry.runner_pattern,float(spec.runner.length),source.slot%2==1):return false
	return entry.runner_path.contacts.all(func(life):return int(life)>0) and entry.runner_path.pending.all(func(row):return int(row.life)>0)

static func valid_saved(game:Node)->bool:
	for entry in game.enemy_hazards:
		if entry.get("kind")==KIND and not valid(entry):return false
	return true

static func deliver_pending(game:Node,entry:Dictionary,now:int)->bool:
	var state:Dictionary=entry.runner_path;var source:Dictionary=entry.source_commitment
	while not state.pending.is_empty():
		if not Wave.current(game,entry) or not game.persistence_session.can_simulate():return false
		var row:Dictionary=state.pending[0];var recipient:=0
		for peer in game.players:
			if Wave.eligible(game.players[peer],peer,source)==int(row.life):recipient=peer;break
		if recipient==0:Runner.claim(state);continue
		var outcome:Dictionary={}
		var damage:float=float(entry.damage)*(1.0 if row.stage==0 else float(config().settled_scale))
		game.tactics.resolve_attack_from(int(source.slot),func():outcome.merge(Incoming.resolve_world(game,recipient,int(row.life),now,damage,0,v3(row.point),row.stage==0)))
		if int(outcome.get("kind",Incoming.Outcome.REJECTED))==Incoming.Outcome.UNCOMMITTED:return false
		if not Wave.current(game,entry):return false
		if game.enemy_framework!=null:game.enemy_framework.credit_applied_contact(int(source.slot),int(source.token),recipient,int(outcome.get("applied_hp",0)))
		Runner.claim(state)
		if not game.persistence_session.can_simulate():return false
	return true

static func tick(game:Node,entry:Dictionary,now:int)->bool:
	if not Wave.current(game,entry) or not valid(entry):return false
	if not deliver_pending(game,entry,now):return true
	var state:Dictionary=entry.runner_path;var spec:=config();var elapsed:=float(now-int(entry.activate))
	var front:=Runner.next_front(state,elapsed,spec)
	var pulse:=Runner.pulse_due(state,elapsed,spec)
	var moving:=front>float(state.front)
	if moving or pulse>int(state.pulse):
		var start:=float(state.front) if moving else 0.0
		var finish:=front if moving else Runner.length(state.path)
		for peer in game.players:
			var actor:Dictionary=game.players[peer];var life:=Wave.eligible(actor,peer,entry.source_commitment)
			if life<=0:continue
			var hit:=Runner.contact(state.path,start,finish,xz(actor.pos),float(entry.radius),func(a:Vector2,b:Vector2):return game.battlefield.clear_line(v3(a),v3(b)))
			if hit.is_finite():Runner.queue(state,life,0 if moving else 1,hit)
		state.front=front
		if not moving:state.pulse=pulse
		if not deliver_pending(game,entry,now):return true
	return Runner.phase(elapsed,spec)<4

static func hint(entry:Dictionary,now:int)->Dictionary:
	var at:Vector3=entry.point
	var elapsed:=float(now-int(entry.activate));var spec:=config()
	var path:PackedVector2Array=entry.runner_path.path
	var phase:=Runner.phase(elapsed,spec)
	var shown:=minf(float(entry.runner_path.front),Runner.visible_length(path,elapsed,spec))
	var starts:=[0.,0.,float(spec.advance_ms),float(spec.advance_ms+spec.settled_ms),float(Runner.total_ms(spec))]
	var spans:=[1.,float(spec.advance_ms),float(spec.settled_ms),float(spec.retract_ms),1.]
	return {"id":-1000-int(entry.id),"role":"runner_path","from":[at.x,0,at.z],"to":[path[-1].x,0,path[-1].y],"radius":entry.radius,"width":entry.radius,"runner_points":transport(path),"runner_phase":phase,"runner_length":shown,"runner_pattern":entry.runner_pattern,"runner_progress":clampf((elapsed-starts[phase])/spans[phase],0.,1.),"remaining":maxf(0,(entry.until-now)/1000.0),"active":phase<3}
