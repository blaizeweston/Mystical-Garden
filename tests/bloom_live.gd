extends SceneTree
const Case=preload("res://tests/support/bloom_case.gd")
const Common=preload("res://tests/support/orchard_case.gd")
const Rules=preload("res://bloom_moves.gd")
const Fight=preload("res://bloom_fight.gd")
const Hazards=preload("res://bloom_hazards.gd")
const Clock=preload("res://combat_clock.gd")
const Outgoing=preload("res://outgoing_hits.gd")
const Garden=preload("res://bloom_arena_visuals.gd")
var failed:=false

func _initialize()->void:call_deferred("run")
func check(ok:bool,detail:String)->bool:
	if not ok:failed=true;printerr("FAIL Bloom solo: ",detail)
	else:print("PASS ",detail)
	return ok

func run()->void:
	if not Common.isolated("bloom_live"):printerr("FAIL: disposable profile required");quit(1);return
	var game:Node=load("res://world.tscn").instantiate()
	var base:="user://release-fixtures/bloom-"+Crypto.new().generate_random_bytes(8).hex_encode()
	game.progress.path=base+".garden";game.local_character.path=base+".character";game.guest_character.path=base+".guest";game.settings_path=base+".settings"
	root.add_child(game);game.set_process(false);game.set_physics_process(false)
	Clock.begin_stepped(28000);exercise(game);Clock.end_stepped();game.free()
	if not failed:print("PASS: rooted Bloom ordinary encounter, sequenced rings and meeting cones, all phases, individual and mass regrowth, real contacts and victory")
	quit(1 if failed else 0)

func advance_alive(game:Node,due:int)->void:
	# Between assertions keep the controller's fixture actor alive; actual
	# contact assertions below never use invincibility or fabricated hits.
	while Clock.now()<due and game.participation.active():
		if Common.hp(game.players[1])<45:Common.reset_hp(game.players[1])
		Common.step(game)

func center_matches(game:Node,lane:Dictionary)->bool:
	var cues:Array=game.attack_hints_snapshot().filter(func(h):return h.role=="bloom_pose" and h.actor==-1)
	return cues.size()==1 and cues[0].pose=="bloom_cones" and is_equal_approx(cues[0].total,(lane.activate-lane.launch)*.001) and is_equal_approx(cues[0].elapsed,(Clock.now()-lane.launch)*.001)

