extends RefCounted
## Copies are stationary damageable roster members, not a duplicate
## spell caster or projection-only Glasscap feint. Only originals reward.
const KIND:=18
const KEY:="framework_copy"
const Manifest=preload("res://mob_sim/abilities/manifestations.gd")
const Feedback=preload("res://enemy_move_feedback.gd")

static func xz(at:Vector3)->Vector2:return Vector2(at.x,at.z)
static func v3(at:Vector2)->Vector3:return Vector3(at.x,0,at.y)

static func copy(scout:Dictionary)->bool:return int(scout.get("kind",-1))==KIND and scout.has(KEY)

static func belongs(scout:Dictionary,parent:int,token:int)->bool:
	return copy(scout) and scout[KEY].get("slot",-1)==parent and scout[KEY].get("token",-1)==token

static func valid_copy(game:Node,slot:int)->bool:
	var scout:Dictionary=game.encounter.scout(slot)
	var owner:Variant=scout.get(KEY)
	if not owner is Dictionary or owner.size()!=2 or not owner.get("slot") is int or not owner.get("token") is int or owner.slot<0 or owner.slot==slot or owner.token<=0:return false
	var world_slot:int=game.encounter.framework_game_slot(owner.slot)
	if not game.encounter.alive(world_slot,owner.token):return false
	var parent:Dictionary=game.encounter.combat_body(world_slot)
	return int(parent.kind)==KIND and not copy(parent) and parent.get("framework_kit","")=="botanical_base_v1" and bool(scout.get("summoned",false)) and int(scout.windup)<=0 and not scout.has("attack")

static func nodes(game:Node,parent:int)->Array:
	var world_slot:int=game.encounter.framework_game_slot(parent)
	if not game.encounter.alive(world_slot):return []
	var original:Dictionary=game.encounter.combat_body(world_slot)
	if int(original.kind)!=KIND or copy(original):return []
	var token:int=game.encounter.spawn_identity(world_slot)
	var result:Array=[{"slot":parent,"token":token,"point":xz(original.pos)}]
	for slot in game.encounter.scout_count():
		if game.encounter.alive(slot) and belongs(game.encounter.scout(slot),parent,token):
			result.append({"slot":slot,"token":game.encounter.token(slot),"point":xz(game.encounter.position(slot))})
	return result

static func slots(game:Node)->Array[int]:
	var open:Array[int]=[]
	for slot in game.encounter.scout_count():
		if not game.encounter.alive(slot) and copy(game.encounter.scout(slot)):open.append(slot)
	for slot in range(game.encounter.scout_count(),game.EncounterConfig.MAX_SCOUTS):open.append(slot)
	return open

static func site(game:Node,at:Vector3,except:Array=[])->bool:
	if not game.battlefield.can_spawn(at):return false
	for p in game.players.values():
		if game.Life.alive(p) and at.distance_to(p.pos)<1.1:return false
	if game.encounter.alive(-1) and game.encounter.framework_sim_slot(-1) not in except and at.distance_to(game.tactics.position)<1.1:return false
	for slot in game.encounter.scout_count():
		if slot not in except and game.encounter.alive(slot) and at.distance_to(game.encounter.position(slot))<1.1:return false
	return true

static func can_create(game:Node,parent:int)->bool:
	return nodes(game,parent).size()==1 and slots(game).size()>=2

static func create(game:Node,parent:int,points:PackedVector2Array,fraction:float)->bool:
	if points.size()!=2 or not can_create(game,parent) or points[0].distance_to(points[1])<Manifest.SPACING:return false
	var world_slot:int=game.encounter.framework_game_slot(parent)
	var original:Dictionary=game.encounter.combat_body(world_slot)
	for p in points:
		if not site(game,v3(p)) or not game.battlefield.clear_line(original.pos,v3(p),.45):return false
	var reserved:=slots(game).slice(0,2)
	var admitted:Array[int]=[]
	for index in 2:
		var body:Dictionary=game.make_scout(KIND,v3(points[index]),index+1,0,int(original.get("growth",0)))
		body.hp=maxi(1,roundi(float(original.max_hp)*fraction));body.max_hp=body.hp
		body.summoned=true;body.variant="";body.engaged=false
		body.framework_kit=original.framework_kit;body[KEY]={"slot":parent,"token":game.encounter.spawn_identity(world_slot)}
		var slot:int=game.encounter.register_scout(body,reserved[index])
		if slot<0:
			for added in admitted:game.encounter.despawn(added)
			return false
		admitted.append(slot)
		Feedback.release(game,"burst",body.pos,body.pos,.45,Color("#a193c5"))
	game.Journal.event("combat","wiltshade_copies",{"actor":game.encounter.spawn_identity(world_slot),"tokens":admitted.map(func(slot):return game.encounter.token(slot)),"floor":game.participation.floor()})
	return true

static func swap(game:Node,parent:int,expected:Dictionary)->bool:
	var actual:=nodes(game,parent)
	var world_slot:int=game.encounter.framework_game_slot(parent)
	if actual.size()<2 or not Manifest.current(expected,actual) or not belongs(game.encounter.scout(expected.slot),parent,game.encounter.spawn_identity(world_slot)):return false
	var original:Dictionary=game.encounter.combat_body(world_slot)
	var copy_body:Dictionary=game.encounter.scout(expected.slot)
	var from:Vector3=original.pos;var to:Vector3=copy_body.pos
	if not site(game,from,[parent,expected.slot]) or not site(game,to,[parent,expected.slot]) or not game.battlefield.clear_line(from,to,.45):return false
	original.pos=to;copy_body.pos=from
	if world_slot==-1:game.tactics.position=to
	Feedback.release(game,"burst",from,from,.40,Color("#a193c5"))
	Feedback.release(game,"burst",to,to,.48,Color("#b9a2d6"))
	game.Journal.event("combat","wiltshade_swap",{"actor":game.encounter.spawn_identity(world_slot),"copy":expected.token,"floor":game.participation.floor()})
	return true

static func clear(game:Node,parent:int)->void:
	var token:int=game.encounter.spawn_identity(game.encounter.framework_game_slot(parent))
	for slot in game.encounter.scout_count():
		if not game.encounter.alive(slot) or not belongs(game.encounter.scout(slot),parent,token):continue
		Feedback.release(game,"burst",game.encounter.position(slot),game.encounter.position(slot),.4,Color("#a193c5"))
		game.encounter.despawn(slot)
