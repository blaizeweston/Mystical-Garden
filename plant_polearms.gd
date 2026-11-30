extends RefCounted

const Motion := preload("res://weapon_motion.gd")
const SCALE := .9
# All models have a rear grip at the origin and a forward grip on local +Y.
const WEAPONS := {
	"spear": {
		"scene": preload("res://assets/weapons/briar_spear_redesign.glb"),
		"name": "BriarSpearModel", "support": .31,
		"tip": Vector3(.1358113,1.67,-.0007866),
		"stance": Vector3(-.27,-.23,.12),
		"pitch": Vector4(PI*.5,PI*.5+.02,PI*.5-.03,PI*.5), "extension": .30,
		"support_slide": .15,
	},
	"hammer": {
		"scene": preload("res://assets/weapons/heartwood_maul_redesign.glb"),
		"name": "HeartwoodMaulModel", "support": .26,
		"tip": Vector3(0,1.04,0),
		"stance": Vector3(-.14,-.27,.19),
		"pitch": Vector4(.33,-.57,1.63,1.96), "extension": .13,
	},
	"scythe": {
		"scene": preload("res://assets/weapons/harvest_scythe_redesign.glb"),
		"name": "HarvestScytheModel", "support": .24,
		"tip": Vector3(.63947332,.74039125,.00151529),
		"stance": Vector3(-.22,-.25,.26),
		"pitch": Vector4(.57,.93,1.40,1.70), "extension": .02, "visual_arc_scale": .2,
	},
}


static func support_distance(form: String, phase: float, active: bool, action: Dictionary) -> float:
	var definition: Dictionary=WEAPONS[form]
	var distance := float(definition.support)
	if form=="spear" and active and action.get("delivery",Motion.profile(form).delivery)=="line":
		var contact := float(Motion.profile(form).release)
		var thrust := smoothstep(contact*.44,contact,phase)*(1.0-smoothstep(contact,.94,phase))
		distance-=float(definition.support_slide)*thrust
	return distance


static func orientation(form: String, phase: float, active: bool, yaw: float, action: Dictionary) -> Basis:
	var definition: Dictionary = WEAPONS[form]
	var pitches: Vector4 = definition.pitch
	if not active:
		return Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitches.x)
	var profile := Motion.profile(form)
	var contact := float(profile.release)
	var sector: bool = action.get("delivery",profile.delivery) in ["sweep","sector"]
	var arc := float(action.get("span",profile.span))*float(definition.get("visual_arc_scale",.45)) if sector else .08
	var start := Vector2(0,pitches.x)
	var windup := Vector2(-arc,pitches.y)
	var impact := Vector2(0,pitches.z)
	var follow := Vector2(arc,pitches.w)
	var ready_at := contact*.52
	var follow_at := contact+(1.0-contact)*.46
	var pose: Vector2
	if phase < ready_at:
		pose = start.lerp(windup,smoothstep(0,ready_at,phase))
	elif phase < contact:
		pose = windup.lerp(impact,smoothstep(ready_at,contact,phase))
	elif phase < follow_at:
		pose = impact.lerp(follow,smoothstep(contact,follow_at,phase))
	else:
		pose = follow.lerp(start,smoothstep(follow_at,1,phase))
	return Basis(Vector3.UP,yaw+pose.x)*Basis(Vector3.RIGHT,pose.y)


static func grip_target(form: String, phase: float, active: bool, yaw: float) -> Vector3:
	var definition: Dictionary = WEAPONS[form]
	var stance: Vector3 = definition.stance
	if active:
		var contact := float(Motion.profile(form).release)
		var windup := smoothstep(0,contact*.45,phase)*(1.0-smoothstep(contact*.45,contact,phase))
		var strike := smoothstep(contact*.44,contact,phase)*(1.0-smoothstep(contact,.94,phase))
		stance.z += float(definition.extension)*strike-.11*windup
		stance.y += .15*windup-.05*strike
	return Basis(Vector3.UP,yaw)*stance


## Cosmetic charge cue at the prepared Maul's calibrated strike face.
static func charge_glow(prop:Node3D,charging:bool,phase:float) -> void:
	var glow:=prop.get_node_or_null("ChargeGlow") as MeshInstance3D
	if glow==null and not charging:return
	if glow==null:
		glow=MeshInstance3D.new();glow.name="ChargeGlow"
		var orb:=SphereMesh.new();orb.radius=.095;orb.height=.19;orb.radial_segments=12;orb.rings=6;glow.mesh=orb
		var art:=StandardMaterial3D.new();art.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;art.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		art.albedo_color=Color(1.0,.65,.22,.5);glow.material_override=art
		glow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		prop.add_child(glow);glow.position=Vector3(.4093032,.7739382,-.0037864)
	glow.visible=charging
	if charging:glow.scale=Vector3.ONE*lerpf(.35,1.3,clampf(phase/float(Motion.charge_profile("hammer").hold_phase),0.0,1.0))
