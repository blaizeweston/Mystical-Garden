extends SceneTree
const Art=preload("res://thornweft_presentation.gd")
const Ground=preload("res://thornweft_runner_visual.gd")
const Path=preload("res://mob_sim/abilities/runner_path.gd")
const Paths=preload("res://enemy_runner_paths.gd")
var failed:=false

func _initialize()->void:call_deferred("run")
func check(ok:bool,msg:String)->void:
	if not ok:
		failed=true;printerr("FAIL: ",msg)

func run()->void:
	var app:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	var user:=ProjectSettings.globalize_path("user://").replace("\\","/").simplify_path()
	check(not app.is_empty() and user.to_lower().begins_with(app.to_lower()+"/") and OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")=="thornweft_presentation","disposable validation root")
	if failed:quit(1);return
	var art:=Art.new();root.add_child(art)
	var ground:=Ground.new();root.add_child(ground)
	check(art.loaded and art.indices.size()==6 and art.body.mesh.get_faces().size()/3==13542,"all six local morphs on the source triangles")
	var shape:PackedVector3Array=art.body.mesh.surface_get_blend_shape_arrays(0)[art.indices[2]][Mesh.ARRAY_VERTEX]
	var tip:=Vector3(0.,0.,Art.CENTRAL_TIP)
	var nearest:=INF
	for v in shape:nearest=minf(nearest,v.distance_to(tip))
	check(nearest<.015,"authored released central tip matches the ground join calibration")
	art.pose_event({"runner_phase":0,"runner_progress":.85},Vector3.ZERO,.016)
	check(art.weights[0]>.9 and art.weights[1]>.9,"mantle lifts and gathers before release")
	for pattern in 3:
		var route:=Path.points(Vector2.ZERO,Vector2(0,3.7),pattern,3.7,false)
		var full:=Path.length(route)
		var event:={"runner_points":Paths.transport(route),"runner_length":full,"runner_phase":0,"width":.56,"runner_progress":.8}
		for size in [.73,1.,1.45]:
			var target:=Art.path_heading(event,size)*Art.CENTRAL_TIP*float(size)
			check(Path.contact(route,0.,full,Vector2(target.x,target.z),.003,func(_a,_b):return true).is_finite(),"actual scaled central tip meets the captured centerline")
		check(not ground.sample(event,Vector3.ZERO,8.) and ground.geometry.get_surface_count()==0,"warning has no early growth")
		event.runner_phase=1;event.runner_progress=.46;event.runner_length=full*.46
		art.pose_event(event,Vector3.ZERO,.016)
		check(art.weights[2]>.99 and art.weights[1]<.01,"released center tip uncoils")
		check(ground.sample(event,Vector3.ZERO,8.) and ground.last_front.is_equal_approx(Path.slice(route,0.,event.runner_length)[-1]),"tip exactly follows sampled front")
		var vertices:PackedVector3Array=ground.geometry.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		check(vertices.size()<3000 and vertices.size()>0,"bounded single surface")
		for v in vertices:
			check(Path.contact(route,0.,event.runner_length,Vector2(v.x,v.z),.56,func(_a,_b):return true).is_finite(),"decorative geometry inside actual moving capsule")
		event.runner_phase=2;event.runner_length=full
		check(ground.sample(event,Vector3.ZERO,1.3),"settled partial visibility")
		for v in ground.geometry.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			check(Vector2(v.x,v.z).length()<=1.301,"no decorative vertex outside current sight")
		check(not ground.sample(event,Vector3(100,0,100),1.3) and ground.geometry.get_surface_count()==0,"hidden geometry clears safely")
		event.runner_phase=3;event.runner_progress=.55;event.runner_length=full*.45
		art.pose_event(event,Vector3.ZERO,.016)
		check(art.weights[3]>.5 and art.weights[2]<.5 and ground.sample(event,Vector3.ZERO,8.),"harmless retract curls and shrinks")
		event.runner_phase=4;event.runner_length=0.
		check(not ground.sample(event,Vector3.ZERO,8.) and ground.geometry.get_surface_count()==0,"complete cleanup")
	var mesh:=ground.geometry
	for i in 120:
		var route:=Path.points(Vector2.ZERO,Vector2(0,3.7),i%3,3.7,false)
		ground.sample({"runner_points":Paths.transport(route),"runner_length":Path.length(route),"runner_phase":2,"width":.56},Vector3.ZERO,8.)
	check(ground.geometry==mesh and ground.get_child_count()==1 and ground.geometry.get_surface_count()==1,"repeated playback reuses bounded resources")
	art.free();ground.free()
	if not failed:print("PASS: Thornweft authored connected morphs, exact three paths, sight, retraction and bounded replay")
	quit(1 if failed else 0)
