extends "res://mob_sim/abilities/handler_port.gd"
## HandlerPort for the training simulation. A dead mob's slot keeps its last position until the slot is
## reused, which serves as its corpse. Hatchlings carry FLAG_SUMMONED and leave no corpse.

const Catalog = preload("res://enemy_catalog.gd")
const Clock = preload("res://mob_sim/mob_clock.gd")
const Pool = preload("res://mob_sim/mob_pool.gd")
const Manifest=preload("res://mob_sim/abilities/manifestations.gd")
const Rite=preload("res://mob_sim/abilities/reanimation.gd")

## Share of a mob's maximum health a corpse restores, from the shared balance. A spare tether restores half.
var corpse_fraction := 0.25
## The simulation, read through a weak reference because the simulation owns this port.
var sim: RefCounted:
	get:
		return _sim.get_ref()
var _sim: WeakRef
var _memory := {}
var _hatchling := -1


func _init(simulation: RefCounted) -> void:
	_sim = weakref(simulation)
	corpse_fraction = float(preload("res://enemy_balance.gd").tuning.get("corpse_hp_fraction", corpse_fraction))
	_hatchling = sim.species.ids.find("rootbound")


func tick() -> int:
	return sim.clock.tick


func line_clear(from: Vector2, to: Vector2, clearance: float = 0.0) -> bool:
	return from.is_equal_approx(to) or sim.locomotion.world.line_clear(from.x, from.y, to.x, to.y, clearance) != 0


func position(slot: int) -> Vector2:
	return Vector2(sim.pool.xz[slot * 2], sim.pool.xz[slot * 2 + 1])


func alive(slot: int) -> bool:
	return slot >= 0 and slot < sim.pool.capacity and sim.pool.alive[slot] != 0


func relay_token(slot:int)->int:
	return int(sim.pool.generation[slot]) if alive(slot) else -1


func manifest_nodes(slot:int)->Array:
	if not alive(slot) or sim.pool.copy_parent[slot]>=0:return []
	var result:Array=[{"slot":slot,"token":relay_token(slot),"point":position(slot)}]
	for other in sim.pool.active:
		if sim.pool.copy_parent[other]==slot and sim.pool.copy_parent_generation[other]==sim.pool.generation[slot]:
			result.append({"slot":other,"token":relay_token(other),"point":position(other)})
	return result


func can_manifest(slot:int)->bool:
	if manifest_nodes(slot).size()!=1:return false
	var available:=0
	for other in sim.pool.capacity:
		available+=int(sim.pool.free_preserving_corpses(other))
	return available>=2


func manifest_site(point:Vector2)->bool:
	return hatch_safe(point)


func manifest_create(slot:int,points:PackedVector2Array,fraction:float)->bool:
	if not can_manifest(slot) or points.size()!=2:return false
	for point in points:
		if not manifest_site(point) or not line_clear(position(slot),point,.45):return false
	var added:Array[int]=[]
	for point in points:
		var request:=Pool.Spawn.new()
		request.species=sim.pool.species[slot];request.at=point;request.hp=maxf(1.0,sim.pool.max_hp[slot]*fraction)
		request.damage=0.0;request.flags=Pool.FLAG_SUMMONED
		var child:int=sim.spawn_at(sim.pool.first_free_preserving_corpses(),request)
		if child<0:
			for prior in added:
				sim.locomotion.remove(prior);sim.pool.despawn(prior)
			return false
		sim.pool.copy_parent[child]=slot
		sim.pool.copy_parent_generation[child]=sim.pool.generation[slot]
		sim.pool.concealment[child]=1
		added.append(child)
	return true


func manifest_swap(slot:int,node:Dictionary)->bool:
	if not Manifest.current(node,manifest_nodes(slot)) or node.slot==slot:return false
	var from:=position(slot);var to:=position(int(node.slot))
	if not line_clear(from,to,.45) or sim.locomotion.world.clearance(from.x,from.y)<.45 or sim.locomotion.world.clearance(to.x,to.y)<.45:return false
	for player in sim.party.count:
		var at:=player_position(player)
		if at.is_finite() and minf(at.distance_to(from),at.distance_to(to))<1.1:return false
	sim.locomotion.snap(slot,to);sim.locomotion.snap(int(node.slot),from)
	return true


func manifest_clear(slot:int)->void:
	for other in sim.pool.active.duplicate():
		if sim.pool.copy_parent[other]==slot and sim.pool.copy_parent_generation[other]==sim.pool.generation[slot]:
			sim.abilities.cancel(other);sim.status.clear_slot(other);sim.locomotion.remove(other);sim.pool.despawn(other)


func reach(slot: int) -> float:
	return Catalog.radius(sim.pool.species[slot], sim.pool.mutations[slot] & 31)


