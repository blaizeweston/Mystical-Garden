extends SceneTree
const Rules=preload("res://drowned_moves.gd")
const Field=preload("res://battlefield.gd")
const Common=preload("res://tests/support/orchard_case.gd")
const Model=preload("res://drowned_model.gd")
const Enemies=preload("res://enemy_catalog.gd")
const Basin=preload("res://drowned_basin_visuals.gd")
class TestStage:
	extends Node3D
	const WILD_OFFSET:=Vector3.ZERO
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
	Model.pose(model,{"mode":"drowned_whirlpool","elapsed":.5},0,0,Rules.WHIRLPOOL)
	var surface:MeshInstance3D=model.get_node("SurfaceLobe")
	var main:MeshInstance3D=model.get_node("MainCongregation")
	var skin:ShaderMaterial=main.material_override
	var frames:PackedInt32Array=main.mesh.get_meta("frames")
	var ripple:float=skin.get_shader_parameter("pose")
	check(main.visible and not surface.visible and surface.mesh==main.mesh and frames[floori(ripple)]>=310 and frames[ceili(ripple)]<=318,"same skin spirals through the middle of the vortex")
	Model.pose(model,{"mode":"drowned_crest","target":Vector3.LEFT,"elapsed":.9},0,0,Rules.FINAL)
	var reach:float=skin.get_shader_parameter("pose")
	check(main.visible and not surface.visible and model.basis.z.is_equal_approx(Vector3.LEFT) and frames[floori(reach)]>=452 and frames[ceili(reach)]<=454,"main body extends the baked curl toward the committed bank")
	Model.pose(model,{"mode":"drowned_settle","elapsed":0.0},0,0,Rules.FINAL)
	check(is_equal_approx(float(skin.get_shader_parameter("pose")),float(frames.find(459))),"first crest receipt plays the authored water contact")
	Model.pose(model,{"mode":"drowned_settle","elapsed":.25},0,0,Rules.FINAL)
	check(float(skin.get_shader_parameter("pose"))>frames.find(475),"the wave advances into recoil")
	Model.pose(model,{"mode":"drowned_undertow","elapsed":1.0},0,0,Rules.FINAL)
	check(main.scale.y<.80 and main.scale.x==1. and main.scale.z==1.,"undertow draws down the body without widening the bank footprint")
	Model.pose(model,{},0,0,Rules.FINAL)
	check(main.scale.is_equal_approx(Vector3.ONE),"body returns to resting height after undertow")
	var larva:=Model.make(true);var runner:=Model.make(true)
	Model.hatch(larva,.42)
	Model.pose(runner,{"mode":"pounce","remaining":.08},0,0,Rules.OPENING)
	var leg:ShaderMaterial=larva.get_meta("skin");var leap:ShaderMaterial=runner.get_meta("skin")
	check(leg!=leap and leg.get_shader_parameter("positions")==leap.get_shader_parameter("positions") and float(leg.get_shader_parameter("pose"))<float(leap.get_shader_parameter("pose")),"independent shore poses share the same atlas")
	var watched:WeakRef=weakref(leg)
	leg=null;larva.free();runner.free()
	check(watched.get_ref()==null,"discarding a brood actor releases its material")
	model.free()
	await shoreline(field)
	if not failed:print("PASS: drowned basin topology, real crossing closure, alternate route and continuous final bank")
	quit(1 if failed else 0)

func shoreline(field:RefCounted)->void:
	var stage:=TestStage.new()
	root.add_child(stage)
	var previous:Node3D
	for phase in [Rules.OPENING,Rules.FLOODED,Rules.WHIRLPOOL]:
		field.configure(1,4,12345,Rules.KIND,phase)
		var prepared:ArrayMesh
		if previous:
			check(previous.has_meta("next_planting"),"upcoming shoreline prepared on the live basin")
			if previous.has_meta("next_planting"):prepared=previous.get_meta("next_planting")
			stage.remove_child(previous)
			previous.queue_free()
		Basin.build(stage,stage,field)
		previous=stage.get_node("DrownedBasin")
		var active:ArrayMesh=previous.get_node("WaterGarden").mesh
		if prepared:check(active==prepared,"phase handoff reuses the prepared bank")
		var fresh:=Basin.WaterGarden.new()
		fresh.grow(field.generated.layout.crossings,phase)
		check(active.surface_get_arrays(0)==fresh.mesh.commit().surface_get_arrays(0),"prepared and directly restored planting agree in phase %d"%phase)
		for frame in 48:await process_frame
	stage.free()
	field.configure(1,4,12345,Rules.KIND,Rules.OPENING)
	stage=TestStage.new()
	root.add_child(stage)
	Basin.build(stage,stage,field)
	var watch:WeakRef=weakref(stage.get_node("DrownedBasin/WaterGarden").mesh)
	await process_frame
	stage.free()
	for frame in 3:await process_frame
	check(watch.get_ref()==null,"interrupting preparation releases the live planting")
