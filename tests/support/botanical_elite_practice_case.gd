extends RefCounted

const Selection=preload("res://developer_arena/practice_encounter.gd")
const Framework=preload("res://enemy_framework_encounter.gd")
const Catalog=preload("res://enemy_catalog.gd")

static func verify(arena:Node)->String:
	var count:=0
	for entry in Selection.entries():
		if entry.type!="Elite":continue
		count+=1
		var result:String=arena.spawn_selection("Elite",entry.kind,1,"Single",false)
		if not result.is_empty():return "Botanical elite selection: "+entry.name+": "+result
		var body:Dictionary=arena.encounter.leader_tactics()
		if not Framework.marked(body) or body.kind!=entry.kind or body.variant!="" or not body.gate_elite or arena.encounter.spawn_identity(-1)<=0:return "Wrong elite kit: "+entry.name
		if arena.enemy_health()!=arena.encounter_health() or arena.enemy_health()!=body.max_hp:return "Wrong elite HP: "+entry.name
		if not arena.prepare_resumed_enemy_framework() or not arena.enemy_framework.drives_elite():return "Unplayable elite kit: "+entry.name
		arena._process(.05)
		if not arena.stage.foe_model.get("botanical",false) or arena.stage.foe_model.model.get_meta("prototype_enemy_id","")!=Catalog.get_kind(entry.kind).id:return "Old elite model: "+entry.name
		if entry.kind==0 and not arena.stage.foe_model.model.get_node("BrambleknotPresentation").loaded:return "Elite Brambleknot must use the same reduced mesh as its early form"
		arena.clear_enemies()
	if count!=15:return "Wrong number of gate-eligible botanical elites: "+str(count)
	return ""