func fighters(slot: int, center: Vector2, radius: float) -> PackedInt32Array:
	var found := []
	for other in sim.pool.active:
		if other == slot or sim.pool.copy_parent[other]>=0 or sim.species.support[sim.pool.species[other]] != 0:
			continue
		var at := position(other)
		var distance := center.distance_to(at)
		if distance <= radius and line_clear(center, at):
			found.append([distance, other])
	found.sort()
	var result := PackedInt32Array()
	for entry in found:
		result.append(int(entry[1]))
	return result


func corpses(slot: int, radius: float, exclude: int = -1) -> Array:
	var origin := position(slot)
	var consumed: Array = memory(slot).get("consumed", [])
	var found := []
	for other in sim.pool.capacity:
		if sim.pool.alive[other] != 0 or sim.pool.generation[other] == 0 or sim.pool.flags[other] & (Pool.FLAG_SUMMONED|Pool.FLAG_REVIVED) != 0:
			continue
		var id := _corpse_id(other)
		var at := position(other)
		if id == exclude or consumed.has(id) or origin.distance_to(at) > radius or not line_clear(origin, at):
			continue
		found.append([origin.distance_to(at), other])
	found.sort()
	var result := []
	for entry in found:
		result.append({"id": _corpse_id(int(entry[1])), "point": position(int(entry[1]))})
	return result


func corpse_still_there(id: int, point: Vector2) -> bool:
	var slot := id >> 16
	return slot >= 0 and slot < sim.pool.capacity and sim.pool.alive[slot] == 0 and sim.pool.flags[slot]&(Pool.FLAG_SUMMONED|Pool.FLAG_REVIVED)==0 and _corpse_id(slot) == id \
		and position(slot).is_equal_approx(point)


func consume_corpse(slot: int, id: int) -> void:
	var record := memory(slot)
	if not record.has("consumed"):
		record.consumed = []
	record.consumed.append(id)


func heal_from_corpse(slot: int, spare: bool) -> int:
	var before: float = sim.pool.hp[slot]
	var amount: float = sim.pool.max_hp[slot] * corpse_fraction * (0.5 if spare else 1.0)
	sim.pool.hp[slot] = minf(sim.pool.max_hp[slot], before + amount)
	var healed := roundi(sim.pool.hp[slot] - before)
	if healed > 0:
		sim.events.push(sim.Events.Kind.HEALED, tick(), slot, sim.pool.generation[slot], slot, 0, sim.pool.xz[slot * 2], sim.pool.xz[slot * 2 + 1],
			healed)
	return healed


func revival_enabled(_slot:int)->bool:
	return true

func revival_maximum(slot:int)->float:
	return sim.pool.max_hp[slot]

func revival_targets(slot:int,config:Dictionary)->Array:
	if not alive(slot) or sim.pool.hp[slot]<=Rite.cost(sim.pool.max_hp[slot],config):return []
	var origin:=position(slot)
	var result:Array=[]
	for other in sim.pool.capacity:
		if sim.pool.alive[other]!=0 or sim.pool.defeat_confirmed[other]==0 or sim.pool.flags[other]&(Pool.FLAG_SUMMONED|Pool.FLAG_REVIVED|Pool.FLAG_LEADER|Pool.FLAG_ELITE)!=0:continue
		var at:=position(other)
		if origin.distance_to(at)>float(config.reach) or not hatch_safe(at) or not line_clear(origin,at):continue
		var corpse_id:=_corpse_id(other)
		var consumed:=false
		for actor in sim.pool.active:
			if memory(actor).get("consumed",[]).has(corpse_id):consumed=true;break
		if consumed:continue
		result.append({"slot":other,"token":int(sim.pool.generation[other]),"point":at,"max_hp":float(sim.pool.max_hp[other])})
	result.sort_custom(func(a,b):return origin.distance_squared_to(a.point)<origin.distance_squared_to(b.point) or (is_equal_approx(origin.distance_squared_to(a.point),origin.distance_squared_to(b.point)) and a.slot<b.slot))
	return result

