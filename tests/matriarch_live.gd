extends SceneTree
const Case=preload("res://tests/support/matriarch_case.gd")
const Common=preload("res://tests/support/orchard_case.gd")
const Rules=preload("res://matriarch_moves.gd")
const Fight=preload("res://matriarch_fight.gd")
const Hazards=preload("res://matriarch_hazards.gd")
const Clock=preload("res://combat_clock.gd")
var failed:=false
func _initialize()->void:call_deferred("run")
func check(ok:bool,detail:String)->bool:
	if not ok:failed=true;printerr("FAIL Matriarch solo: ",detail)
	else:print("PASS ",detail)
	return ok
func run()->void:
	if not Common.isolated("matriarch_live"):printerr("FAIL: disposable root required");quit(1);return
	var game:Node=load("res://world.tscn").instantiate()
	var base:="user://release-fixtures/nursery-"+Crypto.new().generate_random_bytes(6).hex_encode()
	game.progress.path=base+".garden";game.local_character.path=base+".character";game.guest_character.path=base+".guest";game.settings_path=base+".settings"
	root.add_child(game);game.set_process(false);game.set_physics_process(false)
	Clock.begin_stepped(30000);exercise(game)
	if not failed:openings(game)
	if not failed:extra_attacks(game)
	Clock.end_stepped();game.free()
	if not failed:print("PASS: ordinary nursery pursuit, rake, real route changes, brood cap and final escalation")
	quit(1 if failed else 0)