func exercise(game:Node)->void:
	if not check(Case.start(game),"normal rare boss selector enters rooted Bloom floor"):return
	var actor:Dictionary=game.players[1]
	if not check(game.tactics.position==Vector3.ZERO and game.tactics.boss_phase==Rules.OPENING and game.battlefield.connected() and is_equal_approx(float(game.battlefield.generated.layout.clearings[0].radius),Rules.ARENA_RADIUS) and Fight.valid_saved(game),"small connected floor, central fixed body and six valid anchor bodies"):return
	for slot in Rules.ANCHOR_COUNT:
		if not check(game.encounter.position(slot).is_equal_approx(Rules.anchor(slot)) and game.encounter.scout(slot).summoned,"targetable encounter-only guardian at anchor "+str(slot)):return
	game._process(.05)
	if not check(Case.garden_view(game.stage,Rules.OPENING) and range(Rules.ANCHOR_COUNT).all(func(slot):return Case.bed_state(game.stage,slot,1)),"ordinary entry draws aligned living beds, exact floor and nonphysical root garden"):return
	var garden:Node=game.stage.terrain.get_node("BloomRootGarden")
	var seed_value:int=game.battlefield.configured_key.z
	var sites:=Garden.flower_sites(seed_value)
	if not check(sites==Garden.flower_sites(seed_value) and sites.size()>180 and sites.all(func(s):return s.at.length()+s.size<Rules.ARENA_RADIUS and s.size<.30 and (s.slot<0 or s.at.distance_to(Rules.anchor(s.slot))>1.0)),"repeatable, low, bounded flowers surround rather than fill the six guardian sockets"):return
	for slot in Rules.ANCHOR_COUNT:
		var a:=Rules.anchor(slot).normalized();var b:=Rules.anchor((slot+1)%Rules.ANCHOR_COUNT).normalized()
		if not check(game.battlefield.clear_line(a*4.0,b*4.0,.34) and game.battlefield.clear_line(a.lerp(b,.5).normalized()*11.1,a.lerp(b,.5).normalized()*4.0,.34),"inner walkway and inter-bed radial route "+str(slot)):return
	actor.pos=Case.at_ring(4.2)
	if not check(Common.strike(game,1,-1),"ordinary spear reaches the central flower from its melee frontage"):return
	actor.pos=Case.at_ring(3.4);Common.reset_hp(actor)
	if not check(Case.lock_phase(game,"bloom_rings",Rules.OPENING),"opening commits complete outward ring sequence"):return
	var first:=Case.ring(game,0);var second:=Case.ring(game,1);var third:=Case.ring(game,2);var fourth:=Case.ring(game,3)
	if not check(not first.is_empty() and not second.is_empty() and not third.is_empty() and not fourth.is_empty() and Hazards.valid_saved(game),"four exact contiguous committed bands with valid contact receipts"):return
	if not check(game.attack_hints_snapshot().filter(func(h):return h.role=="bloom_ring").size()==1 and Rules.contains_ring(4.2,7.0,Vector3(7,0,0)) and not Rules.contains_ring(7.0,9.65,Vector3(7,0,0)),"only the current band warns and shared boundary belongs to its inner band"):return
	Common.advance(game,int(first.activate)-35);var before:=Common.hp(actor)
	if not check(not first.started and before==100,"inner ring does not deal damage before deadline"):return
	Common.advance(game,first.activate)
	if not check(first.started and Common.hp(actor)<before and first.wave.contacts.size()==1,"inner band applies real single contact at release"):return
	before=Common.hp(actor);Common.advance(game,int(first.activate)+120)
	if not check(Common.hp(actor)==before and first.wave.contacts.size()==1,"same ring cannot hit again while its presentation decays"):return
	Common.reset_hp(actor);actor.pos=Case.at_ring(5.6)
	if not check(Common.walk(game,1,Case.at_ring(3.5),int(second.activate)-75),"normal movement crosses back into the already-fired inner band before the next ring"):return
	before=Common.hp(actor);Common.advance(game,int(second.activate)+40)
	if not check(Common.hp(actor)==before and second.wave.contacts.is_empty(),"second ring clears behind itself and cannot replay an earlier band"):return
	# The fourth actual contact confirms every sequence definition, including
	# the distant edge; the second lane was tested as an actual miss.
	for entry in [third,fourth]:
		actor.pos=Case.at_ring((float(entry.inner)+float(entry.radius))*.5);Common.reset_hp(actor)
		Common.advance(game,int(entry.activate)-35);before=Common.hp(actor)
		if not check(before==100 and not entry.started,"outer ring warns without early contact, band "+str(entry.band)):return
		Common.advance(game,entry.activate)
		if not check(Common.hp(actor)<before and entry.wave.contacts.size()==1,"outer band hits once at marked time and footprint "+str(entry.band)):return
	Common.reset_hp(actor);Common.advance(game,int(fourth.until)+30)
	actor.pos=Case.at_ring(4.0)
	if not check(Common.on_recovery(game) and Common.strike(game,1,-1),"ring recovery exposes the central flower to actual melee punishing contact"):return
	Outgoing.hit_world(game,1,-1,actor.pos,{"affinity_hp":1,"damage":0.0,"knockback":9.0},Clock.now())
	if not check(game.tactics.position==Vector3.ZERO,"central flower resists ordinary displacement even in recovery"):return
	Common.reset_hp(actor)
	if not check(Case.lock_phase(game,"bloom_cones",Rules.OPENING),"opening first cone beat"):return
	var lanes:=Case.lanes(game)
	if not check(lanes.size()==1 and lanes[0].source_commitment.slot==0,"one committed lane uses the first stable anchor"):return
	var lane:Dictionary=lanes[0];actor.pos=Case.midpoint(lane)
	if not check(lane.activate-lane.launch==1000 and center_matches(game,lane),"one-second link and center share a deadline"):return
	var invalid:=lane.duplicate(true);invalid.erase("cadence")
	if not check(not Hazards.valid(invalid),"old timing cannot be mixed with a new deadline"):return
	Common.advance(game,int(lane.activate)-40);before=Common.hp(actor)
	if not check(before==100 and not lane.started and not lane.wave.contacts.size(),"moving cone fronts are countdown only"):return
	Common.advance(game,lane.activate)
	if not check(Common.hp(actor)<before and lane.wave.contacts.size()==1,"full paired lane strikes when fronts meet"):return
	Common.reset_hp(actor);actor.pos=Case.at_ring(6.5)
	Common.advance(game,int(lane.until)+50)
	if not check(Case.lock_phase(game,"bloom_cones",Rules.OPENING) and Case.lanes(game).size()==1 and Case.lanes(game)[0].source_commitment.slot==1,"next beat advances exactly one anchor"):return
	actor.pos=Case.at_ring(4.0);Common.reset_hp(actor)
	if not check(Common.hit_to(game,1,floori(float(game.encounter_health())*.64)),"actual outgoing damage crosses middle threshold"):return
	if not check(Case.lock_phase(game,"bloom_cones",Rules.MIDDLE),"middle commits opposite cone pair"):return
	lanes=Case.lanes(game)
	if not check(lanes.size()==2 and (int(lanes[0].source_commitment.slot)+3)%6==int(lanes[1].source_commitment.slot),"two actual opposite anchors remain fixed"):return
	actor.pos=Case.midpoint(lanes[0]);Common.reset_hp(actor)
	Common.advance(game,int(lanes[0].launch)+300)
	var route:=Fight.safe_from(game,actor.pos,lanes,Rules.LANE_WINDUP_MS-300)
	if not check(route.is_finite() and Common.walk(game,1,route,int(lanes[0].activate)-60),"walk clear of opposed lanes after 300 ms of reaction time"):return
	before=Common.hp(actor);Common.advance(game,int(lanes[0].activate)+40)
	if not check(Common.hp(actor)==before,"safe lateral route receives no meeting-time contact"):return
	game._process(.05)
	if not check(is_same(garden,game.stage.terrain.get_node("BloomRootGarden")) and Case.garden_view(game.stage,Rules.MIDDLE),"middle phase preserves the same floor and garden resources"):return
	if not check(Common.walk(game,1,route.normalized()*4.0,Clock.now()+900) and Common.strike(game,1,-1),"clear cone retreat permits real melee return in recovery"):return
	Common.advance(game,int(lanes[0].until)+50)
	if not check(Case.lock_phase(game,"bloom_cones",Rules.MIDDLE),"next middle pair locks"):return
	lanes=Case.lanes(game);var cut_slot:int=lanes[0].source_commitment.slot;var other:Dictionary=lanes[1]
	var previous_token:int=game.encounter.token(cut_slot);var drop_count:int=game.wild_item_drops.size();var kill_count:int=game.encounter_kill_records.size()
	if not check(Case.cut(game,1,cut_slot),"actual spear targets guardian, lethal admitted contact cuts it without displacement"):return
	game._process(.05)
	if not check(Case.bed_state(game.stage,cut_slot,0),"accepted guardian death opens its specific soil socket"):return
	if not check(not game.encounter.alive(cut_slot) and Case.lanes(game).size()==1 and is_same(Case.lanes(game)[0],other) and game.wild_item_drops.size()==drop_count and game.encounter_kill_records.size()==kill_count,"death cancels only its own lane, retains committed opposite and awards no resources or familiarity"):return
	actor.pos=Case.midpoint(lanes[0]);Common.reset_hp(actor)
	Common.advance(game,other.activate)
	if not check(Common.hp(actor)==100,"dead guardian's former lane is safe at the original deadline"):return
	var regrow:int=game.encounter.scout(cut_slot).bloom_guardian.regrow_at
	actor.pos=Case.at_ring(6.9);advance_alive(game,regrow-Rules.REGROW_BUD_MS+100)
	if not check(not game.encounter.alive(cut_slot) and game.attack_hints_snapshot().any(func(h):return h.role=="bloom_regrow" and h.to==Rules.pack(Rules.anchor(cut_slot))),"dim bud begins before the actual independent revival"):return
	advance_alive(game,regrow)
	if not check(game.encounter.alive(cut_slot) and game.encounter.token(cut_slot)!=previous_token and game.encounter.position(cut_slot).is_equal_approx(Rules.anchor(cut_slot)) and game.encounter.hp(cut_slot)==Fight.max_guardian_hp(game,false),"guardian grows back as a fresh life at the exact former anchor"):return
	game._process(.05)
	if not check(Case.bed_state(game.stage,cut_slot,1),"regrowth restores that bed's life presentation"):return
	Common.reset_hp(actor)
	# Arrange two cut guardians and a wounded living one shortly before
	# the final threshold; all changes still enter through accepted contact.
	actor.pos=Case.at_ring(4.0)
	if not check(Case.lock_phase(game,"bloom_cones",Rules.MIDDLE),"final-threshold setup during a live middle beat"):return
	if not check(Case.cut(game,1,0) and Case.cut(game,1,2),"two independent cut guardians before final pulse"):return
	var live_token:int=game.encounter.token(3)
	Outgoing.hit_world(game,1,3,actor.pos,{"affinity_hp":3,"damage":0.0,"knockback":3.0},Clock.now())
	actor.pos=Case.at_ring(4.0);Common.reset_hp(actor)
	if not check(Common.hit_to(game,1,floori(float(game.encounter_health())*.29)),"actual boss contact crosses final threshold"):return
	if not check(Case.lock_phase(game,"bloom_restore",Rules.MIDDLE),"actual final root pulse charges before phase changes"):return
	var due:int=game.tactics.strike_at
	if not check(game.attack_hints_snapshot().any(func(h):return h.role=="bloom_restore" and not h.active),"visible non-damaging restoration tell"):return
	var dead_tokens:Dictionary={}
	for slot in Rules.ANCHOR_COUNT:
		if not game.encounter.alive(slot):dead_tokens[slot]=game.encounter.token(slot)
	# No ordinary regrowth may race the committed common transition.
	if not check(not dead_tokens.is_empty(),"at least one cut life waits for the common restoration"):return
	before=Common.hp(actor);Common.advance(game,due)
	if not check(game.tactics.boss_phase==Rules.FINAL and Common.hp(actor)==before and game.encounter.living_scout_count()==6 and Fight.valid_saved(game),"final pulse restores six guardians without damage or terrain movement"):return
	game._process(.05)
	if not check(is_same(garden,game.stage.terrain.get_node("BloomRootGarden")) and Case.garden_view(game.stage,Rules.FINAL) and range(Rules.ANCHOR_COUNT).all(func(slot):return Case.bed_state(game.stage,slot,2)),"final restoration enhances all six bed sockets without a floor rebuild"):return
	for slot in Rules.ANCHOR_COUNT:
		if not check(game.encounter.hp(slot)==Fight.max_guardian_hp(game,true) and game.encounter.scout(slot).bloom_guardian.enhanced and (not dead_tokens.has(slot) or game.encounter.token(slot)!=dead_tokens[slot]),"final enhanced guardian full HP and correct life identity "+str(slot)):return
	if not check(game.encounter.token(3)==live_token,"healthy survivor keeps its existing life when restored"):return
	actor.pos=Case.at_ring(6.3);Common.reset_hp(actor)
	if not check(Case.lock_phase(game,"bloom_cones",Rules.FINAL),"final enhanced trio locks"):return
	lanes=Case.lanes(game);var repeats:=Case.lanes(game,true)
	if not check(lanes.size()==3 and repeats.size()>=1 and (int(lanes[0].source_commitment.slot)+2)%6==int(lanes[1].source_commitment.slot) and (int(lanes[1].source_commitment.slot)+2)%6==int(lanes[2].source_commitment.slot),"three 120-degree anchors with independent enhancement mix"):return
	var extended:Dictionary=lanes.filter(func(e):return e.enhancement=="extended")[0]
	var repeated:Dictionary=repeats[0]
	if not check(repeated.activate-extended.activate==1100 and repeated.activate-repeated.launch==800 and center_matches(game,extended),"first charge ends before the separately warned echo"):return
	var side:Vector3=Vector3(extended.shape.to).normalized().cross(Vector3.UP)
	actor.pos=Case.midpoint(extended)+side*1.78
	if not check(Hazards.covers(extended,actor.pos) and not Rules.contains_lane(Rules.lane(extended.source_commitment.slot),actor.pos) and extended.shape.meet<Rules.LANE_MEET,"extended inward cone really enlarges reach and changes meeting point"):return
	if not check(not game.attack_hints_snapshot().any(func(h):return h.role=="bloom_lane" and h.enhancement=="repeat_hit"),"repeat is not visually active before its separate warning"):return
	Common.advance(game,int(extended.activate)-40);before=Common.hp(actor)
	Common.advance(game,extended.activate)
	if not check(Common.hp(actor)<before and extended.wave.contacts.size()==1,"actual extended-only footprint applies accepted HP contact"):return
	Common.reset_hp(actor);actor.pos=Case.midpoint(repeated)
	Common.advance(game,int(repeated.launch)+40)
	if not check(center_matches(game,repeated),"center restarts its charge on the echo deadline"):return
	if not check(game.attack_hints_snapshot().any(func(h):return h.role=="bloom_lane" and h.enhancement=="repeat_hit" and h.width==Rules.REPEAT_WIDTH) and repeated.damage<extended.damage,"smaller delayed echo has its independent captured warning and damage"):return
	Common.advance(game,int(repeated.activate)-40);before=Common.hp(actor)
	Common.advance(game,repeated.activate)
	if not check(Common.hp(actor)<before and repeated.wave.contacts.size()==1,"delayed echo hits only at its own meeting-time deadline"):return
	Common.reset_hp(actor);actor.pos=Case.at_ring(4.0)
	Common.advance(game,int(repeated.until)+50)
	if not check(Case.lock_phase(game,"bloom_cones",Rules.FINAL),"next final beat advances the enhancement pattern"):return
	lanes=Case.lanes(game);repeats=Case.lanes(game,true)
	var cancelled:Dictionary=repeats[0];var repeat_slot:int=cancelled.source_commitment.slot;var old_final_token:int=game.encounter.token(repeat_slot)
	actor.pos=Case.at_ring(10.6);Common.reset_hp(actor)
	Common.advance(game,int(lanes[0].activate)+50)
	if not check(Case.cut(game,1,repeat_slot) and not game.enemy_hazards.any(func(e):return e.id==cancelled.id),"cut after initial contact cancels only the still-pending delayed echo"):return
	actor.pos=Case.midpoint(cancelled);Common.reset_hp(actor)
	Common.advance(game,int(cancelled.activate)+40)
	if not check(Common.hp(actor)==100,"former delayed lane stays safe at its captured meeting time"):return
	var final_regrow:int=game.encounter.scout(repeat_slot).bloom_guardian.regrow_at
	actor.pos=Case.at_ring(6.8);advance_alive(game,final_regrow)
	if not check(game.encounter.alive(repeat_slot) and game.encounter.token(repeat_slot)!=old_final_token and game.encounter.scout(repeat_slot).bloom_guardian.enhanced and game.encounter.hp(repeat_slot)==Fight.max_guardian_hp(game,true),"individual regrowth after final pulse retains its enhanced state"):return
	actor.pos=Case.at_ring(4.0);Common.reset_hp(actor)
	for _i in 1500:
		if Common.on_recovery(game):break
		if Common.hp(actor)<45:Common.reset_hp(actor)
		Common.step(game)
	Common.reset_hp(actor)
	if not check(Common.on_recovery(game) and Common.hit_to(game,1,6) and Common.strike(game,1,-1) and not game.encounter.alive(-1),"actual final melee contact confirms defeat in punish window"):return
	if not check(game.encounter.cleared() and game.encounter.living_scout_count()==0 and game.enemy_hazards.is_empty(),"boss defeat retires all guardian threats and pending casts"):return
	game.flush_kill_rewards()
	if not check(game.encounter_kill_records.any(func(kill):return int(kill.kind)==Rules.KIND) and game.wild_item_drops.any(func(drop):return drop.stack.item=="boss_mystery_seed"),"original Nameless boss identity and opaque ancient seed reward remain"):return
