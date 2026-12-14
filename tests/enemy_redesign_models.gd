extends SceneTree
## Prototype model/identity fixture: exercises per-actor transforms and the
## approved ordinary catalog selection, not each kit's combat execution.
const Models = preload("res://enemy_redesign_prototype_models.gd")
const Catalog = preload("res://enemy_catalog.gd")
const DISPLAY_NAMES := {
	"rootbound": "Brambleknot", "nightbloom": "Nightbloom", "orchid": "Blightbell",
	"bellcap": "Pollenveil", "gallhorn": "Mouldmass", "thornmaw": "Wickerthorn",
	"willow": "Mantlefern", "colossus": "Rootwrought Colossus", "wasp": "Huskwhorl",
	"broodmother": "Sporemidden", "hollowback": "Coilpod", "lantern_lure": "Lanternmaw",
	"seamroot": "Seamroot", "spore_widow": "Thornweft", "pallbearer": "Gravegraft",
	"graft_thief": "Hookthief", "ashen_hart": "Cinderbole", "glasscap": "Wiltshade",
	"root_choir": "Chorusreed"
}
const SPECIAL_PREVIEW := {"colossus": "slam", "lantern_lure": "bite", "seamroot": "lash",
	"graft_thief": "grab", "ashen_hart": "threshold_blast"}
var failed := false


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL enemy redesign models: ", message)


func snapshot(model: Node3D) -> Dictionary:
	var result := {}
	for child in model.find_children("*", "Node3D", true, false):
		var part := child as Node3D
		if str(model.get_path_to(part)).contains("NightbloomMagic"):continue
		result[str(model.get_path_to(part))] = [part.transform, part.visible]
		if part.name in ["FrondScreen","IvoryRift","RootBundle"]:
			result[str(part.name)+"_morphs"]=range(part.body.get_blend_shape_count()).map(func(i):return part.body.get_blend_shape_value(i))
		if part.name=="ThornweftPresentation":result["thornweft_morphs"]=part.weights.duplicate()
		if model.get_meta("prototype_enemy_id","") in ["thornmaw","ashen_hart","colossus","root_choir","broodmother"] and part is Skeleton3D:
			var poses:Array[Transform3D]=[]
			for index in part.get_bone_count():poses.append(part.get_bone_pose(index))
			result["wicker_bones"]=poses
	return result


