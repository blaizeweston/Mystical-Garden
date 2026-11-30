extends SceneTree
const Avatar = preload("res://traveller_avatar.gd")
const Weapons = preload("res://weapon_visuals.gd")
const Focus = preload("res://seed_focus_animation.gd")
const Actions = preload("res://player_weapon_actions.gd")
const Motion = preload("res://weapon_motion.gd")
const Case=preload("res://tests/support/weapon_attack_case.gd")
const Expedition=preload("res://tests/support/expedition_case.gd")
const Terrain=preload("res://tests/support/terrain_case.gd")
const Events=preload("res://combat_action_events.gd")
var failed := false

func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL Seed Focus: ", message)

func _initialize() -> void:
	call_deferred("run")

func draw(actor: Dictionary, clip: String, phase: float, active: bool, step: int, dt := .016) -> void:
	var action := {"equipped":true, "clip":clip, "combo":step, "aim_yaw":0.0}
	actor.motion_key = "weapon:"+str(step)
	Avatar.animate(actor, active, phase, "orb", action, dt)
	Weapons.animate(actor, "orb", phase, active, 0, 3.4, action)

func inspect(body: int, height: float) -> void:
	var stage := preload("res://stage.gd").new()
	var pivot := Node3D.new()
	root.add_child(pivot)
	pivot.position = stage.WILD_OFFSET
	var actor := Avatar.build(pivot)
	Avatar.swap(actor,body)
	actor.model.rotation.y = 0
	actor.model.scale.y = height
	actor.visual_weapon = Weapons.build(stage, 1, 2)
	actor.visual_weapon.reparent(actor.model,false)
	var rig: Skeleton3D = actor.field_rig.skeleton
	var seed: Node3D = actor.visual_weapon
	var handle: Vector3 = seed.get_meta("handle")
	var ready := Vector3.ZERO
	var gathers: Array[Vector3] = []
	var max_palm_error := 0.0
	var max_late_error := 0.0
	for step in [1,2]:
		var clip: String = Motion.basic_variant("orb",step).clip
		for i in 20: draw(actor,clip,0,false,step)
		ready = seed.to_global(handle)
		for frame in 101:
			var phase := frame/100.0
			draw(actor,clip,phase,true,step)
			var center := seed.to_global(handle)
			var palms := Vector3.ZERO
			for side in ["l","r"]:
				palms += rig.to_global(rig.get_bone_global_pose(rig.find_bone("middle_01_"+side)).origin)*.5
			max_palm_error = maxf(max_palm_error,center.distance_to(palms))
			check(center.distance_to(rig.to_global(rig.get_bone_global_pose(actor.field_rig.pelvis).origin))>.3,"seed clear of the pelvis")
			if frame==32: gathers.append(center)
			if frame==48:
				check(actor.field_rig.player.current_animation==clip,"visible field rig plays selected clip")
				check(center.z > ready.z+.13,"hands cast the seed forwards")
				var event := {"id":step,"kind":"projectile","shape":"seed_focus_seed","form":"orb","owner":1,"combo":step,"clip":clip,
					"from":[0,0,.50],"to":[0,0,3.4],"height":1.365,"duration":.16,"color":"#ccd98d",
					"reach":3.4,"projectile_radius":.18,"weapon_release":{"position":[0,0,0],"height":height,"body":body,"yaw":0.0}}
				stage.avatar_models[1]=actor
				var fx := preload("res://combat_effects.gd").new()
				fx.stage=stage
				root.add_child(fx)
				fx.sync([event],[],"focus",Vector3.ZERO)
				check(fx.active[step].glyph.global_position.distance_to(center)<.001,"flying seed starts at the actual held seed center")
				var flying_seed: MeshInstance3D=fx.active[step].glyph
				check(flying_seed.mesh is SphereMesh and flying_seed.mesh.radius<.12 and seed.visible,"a separate small seed flies while the focus remains held")
				var frozen: Vector3=fx.active[step].visual_from
				pivot.position.x+=2.0
				check(stage.weapon_release_point(event).distance_to(center)<.015,"late packet cannot launch from a moved caster")
				pivot.position.x-=2.0
				stage.avatar_models.clear()
				var late := stage.weapon_release_point(event)
				max_late_error=maxf(max_late_error,center.distance_to(late))
				fx.sync([event],[],"focus",Vector3.ZERO)
				check(fx.active.size()==1 and fx.active[step].visual_from==frozen,"duplicate release is frozen")
				fx.clear()
				fx.free()
			if frame in [49,61]:
				check(seed.visible,"the focus remains visible after separate seed release")
		draw(actor,clip,0,false,step)
		check(actor.field_rig.player.current_animation==("Recover_focus_push" if step==1 else "Recover_focus_gather"),"individual return plays")
		for i in 30: draw(actor,clip,0,false,step)
		check(actor.field_rig.player.current_animation=="Ready_focus" and seed.visible,"focus returns to ready")
	print("FOCUS body=",body," height=",height," palm error=",max_palm_error," late origin error=",max_late_error," windup separation=",gathers[0].distance_to(gathers[1]))
	check(max_palm_error<.145,"seed remains within its radius of the palm midpoint")
	check(max_late_error<.015,"late launch stays close to the actual model's release")
	check(gathers.size()==2 and gathers[0].x-gathers[1].x>.07,"second cast visibly gathers to the side")
	pivot.free()
	stage.free()

