extends SceneTree
## The authored source is a rigged motion prototype with independent tree pivots.
const Model=preload("res://orchard_model.gd")
const Rules=preload("res://orchard_moves.gd")
var failed:=false

func check(ok:bool,message:String)->void:
	if not ok:failed=true;printerr("FAIL Orchard model: ",message)

func _initialize()->void:call_deferred("run")

func run()->void:
	var carrier:=Node3D.new();root.add_child(carrier)
	var model:Node3D=Model.make();carrier.add_child(model)
	var skeleton:=model.find_children("*","Skeleton3D",true,false)
	check(skeleton.size()==1,"one root skeleton")
	if skeleton.size()==1:
		var rig:Skeleton3D=skeleton[0]
		check(rig.get_bone_count()==18,"six three-joint root chains")
	var bounds:=AABB()
	var has_bounds:=false
	for node in model.find_children("*","Node3D",true,false):
		if node is MeshInstance3D:
			var box: AABB=node.global_transform*node.get_aabb()
			bounds=box if not has_bounds else bounds.merge(box);has_bounds=true
	print("RUNTIME AABB ",bounds)
	check(bounds.size.distance_to(Vector3(9.45445,6.84520,6.88387))<.02,"prototype dimensions retained without collision scaling")
	var actor:Dictionary={"model":model,"orchard_phase":0,"phase":0.0}
	var origin:=Vector3.ZERO;var target:=Vector3.BACK*Rules.DRAG_STEP
	var drag:Dictionary={"mode":"orchard_drag","origin":origin,"target":target,"total":2.65,"elapsed":2.65*.4}
	Model.pose(actor,drag,origin,Vector3.ZERO,.016)
	var state:Dictionary=actor.orchard_rig
	check(state.trees.size()==4 and state.roots.size()==6 and state.planted.size()==6,"four separate trunk pivots, six planted roots")
	var anchors:Dictionary=state.planted.duplicate()
	var rig:Skeleton3D=state.skeleton
	for progress in [.48,.60,.76]:
		carrier.position=origin.lerp(target,smoothstep(.40,.79,progress))
		drag.elapsed=2.65*progress
		Model.pose(actor,drag,carrier.position,Vector3.ZERO,.016)
		for chain in state.roots:
			var endpoint:=rig.to_global(rig.get_bone_global_pose(chain.ids[2]).origin)
			check(endpoint.distance_to(anchors[chain.name])<.015,"world-space contact stays planted through heave: "+chain.name)
	carrier.position=Vector3.ZERO
	var sweep:Dictionary={"mode":"root_sweep","target":Vector3.BACK*3.0,"total":2.05,"elapsed":1.90}
	Model.pose(actor,sweep,Vector3.ZERO,Vector3.ZERO,.016)
	var normal:=float(actor.orchard_sweep_lean)
	for tree in state.trees:check(not tree.node.transform.is_equal_approx(tree.rest),"entire trunk/canopy swings at native pivot")
	actor.orchard_phase=Rules.CAGED_PHASE
	Model.pose(actor,sweep,Vector3.ZERO,Vector3.ZERO,.016)
	check(float(actor.orchard_sweep_lean)<normal,"anchored tree sweep is shorter")
	var slam:Dictionary={"mode":"orchard_slam","target":Vector3.BACK*3.0,"total":1.95,"elapsed":.9}
	Model.pose(actor,slam,Vector3.ZERO,Vector3.ZERO,.016)
	var root_entry:Dictionary=state.roots[2]
	check(rig.to_global(rig.get_bone_global_pose(root_entry.ids[2]).origin).y>1.0,"slam visibly lifts actual root joint")
	carrier.queue_free();await process_frame
	if not failed:print("PASS: Orchard prototype dimensions, six independent root chains and fixed world-space contacts, four trunk pivots and shorter anchored sweep")
	quit(1 if failed else 0)
