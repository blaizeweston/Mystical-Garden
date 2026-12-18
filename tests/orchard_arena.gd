extends SceneTree
## Exercise the unchanged physical floor and the exact projected art. All
## fixture-only phase setup uses the real host's cage commitment/close.
const Case=preload("res://tests/support/orchard_case.gd")
const Rules=preload("res://orchard_moves.gd")
const Fight=preload("res://orchard_fight.gd")
const Clock=preload("res://combat_clock.gd")
const Env=preload("res://orchard_arena_environment.gd")
const Layout=preload("res://assets/terrain_m02/wilds_boss_layout.gd")
const Shape=preload("res://assets/terrain_m02/terrain_feature_geometry.gd")
const Props=preload("res://assets/terrain_m02/terrain_prop_geometry.gd")
const Scenery=preload("res://assets/terrain_m02/revised/scenery_art.gd")
var failed:=false

func _initialize()->void:call_deferred("run")
func check(ok:bool,detail:String)->bool:
	if not ok:failed=true;printerr("FAIL Orchard arena: ",detail)
	else:print("PASS ",detail)
	return ok

func run()->void:
	if not Case.isolated("orchard_arena"):printerr("FAIL: isolated Orchard arena fixture required");quit(1);return
	var game:Node=load("res://world.tscn").instantiate()
	var base:="user://release-fixtures/orchard-arena-"+Crypto.new().generate_random_bytes(8).hex_encode()
	game.progress.path=base+".garden";game.local_character.path=base+".character";game.guest_character.path=base+".guest";game.settings_path=base+".settings"
	root.add_child(game);game.set_process(false);game.set_physics_process(false)
	Clock.begin_stepped(26000)
	if check(Case.start(game),"ordinary marked walking orchard admitted"):
		verify_presentation(game)
		for index in 4:
			if failed:break
			if not check(Case.start(game),"fresh ordinary orchard for escape angle %d"%index):break
			escape_and_melee(game,index)
	Clock.end_stepped();game.free()
	await process_frame
	if not failed:print("PASS: seeded orchard dressing, traversal agreement, four actual cage warning escapes and real melee, phase-rebuild cleanup and historical projection")
	quit(1 if failed else 0)

func verify_presentation(game:Node)->void:
	var stage:Node=game.stage;var field:RefCounted=game.battlefield;var seed_value:int=game.participation.seed()
	var arena:Dictionary=field.generated.layout.boundary.playable
	if not check(arena.outline==Env.opening_outline() and field.connected(),"presentation shares exact old open outline and authoritative routes"):return
	var records:=Env.dressing(seed_value)
	if not check(records==Env.dressing(seed_value) and Env.root_hollows(seed_value).size()>=32,"deterministic planted rows and hollow sites"):return
	var scenery:=Scenery.new();var tall_inside:Array=[]
	var face_cache:Dictionary={}
	for sample:int in [seed_value,0,1,113,497,997,234567]:
		var tree_count:=0;var low_count:=0
		for row in Env.dressing(sample):
			var model:Dictionary=scenery.asset(row.id);var pose:=Env.dressing_pose(row,model.bounds)
			if row.role=="tree":tree_count+=1
			if row.role=="tree" or float(row.size.y)>Props.STEP_OVER_HEIGHT_M:
				# Actual mesh band above the walk-over roots, not just the prop's
				# center. No substantial standing wood may occupy the clear paths.
				if not face_cache.has(row.id):face_cache[row.id]=model.mesh.get_faces()
				var band:=Shape.project_height_band(face_cache[row.id],pose,.22,1.08 if row.role=="tree" else float(row.size.y)+.027)
				for point in band:
					if field.inside_floor(Vector3(point.x,0,point.y),.04):
						tall_inside.append([sample,row.id,row.at,point]);break
			else:low_count+=1
		if not check(tree_count>=16 and low_count>=32,"representative standing and fallen rows seed %d"%sample):return
	if not check(tall_inside.is_empty(),"raised silhouettes stand outside authority across seven seeds; low remnants remain traversable: %s"%str(tall_inside)):return
	var actor:Dictionary=game.players[1];actor.pos=field.entry
	game._process(.016)
	var orchard:Node3D=stage.terrain.get_node_or_null("TornOrchard")
	if not check(orchard!=null and orchard.has_node("TornEarth") and orchard.get_meta("map_key")==field.configured_key and not stage.terrain.has_node("OrchardRootCage"),"normal camera entry has the new torn orchard and unclosed seams"):return
	var batches:=0;var instances:=0;var triangles:=0
	for child in orchard.get_children():
		if child is MultiMeshInstance3D:
			batches+=1;instances+=child.multimesh.instance_count
			triangles+=int(child.multimesh.mesh.get_faces().size()/3.0)*child.multimesh.instance_count
	var floor:MeshInstance3D=orchard.get_node("TornEarth")
	if not check(batches<=8 and instances==records.size() and floor.material_override.get_shader_parameter("cage_radius")==Rules.CAGE_RADIUS,"batched approved meshes and authoritative seam; %d batches / %d instances / %d instanced source triangles"%[batches,instances,triangles]):return
	# Marker is the compatibility boundary, even if phase/seed are identical.
	game.tactics.memory.erase("orchard_version");game._process(.016)
	if not check(not stage.terrain.has_node("TornOrchard") and field.generated.layout.boundary.playable.outline==arena.outline,"unmarked historic phase uses original scene and identical collision"):return
	game.tactics.memory.orchard_version=Rules.VERSION;game._process(.016)
	orchard=stage.terrain.get_node_or_null("TornOrchard")
	if not check(orchard!=null,"restoring walking-grove marker rebuilds only the proper modern view"):return
	game.tactics.boss_phase=1;game._process(.016)
	check(stage.terrain.get_node_or_null("TornOrchard")==orchard and field.boss_phase==1,"opening-to-middle retains its environment instance on the identical floor")