func run() -> void:
	var appdata := OS.get_environment("APPDATA").replace("\\", "/").simplify_path()
	var user_dir := ProjectSettings.globalize_path("user://").replace("\\", "/").simplify_path()
	var fixture := OS.get_environment("MYSTICAL_ENEMY_PROTOTYPE_FIXTURE_ROOT").replace("\\", "/").simplify_path()
	var validation := OS.get_environment("MYSTICAL_VALIDATION_RESULT").replace("\\", "/")
	check(not appdata.is_empty() and user_dir.to_lower().begins_with(appdata.to_lower() + "/")
		and (fixture == appdata or "/validation/runs/" in validation), "disposable application-data root verified")
	if failed:
		quit(1)
		return
	_check_imported_body_lifetime()
	var expected: Array = []
	for definition in Catalog.all():
		if not bool(definition.get("boss", false)) and definition.id != "root_shepherd":
			expected.append(definition.id)
		else:
			check(not Models.supports(definition.id), "%s keeps legacy presentation" % definition.id)
	var actual: Array = Models.ROSTER_IDS.duplicate()
	expected.sort()
	actual.sort()
	check(actual.size() == 19 and actual == expected, "all and only authorized regular stable catalog IDs")
	var selection := {}
	var composition := preload("res://wilds_composition.gd")
	var elite := preload("res://elite_enemy.gd")
	var reserved := 10
	check(Catalog.get_kind(reserved).id=="root_shepherd" and preload("res://weapon_parts.gd").index_of("monster:root_shepherd")==41,
		"reserved identity and historical trophy component remain in their published slots")
	for biome in 3:
		var eligible := composition.eligible(biome,60)
		check(not eligible.has(reserved) and not elite.pool(biome,60).has(reserved),"ordinary scout/elite selectors omit reserved identity")
		for kind in eligible: selection[Catalog.get_kind(kind).id]=true
		for stamp in 80:
			for slot in 3:
				check(Catalog.choose(biome,60,slot,stamp)!=reserved,"boss-escort and fallback selector omits reserved identity")
	var selected_ids:=selection.keys()
	selected_ids.sort()
	check(selected_ids==expected,"ordinary eligible pools cover exactly the nineteen approved identities across biomes")
	for id in Models.ROSTER_IDS:
		var actor := Models.make_model(id)
		check(actor != null, "%s has a valid stand-in" % id)
		if actor == null:
			continue
		root.add_child(actor)
		check(actor.get_meta("prototype_enemy_id") == id, "%s preserves catalog identity" % id)
		check(actor.find_child("NightbloomBody" if id=="nightbloom" else "MouldmassBody" if id=="gallhorn" else "BrambleBody" if id=="rootbound" else "WickerthornBody" if id=="thornmaw" else "HuskwhorlSeed" if id=="wasp" else "CinderboleBody" if id=="ashen_hart" else "ThornweftBody" if id=="spore_widow" else "Veil" if id=="orchid" else "SeamrootBody" if id=="seamroot" else "CoilpodBody" if id=="hollowback" else "MantlefernBody" if id=="willow" else "HuskBody" if id=="broodmother" else "CantorBody" if id=="root_choir" else "WindfallBody" if id=="colossus" else "Rootstock" if id=="glasscap" else "SeedCase" if id=="graft_thief" else "FungalLobes" if id=="pallbearer" else "Rootstock" if id=="lantern_lure" else "Corolla" if id=="bellcap" else "EnemyCore", true, false) != null, "%s retains the appropriate body model convention" % id)
		var mesh_count := actor.find_children("*", "MeshInstance3D", true, false).size()
		check(mesh_count > 0, "%s has visible geometry" % id)
		check(actor.find_children("*", "CollisionObject3D", true, false).is_empty(),
			"%s has no prototype gameplay collision" % id)
		Models.pose(actor, 0.0, 0.0, 0.0, false)
		var rest := snapshot(actor)
		Models.pose(actor, 1.0, 0.0, 1.5, false, 0)
		check(snapshot(actor) != rest, "%s has visible anticipation articulation" % id)
		match id:
			"broodmother":
				var rig: Node3D = actor.get_node("Husk")
				var mesh: ArrayMesh = rig.body.mesh
				check(mesh_count==1 and mesh.get_surface_count()==1 and mesh.surface_get_array_index_len(0)<=42000 and rig.skeleton.get_bone_count()==66,"Husk single surface, moving feet and husk folds")
				var crown: int = rig.skeleton.find_bone("Brood")
				var swelling: Transform3D = rig.skeleton.get_bone_global_pose(crown)
				rig.walk(.2)
				check(not swelling.is_equal_approx(rig.skeleton.get_bone_global_pose(crown)),"crown separates walk and hatch")
				var child := Models.make_model("stalkling")
				root.add_child(child)
				var runner: Node3D = child.get_node("Husk")
				var sprout: ArrayMesh = runner.body.mesh
				check(runner.runner and runner.skeleton.get_bone_count()==21 and sprout.get_surface_count()==1 and sprout.surface_get_array_index_len(0)<=7350 and child.find_children("*","CollisionObject3D",true,false).is_empty(),"independent single surface Stalkling without collision")
				var head: int = runner.skeleton.find_bone("Hood")
				var upright: Transform3D = runner.skeleton.get_bone_global_pose(head)
				Models.pose(child,1.,0.,0.,false)
				check(not upright.is_equal_approx(runner.skeleton.get_bone_global_pose(head)),"Stalkling coils")
				Models.pose(child,0.,0.,0.,false)
				check(upright.is_equal_approx(runner.skeleton.get_bone_global_pose(head)),"Stalkling returns to rest")
				child.free()
			"root_choir":
				var rig: Node3D = actor.get_node("Cantor")
				var mesh: ArrayMesh = rig.body.mesh
				check(mesh_count==1 and mesh.get_surface_count()==1 and mesh.surface_get_array_index_len(0)<=31500 and rig.skeleton.get_bone_count()==47,"single Cantor surface and three lip drivers")
				rig.walk(.2)
				for call in 5:
					rig.sample(rig.CALL[call],call,true)
					for voice in 3:
						if call!=4 and rig.VOICE[call]!=voice:continue
						var aim:Vector3=rig.skeleton.get_bone_global_pose(rig.heads[voice]).basis.y.rotated(Vector3.UP,-rig.STRIDE_YAW)
						check(absf(aim.x)<.001 and aim.z>.95,"singing throat faces the committed sector on release")
				for beat in [1,2,3]:
					rig.live({"mode":"choir_chain","pulse":beat,"remaining":.18},true,false,Vector3.ZERO,1000,false)
					var light:Vector3=rig.skin.get_shader_parameter("breath")
					for voice in 3:
						var active:bool=voice==beat%3
						check((rig.skeleton.get_bone_pose_scale(rig.lips[voice]).x<.84)==active and (light[voice]>.2)==active,"only the locked voice gathers")
				rig.live({"mode":"choir_charged","remaining":.21},true,false,Vector3.ZERO,2000,false)
				for lip in rig.lips:
					check(rig.skeleton.get_bone_pose_scale(lip).x<.70,"all voices gather for charged chorus")
				rig.live({},false,true,Vector3.ZERO,2210,false)
				rig.live({},false,true,Vector3.ZERO,2252,false)
				check(rig.skeleton.get_bone_pose_scale(rig.lips[0]).x>1.,"release opens the bell")
				rig.live({},false,false,Vector3.ZERO,2800,false)
				check(rig.note==-1 and rig.skin.get_shader_parameter("breath")==Vector3.ZERO,"clear spent chorus")
			"colossus":
				var rig: Node3D = actor.get_node("Windfall")
				var mesh: ArrayMesh = rig.body.mesh
				check(mesh_count==1 and mesh.get_surface_count()==1 and mesh.surface_get_array_index_len(0)<=34500 and rig.skeleton.get_bone_count()==14, "one shared Windfall skin and fourteen joints")
				rig.walk(.2)
				check(rig.skeleton.get_bone_global_pose(rig.skeleton.find_bone("Foot.East")).origin.y>.39, "the root foot lifts during the first stride")
				rig.windup(false,.8)
				var timber: int = rig.skeleton.find_bone("Timber")
				var back: Vector3 = rig.skeleton.get_bone_global_pose(timber).origin
				rig.recovery(false,.32)
				check(back.x < -1.4 and rig.skeleton.get_bone_global_pose(timber).origin.x>.8, "timber sweeps the front then follows through")
				rig.live({"mode":"slam","remaining":.3},true,false,Vector3.ZERO,0,false)
				rig.live({},false,false,Vector3.ZERO,10,false)
				check(rig.released<0 and rig.attack.is_empty() and rig.skeleton.get_bone_global_pose(rig.stone).origin.y>2., "interruption cancels stone contact")
			"glasscap":
				var rig:Node3D=actor.get_node("TwistedTree")
				var count:=0
				for part in [rig.fans,rig.lily,rig.get_node("Rootstock")]:
					count+=part.mesh.surface_get_array_index_len(0)/3
				check(count<=8200 and mesh_count==4 and rig.fans.get_blend_shape_count()==6 and rig.lily.get_blend_shape_count()==6,"Widow's Fan uses bounded paired morphs")
				check(rig.lily.visible and rig.charge.visible and rig.fans.get_blend_shape_value(2)>.99,"open fan carries a single ivory lily")
				rig.live({"mode":"wilt_link","remaining":.1},true,false,false,1000,false)
				check(rig.pending=="wilt_link" and rig.charge.visible,"link windup")
				rig.live({},false,true,false,1100,false)
				check(not rig.charge.visible and rig.released==1100,"only the folding pose remains after the cast")
				rig.live({},false,false,true,1116,false)
				check(not rig.lily.visible and rig.released<0 and rig.skin.get_shader_parameter("echo")==1.,"copy hides the bloom and clears cast state")
				rig.live({"mode":"wilt_manifest","remaining":.2},true,false,false,1200,false)
				rig.live({},false,false,false,1216,false)
				check(rig.lily.visible and not rig.charge.visible and rig.pending=="" and is_zero_approx(rig.skin.get_shader_parameter("charge")),"a cancelled spell clears the flare")
			"graft_thief":
				var rig:Node3D=actor.get_node("LowBody")
				check(mesh_count==4 and rig.hooks.get_blend_shape_count()==13 and rig.roots.get_blend_shape_count()==22,"Devil’s Purse has separate hooks, walking roots, hull and cargo")
				var resin:MeshInstance3D=rig.socket.get_node("Resin")
				var extent:=resin.mesh.get_aabb().size
				check(minf(extent.x,minf(extent.y,extent.z))>.2,"the carried resin retains a full silhouette on all axes")
				var grab:={"mode":"trophy_grab","target":Vector3(1.1,0,0),"remaining":.01}
				rig.live(grab,true,false,false,Vector3.ZERO,Vector3.ZERO,1.,100,false)
				check(not rig.socket.visible and rig.hooks.get_blend_shape_value(1)>.9 and is_equal_approx(actor.rotation.y,PI/2),"committed grab aims and extends with no visible cargo")
				rig.live({},false,true,false,Vector3.ZERO,Vector3.ZERO,1.,120,false)
				check(not rig.socket.visible and rig.hooks.get_blend_shape_value(1)>.9,"a contested grab withdraws with empty hooks")
				rig.live(grab,true,false,false,Vector3.ZERO,Vector3.ZERO,1.,200,false)
				rig.live({},false,false,true,Vector3.ZERO,Vector3.ZERO,1.,220,false)
				check(rig.socket.visible and rig.socket.position.z>.75,"confirmed pickup begins in the hooks")
				rig.live({},false,false,true,Vector3.ZERO,Vector3(.1,0,0),1.,450,false)
				check(rig.distance>0. and rig.roots.get_blend_shape_value(rig.WALK_START-1)>0.,"the feet start running during the toss as soon as the chase moves")
				rig.live({},false,false,true,Vector3.ZERO,Vector3.ZERO,1.,650,false)
				check(rig.socket.global_position.y>.9,"the trophy clears the front lip")
				rig.live({},false,false,true,Vector3.ZERO,Vector3(.1,0,0),1.,1600,false)
				check(rig.socket.visible and rig.socket.position==rig.HOLD and rig.distance>0.,"rediscovery restores the held trophy directly during movement")
				rig.live({},false,false,false,Vector3.ZERO,Vector3.ZERO,1.,1700,false)
				check(not rig.socket.visible,"losing carried state clears the prop immediately")
			"pallbearer":
				var rig:Node3D=actor.get_node("FungalBody")
				var arch:ArrayMesh=rig.bloom.mesh
				check(mesh_count==3 and arch.get_blend_shape_count()==10 and rig.shelves.get_blend_shape_count()==1,"Pallveil uses the imported arch and folding shelves")
				check(rig.pose==66. and rig.scale.y<.70 and rig.socket.position.z>1.,"the flower extends from the compressing mound")
				rig.live({"mode":"chant","remaining":.2},false,10,false)
				check(rig.pending=="rite" and rig.pose>55.,"the current tether aims the flower")
				rig.live({},false,20,false)
				check(rig.released<0 and rig.pending=="" and rig.pose<25.,"interruption never plays the spent fold")
				rig.live({"mode":"chant","remaining":.01},false,100,false)
				rig.live({},true,110,false)
				rig.live({},true,704,false)
				check(rig.scale.y<.51 and rig.socket.position.y<.56,"spent shelves fold under the hanging pearl")
				rig.live({},false,800,false)
				rig.live({},true,900,false)
				check(rig.released<0 and rig.pose<25.,"unobserved release never replays")
			"gallhorn":
				var mat:Node3D=actor.get_node("MatBody")
				var mesh:ArrayMesh=mat.body.mesh
				check(mesh.get_surface_count()==1 and mesh.surface_get_array_index_len(0)<=3400*3 and mesh.get_blend_shape_count()==4, "Rootglass imported single surface and four poses")
				check(mat.weights.z==1. and mat.body.mesh==mat.stone.mesh, "Mouldmass gathers on the shared folded mesh")
				mat.sample(0.,0.,.5)
				check(not mat.visible and mat.stone.visible, "Dormancy exposes only the stone")
				mat.sample(1.,0.,1.,0.,false,1.6,4.51,.51,1.02)
				check(mat.visible and not mat.stone.visible and mat.weights.w==1. and mat.surface.get_shader_parameter("front_start")<mat.FRONT, "Only the live rush highlights a moving edge")
				mat.sample(1.,0.,2.,0.,false,1.6,3.)
				check(mat.surface.get_shader_parameter("front_start")>mat.FRONT, "Regrouping drops contact highlight")
				mat.sample(1.,0.,3.)
				check(mat.weights==Vector4.ZERO and mat.scale==Vector3.ONE, "Rest clears the extended pose")
			"rootbound": check(is_equal_approx(actor.get_node("BrambleknotPresentation").roll_phase, 1.5)
				and actor.get_node("BrambleknotPresentation").weights.x==1., "Brambleknot tightens and rolls")
			"nightbloom":
				var rig:Node3D=actor.get_node("NightbloomPresentation")
				check(rig.selected_side==0 and rig.orbs[0].position.is_equal_approx(rig.tips[0].position) and rig.orbs[2].visible,"first charged orb reaches the left vine tip and the third stays visible")
			"orchid":
				var flower:Node3D=actor.get_node("BlightbellPresentation")
				var bell:ArrayMesh=flower.bell.mesh
				var stem:ArrayMesh=flower.stem.mesh
				check(mesh_count==2 and bell.get_surface_count()==1 and stem.get_surface_count()==1
					and bell.surface_get_array_index_len(0)+stem.surface_get_array_index_len(0)<=6200*3,"Blightbell shares one skin over two bounded surfaces")
				check(flower.bell.get_blend_shape_value(0)>.98 and -flower.bell.basis.y.y>.8
					and flower.stem.get_blend_shape_value(3)>.98,"Blightbell gathers and raises the closed bud above the roots")
			"lantern_lure":
				var rig:Node3D=actor.get_node("PitcherBody")
				var parts:Dictionary=rig.make_appendage(Node3D.new())
				actor.add_child(parts.root)
				var indices:=0
				for mesh in [rig.stock,rig.cap,rig.lower,parts.runner,parts.bulb]:
					check(mesh.mesh.get_surface_count()==1,"Split Husk single-surface piece")
					indices+=mesh.mesh.surface_get_array_index_len(0)
				check(indices<=8200*3 and parts.runner.get_blend_shape_count()==9,"bounded split jaws and keyed runner")
				rig.live({"mode":"bite","target":Vector3.BACK,"remaining":.04},Vector3.ZERO,false,1.,false)
				check(rig.upper.rotation.x<-.6,"bite anticipates before impact")
				rig.live({},Vector3.ZERO,false,0.,false)
				rig.live({},Vector3.ZERO,true,0.,false)
				check(rig.released==-1 and rig.cap.rotation.x<-.5,"cancelling a warning never fabricates a snap")
				parts.root.free()
			"seamroot":
				var rig:Node3D=actor.get_node("RootBundle")
				var skin:ArrayMesh=rig.body.mesh
				check(mesh_count==1 and skin.get_surface_count()==1 and skin.surface_get_array_index_len(0)<=7500*3
					and skin.get_blend_shape_count()==17,"bounded rosette, bark, leaves and braided leaders")
				rig.live({},Vector3.ZERO,true,Vector3.ZERO,0.,1000,false)
				check(rig.released<0 and snapshot(actor)==rest,"restoring recovery skips both transient releases")
				var cue:={"seam_origin":Vector3.ZERO,"target":Vector3.BACK,"remaining":.21,"seam_sector":Vector2(3.08,2.82)}
				rig.live(cue,Vector3.ZERO,false,Vector3.ZERO,0.,1100,false)
				check(rig.body.get_blend_shape_value(7)>.99 and rig.fit.is_equal_approx(Vector2(1.1,1.2)),"crown follows actual elite warning")
				rig.live({},Vector3.ZERO,false,Vector3.ZERO,0.,1300,false)
				check(snapshot(actor)==rest and not rig.pending,"cancelled lash leaves no extended braid")
				cue.erase("seam_sector")
				rig.live(cue,Vector3.ZERO,false,Vector3.ZERO,0.,1400,false)
				rig.live({},Vector3.ZERO,true,Vector3.ZERO,0.,1600,false)
				check(snapshot(actor)==rest and rig.released<0,"blocked emergence cannot erupt at the held source")
			"hollowback":
				var rig:Node3D=actor.get_node("IvoryRift")
				var skin:ArrayMesh=rig.body.mesh
				check(mesh_count==1 and skin.get_surface_count()==1 and skin.surface_get_array_index_len(0)<=6500*3
					and skin.get_blend_shape_count()==12, "one bounded shell, kernel and three vines")
				rig.live({},true,Vector3.ZERO,0.,1000,false)
				check(rig.released<0 and rig.body.get_blend_shape_value(6)>.99,"restored exposure does not replay a strike")
				var warning:={"mode":"coil_lash_right","target":Vector3.BACK,"coil_origin":Vector3.ZERO,
					"remaining":.1,"coil_sector":Vector2(3.,1.62)}
				rig.live(warning,false,Vector3.ZERO,0.,1200,false)
				rig.live({},true,Vector3.ZERO,0.,1300,false)
				rig.live({},true,Vector3.ZERO,0.,1345,false)
				check(rig.body.get_blend_shape_value(9)>.99 and rig.fit.is_equal_approx(Vector2(1.25,1.2)),
					"middle vine follows the supplied sector, including adjusted radius and arc")
				rig.live(warning,false,Vector3.ZERO,0.,1600,false)
				rig.live({},false,Vector3.ZERO,0.,1616,false)
				check(snapshot(actor)==rest and rig.released<0 and not rig.pending,"cancellation seals the entire pod")
			"willow":
				var rig:Node3D=actor.get_node("FrondScreen")
				var skin:ArrayMesh=rig.body.mesh
				check(mesh_count==1 and skin.get_surface_count()==1 and skin.surface_get_array_index_len(0)<=9500*3
					and skin.get_blend_shape_count()==7, "one arch with bounded geometry and seven coordinated poses")
				check(rig.body.get_blend_shape_value(2)>.99 and rig.surface.get_shader_parameter("braced")==0.,
					"final anticipation spreads the fans without showing active cover")
				rig.live({"screen_direction":Vector3.RIGHT,"mode":"mantle_grasp","target":Vector3.BACK},Vector3.ZERO,Vector3.ZERO,0.,1000,false)
				check(actor.basis.z.is_equal_approx(Vector3.RIGHT) and rig.planted and rig.surface.get_shader_parameter("grasping")==1.,
					"grasp leaves the already planted facing and screen intact")
				rig.live({},Vector3.ZERO,Vector3.FORWARD*.23,0.,1016,true)
				rig.live({},Vector3.ZERO,Vector3.ZERO,0.,1716,false)
				check(actor.basis.z.is_equal_approx(Vector3.RIGHT) and not rig.planted and rig.surface.get_shader_parameter("braced")==0. and rig.body.get_blend_shape_value(5)>.9,
					"losing the authoritative screen spills the leaves and clears the active accent")
				rig.live({},Vector3.ZERO,Vector3.ZERO,0.,1016+rig.Screen.RECOVERY_MS,false)
				check(rig.break_start<0 and snapshot(actor)==rest,"recovery gathers every frond")
				rig.live({"mode":"mantle_plant","target":Vector3.BACK,"remaining":rig.windup*.5},Vector3.ZERO,Vector3.ZERO,0.,3100,false)
				rig.live({},Vector3.ZERO,Vector3.ZERO,0.,3116,false)
				check(snapshot(actor)==rest and rig.break_start<0,"cancelled anticipation never creates cover or a spurious break")
			"bellcap": check(actor.get_node("PollenCrown/PollenCharge").visible,
				"Pollenveil's buildup is separate from active roots")
		Models.pose(actor, 1.0, 0.0, 1.5, false, 1)
		if id == "nightbloom":
			var rig:Node3D=actor.get_node("NightbloomPresentation")
			check(rig.selected_side==1 and rig.orbs[1].position.is_equal_approx(rig.tips[1].position) and rig.orbs[2].visible,"second charged orb reaches the right vine tip independently")
		Models.pose(actor, 0.0, 1.0, 2.0, true)
		match id:
			"rootbound": check(is_equal_approx(actor.get_node("BrambleknotPresentation").weights.y, 1.0),
				"Brambleknot brakes with bracing roots")
			"orchid":
				const Venom=preload("res://blightbell_venom.gd")
				var flower:Node3D=actor.get_node("BlightbellPresentation")
				var socket:Vector3=flower.bell.transform*Vector3(0,-.552,0)
				check(flower.bell.get_blend_shape_value(1)>.98 and socket.distance_to(Venom.SOCKET)<.01,
					"Blightbell's release socket follows the imported open bell")
				var end:=Vector3(4,0,0)
				check(Venom.arc(socket,end,0.).is_equal_approx(socket) and Venom.arc(socket,end,.25).y>socket.y
					and Venom.arc(socket,end,1.).is_equal_approx(end),"venom rises and lands at the committed pool")
			"bellcap":
				var rig:Node3D=actor.get_node("PollenCrown")
				var roots:ArrayMesh=rig.roots.mesh
				var bloom:ArrayMesh=rig.flower.mesh
				check(roots.get_surface_count()==1 and bloom.get_surface_count()==1 and roots.get_blend_shape_count()==4
					and bloom.get_blend_shape_count()==3 and roots.surface_get_array_index_len(0)+bloom.surface_get_array_index_len(0)<=5300*3,
					"Lace Wake uses two bounded surfaces with root steps, cup and drift")
				check(rig.charge.visible and is_zero_approx(rig.flower.get_blend_shape_value(0)), "active field opens the flower and shows pollen")
				for strain in 3:
					Models.pollen_strain(actor,strain)
					check(rig.surface.get_shader_parameter("strain")==strain,"Pollenveil strain reaches the shared pinnae atlas")
				Models.pollen_strain(actor,3)
				check(rig.strain==2,"invalid strain leaves the last valid surface alone")
		Models.pose(actor, 0.0, 0.0, 0.0, false)
		check(snapshot(actor) == rest, "%s restores a neutral pose after release" % id)
		if id == "bellcap":
			check(not actor.get_node("PollenCrown/PollenCharge").visible
				and actor.get_node("PollenCrown").flower.get_blend_shape_value(0)>.99, "field end retracts and clears the visual")
		check(actor.find_children("*", "MeshInstance3D", true, false).size() == mesh_count,
			"%s repeated pose does not allocate model meshes" % id)
		var second := Models.make_model(id)
		check(second != null and second != actor, "%s actors own separate transforms" % id)
		if second != null:
			if id in ["rootbound","thornmaw","wasp","ashen_hart","spore_widow","bellcap","willow","hollowback","seamroot","colossus","root_choir","broodmother"]:root.add_child(second)
			Models.pose(second, 1.0, 1.0, 3.0, true)
			check(snapshot(actor) == rest, "%s posing another actor does not mutate this actor" % id)
			if id == "rootbound":
				check(is_zero_approx(actor.get_node("BrambleknotPresentation").roll_phase),
					"posing a second Brambleknot leaves the first at rest")
			if id=="bellcap":
				var first:Node3D=actor.get_node("PollenCrown")
				var other:Node3D=second.get_node("PollenCrown")
				check(first.strain==2 and other.strain==0 and first.surface!=other.surface and first.flower.mesh==other.flower.mesh
					and first.charge.mesh==other.charge.mesh, "linked geometry and independent pollen strains")
				other.live(Vector3(.12,0,0),.1,false,400,false)
				check(other.walking>0. and other.travel>0. and not other.charge.visible,"travel animates roots without inventing an escort")
				other.live(Vector3.ZERO,.5,true,900,false)
				check(other.charge.visible and other.opening==1. and other.walking==0.,"planted pose stops the gait")
				other.live(Vector3.ZERO,.016,false,916,false)
				check(not other.charge.visible,"losing the escort stops the plume before the petals fold")
			second.free()
		actor.free()
	if not failed and "--prototype-preview" in OS.get_cmdline_user_args():
		await preview(fixture)
	print("PASS: nineteen botanical prototype models, distinct resolved-phase pivots and bounded allocations" if not failed
		else "FAIL: enemy redesign models")
	quit(1 if failed else 0)