func reanimate(slot:int,record:Dictionary,config:Dictionary)->bool:
	if not alive(slot) or not Rite.valid(record,record.origin,sim.pool.max_hp[slot],config) or position(slot).distance_to(record.origin)>=Rite.EPS:return false
	if not revival_targets(slot,config).any(func(node):return Rite.matches(node,record)):return false
	var target:int=record.slot
	var request:=Pool.Spawn.new()
	request.species=sim.pool.species[target];request.at=record.point;request.hp=record.restored
	request.damage=sim.pool.damage[target];request.mutations=sim.pool.mutations[target];request.flags=sim.pool.flags[target]|Pool.FLAG_REVIVED
	request.intelligence=sim.pool.intelligence[target];request.windup_scale=sim.pool.windup_scale[target];request.recovery_scale=sim.pool.recovery_scale[target]
	request.speed_scale=sim.pool.speed[target]/maxf(.01,Catalog.movement_speed(sim.species.speed[request.species],request.mutations))
	request.support_strain=sim.pool.support_strain[target];request.dormant=0;request.ready_delay_ticks=Clock.from_ms(900)
	var births:int=memory(target).get("summons",0)
	if sim.spawn_at(target,request)!=target:return false
	sim.pool.max_hp[target]=float(record.max_hp)
	sim.pool.hp[slot]-=float(record.cost)
	if sim.species.ids[request.species]=="broodmother":memory(target).summons=births
	if not sim.pool.pressure[target].is_empty():
		var pressure=preload("res://mob_sim/abilities/health_pressure.gd")
		var thresholds:PackedFloat32Array=sim.species.tables.species_health_pressure[request.species].thresholds
		sim.pool.pressure[target].reached=pressure.reached(thresholds,0,sim.pool.hp[target],sim.pool.max_hp[target])
		sim.pool.pressure[target].spent=sim.pool.pressure[target].reached
	return true


func haste(slot: int, ms: int) -> void:
	sim.pool.haste_until[slot] = maxi(sim.pool.haste_until[slot], tick() + Clock.from_ms(float(ms)))


func command(slot: int, player: int, ms: int, via: Vector2) -> void:
	sim.pool.command_player[slot] = player
	sim.pool.command_until[slot] = tick() + Clock.from_ms(float(ms))
	sim.pool.command_via[slot] = int(via.is_finite())
	if via.is_finite():
		sim.pool.command_via_x[slot] = via.x
		sim.pool.command_via_z[slot] = via.y


func player_position(player: int) -> Vector2:
	if player < 0 or player >= sim.party.count or not sim.party.targetable(player):
		return Vector2.INF
	return Vector2(sim.party.x[player], sim.party.z[player])


func hatch_safe(point: Vector2) -> bool:
	if sim.locomotion.world.clearance(point.x, point.y) < 0.4:
		return false
	for player in sim.party.count:
		var at := player_position(player)
		if at.is_finite() and at.distance_to(point) < 1.5:
			return false
	for other in sim.pool.active:
		if position(other).distance_to(point) < 1.1:
			return false
	return true


func hatch(slot: int, point: Vector2) -> bool:
	if _hatchling < 0:
		return false
	var request := Pool.Spawn.new()
	request.species = _hatchling
	request.at = point
	request.hp = maxf(1.0, sim.pool.max_hp[slot] * 0.25)
	request.damage = sim.pool.damage[slot] * 0.5
	request.mutations = Catalog.JUVENILE
	request.flags = Pool.FLAG_SUMMONED
	request.leader = slot
	request.intelligence = sim.pool.intelligence[slot]
	return sim.spawn(request) >= 0


func stalkling_room(slot:int)->bool:
	return alive(slot) and int(memory(slot).get("summons",0))<preload("res://mob_sim/abilities/brood_hatch.gd").LIMIT and sim.pool.first_free_preserving_corpses()>=0


func stalkling_site(slot:int,point:Vector2)->bool:
	return stalkling_room(slot) and hatch_safe(point)


func hatch_stalkling(slot:int,point:Vector2)->bool:
	if not stalkling_site(slot,point):return false
	var child:=Pool.Spawn.new()
	child.species=sim.species.ids.find("stalkling")
	child.at=point
	child.hp=maxf(1.0,roundf(sim.pool.max_hp[slot]*preload("res://mob_sim/abilities/brood_hatch.gd").CHILD_HP_FRACTION))
	child.damage=sim.pool.damage[slot]*.5
	child.mutations=Catalog.JUVENILE
	child.flags=Pool.FLAG_SUMMONED
	child.intelligence=sim.pool.intelligence[slot]
	return sim.spawn_at(sim.pool.first_free_preserving_corpses(),child)>=0


func memory(slot: int) -> Dictionary:
	var generation: int = sim.pool.generation[slot]
	var record: Dictionary = _memory.get(slot, {})
	if int(record.get("_generation", -1)) != generation:
		record = {"_generation": generation}
		_memory[slot] = record
	return record


func shelter_radius() -> float:
	return float(Catalog.get_kind(sim.species.ids.find("hollowback")).get("shelter_radius", 2.8))


func move(slot: int, to: Vector2) -> void:
	sim.locomotion.displace(slot, to.x, to.y)


func _corpse_id(slot: int) -> int:
	return (slot << 16) | (sim.pool.generation[slot] & 0xFFFF)
