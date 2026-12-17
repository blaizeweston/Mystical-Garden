extends SceneTree
const Model=preload("res://bloom_model.gd")
const Rules=preload("res://bloom_moves.gd")
const Enemies=preload("res://enemy_catalog.gd")
var failed:=false
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
	if not ok:failed=true;printerr("FAIL Bloom model: ",label)
	else:print("PASS ",label)
func run()->void:
	var central:=Model.make(false);var guardian:=Model.make(true);var second:=Model.make(true)
	root.add_child(central);root.add_child(guardian);root.add_child(second)
	var petals:MeshInstance3D=central.find_child("*_Corolla",true,false)
	var veil:MeshInstance3D=central.find_child("*_Moonveil",true,false)
	check(petals.get_blend_shape_count()==4 and petals.get_aabb().size.x>5.0 and veil.material_override.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA,"layered blossom retains translucent silk and motion")
	var p:MeshInstance3D=guardian.find_child("*_Corolla",true,false)
	var other:MeshInstance3D=second.find_child("*_Corolla",true,false)
	check(p.mesh==other.mesh and p.material_override.shader==other.material_override.shader and p.material_override!=other.material_override,"guardian geometry and shader shared, charge independent")
	var core:MeshInstance3D=guardian.find_child("EnemyCore",true,false)
	var actor:Dictionary={"model":guardian,"kind":Rules.GUARDIAN_KIND,"phase":0.0,"bloom_phase":Rules.FINAL,"tint":core.material_override}
	var charge:=Rules.LANE_WINDUP_MS*.001
	Model.pose(actor,{"mode":"bloom_lane_extended","elapsed":charge,"total":charge,"target":Vector3.ZERO},Rules.anchor(0),Vector3.ZERO)
	check(p.get_blend_shape_value(2)>.95 and core.get_blend_shape_value(2)>.95 and other.get_blend_shape_value(2)==0. and p.material_override.get_shader_parameter("restored")==1. and (guardian.basis*Vector3.LEFT).normalized().dot(-Rules.anchor(0).normalized())>.99,"restored guardian bends towards the center with its seed independently")
	Model.bud(second,0.0,false);var small:=second.scale.x
	check(other.get_blend_shape_value(4)>.99 and small<.2,"bud folded into bed")
	Model.bud(second,1.0,true)
	check(is_equal_approx(second.scale.x,guardian.scale.x) and other.get_blend_shape_value(4)==0. and other.material_override.get_shader_parameter("restored")==1.,"enhanced regrowth opens to combat scale")
	for slot in Rules.ANCHOR_COUNT:
		check(is_equal_approx(Rules.anchor(slot).length(),Rules.ANCHOR_RADIUS) and is_equal_approx(Rules.anchor(slot).dot(Rules.anchor((slot+3)%6)),-Rules.ANCHOR_RADIUS*Rules.ANCHOR_RADIUS),"anchor opposite geometry "+str(slot))
	var extended:=Rules.lane(0,"extended");var normal:=Rules.lane(0);var echo:=Rules.lane(0,"repeat_hit")
	var direction:=Rules.anchor(0).normalized();var side:=direction.cross(Vector3.UP);var point:=Rules.anchor(0)*Rules.EXTENDED_MEET+side*1.75
	check(Rules.contains_lane(extended,point) and not Rules.contains_lane(normal,point) and not Rules.contains_lane(echo,point),"extended inward reach produces a real larger threatened region")
	for i in 100:
		var at:=direction*(Rules.ANCHOR_RADIUS*i/100.0)+side*.5
		if Rules.contains_lane(echo,at):check(Rules.contains_lane(normal,at),"repeat is subset of ordinary lane at sample "+str(i))
	check(Enemies.bloom_presentation(Enemies.encode(23,0,0)|Enemies.BLOOM_PRESENTATION) and Enemies.bloom_presentation(Enemies.encode(1,0,0)|Enemies.BLOOM_PRESENTATION) and not Enemies.bloom_presentation(Enemies.encode(1,0,0)|Enemies.BLOOM_PRESENTATION|Enemies.BOTANICAL_PRESENTATION) and not Enemies.bloom_presentation(Enemies.encode(20,0,0)|Enemies.ORCHARD_PRESENTATION),"presentation flag distinguishes ordinary botanical, legacy and Orchard identities")
	central.free();guardian.free();second.free()
	if not failed:print("PASS: Bloom authored model, stable anchors, real cone geometry and compatible scalar presentation")
	quit(1 if failed else 0)
