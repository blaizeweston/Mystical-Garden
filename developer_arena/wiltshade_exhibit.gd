extends Node3D
## Absolute-time study of the caster and its flowerless double. No roster or spells.
const Art = preload("res://wiltshade_presentation.gd")
const ACTIONS := {"bloom":"Copy bloom", "copy":"Double", "links":"Wilting links", "swap":"Exchange"}
var rig := Art.new()
var other := Art.new()
var guest := Node3D.new()

func _ready() -> void:
	rig.install(self)
	add_child(guest)
	other.install(guest)
	guest.scale = Vector3.ONE*.56

func duration(action: String) -> float:
	return .4+(Art.LINK_SECONDS if action=="links" else Art.SPELL_SECONDS)+1.15

func configure_styles(shaders: Dictionary, _particles: Dictionary) -> void:
	var energy: float = shaders.get("energy",1.) if shaders.get("enabled",true) else 0.
	for plant in [rig,other]:
		plant.skin.set_shader_parameter("energy",energy)

func seek(action: String, time: float) -> void:
	var t := time-.4
	var seconds := Art.LINK_SECONDS if action=="links" else Art.SPELL_SECONDS
	var age := t-seconds
	var phase := clampf(t/seconds,0.,1.)
	var spell := "wilt_manifest" if action=="bloom" else "wilt_link" if action=="links" else "wilt_windup"
	if t<0. or age>=1.:spell = ""
	if action=="copy":spell = "copy"
	var pair := action=="swap"
	guest.visible = pair
	rig.scale = Vector3.ONE*(.56 if pair else 1.)
	rig.position = Vector3(-.83,0.,.2) if pair else Vector3.ZERO
	guest.position = Vector3(.83,0.,-.2)
	# Keep the real lily with the exchanging plant on either side of release.
	var swapped := pair and age>=0.
	rig.sample("copy" if swapped else spell,phase,age,time)
	other.sample(spell if swapped else "copy",phase,age,time)