func inspect_combat()->void:
	var world:Node=load("res://world.tscn").instantiate()
	var path:="user://focus-"+str(OS.get_process_id())
	world.progress.path=path+".garden";world.local_character.path=path+".character";world.guest_character.path=path+".guest"
	root.add_child(world);world.set_process(false);world.set_physics_process(false)
	var actor:Dictionary=world.players[1]
	Expedition.set_membership(world,actor,true)
	actor.frame=1;actor.weapon_kind=2;actor.weapon=0;actor.secondary=world.Parts.index_of("plant:ember_fern");actor.catalyst=0
	actor.pos=Vector3.ZERO;actor.facing=Vector3.BACK;actor.mouse_aim=true;actor.aim_direction=Vector3.BACK;actor[Actions.STATE]=Actions.State.new()
	Terrain.walls(world.battlefield,[]);world.encounter.clear_scouts();world.encounter.set_hp(-1,1000);world.tactics.position=Vector3(20,0,20)
	var targets:Array[int]=[]
	for i in 6:
		var id:int=world.encounter.register_scout(world.make_scout(0,Vector3((i-2.5)*.20,0,2.4),i+1))
		world.encounter.set_hp(id,1000);targets.append(id)
	var late:int=world.encounter.register_scout(world.make_scout(0,Vector3(3,0,2.4),7));world.encounter.set_hp(late,1000)
	var receipts:Array=[]
	world.set_meta(Events.RECORD,func(row):
		if row.kind=="weapon_contact":receipts.append(row))
	var now:=preload("res://combat_clock.gd").now()
	world.mouse_controls.receive(world,1,Vector2(0,4.4),false,now)
	check(world.weapon_attacks.try_start(world.weapon_attack_world,1,actor.pos,now),"accept aimed ground attack")
	var shot:Dictionary=world.weapon_attacks.views()[0];var id:=int(shot.queue_id)
	Case.advance(world,int(shot.release));shot=world.weapon_attacks.inspect(id)
	check(shot.aim.is_equal_approx(Vector3(0,0,2.4)) and shot.arrival>shot.release and shot.due-shot.arrival==460,"exact aimed valid ground, independent flight and delay")
	check(targets.all(func(t):return world.encounter.hp(t)==1000) and receipts.is_empty(),"flight deals no damage or Form contacts")
	Case.advance(world,int(shot.arrival));check(world.combat_events.any(func(e):return e.shape=="seed_focus_growth"),"ground germination is visible")
	world.encounter.scout(targets[0]).pos=Vector3(4,0,2.4);world.encounter.scout(late).pos=Vector3(.6,0,2.4)
	actor.pos=Vector3(3,0,0);world.mouse_controls.receive(world,1,Vector2(-4,0),false,int(shot.arrival))
	Case.advance(world,int(shot.due)-1);check(receipts.is_empty(),"no event before captured eruption")
	Case.advance(world,int(shot.due))
	check(world.encounter.hp(targets[0])==1000 and targets.slice(1).all(func(t):return world.encounter.hp(t)<1000) and world.encounter.hp(late)<1000,"uncapped overlap sampled at eruption, leaving and entering enemies")
	check(receipts.size()==6 and world.weapon_attacks.is_empty() and world.combat_events.any(func(e):return e.shape=="seed_focus_burst"),"six direct receipts, one burst, no persistent damage")
	var after:Array=targets.map(func(t):return world.encounter.hp(t));Case.advance(world,int(shot.due)+900)
	check(targets.map(func(t):return world.encounter.hp(t))==after and receipts.size()==6,"duplicate advance cannot replay eruption")
	world.remove_meta(Events.RECORD)
	actor.pos=Vector3.ZERO;actor.secondary=0;actor[Actions.STATE]=Actions.State.new()
	Terrain.add_wall(world.battlefield,Rect2(-1.5,1.0,3,.25));world.mouse_controls.receive(world,1,Vector2(0,5.4),false,now+2000)
	var blocked_id:=Case.schedule(world,1,actor.pos,world.weapon_stats(actor),now+2000,"orb",520)
	var blocked:Dictionary=world.weapon_attacks.inspect(blocked_id);Case.advance(world,int(blocked.release));blocked=world.weapon_attacks.inspect(blocked_id)
	check(not blocked.is_empty() and blocked.aim.z<1.0 and not world.battlefield.occupied(blocked.aim,.10),"blocked path lands on near valid ground")
	if not blocked.is_empty():
		Case.advance(world,int(blocked.due));check(targets.map(func(t):return world.encounter.hp(t))==after,"eruption cannot hit through solid cover")
	world.free()

func run() -> void:
	var state := Actions.State.new()
	for step in [1,2,3]:
		var now: int=1000*step
		state=state.try_start(now,950,520,3.4,"orb")
		check(Motion.basic_variant("orb",state.basic_step()).clip==(Focus.GATHER if step==2 else Focus.PUSH),"alternation wraps through the admitted basic sequence")
		check(state.try_start(now,950,520,3.4,"orb")==null,"duplicate start refused")
	for body in 2:
		for height in [.92,1.0,1.08]: inspect(body,height)
	inspect_combat()
	if not failed:print("PASS: Seed Focus two casts, separate held and flying seed, returns, aimed delayed six-target eruption, cover and duplicate rejection on both bodies")
	quit(1 if failed else 0)
