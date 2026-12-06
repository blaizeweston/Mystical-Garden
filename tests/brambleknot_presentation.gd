extends SceneTree
const Art=preload("res://brambleknot_presentation.gd")
const Exhibit=preload("res://developer_arena/brambleknot_exhibit.gd")
const Models=preload("res://enemy_redesign_prototype_models.gd")
var failed:=false
func _initialize()->void:call_deferred("run")
func check(ok:bool,message:String)->void:
	if not ok:failed=true;printerr("FAIL Brambleknot art: ",message)

func bounds(art:Node3D)->AABB:
	var mesh:ArrayMesh=art.body.mesh
	var verts:PackedVector3Array=mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var morphs:Array=mesh.surface_get_blend_shape_arrays(0)
	var box:=AABB()
	for index in verts.size():
		var p:=verts[index]
		for i in 4:
			if art.weights[i]==0.:continue
			var value:Vector3=morphs[art.indices[i]][Mesh.ARRAY_VERTEX][index]
			if mesh.get_blend_shape_mode()==Mesh.BLEND_SHAPE_MODE_NORMALIZED:value-=verts[index]
			p+=value*art.weights[i]
		p=art.orientation*p+Vector3.UP*art.grounded_height
		box=box.expand(p) if index>0 else AABB(p,Vector3.ZERO)
	return box

func run()->void:
	check(OS.get_user_data_dir().replace("\\","/").contains("/.godot/vd/"),"disposable root")
	var model:=Models.make_model("rootbound");root.add_child(model)
	var art:Node3D=model.get_node("BrambleknotPresentation")
	if not art.loaded:check(false,"art loaded");quit(1);return
	var mesh:ArrayMesh=art.body.mesh
	var index:PackedInt32Array=mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	var tris:float=float(index.size())/3.
	print("IMPORTED triangles=",tris," vertices=",mesh.surface_get_array_len(0)," morphs=",mesh.get_blend_shape_count()," mode=",mesh.get_blend_shape_mode())
	check(tris>=7900. and tris<=8100. and mesh.get_surface_count()==1 and mesh.get_blend_shape_count()==4,"optimized shared mesh, one textured surface, four compatible morphs")
	check(model.find_children("*","MeshInstance3D",true,false).size()==1 and art.surface.albedo_texture!=null and art.surface.normal_texture!=null,"original material textures and only one moving mesh")
	var neutral:=bounds(art)
	print("ROLL BOUNDS ",neutral)
	check(neutral.size.y>.90 and neutral.size.x>.80 and absf(neutral.position.y)<.015,"rolled scale and ground fit")
	for turn in range(0,360,13):
		art.sample("roll",Vector4.ZERO,Quaternion(Vector3(1,0,1).normalized(),deg_to_rad(turn)))
		check(absf(bounds(art).position.y)<.025,"actual rotated mesh support remains on floor")
	art.sample("load",Vector4(1,0,0,0),Quaternion.IDENTITY)
	check(bounds(art).size.y<neutral.size.y*.83,"wind-up visibly tightens")
	art.sample("brake",Vector4(0,1,0,0),Quaternion.IDENTITY)
	check(bounds(art).size.x>neutral.size.x*1.07,"hook brake splays whole body")
	art.sample("mat",Vector4(0,0,1,0),Quaternion.IDENTITY)
	var flat:=bounds(art)
	print("MAT BOUNDS ",flat)
	check(flat.size.x>2.0 and flat.size.z>1.18 and flat.size.y<.27 and absf(flat.position.y)<.015,"spread follows shallow guide proportions on the same vertices")
	art.sample("bow",Vector4(0,0,0,1),Quaternion.IDENTITY)
	check(bounds(art).size.y>flat.size.y,"mat bows as tension builds")
	var second:=Models.make_model("rootbound");root.add_child(second)
	var other:Node3D=second.get_node("BrambleknotPresentation")
	check(other.body.mesh==mesh and other.surface!=art.surface and other.weights==Vector4.ZERO,"both forms share mesh/texture but independent material and morph state")
	var exhibit:=Exhibit.new();root.add_child(exhibit)
	exhibit.seek("mat",.72);var reference:Vector4=exhibit.rig.weights
	exhibit.seek("mat",Exhibit.MAT_LAUNCH)
	var takeoff:=bounds(exhibit.rig)
	check(exhibit.rig.weights.x>.85 and exhibit.rig.weights.z==0. and takeoff.size.x<1.1 and takeoff.size.y>.65,"net launches from a compact upright knot, not a flat mat")
	exhibit.seek("mat",Exhibit.MAT_LAUNCH+Exhibit.MAT_FLIGHT*.10)
	check(exhibit.rig.mode=="mat_launch" and exhibit.rig.position.y>exhibit.rig.grounded_height and bounds(exhibit.rig).size.x<1.1,"early ascent remains compact and off the ground")
	exhibit.seek("mat",Exhibit.MAT_LAUNCH+Exhibit.MAT_FLIGHT*.53)
	var opening:=bounds(exhibit.rig)
	var opening_weights:Vector4=exhibit.rig.weights
	check(exhibit.rig.mode=="mat_launch" and exhibit.rig.position.y>exhibit.rig.grounded_height+.6 and opening.size.x>takeoff.size.x+.5 and opening_weights.w>.5,"major cane courses unfold at the airborne apex")
	exhibit.seek("mat",Exhibit.MAT_LAUNCH+Exhibit.MAT_FLIGHT*.92)
	check(exhibit.rig.weights.z>.98 and bounds(exhibit.rig).size.x>2.0 and exhibit.rig.position.y>exhibit.rig.grounded_height,"full net opens just before landing")
	exhibit.seek("mat",.72)
	check(exhibit.rig.weights==reference,"backward seek restores identical morphs")
	exhibit.seek("mat",Exhibit.MAT_LAUNCH+Exhibit.MAT_FLIGHT*.53)
	check(exhibit.rig.weights==opening_weights and bounds(exhibit.rig).is_equal_approx(opening),"airborne warp rewinds to the same weighted shape")
	exhibit.seek("mat",Exhibit.MAT_LAND+.05)
	check(exhibit.rig.mode=="mat_land" and exhibit.rig.weights.z==1. and is_equal_approx(exhibit.rig.position.y,exhibit.rig.grounded_height),"land broad with actual mesh support")
	exhibit.seek("mat",3.6)
	check(exhibit.rig.weights==Vector4.ZERO,"entire mesh returns to knot")
	exhibit.free();second.free();model.free()
	if not failed:print("PASS: optimized shared UV mesh, ground support, continuous compatible roll/mat and isolated same-frame playback")
	quit(1 if failed else 0)