func exercise(game:Node)->void:
	if not check(Case.start(game) and Fight.valid_saved(game),"ordinary generated Matriarch admission, no unrelated escorts"):return
	var actor:Dictionary=game.players[1];actor.pos=game.battlefield.entry
	game._process(.05)
	if not check(Case.nursery_view(game.stage,Rules.OPENING,0),"real entry shows eight aligned soil beds, sixteen hatch sockets, buried seams and two awake beds without decorative collision"):return
	var nursery:Node=game.stage.terrain.get_node("MatriarchNursery")
	var before:Vector3=game.tactics.position
	Common.advance(game,Clock.now()+1500)
	if not check(game.tactics.position.distance_to(actor.pos)<before.distance_to(actor.pos)-1.0 and not game.tactics.winding_up,"boss actively hunts from ordinary entry"):return
	actor.pos=Common.at_range(game,game.tactics.position,3.8)
	if not check(Case.lock(game,"matriarch_rake",Rules.OPENING),"wide rake committed"):return
	var rake:=Case.entry(game,Hazards.RAKE)
	Common.advance(game,int(rake.activate)-35);var hp:=Common.hp(actor)
	if not check(hp==100 and not rake.started and Hazards.covers(rake,actor.pos),"real warning precedes contact"):return
	Common.advance(game,rake.activate)
	if not check(Common.hp(actor)<hp and rake.wave.contacts.size()==1,"wide rake makes one authoritative contact"):return
	Common.reset_hp(actor);actor.pos=Common.at_range(game,game.tactics.position,3.1)
	if not check(game.Bosses.exposed(game,Clock.now()) and Common.strike(game,1,-1),"braced hand recovery permits real melee strike"):return
	Case.recover(game)
	actor.pos=Rules.rib_center(2);Common.reset_hp(actor)
	if not check(Case.lock(game,"matriarch_ribs",Rules.OPENING),"two rows warn the selected strip"):return
	var rib:=Case.entry(game,Hazards.RIB);var slot:int=rib.slot
	if not check(Hazards.hint(rib,Clock.now()).pattern==rib.pattern and not Hazards.covers(rib,Case.opening(rib,0)),"the warning commits a real opening"):return
	var row:Rect2=Rules.bases(slot,rib.pattern)[0]
	var middle:Vector3=game.Battlefield.world(row.get_center())
	actor.pos=middle;Common.reset_hp(actor)
	var retreat:=Fight.escape(game,rib,actor.pos,Rules.RIB_WINDUP_MS)
	if not check(retreat.is_finite() and not Hazards.covers(rib,retreat) and game.battlefield.matriarch_mask==0 and not game.battlefield.occupied(middle,.34),"warned future row stays passable and offers an actual walking escape"):return
	Common.advance(game,int(rib.activate)-35);hp=Common.hp(actor)
	Common.advance(game,rib.activate)
	if not check(Common.hp(actor)<hp and rib.wave.contacts.size()==1 and game.battlefield.matriarch_mask==Rules.raised_mask(slot,rib.pattern) and game.battlefield.occupied(middle,.34) and not game.battlefield.occupied(actor.pos,.40),"snap hits once, raises exact collision and clears a trapped body"):return
	game._process(.05)
	if not check(is_same(nursery,game.stage.terrain.get_node("MatriarchNursery")) and Case.nursery_view(game.stage,Rules.OPENING,Rules.raised_mask(slot,rib.pattern)),"snap raises the exact visible row bases from dormant seams without rebuilding nursery decor"):return
	var normal:=Rules.transverse(slot);var a:=middle-normal*1.3;var b:=middle+normal*1.3
	if not check(game.battlefield.dash(a,b).distance_to(b)>1.0 and game.battlefield.nursery_stride(a,b,4.0).distance_to(b)<.01,"rows block normal movement but allow boss stride"):return
	Common.reset_hp(actor)
	if not check(Case.cross_rows(game,rib),"ordinary player crosses both banks via the selected openings"):return
	if not check(Common.hp(actor)==100 and rib.wave.contacts.size()==1,"raised rows are no repeated damage zone"):return
	# The actual pursuit ticks also traverse a row, without moving the player
	# across the obstacle or increasing Matriarch's authored pace.
	Case.recover(game);game.tactics.position=a
	actor.pos=a+normal*8.2;Common.reset_hp(actor)
	var pace:float=game.Enemies.get_kind(Rules.KIND).speed
	var old:=Vector3(game.tactics.position)
	Common.advance(game,Clock.now()+2200)
	if not check(game.tactics.position.dot(normal)>middle.dot(normal)+.5 and game.tactics.position.distance_to(old)<=pace*2.24 and game.battlefield.matriarch_mask!=0,"actual boss pursuit crosses its own live row at normal pace"):return
	actor.pos=Common.at_range(game,game.tactics.position,3.5);Common.reset_hp(actor)
	if not check(Case.lock(game,"matriarch_hatch",Rules.OPENING),"hatching from a visible active bed"):return
	var hatches:Array=game.tactics.memory.phase_plan.hatches.duplicate(true)
	if not check(hatches.size()==2 and hatches[0].bed==hatches[1].bed and hatches[0].bed in Rules.active_beds(Rules.OPENING),"opening saplings emerge as a group"):return
	Common.advance(game,game.tactics.strike_at)
	if not check(Fight.count_brood(game)==2 and Fight.brood_limit(game)==2 and Fight.sites(game,Rules.OPENING).is_empty(),"solo brood cap enforced; no extra hatch at cap"):return
	game._process(.05)
	for i in game.encounter.scout_count():
		if not check(game.stage.scout_models[i].model.get_meta("sapling",false),"bed hatch becomes a live animated sapling"):return
		if not check(game.encounter.scout(i).summoned and game.encounter.scout(i).get("matriarch_sapling",{}).has("bed"),"actual targetable encounter-only nursery brood"):return
	# Exercise the ordinary sapling pursuit across a currently blocking
	# row. It must route around an end or via an omitted socket.
	actor.pos=Rules.rib_center((slot+2)%Rules.RIB_COUNT);Common.reset_hp(actor)
	if not check(Case.request_cast(game,"matriarch_ribs",1),"additional actual strip for brood navigation"):return
	var route_rib:=Case.entry(game,Hazards.RIB);Common.advance(game,route_rib.activate)
	var route_normal:=Rules.transverse(route_rib.slot)
	var obstruction:Vector3=game.Battlefield.world(Rules.bases(route_rib.slot,route_rib.pattern)[0].get_center())
	var sapling:Dictionary=game.encounter.scout(0)
	sapling.pos=obstruction-route_normal*1.30;sapling.windup=0;sapling.ready=Clock.now();sapling.erase("attack")
	actor.pos=obstruction+route_normal*3.2;Common.reset_hp(actor)
	var route_clear:=true;var crossed:=false
	for _i in 340:
		if Common.hp(actor)<40:Common.reset_hp(actor)
		Common.step(game)
		if game.battlefield.occupied(sapling.pos,.30):route_clear=false;break
		if (Vector3(sapling.pos)-obstruction).dot(route_normal)>.60:crossed=true;break
	if not check(route_clear and crossed and game.battlefield.matriarch_mask&(1<<int(route_rib.slot)),"live sapling navigates a gap or end without crossing blocked terrain"):return
	# Cutting brood frees capacity without ordinary monster drops.
	var old_drop_count:int=game.wild_item_drops.size()
	if not check(Case.cut(game,1,0) and Fight.count_brood(game)==1 and game.flush_kill_rewards() and game.wild_item_drops.size()==old_drop_count,"real sapling defeat without personal loot"):return
	actor.pos=Common.at_range(game,game.tactics.position,3.3);Common.reset_hp(actor)
	if not check(Common.hit_to(game,1,floori(float(game.encounter_health())*.64)),"actual damage opens middle phase"):return
	if not check(Case.lock(game,"matriarch_ribs",Rules.MIDDLE) or Case.lock(game,"matriarch_rake",Rules.MIDDLE),"middle retains pursuit and active attacks"):return
	if not check(Rules.active_beds(Rules.MIDDLE).size()==4,"middle wakes four beds"):return
	game._process(.05)
	if not check(is_same(nursery,game.stage.terrain.get_node("MatriarchNursery")) and Case.nursery_view(game.stage,Rules.MIDDLE,game.battlefield.matriarch_mask),"middle phase wakes precisely four actual bed sockets on the same nursery"):return
	if not check(Common.hit_to(game,1,floori(float(game.encounter_health())*.29)) and Case.lock(game,"matriarch_scream",Rules.MIDDLE),"final scream has real threshold and announce phase"):return
	var plan:Dictionary=game.tactics.memory.phase_plan
	if not check(plan.windup==Rules.SCREAM_MS and game.attack_hints_snapshot().any(func(h):return h.role=="matriarch_scream"),"visible final scream and wake tell"):return
	if not check(game.combat_events.any(func(e):return e.kind=="audio" and e.shape=="enemy_nursery_scream_windup"),"distinct nursery scream uses the existing spatial SFX event and receipt owner"):return
	Common.advance(game,game.tactics.strike_at)
	if not check(game.tactics.boss_phase==Rules.FINAL and Rules.active_beds(Rules.FINAL).size()==8 and Fight.count_brood(game)<=2 and Fight.valid_saved(game),"final phase wakes every bed while retaining solo cap"):return
	game._process(.05)
	if not check(is_same(nursery,game.stage.terrain.get_node("MatriarchNursery")) and Case.nursery_view(game.stage,Rules.FINAL,game.battlefield.matriarch_mask),"final scream changes every actual bed to awake without recreating the floor"):return
	actor.pos=Common.at_range(game,game.tactics.position,4.0);Common.reset_hp(actor)
	if not check(Case.lock(game,"matriarch_rake",Rules.FINAL),"final boss continues hunting and committing rake"):return
	rake=Case.entry(game,Hazards.RAKE)
	actor.pos=Case.contact_at(rake)
	var path:=Fight.escape(game,rake,actor.pos,Rules.RAKE_WINDUP_MS)
	if not check(path.is_finite() and Common.walk(game,1,path,int(rake.activate)-50),"ordinary melee player can escape broad final rake"):return
	if not check(not Hazards.covers(rake,actor.pos),"walking endpoint is outside exact sector before contact"):return
	hp=Common.hp(actor);Common.advance(game,int(rake.activate)+35)
	# Brood contacts have their own receipt/defense path. The rake receipt
	# itself must remain empty even if a sapling attacks during this crossing.
	print("Rake escape HP ",hp," -> ",Common.hp(actor)," rake receipts ",rake.wave.contacts)
	if not check(rake.wave.contacts.is_empty(),"actual walked escape avoids rake"):return
	# Observe expiry of every raised lane without advancing the attack AI.
	var latest:=Clock.now()
	for entry in game.enemy_hazards:
		if entry.kind==Hazards.RIB:latest=maxi(latest,int(entry.until))
	while Clock.now()<=latest:
		Clock.step();game.Bosses.tick_hazards(game,Clock.now())
	if not check(game.battlefield.matriarch_mask==0 and game.battlefield.connected(),"old ribs sink and restore open routes"):return
	game._process(.05)
	if not check(Case.nursery_view(game.stage,Rules.FINAL,0),"expired rows stop being raised visual strips on the now-open paths"):return
	actor.pos=Common.at_range(game,game.tactics.position,2.9);Common.reset_hp(actor)
	if not check(Common.hit_to(game,1,4),"boss near actual defeat"):return
	var catalog:Dictionary=game.Enemies.get_kind(Rules.KIND);var chance:float=catalog.trophy_chance;catalog.trophy_chance=1.0
	var won:=Common.strike(game,1,-1);catalog.trophy_chance=chance
	if not check(won and game.encounter.cleared() and game.enemy_hazards.is_empty() and game.battlefield.matriarch_mask==0,"ordinary victory retires surviving brood and temporary rows"):return
	game.flush_kill_rewards()
	if not check(game.inventory_floor_snapshot(actor).any(func(drop):return drop.item=="boss_mystery_seed") and game.inventory_floor_snapshot(actor).any(func(drop):return drop.item==game.Items.part_id(game.Parts.monster_part(Rules.KIND))),"original trophy and seed reward identity preserved"):return

