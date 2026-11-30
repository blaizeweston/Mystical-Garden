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
