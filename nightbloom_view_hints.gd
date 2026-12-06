extends RefCounted
## Read-only projection of the already selected framework target. No target
## selection, new observations, attack decisions, or durable state.
static func aims(game:Node)->Array:
	var result:Array=[]
	var bridge=game.enemy_framework
	if bridge==null or bridge.sim==null:return result
	for sim_slot in bridge.sim.pool.active:
		var actor:Dictionary=bridge.actor(sim_slot)
		if actor.is_empty() or int(actor.kind)!=1 or not bridge.actor_alive(sim_slot):continue
		var chosen:int=int(bridge.sim.pool.enemy_target[sim_slot])-1
		if chosen<0 or chosen>=bridge.sim.contract.players:continue
		var peer:int=bridge.peer_of(chosen)
		if not game.players.has(peer):continue
		var player:Dictionary=game.players[peer]
		if not game.Participation.is_wild(player) or not game.Life.alive(player):continue
		var slot:int=bridge.game_slot(sim_slot)
		var p:Vector3=player.pos
		result.append({"id":-6500-slot,"actor":slot,"role":"nightbloom_aim","pose":"idle","from":[actor.pos.x,0,actor.pos.z],"to":[p.x,0,p.z],"radius":0.,"width":0.,"remaining":0.})
	return result
