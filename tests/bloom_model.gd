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
	var head:=central.get_node("BloomBody/BloomHead")
	check(head.get_node("OuterPetals").get_child_count()==13 and head.get_node("InnerPetals").get_child_count()==9 and not head.get_node("EnhancedPetals").visible,"large blossom layered silhouette")
	var g_head:=guardian.get_node("BloomBody/BloomHead")
	var second_head:=second.get_node("BloomBody/BloomHead")
	var p:MeshInstance3D=g_head.get_node("OuterPetals").get_child(0).get_child(0)
	var other:MeshInstance3D=second_head.get_node("OuterPetals").get_child(0).get_child(0)
	check(p.mesh==other.mesh and p.material_override==other.material_override,"guardian petals reuse bounded mesh/material resources")
	var old:float=p.rotation.x
	var core:MeshInstance3D=guardian.find_child("EnemyCore",true,false)
	var actor:Dictionary={"model":guardian,"kind":Rules.GUARDIAN_KIND,"phase":0.0,"bloom_phase":Rules.FINAL,"tint":core.material_override}
	Model.pose(actor,{"mode":"bloom_lane_extended","elapsed":1.8,"total":1.8,"target":Vector3.ZERO},Rules.anchor(0),Vector3.ZERO)
	check(p.rotation.x>old and g_head.rotation.length()>.30 and g_head.get_node("EnhancedPetals").visible and not second_head.get_node("EnhancedPetals").visible,"extended guardian opens and leans with final layer independently")
	Model.bud(second,0.0,false);var small:=second.scale.x;Model.bud(second,1.0,true)
	check(small<.2 and second.scale.x==1.0 and second_head.get_node("EnhancedPetals").visible,"same model rises and opens during enhanced bud regrowth")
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
	if not failed:print("PASS: Bloom procedural model, stable anchors, real cone geometry and compatible scalar presentation")
	quit(1 if failed else 0)