func openings(game:Node)->void:
	if not check(Case.start(game),"fresh nursery for snap checks"):return
	var actor:Dictionary=game.players[1]
	for slot in [0,2]:
		actor.pos=Rules.rib_center(slot)
		Common.reset_hp(actor)
		# Exercise a real center strike under a reproducible host commitment.
		if slot==0:
			for i in 128:
				var pattern:=Rules.chosen_pattern(game.participation.seed(),game.enemy_hazard_serial+1,slot)
				if Rules.rib_hit(slot,pattern,actor.pos):break
				game.enemy_hazard_serial+=1
		if not check(Case.request_cast(game,Hazards.RIB,1),"commit a volley around the player"):return
		var rib:=Case.entry(game,Hazards.RIB)
		if not check(rib.slot==slot,"target the occupied sector"):return
		var old:=rib.duplicate(true)
		old.erase("pattern")
		if not check(Hazards.valid(old) and not Hazards.covers(old,actor.pos),"unpatterned old casts load without restoring invisible center damage"):return
		old.pattern=Rules.PATTERNS+1
		if not check(not Hazards.valid(old),"reject invalid saved layout"):return
		if slot==0:
			Common.advance(game,int(rib.activate)-40)
			if not check(Common.hp(actor)==100 and not rib.started,"center is safe until the slam"):return
			Common.advance(game,int(rib.activate)+150)
			if not check(rib.raised and Common.hp(actor)<100 and rib.wave.contacts.size()==1,"standing at exact center takes one committed hit"):return
		else:
			var safe:=Case.opening(rib,0)
			actor.pos=safe
			Common.advance(game,int(rib.activate)+150)
			if not check(rib.raised and Common.hp(actor)==100 and rib.wave.contacts.is_empty() and actor.pos.is_equal_approx(safe) and not game.battlefield.occupied(safe,.40),"omitted socket takes neither damage nor displacement"):return

