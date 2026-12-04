extends SceneTree
const Rules=preload("res://drowned_moves.gd")
const Field=preload("res://battlefield.gd")
const Common=preload("res://tests/support/orchard_case.gd")
const Model=preload("res://drowned_model.gd")
const Enemies=preload("res://enemy_catalog.gd")
var failed:=false
func _initialize()->void:call_deferred("run")
func check(ok:bool,detail:String)->void:
	if not ok:failed=true;printerr("FAIL: ",detail)
	else:print("PASS: ",detail)
func run()->void:
	if not Common.isolated("drowned_basin"):printerr("FAIL: disposable root required");quit(1);return
	var field:=Field.new()
	var south_a:=Vector3(-Rules.BANK_X,0,Rules.CROSSING_Z[0]);var south_b:=Vector3(Rules.BANK_X,0,Rules.CROSSING_Z[0])
	var north_a:=Vector3(-Rules.BANK_X,0,Rules.CROSSING_Z[1]);var north_b:=Vector3(Rules.BANK_X,0,Rules.CROSSING_Z[1])
	field.configure(1,4,12345,Rules.KIND,Rules.OPENING)
	check(field.connected() and field.generated.layout.crossings.size()==2 and field.generated.layout.water.size()==1,"opening basin is authored and both causeways are present")
	var far_shore:=Vector3(Rules.water_width(Rules.CROSSING_Z[0])+.5,0,Rules.CROSSING_Z[0])
	check(field.entry.distance_to(far_shore)<6.1 and not field.occupied(far_shore,.34),"far shore lies inside ordinary entry sight range")
	var safe_exit:=field.advance;var safe_return:=field.extraction
	check(field.dash(south_a,south_b).is_equal_approx(south_b) and field.dash(north_a,north_b).is_equal_approx(north_b),"actual walking and dodge can cross both decks")
	check(field.occupied(Vector3.ZERO,.34) and field.combat_sight(south_a,south_b),"water obstructs feet, not sight")
	field.configure(1,4,12345,Rules.KIND,Rules.FLOODED)
	check(field.connected() and field.generated.layout.crossings.size()==1 and field.dash(south_a,south_b).distance_to(south_b)>5.0,"surged causeway really becomes unavailable")
	check(field.dash(north_a,north_b).is_equal_approx(north_b),"alternate causeway remains open")
	var route:=field.navigation_graph.route(Field.planar(south_a),Field.planar(south_b));var cursor:=Field.planar(south_a)
	for point in route:
		check(field.navigation_graph.traversable(cursor,point),"alternate route segment is continuously walkable")
		cursor=point
	check(not route.is_empty() and cursor.is_equal_approx(Field.planar(south_b)) and route.size()>1,"navigation routes around flooded crossing")
	field.configure(1,4,12345,Rules.KIND,Rules.FINAL)
	check(field.connected() and field.generated.layout.crossings.is_empty() and field.occupied(Vector3.ZERO,.34),"final body occupies the collapsed lake")
	check(field.advance==safe_exit and field.extraction==safe_return and not field.occupied(safe_exit,.64) and not field.occupied(safe_return,.64),"interaction anchors remain on the same legal outer banks through collapse")
	for i in 24:
		var a:=Vector3(cos(TAU*i/24.0),0,sin(TAU*i/24.0))*8.5
		var b:=Vector3(cos(TAU*(i+1)/24.0),0,sin(TAU*(i+1)/24.0))*8.5
		check(not field.occupied(a,.64) and field.dash(a,b).is_equal_approx(b),"continuous inner bank remains reachable section %d"%i)
	for phase in [Rules.OPENING,Rules.FLOODED,Rules.WHIRLPOOL,Rules.FINAL]:
		field.configure(1,4,12345,Rules.KIND,phase)
		for slot in 8:check(field.can_spawn(Rules.hatch(slot,phase)),"actual shore emergence at %d/%d"%[phase,slot])
		check(field.connected() and Rules.valid_phase(Rules.KIND,phase),"bounded phase %d creates connected field"%phase)
		check(field.navigation_graph.certified.size()==field.generated.layout.trail_network.edges.size(),"all sparse links certified against continuous movement phase %d"%phase)
		var outside:=field.navigation_graph.route(Vector2(-15,0),Vector2(15,0))
		check(not outside.is_empty() and outside[-1].is_equal_approx(Vector2(15,0)),"outer banks attach to the certified route graph phase %d"%phase)
	check(not Rules.valid_phase(Rules.KIND,7) and Rules.valid_phase(Rules.KIND,0),"malformed new phase rejected while old phase remains valid")
	check(Enemies.drowned_presentation(Enemies.encode(21,0,0)|Enemies.DROWNED_PRESENTATION) and Enemies.drowned_presentation(Enemies.encode(24,0,0)|Enemies.DROWNED_PRESENTATION) and not Enemies.drowned_presentation(Enemies.encode(24,0,0)|Enemies.MATRIARCH_PRESENTATION) and not Enemies.drowned_presentation(Enemies.encode(24,0,0)|Enemies.BOTANICAL_PRESENTATION|Enemies.DROWNED_PRESENTATION),"prototype bits discriminate historical and collaborator bodies")
	var model:=Model.make();root.add_child(model)
	Model.pose(model,{"mode":"drowned_breach","elapsed":.8},0,0,Rules.OPENING)
	check(model.get_node("SurfaceLobe").visible and model.get_node("SurfaceLobe").scale.y<.5 and not model.get_node("MainCongregation").visible,"old lobe visually sinks ahead of next breach")
	Model.pose(model,{"mode":"drowned_crest","target":Vector3.LEFT,"elapsed":.9},0,0,Rules.FINAL)
	var stretch:Node3D=model.get_meta("stretch")
	check(model.get_node("MainCongregation").visible and not model.get_node("SurfaceLobe").visible and stretch.scale.z>1.2 and stretch.position.z>4.3,"main body and extended slam pose follow actual phase")
	model.free()
	if not failed:print("PASS: drowned basin topology, real crossing closure, alternate route and continuous final bank")
	quit(1 if failed else 0)
