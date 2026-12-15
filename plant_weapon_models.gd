extends RefCounted

const MODELS := {
	"bulwark": {"scene":preload("res://assets/weapons/living_bulwark_redesign.glb"), "name":"LivingBulwarkModel", "grip":Vector3.ZERO},
	"crossbow": {"scene":preload("res://assets/weapons/bark_arbalest_redesign.glb"), "name":"BarkArbalestModel", "grip":Vector3(-.036191,.213061,-.225516)},
	"knives": {"scene":preload("res://assets/weapons/graft_talon_right_redesign.glb"), "name":"GraftTalonModel", "grip":Vector3.ZERO},
	"staff": {"scene":preload("res://assets/weapons/spore_staff_redesign.glb"), "name":"SporeStaffModel", "grip":Vector3.ZERO},
	"wand": {"scene":preload("res://assets/weapons/thorn_wand.glb"), "name":"ThornWandModel", "grip":Vector3.ZERO},
	"threadbloom": {"scene":preload("res://assets/weapons/threadbloom_redesign.glb"), "name":"ThreadbloomModel", "grip":Vector3.ZERO},
	"ring": {"scene":preload("res://assets/weapons/briar_disc_redesign.glb"), "name":"BriarDiscModel", "grip":Vector3.ZERO},
	"orb": {"scene":preload("res://assets/weapons/seed_focus_redesign.glb"), "name":"SeedFocusModel", "grip":Vector3(0,.3,0)},
	"bell": {"scene":preload("res://assets/weapons/bloom_bell_redesign.glb"), "name":"BloomBellModel", "grip":Vector3(-.000187,.570164,.008403)},
	"censer": {"scene":preload("res://assets/weapons/omen_lantern_redesign.glb"), "name":"OmenLanternModel", "grip":Vector3(-.000187,.723164,.008403)},
	"fan": {"scene":preload("res://assets/weapons/chorus_lyre_redesign.glb"), "name":"ChorusLyreModel", "grip":Vector3(.005587,.060007,.004151)},
	"whip": {"scene":preload("res://assets/weapons/grave_grasp_redesign.glb"), "name":"GraveGraspModel", "grip":Vector3.ZERO},
}
const LASH_SEGMENT := preload("res://assets/weapons/root_lash_segment.glb")
const DISC_SPRITE := preload("res://assets/weapons/briar_disc_sprite_redesign.glb")
const TALON_LEFT := preload("res://assets/weapons/graft_talon_left_redesign.glb")
const ARBALEST_SUPPORT := Vector3(-.010562,-.044793,.308699)
const ARBALEST_NOCK := Vector3(0,.25,.30)
const ARBALEST_LOWER := Vector3(-.49248749,.20815337,.38515919)
const ARBALEST_UPPER := Vector3(.49107844,.20683424,.38402104)
const ARBALEST_TRACK := Vector3(0,.25,.57)
const LYRE_EFFECT_ORIGIN := Vector3(.28658345,.34342605,.03497563)
const LYRE_STRUM_FIRST := Vector3(.1743311,.3953251,.0218259)
const LYRE_STRUM_LAST := Vector3(.4209103,.4098849,.0253193)
const SPELL_TIPS := {"staff":Vector3(.015,.68,.1128944612), "wand":Vector3(.037,.604,.021), "threadbloom":Vector3(.056,.285,.0024509988)}


const BOTANICAL := preload("res://assets/weapons/botanical_finish.gdshader")
enum Palette { HEARTWOOD, PETAL, VINE, IVORY }
const PALETTES := {
	"bulwark": Palette.HEARTWOOD,
	"staff": Palette.PETAL, "threadbloom": Palette.PETAL, "orb": Palette.PETAL,
	"crossbow": Palette.VINE, "ring": Palette.VINE,
	"censer": Palette.IVORY,
}
const SOFT_TINT := {
	"spear": Color("#d6bba2"), "bell": Color("#e3cfb7"), "fan": Color("#e3cfb7"),
}
const LANTERN_IDLE := 0.28
static var shared_finishes: Dictionary = {}


static func _finish(form: String, source: StandardMaterial3D) -> Material:
	if SOFT_TINT.has(form):
		var soft := source.duplicate() as StandardMaterial3D
		soft.albedo_color *= SOFT_TINT[form]
		soft.normal_scale *= 0.67
		soft.metallic_specular = 0.25
		return soft
	var art := ShaderMaterial.new()
	art.shader = BOTANICAL
	art.set_shader_parameter("palette", PALETTES[form])
	art.set_shader_parameter("pigment", source.albedo_texture)
	art.set_shader_parameter("veins", source.normal_texture)
	art.set_shader_parameter("surface_map", source.roughness_texture)
	art.set_shader_parameter("normal_strength", source.normal_scale)
	if form == "censer":
		art.set_shader_parameter("panel", source.emission_texture)
		art.set_shader_parameter("lantern", LANTERN_IDLE)
	return art


## Only the held model's single textured surface gets a finish. Ammunition,
## strings, the away disc and effects are separate children of the weapon.
static func finish_held(weapon: Node3D, form: String) -> void:
	if not PALETTES.has(form) and not SOFT_TINT.has(form):
		return
	var definition: Dictionary = preload("res://plant_polearms.gd").WEAPONS[form] if form == "spear" else MODELS[form]
	var model := weapon.get_node(NodePath(definition.name))
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if not mesh.mesh is ArrayMesh or mesh.mesh.get_surface_count() != 1:
			continue
		var source := mesh.get_active_material(0) as StandardMaterial3D
		if source == null or source.albedo_texture == null:
			continue
		if form == "censer":
			# Cast brightness belongs to the wearer. Spectral copies replace this override.
			mesh.material_override = _finish(form, source)
			weapon.set_meta("omen_panels", [{"mesh": mesh, "slot": 0}])
		else:
			if not shared_finishes.has(form):
				shared_finishes[form] = _finish(form, source)
			mesh.material_override = shared_finishes[form]
		return


static func attach(root: Node3D, form: String, left_talon:=false) -> void:
	var definition: Dictionary = MODELS[form]
	var model: Node3D = (TALON_LEFT if form=="knives" and left_talon else definition.scene).instantiate()
	model.name = definition.name
	root.add_child(model)


static func in_flight(form: String, radius: float, held_scale := 0.0) -> Node3D:
	if form=="ring":
		var disc:Node3D=DISC_SPRITE.instantiate();disc.rotation.x=-PI*.5
		return disc
	var root := Node3D.new()
	attach(root,form)
	var model: Node3D = root.get_child(0)
	var center := Vector3(0,.282,0) if form=="ring" else Vector3(0,.30,0)
	var scale_factor := held_scale if held_scale > 0.0 else radius/(.35 if form=="ring" else .174)
	var rotation := Basis(Vector3.RIGHT,PI*.5) if form=="ring" else Basis.IDENTITY
	var basis := rotation.scaled(Vector3.ONE*scale_factor)
	model.transform=Transform3D(basis,-(basis*center))
	return root