func extra_attacks(game:Node)->void:
	if not check(Case.start(game),"fresh nursery for root attacks"):return
	var actor:Dictionary=game.players[1]
	game.tactics.position=Vector3.ZERO
	for attack:String in [Rules.CRUSH,Rules.LANCE]:
		actor.pos=Vector3.RIGHT*3.;Common.reset_hp(actor)
		if not check(Case.request_cast(game,attack,1),"actual cast "+attack):return
		var root_hit:=Case.entry(game,attack)
		if not check(Fight.valid_saved(game) and Hazards.valid_saved(game) and Hazards.covers(root_hit,actor.pos),"valid exact root commitment "+attack):return
		var exit_point:=Fight.escape(game,root_hit,actor.pos,int(root_hit.activate)-int(root_hit.launch))
		if not check(exit_point.is_finite() and Common.walk(game,1,exit_point,int(root_hit.activate)-25),"walk out of "+attack):return
		Common.advance(game,int(root_hit.activate)+40)
		if not check(root_hit.wave.contacts.is_empty() and Common.hp(actor)==100,"no tracking after warning "+attack):return
		actor.pos=Vector3.RIGHT*2.
		if not check(Case.request_cast(game,attack,1),"repeat "+attack):return
		root_hit=Case.entry(game,attack)
		Common.advance(game,root_hit.activate-40)
		if not check(Common.hp(actor)==100,"no early contact "+attack):return
		Common.advance(game,root_hit.activate+120)
		if not check(Common.hp(actor)<100 and root_hit.wave.contacts.size()==1,"one real contact "+attack):return
