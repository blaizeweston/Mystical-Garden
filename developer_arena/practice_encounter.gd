extends RefCounted
const Catalog = preload("res://enemy_catalog.gd")
const Roster = preload("res://encounter_roster.gd")
const Elite = preload("res://elite_enemy.gd")
const FORMATIONS := ["Single", "Line", "Cluster", "Ring"]
const CHORUSREED_KIND := 19
const CHORUSREED_ESCORT_KIND := 16

class Targets extends Roster:
	var inexhaustible := false
	var anchors := {}

	func begin_floor(leader_hp: int) -> void:
		anchors.clear()
		super(leader_hp)

	func apply_damage(slot: int, damage: int, expected_token := -1) -> int:
		var applied := super(slot,damage,expected_token)
		if slot>=0 and anchors.has(token(slot)): scout(slot).pos=anchors[token(slot)]
		if inexhaustible and slot >= 0 and applied > 0:
			set_hp(slot,hp(slot)+applied)
		return applied

static func entries() -> Array[Dictionary]:
	var result: Array[Dictionary] = [{"type":"Target","kind":0,"name":"Stationary training target"}]
	for kind in Catalog.all().size():
		var row := Catalog.get_kind(kind)
		var title := str(row.get("name",row.id))
		if row.get("boss",false):
			result.append({"type":"Boss","kind":kind,"name":title})
		else:
			var practice_title:String=preload("res://enemy_framework_encounter.gd").PREVIEW_LABELS.get(row.id,title)
			result.append({"type":"Enemy","kind":kind,"name":practice_title})
			if not Catalog.is_support(kind) and row.role!="lure":
				result.append({"type":"Elite","kind":kind,"name":title})
	return result

static func selection_error(type: String, kind: int, count: int, formation: String) -> String:
	if not entries().any(func(row):return row.type==type and row.kind==kind):
		return "Unknown encounter selection."
	if count<1 or count>Roster.Config.MAX_SCOUTS or not FORMATIONS.has(formation):
		return "Invalid quantity or arrangement."
	if type=="Enemy" and kind==CHORUSREED_KIND and (count!=1 or formation!="Single"):
		return "Chorusreed pulse preview requires Single and adds one real Hookthief escort."
	if (type in ["Elite","Boss"] or formation=="Single") and count!=1:
		return "Choose one for a single target or a dedicated leader encounter."
	return ""

static func formation_points(ground: RefCounted, origin: Vector3, facing: Vector3, count: int, formation: String) -> Array[Vector3]:
	var points: Array[Vector3]=[]
	var side:=facing.cross(Vector3.UP)
	var center:=origin+facing*3.0
	for index in count:
		var desired:=center
		match formation:
			"Line": desired+=side*(index-float(count-1)/2.0)*1.6
			"Cluster": desired+=side*(index%3-1)*1.5+facing*floorf(index/3.0)*1.5
			"Ring": desired=origin+facing.rotated(Vector3.UP,TAU*index/count)*maxf(3.0,count*.35)
		var placed:=false
		for offset in [Vector3.ZERO,side,-side,facing,-facing,side+facing,-side+facing,facing*2]:
			var point: Vector3=desired+offset*1.5
			if ground.can_spawn(point) and point.distance_to(origin)>=.9 and not points.any(func(p):return p.distance_to(point)<.9):
				points.append(point)
				placed=true
				break
		if not placed: return []
	return points

## Shared by the actual spawn and scenario inspection. A paired preview
## is admitted only if both real bodies fit and have a clear escort link.
static func selection_points(ground: RefCounted, origin: Vector3, facing: Vector3, type: String, kind: int, count: int, formation: String) -> Array[Vector3]:
	var paired:=type=="Enemy" and kind==CHORUSREED_KIND
	var points:=formation_points(ground,origin,facing,2 if paired else count,"Line" if paired else formation)
	if paired and (points.size()!=2 or points[0].distance_to(points[1])>Catalog.radius(CHORUSREED_KIND) or not ground.clear_line(points[0],points[1])):
		return []
	return points

static func place(world: Node, type: String, kind: int, count: int, formation: String, endless: bool) -> String:
	if not world.is_practice_world(): return "Developer session required."
	var error:=selection_error(type,kind,count,formation)
	if not error.is_empty(): return error
	var previews=preload("res://enemy_framework_encounter.gd")
	var identity:String=Catalog.get_kind(kind).id
	var paired:=type=="Enemy" and kind==CHORUSREED_KIND
	if type=="Enemy" and identity in previews.PREVIEW_LABELS and not previews.available():
		return "%s requires the shared enemy framework."%previews.PREVIEW_LABELS[identity]
	var points: Array[Vector3]=[]
	var actor: Dictionary=world.players[1]
	var ground=world.battlefield
	var origin: Vector3=actor.pos
	if world.tactics.boss_kind>=0 and type not in ["Boss","Elite"]:
		ground=world.Battlefield.new()
		ground.configure(world.participation.route(),world.participation.depth(),world.session.terrain_seed)
		origin=Vector3.ZERO if world.session.terrain_seed==0 else ground.entry
	if type not in ["Elite","Boss"]:
		# Chorusreed's current shared legal cast requires a real fighter.
		# The preview explicitly includes a completed ordinary kit as escort;
		# both are independently registered and execute their real actions.
		points=selection_points(ground,origin,actor.facing.normalized(),type,kind,count,formation)
		if points.size()!=(2 if paired else count):
			return "Chorusreed needs room for a reachable escort. Move to another spot." if paired else "Insufficient clear space for this arrangement. Move or use fewer enemies."
	world.boss_floors[str(world.participation.floor())]=kind if type=="Boss" else -1
	world.reset_encounter(world.session.terrain_seed)
	world.encounter.clear_scouts()
	world.encounter.inexhaustible=type=="Target" and endless
	if type in ["Elite","Boss"]:
		world.enemy_kind=kind
		world.encounter.begin_floor(world.encounter_health())
		actor.pos=world.battlefield.entry
		if type=="Elite": Elite.state(world)
	else:
		actor.pos=origin
		world.encounter.despawn(-1)
		for index in points.size():
			var body_kind:=CHORUSREED_ESCORT_KIND if paired and index==1 else kind
			var body: Dictionary=world.make_scout(body_kind,points[index],index+1)
			if type!="Target": preload("res://enemy_framework_encounter.gd").mark_new(body,true)
			if type=="Target" and endless:
				body.hp=2147483647
				body.max_hp=body.hp
			var slot: int=world.encounter.register_scout(body)
			if type=="Target": world.encounter.anchors[world.encounter.token(slot)]=points[index]
	world.practice_targets=type=="Target"
	return ""