func escape_and_melee(game:Node,index:int)->void:
	var angle:=float(index)*PI*.5+(.33 if index%2==1 else 0.0)
	var ray:=Vector3.FORWARD.rotated(Vector3.UP,angle)
	var actor:Dictionary=game.players[1];actor.pos=ray*(24.3 if index==0 else 20.8);Case.reset_hp(actor)
	var stage:Node=game.stage
	game._process(.016)
	var orchard:Node3D=stage.terrain.get_node_or_null("TornOrchard")
	if not check(orchard!=null and game.battlefield.clear_line(actor.pos,ray*4.1,.34),"clear old side-to-center route %d"%index):return
	# The complete ordinary rotation is separately verified in orchard_live.
	# Here reproduce the same legal final threshold and anchor to exercise
	# the actual committed tell independently from four initial approaches.
	if not Case.hit_to(game,1,floori(game.encounter_health()*.29)):check(false,"actual threshold contact");return
	game.tactics.boss_phase=1;game.tactics.position=Vector3.ZERO
	game.tactics.memory.orchard_middle_slam=true
	if not check(Fight.commit(game,"orchard_cage_rise",Vector3.ZERO,Clock.now()),"real host commits timed final cage %d"%index):return
	var due:int=game.tactics.strike_at;var origin:Vector3=actor.pos
	Case.advance(game,Clock.now()+500);game._process(.016)
	var rise:Node3D=orchard.get_node_or_null("EmergingRoots")
	if not check(rise!=null and is_equal_approx(float(rise.get_meta("radius")),game.battlefield.orchard_cage_radius) and game.battlefield.inside_floor(actor.pos,.34),"visible root front shares the active movement radius %d"%index):return
	if not check(is_equal_approx(rise.material_override.get_shader_parameter("radius"),game.battlefield.orchard_cage_radius),"shader uses the same moving boundary %d"%index):return
	if index in [1,3]:
		if not check(Case.walk(game,1,ray*11.45,due),"actual walking escapes before closure from old perimeter angle %d"%index):return
	else:
		# One player never moves at the far end of the entrance; another
		# persists in walking outward. The root front carries both inward.
		var max_step:=0.0;var nudged:=false;var tried_dodge:=false
		while Clock.now()<due:
			var before:Vector3=actor.pos
			if index==2:game.move_player(1,Case.world_input(ray),1.0/60.0)
			Case.step(game)
			nudged=nudged or Vector3(actor.pos).length()<origin.length()-1.0
			max_step=maxf(max_step,before.distance_to(actor.pos))
			if game.tactics.boss_phase==1:
				if not check_boundary(game,actor.pos):return
				if index==2 and nudged and not tried_dodge:
					tried_dodge=true;game.dodge_player(1,Case.world_input(ray))
					if not check(check_boundary(game,actor.pos),"outward dodge cannot cross moving root boundary"):return
		if not check(nudged and max_step<.30 and Case.hp(actor)==100 and (index==0 or tried_dodge),"wall continuously carries %s inward (max individual step %.3fm), no damage or final teleport"%["stationary entrance player" if index==0 else "outward-walking player",max_step]):return
	Case.advance(game,due);game._process(.016)
	var wall:Node3D=stage.terrain.get_node_or_null("OrchardRootCage")
	var field:RefCounted=game.battlefield
	if not check(wall!=null and wall.get_meta("rim")==field.generated.layout.boundary.playable.outline and wall.get_child_count()==1 and field.boss_phase==Rules.CAGED_PHASE and field.orchard_cage_radius==0.0 and Case.wall_slots(game).size()==3 and not field.inside_floor(origin,.34) and not field.occupied(actor.pos,.34) and Case.hp(actor)==100,"exact final cage, no premature damage, outer route blocked, actual tendrils %d"%index):return
	var tendril:MeshInstance3D=stage.scout_models[Case.wall_slots(game)[0]].model
	var finish:ShaderMaterial=tendril.material_override
	var other:MeshInstance3D=stage.scout_models[Case.wall_slots(game)[1]].model
	if not check(tendril.mesh==other.mesh and finish!=other.material_override,"targetable roots share geometry with independent movement %d"%index):return
	if not check(tendril.global_basis.get_scale().is_equal_approx(Vector3.ONE) and is_equal_approx(float(finish.get_shader_parameter("half_span"))*2.,Rules.WALL_SPAN) and is_equal_approx(float(finish.get_shader_parameter("reach")),Rules.WALL_REACH),"actual scout mount preserves full lash reach and sector %d"%index):return
	var now_orchard:Node3D=stage.terrain.get_node_or_null("TornOrchard")
	if not check(now_orchard!=null and now_orchard.has_node("OldPerimeter") and not now_orchard.has_node("EmergingRoots"),"former floor remains visible and rise preview is removed %d"%index):return
	if not check(Case.walk(game,1,ray*4.1,Clock.now()+2600) and Case.strike(game,1,-1),"actual Warden melee access and contact from angle %d"%index):return

func check_boundary(game:Node,at:Vector3)->bool:
	if game.battlefield.orchard_cage_radius<=0.0 or game.battlefield.clamp_orchard_cage(at).distance_to(at)>.002 or game.battlefield.occupied(at,.34):
		return check(false,"player crossed moving wall or original floor")
	return true
