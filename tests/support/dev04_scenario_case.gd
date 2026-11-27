extends RefCounted
const Scenarios=preload("res://developer_arena/scenarios.gd")
const Tune=preload("res://developer_arena/tuning.gd")
const Fire=preload("res://fire_combat.gd")
const Actions=preload("res://card_active_actions.gd")
const Events=preload("res://combat_action_events.gd")

static func run(session: Node) -> String:
	var world: Node=session.combat
	var library:=Scenarios.new(world)
	for name in Scenarios.STARTERS:
		var result:=library.inspect(library.builtin(name))
		if not result.error.is_empty(): return name+" — "+result.error
	if not library.copy_scenario("Spirit echoes","Pair",false).is_empty(): return "duplicate built-in"
	if not library.copy_scenario("Pair","Saved Spirit",true).is_empty() or "Pair" in library.names(): return "rename"
	if library.copy_scenario("Spirit echoes","Renamed",true).is_empty(): return "mutable built-in"
	var saved:=library.read("Saved Spirit")
	saved.preferred_preset="Restart"
	var tune: RefCounted=world.developer_tuning
	tune.reset(world,Tune.PROPERTIES.keys())
	var invalid:=saved.duplicate(true)
	invalid.participants[0].parts[1]="retired-part"
	if library.start(invalid).is_empty() or session.replacing: return "unknown component applied"
	invalid=saved.duplicate(true)
	invalid.participants[0].upgrades=[{"id":"lingering_echoes","rarity":"Rare"}]
	if library.start(invalid).is_empty(): return "lost dependency"
	invalid=saved.duplicate(true)
	invalid.encounter.count=2.5
	if library.start(invalid).is_empty(): return "fractional roster"
	invalid=saved.duplicate(true)
	invalid.encounter.origin=[2100,2100]
	if library.start(invalid).is_empty(): return "invalid terrain placement"
	invalid=saved.duplicate(true)
	invalid.fingerprint="earlier source"
	if library.start(invalid).is_empty(): return "changed source not reviewed"
	saved.controls.attacks=false
	saved.controls.no_cooldowns=true
	world.workbench.tabs.current_tab=world.workbench.pages.Scenarios.get_parent().get_index()
	var error:=library.start(saved)
	if not error.is_empty(): return error
	await session.get_tree().process_frame
	await session.get_tree().process_frame
	if is_instance_valid(world): return "old scene retained"
	world=session.combat
	if world.encounter.scout_count()!=1 or not world.encounter.inexhaustible or not session.settings.no_cooldowns or session.settings.attacks: return "round settings or target lost"
	if session.build.upgrades.size()!=3 or not is_equal_approx(tune.applied(Tune.SPEAR),3.1): return "build or preset mixed"
	world.dodge_player(1,Vector2.RIGHT)
	if world.players[1].get(preload("res://spirit_affinity.gd").ECHOES,[]).is_empty(): return "advanced Spirit build did not produce an echo"
	var before: Vector3=world.encounter.position(0)
	tune.request(world,Tune.SPEAR,4.8)
	tune.apply(world,[Tune.SPEAR])
	library=Scenarios.new(world)
	error=library.start(session.active_scenario)
	if not error.is_empty(): return error
	await session.get_tree().process_frame
	await session.get_tree().process_frame
	world=session.combat
	if not is_equal_approx(tune.applied(Tune.SPEAR),4.8) or world.encounter.position(0)!=before or world.players[1].has(preload("res://spirit_affinity.gd").ECHOES) or world.weapon_attacks.pending_count()!=0 or world.round_stats().party.damage!=0: return "replay did not retain tuning and restore a clean matching setup"
	if world.workbench.tabs.get_current_tab_control().name!="Scenarios": return "workbench page lost"
	library=Scenarios.new(world)
	var record:=library.current("Named terrain","Seeded test","Restart",117,9)
	record.encounter={}
	if not library.save_record(record).is_empty(): return "save current configuration"
	error=library.start(record)
	if not error.is_empty(): return error
	await session.get_tree().process_frame
	await session.get_tree().process_frame
	world=session.combat
	if world.participation.floor()!=9 or world.battlefield.configured_key.z!=117 or world.encounter.scout_count()!=0: return "seeded environment"
	library=Scenarios.new(world)
	var cluster:=library.builtin("Pilgrim cluster")
	error=library.start(cluster)
	if not error.is_empty(): return error
	await session.get_tree().process_frame
	await session.get_tree().process_frame
	world=session.combat
	if world.encounter.scout_count()!=3 or world.encounter_selection.formation!="Cluster" or world.encounter_selection.type!="Enemy": return "cluster roster"
	for body in world.encounter.scout_tactics():
		if world.Enemies.get_kind(body.kind).id!="rootbound": return "cluster identity"
	library=Scenarios.new(world)
	error=library.start(library.builtin("Wildfire and Flashover practice"))
	if not error.is_empty():return error
	await session.get_tree().process_frame
	await session.get_tree().process_frame
	world=session.combat
	var actor:Dictionary=world.players[1]
	if Actions.actions(actor)!=["wildfire","flashover"] or world.encounter.scout_count()!=3:return "combined Fire starter actions or roster"
	var changes:={"wildfire.cooldown_ms":2000,"wildfire.activation_radius_m":6.0,"wildfire.spread_percent":75,
		"flashover.cooldown_ms":3000,"flashover.activation_radius_m":6.0,"flashover.radius_m":4.0,
		"flashover.consume_percent":50,"flashover.damage_scale_percent":150}
	for id in changes:
		if not tune.request(world,id,changes[id]):return "Fire property refused: "+id
	if Fire.active_tuning(world,"wildfire").spread_percent!=50:return "Fire boundary applied before confirmation"
	if not tune.apply(world,changes.keys()) or not tune.gameplay_modified():return "Fire overrides not applied or suspension guard"
	for id in changes:
		if not is_equal_approx(float(Fire.active_tuning(world,id.get_slice(".",0))[id.get_slice(".",1)]),float(changes[id])):return "Fire consumer mismatch: "+id
	var now:=preload("res://combat_clock.gd").now()
	var material:Dictionary=world.combat_build(actor).affinity_build().core
	var event=Events.begin(world,1,"core",material,material.potency_profile.values,["core_action"],now+30000)
	Fire.apply_stacks(world,Fire.Sources.capture(event),0,100,{},now)
	world.garden_action(1,Actions.request(world,actor,"wildfire",Vector2.UP,9101))
	var state:Array=Actions.owner_state(world,actor)
	if state[0].remaining<1.7 or state[0].remaining>2.0:return "practice Wildfire cooldown does not use applied tuning"
	if Fire.count(Fire.Effects.read(world,0).get(Fire.BURNING,{}))!=100 or Fire.count(Fire.Effects.read(world,1).get(Fire.BURNING,{}))!=75:return "tuned actual Wildfire spread"
	world.garden_action(1,Actions.request(world,actor,"flashover",Vector2.UP,9102))
	state=Actions.owner_state(world,actor)
	if state[1].remaining<2.7 or state[1].remaining>3.0 or Fire.count(Fire.Effects.read(world,0).get(Fire.BURNING,{}))!=50 or Fire.count(Fire.Effects.read(world,1).get(Fire.BURNING,{}))!=38:return "tuned actual Flashover cooldown and expenditure"
	if world.round_stats().party.get("affinity",{}).get("Flashover",0)!=1116:return "tuned overlapping Flashover conversion did not reach ER01"
	# The existing VFX Laboratory uses the same glyph and material definitions.
	var lab=world.workbench.tuning_editor.lab
	var totals:Dictionary=world.round_stats().party.duplicate(true)
	for kind in ["wildfire","flashover"]:
		lab.selection.select(lab.AFFINITY_START+lab.AFFINITY_KINDS.find(kind))
		lab.select_effect()
		lab.mode.select(1)
		lab.play(false);lab.seek(.35)
		if lab.affinity_samples.is_empty():return "missing Fire replay: "+kind
		var glyph:MeshInstance3D=lab.affinity_samples[0]
		if not tune.request(world,kind+".emission",.45):return "Fire visual slider rejected"
		lab.refresh_ambient()
		if not is_equal_approx(glyph.material_override.get_shader_parameter(kind+"_emission"),.45):return "Fire replay not updated: "+kind
		lab.mode.select(0);lab.compare_at_phase()
		if not is_equal_approx(lab.clock,.35) or not is_equal_approx(glyph.material_override.get_shader_parameter(kind+"_emission"),1.):return "Fire baseline comparison"
		lab.stop()
	if world.round_stats().party!=totals:return "visual-only Fire replay changed statistics"
	var presets=preload("res://developer_arena/tuning_presets.gd").new(world)
	if not presets.save_new("Manual Fire").is_empty():return "manual Fire preset save"
	tune.reset(world,Tune.PROPERTIES.keys())
	if not presets.load_named("Manual Fire").is_empty() or not is_equal_approx(tune.applied("wildfire.spread_percent"),75.):return "manual Fire preset reload"
	var output:String=presets.export_review("Manual Fire")
	if not presets._read(output.path_join("changes.json")).differences.any(func(row):return row.id=="flashover.damage_scale_percent"):return "manual Fire preset export"
	for removed in ["wildfire","flashover"]:
		library=Scenarios.new(world)
		var reduced:=library.builtin("Wildfire and Flashover practice")
		reduced.participants[0].upgrades=reduced.participants[0].upgrades.filter(func(entry):return entry.id!=removed)
		error=library.start(reduced)
		if not error.is_empty():return error
		await session.get_tree().process_frame
		await session.get_tree().process_frame
		world=session.combat
		if Actions.actions(world.players[1])!=["flashover" if removed=="wildfire" else "wildfire"] or world.players[1].has(Actions.STATE) or world.round_stats().party.damage!=0:return "removed Fire unlock or obsolete cooldown retained"
	tune.reset(world,Tune.PROPERTIES.keys())
	return ""

static func restart(world: Node) -> String:
	var library:=Scenarios.new(world)
	var saved:=library.read("Saved Spirit")
	if library.inspect(saved).get("error","")!="" or library.read("Named terrain").get("preferred_preset")!="Restart": return "named scenarios across restart"
	if library.remove("Saved Spirit",false).is_empty() or not library.remove("Saved Spirit",true).is_empty() or "Saved Spirit" in library.names(): return "delete confirmation"
	return ""
