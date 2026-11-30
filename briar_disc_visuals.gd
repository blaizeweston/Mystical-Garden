extends RefCounted
## A single, two-triangle visual follows the authoritative away-point in the
## compact world projection. It cannot deal damage or decide the catch.
const Models=preload("res://plant_weapon_models.gd")

static func attach(prop:Node3D)->void:
	var visual:Node3D=Models.DISC_SPRITE.instantiate();visual.name="AwayDisc"
	prop.add_child(visual);visual.top_level=true;visual.hide()
	for mesh in visual.find_children("*","MeshInstance3D",true,false):mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func project(prop:Node3D,at:Vector3,away:bool,delta:float)->void:
	var held:Node3D=prop.get_node_or_null("BriarDiscModel")
	var visual:Node3D=prop.get_node_or_null("AwayDisc")
	if held==null or visual==null:return
	prop.show();held.visible=not away
	if not away or not at.is_finite():visual.hide();visual.set_meta("away",false);return
	var prior:Vector3=visual.global_position
	var center:=at+Vector3.UP*1.05
	if not visual.get_meta("away",false) or prior.distance_to(center)>2.0:prior=center
	visual.global_position=prior.lerp(center,1.0-exp(-40.0*maxf(0.001,delta)))
	var spin:=fposmod(float(visual.get_meta("spin",0.0))+delta*TAU*3.0,TAU)
	visual.global_basis=Basis(Vector3.UP,spin)*Basis(Vector3.RIGHT,-PI*.5)
	visual.set_meta("spin",spin);visual.set_meta("away",true);visual.show()

static func apply_sight(prop:Node3D,observer:Vector3,radius:float)->void:
	var visual:Node3D=prop.get_node_or_null("AwayDisc")
	if visual!=null:visual.visible=bool(visual.get_meta("away",false)) and Vector2(visual.global_position.x-observer.x,visual.global_position.z-observer.z).length()<=radius
