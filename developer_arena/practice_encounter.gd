extends RefCounted
const Catalog = preload("res://enemy_catalog.gd")
const Roster = preload("res://encounter_roster.gd")
const Elite = preload("res://elite_enemy.gd")
const FORMATIONS := ["Single", "Line", "Cluster", "Ring"]
const CHORUSREED_KIND := 19
const CHORUSREED_ESCORT_KIND := 16
const GRAVEGRAFT_KIND:=15
const GRAVEGRAFT_ESCORT_KIND:=0
const POLLENVEIL_KIND := 3
const MOULDMASS_KIND := 2
const POLLENVEIL_ESCORT_KIND := 0
const POLLEN=preload("res://mob_sim/abilities/sustained_support.gd")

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
			if kind==POLLENVEIL_KIND:practice_title="Pollenveil · includes a Brambleknot escort"
			if kind==CHORUSREED_KIND:practice_title="Chorusreed · includes a Hookthief escort"
			if kind==GRAVEGRAFT_KIND:practice_title="Gravegraft · includes a Brambleknot ally"
			if kind==4:practice_title="Wickerthorn · perches on real terrain seeds"
			result.append({"type":"Enemy","kind":kind,"name":practice_title})
			if Catalog.ordinary_spawnable(row) and not Catalog.is_support(kind) and row.role!="lure":
				result.append({"type":"Elite","kind":kind,"name":title})
	return result

static func selection_error(type: String, kind: int, count: int, formation: String) -> String:
	if not entries().any(func(row):return row.type==type and row.kind==kind):
		return "Unknown encounter selection."
	if count<1 or count>Roster.Config.MAX_SCOUTS or not FORMATIONS.has(formation):
		return "Invalid quantity or arrangement."
	if type=="Enemy" and kind==CHORUSREED_KIND and (count!=1 or formation!="Single"):
		return "Chorusreed practice requires Single and adds one real Hookthief escort."
	if type=="Enemy" and kind==GRAVEGRAFT_KIND and (count!=1 or formation!="Single"):
		return "Gravegraft practice requires Single and adds one real Brambleknot ally."
	if type=="Enemy" and kind==POLLENVEIL_KIND and count>=Roster.Config.MAX_SCOUTS:
		return "Leave one roster slot for Pollenveil's real Brambleknot escort."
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
	var paired:=type=="Enemy" and kind in [CHORUSREED_KIND,GRAVEGRAFT_KIND]
	var points:=formation_points(ground,origin,facing,2 if paired else count,"Line" if paired else formation)
	if paired:
		var reach:float=Catalog.radius(CHORUSREED_KIND) if kind==CHORUSREED_KIND else preload("res://mob_sim/definitions/definition_loader.gd").shared().ability("pallbearer_tether").revival.reach
		if points.size()!=2 or points[0].distance_to(points[1])>reach or not ground.clear_line(points[0],points[1]):return []
	if type=="Enemy" and kind==POLLENVEIL_KIND:
		if points.size()!=count:return []
		var best:=Vector3.INF
		var best_coverage:=0
		for flower in points:
			for direction in 8:
				var point:=flower+Vector3.BACK.rotated(Vector3.UP,direction*TAU/8)*1.8
				if not ground.can_spawn(point) or point.distance_to(origin)<.9 or points.any(func(p):return p.distance_to(point)<.9):continue
				var coverage:=0
				for source in points:
					if point.distance_to(source)<=float(Catalog.get_kind(POLLENVEIL_KIND).escort_radius) and ground.clear_line(source,point):coverage+=1
				if coverage>best_coverage:best=point;best_coverage=coverage
		if not best.is_finite():return []
		points.append(best)
	return points