func _check_imported_body_lifetime() -> void:
	const Displays = preload("res://enemy_display_models.gd")
	var code := Catalog.encode(0, 0, 0) | Catalog.BOTANICAL_PRESENTATION
	const Config = preload("res://encounter_config.gd")
	var campaign := PackedInt32Array()
	campaign.resize(Config.LANDING_X)
	campaign[Config.CAMPAIGN_HEADER - 1] = code
	campaign[Config.CAMPAIGN_HEADER] = code
	Displays.prepare_floor(campaign)
	var actor := Displays.authored(0, code)
	root.add_child(actor)
	var instance: WeakRef = weakref(actor)
	var path: String = preload("res://brambleknot_presentation.gd").ART
	var imported: WeakRef = weakref(ResourceLoader.get_cached_ref(path))
	actor.free()
	check(instance.get_ref() == null and imported.get_ref() != null,
		"replacing the final Brambleknot frees its actor and retains its imported scene")
	var replacement := Displays.authored(0, code)
	root.add_child(replacement)
	check(imported.get_ref() == ResourceLoader.get_cached_ref(path)
		and replacement.get_node("BrambleknotPresentation").loaded,
		"a returning floor instantiates a fresh playable body from the same source")
	replacement.free()


func preview(folder: String) -> void:
	check(not folder.is_empty() and DisplayServer.get_name() != "headless", "preview is graphical and isolated")
	if failed:
		return
	var world := Node3D.new()
	root.add_child(world)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("#273123")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("#e2e0c6")
	environment.environment.ambient_light_energy = 0.66
	world.add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, -42, 0)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	world.add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40, 40)
	ground.mesh = plane
	ground.material_override = StandardMaterial3D.new()
	ground.material_override.albedo_color = Color("#696344")
	ground.material_override.roughness = 1.0
	world.add_child(ground)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 16.5
	world.add_child(camera)
	camera.position = Vector3(3.3, 14, 14)
	camera.look_at(Vector3.ZERO)
	camera.current = true
	for start in range(0, Models.ROSTER_IDS.size(), 4):
		var page := Node3D.new()
		world.add_child(page)
		var actors: Array[Node3D] = []
		var count := mini(4, Models.ROSTER_IDS.size() - start)
		for i in count:
			var identity: String = Models.ROSTER_IDS[start + i]
			var actor := Models.make_model(identity)
			page.add_child(actor)
			actor.position = Vector3(-1.8 * (count - 1) + 3.6 * i, 0, 0)
			actors.append(actor)
			var label := Label3D.new()
			label.text = DISPLAY_NAMES[identity]
			label.font_size = 36
			label.pixel_size = 0.012
			label.outline_size = 8
			label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			label.no_depth_test = true
			page.add_child(label)
			label.position = actor.position + Vector3(0, 0.05, 0.9)
		for phase in ["rest", "windup", "recovery"]:
			for actor in actors:
				var identity: String = actor.get_meta("prototype_enemy_id")
				Models.pose(actor, 1.0 if phase == "windup" else 0.0,
					1.0 if phase == "recovery" else 0.0,
					1.0 if phase == "recovery" else 0.0, phase == "recovery", 0,
					str(SPECIAL_PREVIEW.get(identity, "")))
			await process_frame
			await RenderingServer.frame_post_draw
			await process_frame
			await RenderingServer.frame_post_draw
			var image := root.get_texture().get_image()
			var filename := "prototype-page%d-%s.png" % [floori(float(start) / 4.0) + 1, phase]
			check(image != null and image.save_png(folder.path_join(filename)) == OK,
				"rendered prototype " + filename)
		page.free()
	world.free()
