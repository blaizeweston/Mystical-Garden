extends RefCounted

const Session = preload("res://network_session.gd")

const Participation = preload("res://expedition_participation.gd")
const Life = preload("res://expedition_life.gd")

const KIND := 16
const RUN_SPEED := 2.6
const MIN_CHASE_MS := 4500
const BURROW_MS := 1600
const TUNNEL_RADIUS := .24
## Provisional tactical corridor, not a new player collision body.
const CUTOFF_HALF_WIDTH := .45
const FIELD = preload("res://battlefield.gd")

static func display_name(actor: Dictionary) -> String:
	return "Hookthief" if actor.get("framework_kit","")=="botanical_base_v1" else "Graft Thief"


static func candidate(field: RefCounted, point: Vector3, origin: Vector3, options: Dictionary) -> void:
	var cell := Vector2i(roundi(point.x * 2.0),roundi(point.z * 2.0))
	if options.has(cell) or field.occupied(Vector3(cell.x*.5,0,cell.y*.5), FIELD.CLEARANCE+.1):
		return
	var at := Vector3(cell.x * .5,0,cell.y * .5)
	var distance := origin.distance_to(at)
	if distance < 5.0 or at.distance_to(field.advance) < 2.5 or at.distance_to(field.entry) < 2.5:
		return
	var edge_cost := absf(field.floor_distance(at) - .95) * .8
	options[cell] = {"at":at,"score":absf(distance - 10.5) + edge_cost}


static func path_to(field: RefCounted, origin: Vector3, tunnel: Vector3) -> PackedVector3Array:
	if field.clear_line(origin,tunnel,FIELD.CLEARANCE+.1):
		return PackedVector3Array([tunnel])
	var grid: PackedVector2Array = field.navigation_graph.route(FIELD.planar(origin),FIELD.planar(tunnel))
	var route := PackedVector3Array()
	var start := 0
	var anchor := origin
	while start < grid.size():
		var next := start
		for i in range(grid.size()-1,start,-1):
			if field.clear_line(anchor,Vector3(grid[i].x,0,grid[i].y),FIELD.CLEARANCE+.1):
				next = i
				break
		var point := Vector3(grid[next].x,0,grid[next].y)
		if not field.clear_line(anchor,point,FIELD.CLEARANCE):
			return PackedVector3Array()
		if anchor.distance_to(point) > .03:
			route.append(point)
		anchor = point
		start = next + 1
	return route


static func plan(field: RefCounted, origin: Vector3) -> PackedVector3Array:
	var options := {}
	for clearing: Dictionary in field.ground.layout.clearings:
		for i in 8:
			var angle := i * TAU / 8.0
			candidate(field,Vector3(clearing.center.x + cos(angle) * float(clearing.get("radius",1.0)) * .78,0,clearing.center.y + sin(angle) * float(clearing.get("radius",1.0)) * .78),origin,options)
	for i in 12:
		var angle := i * TAU / 12.0
		candidate(field,origin + Vector3(cos(angle),0,sin(angle)) * 10.5,origin,options)
	var ranked := options.values()
	ranked.sort_custom(func(a,b): return a.score < b.score)
	var backup := PackedVector3Array()
	for option in ranked.slice(0,16):
		var route := path_to(field,origin,option.at)
		if route.is_empty():
			continue
		var distance := 0.0
		var previous := origin
		for waypoint in route:
			distance += previous.distance_to(waypoint)
			previous = waypoint
		if distance <= 17.5:
			return route
		if backup.is_empty():
			backup = route
	return backup


static func steal(game: Node, actor: Dictionary, drop: Dictionary, now: int) -> bool:
	var path := plan(game.battlefield,actor.pos)
	if path.is_empty():
		return false
	actor.escape = {"path":path,"step":0,"tunnel":path[-1],"earliest":now+MIN_CHASE_MS,"burrow_until":0}
	actor.stolen = [drop.duplicate(true)]
	game.wild_item_drops.erase(drop)
	preload("res://event_audio.gd").emit(game,"trophy_taken",actor.pos)
	notify_party(game,"The %s stole a trophy. Follow its trail to the tunnel!"%display_name(actor))
	game.Journal.event("combat","thief_fled_with_trophy",{"actor":game.encounter.token_for(actor),"floor":game.participation.floor()})
	return true


static func notify_party(game: Node, message: String) -> void:
	for id in game.players:
		if Participation.is_wild(game.players[id]) and Session.ready_for(game.players[id],false):
			game.tell(id,message)


## Does a current fighting participant actually guard this carrier's next
## traversable route leg, within its existing basic rake's close reach?
## The escape owner keeps the path and cargo; this is only permission to
## offer the normal shared controller its existing offensive decision.
static func cut_off(game:Node,actor:Dictionary) -> bool:
	if actor.get("stolen",[]).is_empty():return false
	var escape_state:Dictionary=actor.get("escape",{})
	if escape_state.is_empty() or int(escape_state.get("burrow_until",0))>0:return false
	var at:Vector3=actor.pos
	if at.distance_to(escape_state.tunnel)<=TUNNEL_RADIUS:return false
	var route:PackedVector3Array=escape_state.path
	var step:int=escape_state.step
	if step<0 or step>=route.size():return false
	while step<route.size()-1 and at.distance_to(route[step])<=.04:step+=1
	var waypoint:Vector3=route[step]
	var leg:=waypoint-at
	leg.y=0.0
	if leg.length()<=.04 or not game.battlefield.clear_line(at,waypoint,FIELD.CLEARANCE):return false
	var forward:=leg.normalized()
	var reach:=minf(float(game.Enemies.get_kind(KIND).range),game.Enemies.radius(KIND,int(actor.get("mutations",0))))
	for player:Dictionary in game.players.values():
		if not Session.ready_for(player,false) or not Life.alive(player):continue
		var offset:Vector3=player.pos-at
		offset.y=0.0
		var along:=offset.dot(forward)
		if along<=.04 or along>leg.length()+.04 or offset.length()>reach:continue
		if (offset-forward*along).length()<=CUTOFF_HALF_WIDTH and game.battlefield.clear_line(at,player.pos):return true
	return false