static func place(world: Node, type: String, kind: int, count: int, formation: String, endless: bool) -> String:
	if not world.is_practice_world(): return "Developer session required."
	var error:=selection_error(type,kind,count,formation)
	if not error.is_empty(): return error
	var previews=preload("res://enemy_framework_encounter.gd")
	var identity:String=Catalog.get_kind(kind).id
	var paired:=type=="Enemy" and kind in [CHORUSREED_KIND,GRAVEGRAFT_KIND]
	var pollen:=type=="Enemy" and kind==POLLENVEIL_KIND
	if (pollen or (type=="Enemy" and kind==MOULDMASS_KIND)) and not previews.NavWorld.support_available():
		return "This botanical kit needs the current shared support executor."
	if type=="Elite" and (not identity in previews.SUPPORTED or not previews.available()):
		return "The redesigned elite requires the shared enemy framework."
	if type=="Enemy" and identity in previews.PREVIEW_LABELS and not previews.available():
		return "%s requires the shared enemy framework."%previews.PREVIEW_LABELS[identity]
	var points: Array[Vector3]=[]
	var actor: Dictionary=world.players[1]
	var ground=world.battlefield
	var origin: Vector3=actor.pos
	# Clear Enemies retires the roster and boss tactics, not necessarily
	# the previously displayed arena. Placement must use the real terrain
	# owner before returning to an ordinary formation.
	if ground.boss_kind>=0 and type not in ["Boss","Elite"]:
		ground=world.Battlefield.new()
		ground.configure(world.participation.route(),world.participation.depth(),world.session.terrain_seed)
		origin=Vector3.ZERO if world.session.terrain_seed==0 else ground.entry
	if type not in ["Elite","Boss"]:
		# Include a real fighter to exercise the optional relay.
		# The selection includes a completed ordinary kit as escort;
		# both are independently registered and execute their real actions.
		points=selection_points(ground,origin,actor.facing.normalized(),type,kind,count,formation)
		if points.size()!=(2 if paired else count+int(pollen)):
			return "This paired kit needs room for a reachable ally. Move to another spot." if paired else "Insufficient clear space for this arrangement. Move or use fewer enemies."
	world.boss_floors[str(world.participation.floor())]=kind if type=="Boss" else -1
	world.reset_encounter(world.session.terrain_seed)
	world.encounter.clear_scouts()
	world.encounter.inexhaustible=type=="Target" and endless
	if type in ["Elite","Boss"]:
		world.enemy_kind=kind
		if type=="Elite":world.enemy_mutations=world.current_mutations(kind,world.enemy_growth,world.participation.seed())
		world.encounter.begin_floor(world.encounter_health())
		if type=="Boss" and preload("res://bloom_moves.gd").modern(world):preload("res://bloom_fight.gd").seed_guardians(world)
		actor.pos=world.battlefield.entry
		if type=="Elite":
			if not previews.admit_leader(world):return "Could not admit the redesigned elite."
			if kind==4:preload("res://enemy_perches.gd").assign(world)
	else:
		actor.pos=origin
		world.encounter.despawn(-1)
		for index in points.size():
			var body_kind:=(CHORUSREED_ESCORT_KIND if kind==CHORUSREED_KIND else GRAVEGRAFT_ESCORT_KIND) if paired and index==1 else POLLENVEIL_ESCORT_KIND if pollen and index==count else kind
			var body: Dictionary=world.make_scout(body_kind,points[index],index+1)
			if type!="Target": preload("res://enemy_framework_encounter.gd").mark_new(body,true)
			# Reproducible practice scenarios use the displayed spawn order;
			# ordinary Wilds spawns use the durable roster token.
			if pollen and index<count:body.framework_support_strain=index%POLLEN.STRAIN_COUNT
			if type=="Enemy" and kind==MOULDMASS_KIND:body.framework_dormancy=1 if index%3==0 else 0
			if type=="Target" and endless:
				body.hp=2147483647
				body.max_hp=body.hp
			var slot: int=world.encounter.register_scout(body)
			if type=="Target": world.encounter.anchors[world.encounter.token(slot)]=points[index]
	world.practice_targets=type=="Target"
	if type=="Enemy" and kind==4:preload("res://enemy_perches.gd").assign(world)
	if type=="Enemy" and kind==12:preload("res://enemy_lanternmaw.gd").assign(world,true)
	return ""
