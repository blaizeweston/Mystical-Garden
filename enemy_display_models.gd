extends RefCounted
## Resolve the existing enemy bodies for the live world and inspection views.
const Enemies = preload("res://enemy_catalog.gd")
const Botanical = preload("res://enemy_redesign_prototype_models.gd")
const Config = preload("res://encounter_config.gd")
const Sources = preload("res://enemy_scene_sources.gd")
const IMPORTED_BODIES := {
	"broodmother": preload("res://husk_presentation.gd").MODEL,
	"stalkling": preload("res://husk_presentation.gd").RUNNER,
	"root_choir": preload("res://cantor_presentation.gd").MODEL,
	"colossus": preload("res://windfall_presentation.gd").MODEL,
	"rootbound": preload("res://brambleknot_presentation.gd").ART,
	"nightbloom": preload("res://nightbloom_presentation.gd").ART,
	"thornmaw": preload("res://wickerthorn_presentation.gd").ART,
	"wasp": preload("res://huskwhorl_presentation.gd").ART,
	"spore_widow": preload("res://thornweft_presentation.gd").ART,
	"ashen_hart": preload("res://cinderbole_presentation.gd").MODEL,
}
const BOSS_APPEARANCE := {
	"orchard": Enemies.ORCHARD_PRESENTATION,
	"drowned": Enemies.DROWNED_PRESENTATION,
	"matriarch": Enemies.MATRIARCH_PRESENTATION,
	"nameless": Enemies.BLOOM_PRESENTATION,
}
const VARIANT_PARTS := ["Growth1", "Growth2", "AdaptReach", "AdaptBark", "AdaptSpore", "AdaptMobility"]


## While terrain is built, read only the approved bodies in this floor's snapshot.
static func prepare_floor(campaign: PackedInt32Array) -> void:
	for slot in range(Config.CAMPAIGN_HEADER - 1, mini(campaign.size(), Config.LANDING_X)):
		var code := campaign[slot]
		if (code & Enemies.BOTANICAL_PRESENTATION) == 0: continue
		var definition := Enemies.get_kind(Enemies.decode(code).kind)
		if IMPORTED_BODIES.has(definition.id):
			Sources.prepare(IMPORTED_BODIES[definition.id])


static func authored(kind: int, code: int) -> Node3D:
	if Enemies.orchard_presentation(code):
		const Orchard = preload("res://orchard_model.gd")
		return Orchard.make() if kind == 20 else Orchard.make_wall()
	if Enemies.bloom_presentation(code): return preload("res://bloom_model.gd").make(kind != 23)
	if Enemies.matriarch_presentation(code): return preload("res://matriarch_model.gd").make(kind != 22)
	if Enemies.drowned_presentation(code): return preload("res://drowned_model.gd").make(kind != 21)
	if (code & Enemies.BOTANICAL_PRESENTATION) != 0:
		return Botanical.make_model(str(Enemies.get_kind(kind).id))
	return null


static func legacy(identity: String) -> PackedScene:
	var path := "res://assets/enemies/%s.glb" % identity
	return load(path) as PackedScene if ResourceLoader.exists(path) else null


static func base_model(kind: int) -> Node3D:
	var definition := Enemies.get_kind(kind)
	var identity := str(definition.id)
	var model := authored(kind, Enemies.encode(kind, 0, 0) | int(BOSS_APPEARANCE.get(identity, Enemies.BOTANICAL_PRESENTATION)))
	if model != null: return model
	var scene := legacy(identity)
	if scene == null: return null
	model = scene.instantiate() as Node3D
	for group in VARIANT_PARTS:
		var decoration := model.find_child(group, true, false) as Node3D
		if decoration != null: decoration.hide()
	return model
