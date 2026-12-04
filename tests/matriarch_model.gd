extends SceneTree
const Rules=preload("res://matriarch_moves.gd")
const Models=preload("res://matriarch_model.gd")
const Art=preload("res://matriarch_arena_visuals.gd")
const Field=preload("res://battlefield.gd")
const Enemies=preload("res://enemy_catalog.gd")
const Common=preload("res://tests/support/orchard_case.gd")
var failed:=false
func _initialize()->void:call_deferred("run")
func check(ok:bool,detail:String)->void:
	if not ok:failed=true;printerr("FAIL nursery model: ",detail)
func run()->void:
	if not Common.isolated("matriarch_model"):quit(1);return
	var model:=Models.make();root.add_child(model)
	var tendrils:Array=model.get_meta("tendrils");var arms:Array=model.get_meta("arms")
	var rest:Vector3=tendrils[0].rotation
	Models.pose(model,{"mode":"matriarch_scream","elapsed":1.0},0,0,Rules.MIDDLE)
	check(tendrils.size()==10 and arms.size()==2 and tendrils[0].rotation.distance_to(rest)>.7,"independent pale limbs and hair rising during scream")
	check(model.get_meta("cracks").filter(func(item):return item.visible).size()==5,"middle cracks are visibly progressive")
	Models.pose(model,{"mode":"matriarch_braced","elapsed":0.0},0,0,Rules.FINAL)
	check(model.get_meta("cracks").filter(func(item):return item.visible).size()==8 and Vector3(arms[1].fore.position).length()>3.0 and Vector3(arms[0].palm.position).y<.40,"one planted hand, extended rake and final fissures")
	var sapling:=Models.make(true);root.add_child(sapling);Models.bud(sapling,.5)
	check(sapling.scale.x>0.1 and sapling.scale.x<1.0,"sapling rises from actual bed point")
	for mask in 16:
		if Rules.count_bits(mask)>2:continue
		var field:=Field.new();field.configure(1,4,12345,Rules.KIND,Rules.view_word(Rules.FINAL,mask))
		check(field.connected() and field.matriarch_mask==mask and field.boss_phase==Rules.FINAL and field.barriers==Rules.ribs(mask),"connected deterministic mask %d"%mask)
		for slot in Rules.BED_COUNT:
			check(field.can_spawn(Rules.hatch(slot,1)) and field.can_spawn(Rules.hatch(slot,-1)),"both bed sites attached to live routes")
		for slot in Rules.RIB_COUNT:
			if not mask&(1<<slot):continue
			for row in Rules.rows(slot):
				var p:=Field.world(row.get_center());var direction:=Rules.transverse(slot)
				var a:=p-direction*1.1;var b:=p+direction*1.1
				check(field.occupied(p,.34) and not field.clear_line(a,b,.34) and field.combat_sight(a,b) and field.nursery_stride(a,b,3.0).is_equal_approx(b),"row blocks feet, not sight or Matriarch")
			var at:=Rules.rib_center(slot);var axis:=Rules.transverse(slot)
			check(field.clear_line(at-axis*3.1,at+axis*3.1,.64),"marked central gap is wide enough for brood and players")
	check(not Rules.valid_word(Rules.KIND,Rules.view_word(Rules.FINAL,7)) and not Rules.valid_word(Rules.KIND,6),"invalid or too many mask bits rejected")
	check(Enemies.matriarch_presentation(Enemies.encode(22,0,0)|Enemies.MATRIARCH_PRESENTATION) and Enemies.matriarch_presentation(Enemies.encode(24,0,0)|Enemies.MATRIARCH_PRESENTATION) and not Enemies.matriarch_presentation(Enemies.encode(24,0,0)|Enemies.MATRIARCH_PRESENTATION|Enemies.BOTANICAL_PRESENTATION),"presentation bit distinguishes old and marked bodies")
	var ribs:=Art.row_group(0);root.add_child(ribs);check(ribs.get_child_count()==4,"two split raised rows match actual geometry")
	ribs.free();sapling.free();model.free()
	if not failed:print("PASS: all eleven nursery mask combinations, joint poses, bed access, collision and stride")
	quit(1 if failed else 0)
