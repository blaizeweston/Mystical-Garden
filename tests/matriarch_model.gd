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
	var rig:=model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var sap:ShaderMaterial=model.get_meta("sap")
	var crown:=rig.find_bone("Catkin_00")
	var rest:=rig.get_bone_global_pose(crown)
	Models.pose(model,{"mode":"matriarch_scream","elapsed":1.0},0,0,Rules.MIDDLE)
	var lifted:=rig.get_bone_global_pose(crown)
	check(rig.find_bone("Catkin_11")>=0 and lifted.basis.get_rotation_quaternion().angle_to(rest.basis.get_rotation_quaternion())>.7,"twelve independent stems rise during scream")
	check(is_equal_approx(sap.get_shader_parameter("fractures"),.5),"middle fissures")
	Models.pose(model,{"mode":"matriarch_braced","elapsed":0.0},0,0,Rules.FINAL)
	var finger:=rig.find_bone("Root_hook_3_001")
	var rest_axes:=rig.get_bone_global_rest(finger).basis
	var claw_tip:=rig.get_bone_global_pose(finger)*(rest_axes.inverse()*Vector3(.047,-.31,1.29))
	check(is_equal_approx(sap.get_shader_parameter("fractures"),1.) and absf(claw_tip.x)<.4 and absf(claw_tip.z-Rules.RAKE_RADIUS)<.25 and claw_tip.y<.4,"rake reaches ground near the warned edge at contact, final fissures")
	var arm:=rig.find_bone("R_Bough")
	var elbow:=rig.find_bone("R_Forearm")
	var hand:=rig.find_bone("Rake_pivot")
	# The study uses sibling pivots under Anchor. Compare in skeleton space.
	var rest_joint:=rig.get_bone_global_rest(elbow).origin
	var lower:=rest_joint.distance_to(rig.get_bone_global_rest(hand).origin)
	var upper:=rest_joint.distance_to(rig.get_bone_global_rest(arm).origin)
	for i in 37:
		Models.pose(model,{"mode":"matriarch_rake","elapsed":i/36.},0,0,Rules.OPENING)
		var joint:=rig.get_bone_global_pose(elbow).origin
		check(absf(joint.distance_to(rig.get_bone_global_pose(arm).origin)-upper)<.01 and absf(joint.distance_to(rig.get_bone_global_pose(hand).origin)-lower)<.01,"no stretch in planted rake")
	var sapling:=Models.make(true);root.add_child(sapling);Models.bud(sapling,.5)
	check(sapling.scale.x>0.1 and sapling.scale.x<1.0,"sapling rises from actual bed point")
	var sibling:=Models.make(true);root.add_child(sibling)
	Models.pose(sibling,{},PI,.8,Rules.OPENING)
	var young:=sapling.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var twin:=sibling.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	check(young.mesh==twin.mesh and young.material_override!=twin.material_override and young.mesh.get_surface_count()==1 and sapling.get_meta("player").current_animation_position!=sibling.get_meta("player").current_animation_position,"brood share one surface but retain independent pose and light")
	sibling.free()
	for mask in 16:
		if Rules.count_bits(mask)>2:continue
		var field:=Field.new();field.configure(1,4,12345,Rules.KIND,Rules.view_word(Rules.FINAL,mask))
		check(field.connected() and field.matriarch_mask==mask and field.boss_phase==Rules.FINAL and field.barriers==Rules.ribs(mask),"connected deterministic mask %d"%mask)
		for slot in Rules.BED_COUNT:
			check(field.can_spawn(Rules.hatch(slot,1)) and field.can_spawn(Rules.hatch(slot,-1)),"both bed sites attached to live routes")
		for slot in Rules.RIB_COUNT:
			if not mask&(1<<slot):continue
			for row in Rules.legacy_rows(slot):
				var p:=Field.world(row.get_center());var direction:=Rules.transverse(slot)
				var a:=p-direction*1.1;var b:=p+direction*1.1
				check(field.occupied(p,.34) and not field.clear_line(a,b,.34) and field.combat_sight(a,b) and field.nursery_stride(a,b,3.0).is_equal_approx(b),"row blocks feet, not sight or Matriarch")
				check(Art.seam_path(slot,row).all(func(v):return row.has_point(Vector2(v.x,v.z)) and v.y<.04),"dormant root seam runs inside each actual split collision rectangle")
			var at:=Rules.rib_center(slot);var axis:=Rules.transverse(slot)
			check(field.clear_line(at-axis*3.1,at+axis*3.1,.64),"unpatterned historical terrain retains its marked gap")
			var open_ends:=0
			for side in [-1.0,1.0]:
				var end_route:Vector3=at+Rules.longitudinal(slot)*float(side)*5.0
				if field.clear_line(end_route-axis*2.95,end_route+axis*2.95,.64):open_ends+=1
			# A second adjacent raised strip can obstruct one outer approach,
			# but the center and opposite end must still be usable.
			check(open_ends>=1 and (Rules.count_bits(mask)!=1 or open_ends==2),"worn center and at least one end aisle remain usable in valid mask %d"%mask)
	for seed_value in [1,12345,90210]:
		var sites:=Art.growth_sites(seed_value)
		check(sites==Art.growth_sites(seed_value) and sites.size()>=80 and sites.all(func(s):return s.height<=.42 and s.at.length()+.5<Rules.ARENA_RADIUS and s.at.distance_to(Rules.hatch(s.slot,-1))>=.85 and s.at.distance_to(Rules.hatch(s.slot,1))>=.85),"low deterministic growth leaves exact hatches clear")
		var scenery:=Art.scenery_sites(seed_value)
		# Vector3 stores the declared .34 m height at single precision.
		check(scenery==Art.scenery_sites(seed_value) and scenery.size()==32 and scenery.all(func(s):return s.size.y<.34 or is_equal_approx(s.size.y,.34)) and scenery.all(func(s):return s.at.length()+.6<Rules.ARENA_RADIUS),"bounded reused low nursery scenery retains original arena edge")
	check(not Rules.valid_word(Rules.KIND,Rules.view_word(Rules.FINAL,7)) and not Rules.valid_word(Rules.KIND,6),"invalid or too many mask bits rejected")
	check(Enemies.matriarch_presentation(Enemies.encode(22,0,0)|Enemies.MATRIARCH_PRESENTATION) and Enemies.matriarch_presentation(Enemies.encode(24,0,0)|Enemies.MATRIARCH_PRESENTATION) and not Enemies.matriarch_presentation(Enemies.encode(24,0,0)|Enemies.MATRIARCH_PRESENTATION|Enemies.BOTANICAL_PRESENTATION),"presentation bit distinguishes old and marked bodies")
	var ribs:=Art.row_group(0,2);root.add_child(ribs);check(ribs.get_child_count()==10,"ten active sockets in two banks")
	var first:=ribs.get_child(0).get_node("Spine") as Skeleton3D
	var last:=first.get_bone_count()-1
	var tip:=Vector3(0,0,Rules.RIB_WIDTH)
	Art.pose_ribs(ribs,.41,0.)
	var neighbor:=ribs.get_child(1).get_node("Spine") as Skeleton3D
	check(not is_equal_approx(first.scale.z,neighbor.scale.z),"neighboring roots emerge at different rates")
	Art.pose_ribs(ribs,.72,0.)
	check((first.transform*tip).y>1.82,"lifted above the ground during warning")
	check(not first.get_bone_global_pose(last).basis.is_equal_approx(first.get_bone_global_rest(last).basis),"the tip bends relative to the planted heel")
	Art.pose_ribs(ribs,.88,0.)
	check(not first.get_bone_pose_rotation(last-1).is_equal_approx(Quaternion.IDENTITY),"bend travels through the spine on the downswing")
	Art.pose_ribs(ribs,1.,0.,0.)
	check((first.transform*tip).y<.05,"tooth meets dirt on the deadline")
	# Test both width rails at each rule section and every vertex on
	# each imported root, including the forked secondary tips.
	var carvings:Dictionary={}
	var rebuilt:=Art.row_group(0,2)
	for pivot:Node3D in ribs.get_children():
		var spine:=pivot.get_node("Spine") as Skeleton3D
		var tooth:=spine.get_node("Rib") as MeshInstance3D
		check(tooth.get_node(tooth.skeleton)==spine and tooth.skin.get_bind_count()==Rules.SECTIONS,"every root has its own bound spine")
		for joint in spine.get_bone_count():
			check(spine.get_bone_global_pose(joint).is_equal_approx(spine.get_bone_global_rest(joint)),"no residual skin deflection at impact")
		var restored:=rebuilt.get_node(str(pivot.name)+"/Spine/Rib") as MeshInstance3D
		check(tooth.mesh==restored.mesh and tooth.material_override!=restored.material_override,"stable carving after rebuild, independent charge per row")
		var cup:=pivot.get_node("RootCup") as MeshInstance3D
		var bounds:=cup.get_aabb()
		check(bounds.position.x>=-Rules.BASE_HALF and bounds.end.x<=Rules.BASE_HALF and bounds.position.z>=Rules.along(0.) and bounds.end.z<=Rules.RIB_THICKNESS*.5,"root cup stays in its socket")
		if carvings.has(tooth.mesh):continue
		carvings[tooth.mesh]=true
		var rails:Dictionary={}
		var vertices:PackedVector3Array=tooth.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for vertex in vertices:
			var at:=pivot.transform*spine.transform*tooth.transform*vertex
			check(Rules.rib_hit(0,2,at),"grounded rib is inside its contact footprint")
			var t:=inverse_lerp(Rules.along(0.),Rules.along(1.),vertex.z)
			if is_equal_approx(absf(vertex.x),Rules.half_width(t)):
				var outward:=pivot.basis.x*signf(vertex.x)
				check(not Rules.rib_hit(0,2,at+outward*.003),"no invisible hit beyond the model edge")
				if absf(t*Rules.SECTIONS-roundf(t*Rules.SECTIONS))<.0001:
					rails[Vector2i(roundi(t*Rules.SECTIONS),int(signf(vertex.x)))]=true
		check(rails.size()==2*(Rules.SECTIONS+1),"both edges meet every warning section")
	check(carvings.size()==3,"all three rib carvings in a single volley")
	Art.pose_ribs(ribs,1.,1.,1.)
	var rebound:=first.get_bone_global_pose(last)
	Art.pose_ribs(ribs,1.,1.,3.4)
	Art.pose_ribs(rebuilt,1.,1.,3.4)
	var rejoined:=rebuilt.get_child(0).get_node("Spine") as Skeleton3D
	check(not first.get_bone_global_pose(last).is_equal_approx(rebound),"an upright root stays alive")
	check(first.transform.is_equal_approx(rejoined.transform) and first.get_bone_global_pose(last).is_equal_approx(rejoined.get_bone_global_pose(last)),"rejoin recovers the same pose without playing the slam")
	Art.withdraw_roots(.6,rebuilt)
	check(rejoined.scale.z<.7 and not first.scale.is_equal_approx(rejoined.scale),"expiring roots curl back independently")
	Art.withdraw_roots(1.,rebuilt)
	check(not rejoined.visible,"tip retracts below ground")
	rebuilt.free()
	check((first.transform*tip).y>1.82,"the raised rib now blocks only its socket")
	var patterns:={}
	for serial in 64:patterns[Rules.chosen_pattern(31,serial,0)]=true
	check(patterns.size()>1,"separate casts vary")
	for slot in Rules.RIB_COUNT:
		var center_hits:=0
		var tips:=[[],[]]
		for row in Rules.rows(slot):
			check(Art.seam_path(slot,row).all(func(v):return row.has_point(Vector2(v.x,v.z)) and v.y<.04),"seams cover both full banks")
		for pattern in range(1,Rules.PATTERNS+1):
			var mask:=Rules.raised_mask(slot,pattern)
			var word:=Rules.view_word(Rules.FINAL,mask)
			check(Rules.valid_word(Rules.KIND,word) and Rules.view_mask(Rules.KIND,word)==mask and Rules.pattern_at(mask,slot)==pattern,"bounded pattern round trip")
			var rows:=Rules.bases(slot,pattern)
			check(rows.size() in [8,10],"partial volley")
			var layout:=Art.row_group(slot,pattern)
			for j in Rules.TEETH:
				var point:=Rules.socket(slot,j,pattern)
				var active:=Rules.enabled(pattern,j)
				if active:
					var offset:float=(point-Rules.rib_center(slot)).dot(Rules.longitudinal(slot))
					tips[int(j>=6)].append(offset)
					check(absf(offset)+Rules.BASE_HALF<=Rules.RIB_LENGTH*.5+.0001,"the row stays within its seams")
				var center:=point+Rules.inward(slot,j)*.82
				check(layout.has_node("Socket%d"%j)==active and Rules.blocked(mask,point,.34)==active and Rules.rib_hit(slot,pattern,center)==active,"individual sockets agree for damage, terrain and model")
				check(not Rules.rib_hit(slot,pattern,center+Rules.longitudinal(slot)*.40),"no invisible damage between teeth")
			layout.free()
			if Rules.rib_hit(slot,pattern,Rules.rib_center(slot)):center_hits+=1
			var field:=Field.new();field.configure(1,4,12345,Rules.KIND,word)
			check(field.connected() and field.barriers==rows and not field.occupied(field.leader,.64),"raised socket terrain and leader marker stay connected")
			for j in Rules.TEETH:
				var socket:=Rules.socket(slot,j,pattern)
				var across:=Rules.transverse(slot)*1.10
				check(field.occupied(socket,.34)==Rules.enabled(pattern,j),"missing tooth is walkable")
				check(field.clear_line(socket-across,socket+across,.64)!=Rules.enabled(pattern,j),"each opening fits both players and brood")
		check(center_hits>0 and center_hits<Rules.PATTERNS,"center is dangerous or open according to the volley")
		# Even at the narrowest tip, the union of possible strikes must
		# cover the entire old 2.2 m lane on both sides without a sliver.
		for bank in tips:
			bank.sort()
			var edge:float=-Rules.LEGACY_GAP*.5
			for x:float in bank:
				if x-Rules.TIP_HALF>edge+.0001:break
				edge=maxf(edge,x+Rules.TIP_HALF)
			check(edge>=Rules.LEGACY_GAP*.5,"no permanent lane survives next to center")
	check(not Rules.valid_word(Rules.KIND,Rules.view_word(Rules.FINAL,Rules.raised_mask(3,43))) and not Rules.valid_word(Rules.KIND,Rules.view_word(Rules.OPENING,16)),"reject impossible and unbound patterns")
	ribs.free();sapling.free();model.free()
	if not failed:print("PASS: all 42 volleys at four sites, grounded mesh, historical masks, joint poses, bed access, collision and stride")
	quit(1 if failed else 0)