static func tick(game: Node, actor: Dictionary, delta: float, now: int) -> void:
	var state: Dictionary = actor.get("escape",{})
	if state.is_empty():
		recover(game,actor,actor.pos)
		return
	if now < int(actor.rooted_until) or now < int(actor.stagger_until):
		state.burrow_until = 0
		return
	var at: Vector3 = actor.pos
	var tunnel: Vector3 = state.tunnel
	if at.distance_to(tunnel) <= TUNNEL_RADIUS and game.battlefield.clear_line(at,tunnel,FIELD.CLEARANCE):
		if int(state.burrow_until) == 0:
			state.burrow_until = maxi(now+BURROW_MS,int(state.earliest))
		elif now >= int(state.burrow_until):
			escape(game,actor)
		return
	state.burrow_until = 0
	var route: PackedVector3Array = state.path
	var step: int = state.step
	while step < route.size()-1 and at.distance_to(route[step]) <= .04:
		step += 1
	var waypoint := route[step]
	if not game.battlefield.clear_line(at,waypoint,FIELD.CLEARANCE):
		route = path_to(game.battlefield,at,tunnel)
		if route.is_empty():
			recover(game,actor,at)
			actor.ready = now+800
			notify_party(game,"The %s dropped the stolen trophy."%display_name(actor))
			return
		state.path = route
		step = 0
		waypoint = route[0]
	state.step = step
	actor.pos = at.move_toward(waypoint,maxf(0.0,delta)*RUN_SPEED)


static func escape(game: Node, actor: Dictionary) -> void:
	var gate_elite: bool=actor.get("gate_elite",false)
	var slot: int=-1 if gate_elite else game.encounter.scout_slot(actor)
	if not gate_elite and slot<0:
		return
	if gate_elite and not is_same(actor,game.encounter.leader_tactics()):
		return
	if not game.encounter.alive(slot):
		return
	actor.erase("escape")
	actor.erase("stolen")
	# Leave the slot inactive without awarding a kill, a corpse or a trophy.
	actor.escaped = true
	game.encounter.despawn(slot)
	if gate_elite:
		game.tactics.winding_up = false
		game.tactics.attack_mode = ""
	game.Journal.event("combat","thief_escaped",{"actor":game.encounter.token_for(actor),"floor":game.participation.floor()})
	notify_party(game,"The %s escaped with the trophy."%display_name(actor))


static func recover(game: Node, actor: Dictionary, point: Vector3) -> void:
	for drop in actor.get("stolen",[]):
		drop.position = [point.x,0,point.z]
		game.wild_item_drops.append(drop)
	actor.erase("stolen")
	actor.erase("escape")


static func route_info(game: Node, actor: Dictionary, id: int) -> Dictionary:
	var state: Dictionary = actor.get("escape",{})
	if state.is_empty():
		return {}
	var path: PackedVector3Array = state.path
	return {"id":id,"token":int(game.encounter.token_for(actor)),"pos":actor.pos,"tunnel":state.tunnel,
		"path":path.slice(int(state.step)),"burrowing":int(state.burrow_until)>0}


static func snapshot(game: Node) -> Array:
	var result := []
	if game.encounter.hp(-1) > 0:
		var leader := route_info(game,game.encounter.leader_tactics(),-1)
		if not leader.is_empty():
			result.append(leader)
	for id in game.encounter.scout_count():
		if game.encounter.hp(id) <= 0:
			continue
		var row := route_info(game,game.encounter.scout(id),id)
		if not row.is_empty():
			result.append(row)
	return result


static func map_routes(game: Node, player: Dictionary) -> Array:
	if game.multiplayer.is_server():
		return snapshot(game)
	if game.guest_replication.details_key() != str([game.participation.route(),game.participation.floor(),game.participation.seed()]):
		return []
	var pack: PackedFloat32Array = game.guest_replication.scouts()
	var campaign: PackedInt32Array = game.guest_replication.campaign()
	var result := []
	for row in player.get("thief_routes",[]):
		var id: int = row.id
		var offset: int = id * game.PACK_STRIDE
		var at: Vector3
		if id == -1:
			if game.enemy_health() <= 0 or game.enemy_kind != KIND:
				continue
			at = game.tactics.position
		else:
			if offset+2 >= pack.size() or pack[offset+2] <= 0.0 or 19+id >= campaign.size():
				continue
			if int(game.Enemies.decode(campaign[19+id]).kind) != KIND:
				continue
			at = Vector3(pack[offset],0,pack[offset+1])
		var marker: Dictionary = row.duplicate()
		marker.pos = at
		result.append(marker)
	return result
