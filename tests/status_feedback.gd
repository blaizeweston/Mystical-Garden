extends SceneTree
const WorldViewCase = preload("res://tests/support/world_presentation_case.gd")
const OutgoingHits = preload("res://outgoing_hits.gd")
const HitSession = preload("res://network_session.gd")
const Conditions = preload("res://player_hit_conditions.gd")
const Protection = preload("res://player_protection.gd")
const Visuals = preload("res://visual_preferences.gd")

const ExpeditionCase = preload("res://tests/support/expedition_case.gd")

const PlayerVitals = preload("res://player_vitals.gd")
const Status=preload("res://combat_status.gd")
const Ranger=preload("res://ranger_combat.gd")
const Frost=preload("res://frost_combat.gd")
const Builds=preload("res://affinity_build.gd")
const Events=preload("res://combat_action_events.gd")
var failed:=false
func check(ok: bool,message: String):
 if not ok:failed=true;printerr("FAIL status feedback: ",message)
func _initialize():
 call_deferred("run")
func run():
 var game=load("res://world.tscn").instantiate();var token:=str(Time.get_ticks_usec())
 game.progress.path="res://.godot/status-"+token;game.local_character.path=game.progress.path+".character";root.add_child(game)
 game.set_process(false);game.set_physics_process(false);WorldViewCase.component(game,"combat").set_process(false)
 var p: Dictionary=game.players[1];ExpeditionCase.set_membership(game, p, true);p[PlayerVitals.STATE] = p[PlayerVitals.STATE].with_hp(100);p.pos=Vector3(0,0,-1);p.frame=2
 var tree=game.Classes.connected_tree(2);p.character[tree.profile_key]=tree.state(["wildstalker"])
 game.battlefield.configure(0,1);preload("res://tests/support/terrain_case.gd").walls(game.battlefield,[]);game.encounter.set_hp(-1, 80);game.tactics.position=Vector3(0,0,1);game.enemy_traits.clear();game.encounter.clear_scouts();game.tactics.winding_up=false
 var now:=Time.get_ticks_msec();p[Conditions.STATE] = p[Conditions.STATE].with_slow_until(now+4000)
 var stats: Dictionary={"damage":1.0,"reach":4.0,"knockback":-.35,"ranger_direct_hit":true}
 check(Ranger.track(game,1,p,-1,1,now),"a source-owned Tracked Prey record is accepted")
 Status.sync(game,now)
 check(not Ranger.active_prey(game,game.enemy_traits,now).is_empty(),"the current Tracked Prey lifetime is active")
 var events:=Status.snapshot(game,now);var marks: Array=events.filter(func(e):return e.shape==Ranger.PREY)
 check(marks.size()==1 and events.any(func(e):return e.form=="player" and e.shape=="slow"),"Tracked Prey icon and slowed player callout")
 var mark_id: int=marks[0].id;var count: int=game.combat_event_serial;Status.sync(game,now+1)
 check(game.combat_event_serial==count,"no per-frame event spam")
 # The status renderer needs the rendered actor, not a terrain rebuild of the
 # deliberately bare collision fixture (which has no authored exit gate).
 game.stage.foe.position=game.stage.WILD_OFFSET+game.tactics.position;game.stage.foe.show()
 var fx=WorldViewCase.component(game,"combat");fx.sync(game.combat_events_snapshot(),[],"status-test",p.pos);fx.statuses.step(.016)
 check(fx.statuses.active.has(mark_id),"renderer creates a persistent Tracked Prey icon")
 var icon: Dictionary=fx.statuses.active[mark_id];game.stage.foe.position.x+=.5;fx.statuses.step(.016)
 check(absf(icon.node.position.x-game.stage.foe.position.x)<.5,"icon follows rendered monster")
 var hp: int=game.enemy_health();OutgoingHits.hit_world(game, HitSession.peer_for(p), -1, p.pos, stats, now+2);Status.sync(game,now+2)
 check(not game.combat_events_snapshot().any(func(e):return e.kind=="status" and e.id==mark_id),"late-join snapshot excludes a consumed Tracked Prey")
 check(not game.enemy_traits.has(Ranger.PREY) and hp-game.enemy_health()==20,"eligible contact consumes Tracked Prey and grants its damage once")
 check(game.combat_events.any(func(e):return e.kind=="proc" and e.shape=="Tracked Prey triggered"),"consumption has its own effect")
 fx.sync(game.combat_events_snapshot(),[],"status-test",p.pos)
 check(not fx.statuses.active.has(mark_id),"consumed icon removed immediately")
 fx.statuses.consume(marks[0]);check(not fx.statuses.active.has(mark_id),"late old snapshot cannot resurrect consumed Tracked Prey")
 check(Ranger.track(game,1,p,-1,2,now+3),"a later cast may grant a fresh Tracked Prey record")
 Status.sync(game,now+3);check(Status.snapshot(game,now+3).any(func(e):return e.shape==Ranger.PREY),"fresh source-owned status is visible")
 game.combat_events.clear();check(Status.snapshot(game,now+4).size()>=2 and game.combat_events_snapshot().any(func(e):return e.kind=="status"),"active statuses survive transient event eviction for late joiners")
 p[Conditions.STATE] = p[Conditions.STATE].cleanse_slow();game.enemy_traits.erase(Ranger.PREY);Status.sync(game,now+5)
 check(not Status.snapshot(game,now+5).any(func(e):return e.shape in [Ranger.PREY,"slow"]),"cleansing and consumption remove live state")
 p[Conditions.STATE] = p[Conditions.STATE].with_slow_until(now+20);Status.sync(game,now+10);Status.sync(game,now+21)
 check(not Status.snapshot(game,now+21).any(func(e):return e.shape=="slow"),"timed expiry clears status independently of text")
 var material: Dictionary=Builds.slot("form",game.Items.get_item("plant_part_plant_frostbell").legacy_part)
 var frost_event: RefCounted=Events.begin(game,1,"form",material,Frost.QUALITY.ordinary,["weapon_contact"],now+5000)
 Frost.apply(game,frost_event,-1,1,now+22);Status.sync(game,now+22)
 check(Status.snapshot(game,now+22).any(func(e):return e.shape=="brittle"),"a current Frost contribution displays Brittle")
 fx.sync(game.combat_events_snapshot(),[],"status-test",p.pos)
 var brittle_id:int=Status.snapshot(game,now+22).filter(func(e):return e.shape=="brittle")[0].id
 var mark=fx.statuses.active[brittle_id].mark
 check(mark.material_override.get_shader_parameter("stacks")==1,"one actual stack gives one crystal")
 Frost.apply(game,frost_event,-1,2,now+23);Status.sync(game,now+23)
 fx.sync(game.combat_events_snapshot(),[],"status-test",p.pos)
 check(not fx.statuses.active.has(brittle_id),"rupture retires the earlier body marking")
 check(fx.active.values().any(func(e):return e.has("mist") and e.family=="rupture"),"confirmed rupture owns its single local mist batch")
 check(Frost.state(game.tactics.memory,now+23).is_empty() and game.combat_events.any(func(e):return e.kind=="ability" and e.shape=="frost_rupture"),"three current Frost contributions rupture and consume the stacks visibly")
 game.encounter.clear_scouts();game.encounter.register_scout(game.make_scout(0,Vector3(1,0,1),0));game.encounter.set_hp(0, 80);game.encounter.scout(0).pos=Vector3(1,0,1);game.encounter.scout(0).engaged=false;game.effect_timeline.clear_native()
 var secondary: Dictionary={"damage":2,"reach":4.0}
 for kind in ["echo","link","chorus"]:
  game.Traits.queue_hit(game,p,0,secondary,now,20,false,game.tactics.position,kind)
  hp=game.encounter.hp(0);game.effect_timeline.advance_native(game.native_effects_world,now+25)
  check(game.encounter.hp(0)<hp and game.combat_events.any(func(e):return e.kind=="proc" and e.shape==kind),"confirmed "+kind+" hit has a matching effect")
 game.combat_events.clear();game.Traits.queue_hit(game,p,0,secondary,now,20,false,game.tactics.position,"echo")
 var replacement: Dictionary=game.make_scout(0,game.encounter.scout(0).pos,0)
 game.encounter.register_scout(replacement, 0);game.effect_timeline.advance_native(game.native_effects_world,now+25)
 check(not game.combat_events.any(func(e):return e.kind=="proc"),"stale delayed attack cannot show a false proc on a new enemy")
 Frost.apply(game,frost_event,0,1,now+30);Status.sync(game,now+30);game.encounter.set_hp(0, 0);Status.sync(game,now+31)
 check(not Status.snapshot(game,now+31).any(func(e):return e.form=="enemy" and e.combo==0),"dead enemy loses status")
 persistent_feedback(game,fx,p,now+50)
 fx.clear();check(fx.statuses.active.is_empty(),"floor cleanup clears status nodes")
 var pending: Dictionary={"kind":"status","shape":"slow","form":"player","id":32000,"combo":99000,"duration":.5,"age":0.0,"height":2.35,"color":"95d7ed"}
 fx.statuses.consume(pending);fx.statuses.step(.1)
 check(fx.statuses.active.has(pending.id) and not fx.statuses.active[pending.id].node.visible,"short status waits for an out-of-order actor snapshot")
 var remote:=Node3D.new();game.stage.add_child(remote);remote.position=game.stage.WILD_OFFSET+p.pos;game.stage.avatars[pending.combo]=remote
 fx.statuses.step(.1)
 check(fx.statuses.active.has(pending.id) and fx.statuses.active[pending.id].node.visible and fx.statuses.active[pending.id].label.text=="Slowed","pending callout attaches when the avatar arrives")
 fx.statuses.step(.4)
 check(not fx.statuses.active.has(pending.id),"waiting for the avatar does not prolong the status")
 game.stage.avatars.erase(pending.combo);remote.queue_free()
 game.queue_free();await process_frame
 card_preparations()
 await process_frame
 if not failed:print("PASS: status transitions, consumed Tracked Preys, brittle, true delayed procs, stale targets, renderer following, eviction, expiry and cleanup")
 quit(1 if failed else 0)


func card_effects(game: Node, now: int) -> Dictionary:
 Status.sync(game, now)
 var result := {}
 for event: Dictionary in Status.snapshot(game, now):
  if event.form == "player" and event.combo == 1 and Status.CARD_STATUS_COLORS.has(event.shape):
   result[event.shape] = event
 return result


func card_preparations() -> void:
 var c := preload("res://tests/support/affinity_card_case.gd").new()
 c.create(self)
 var game: Node = c.game
 var player: Dictionary = game.players[1]
 var now := preload("res://combat_clock.gd").now()
 var storm = preload("res://storm_affinity.gd")
 var vital = preload("res://vital_combat.gd")
 var thorn = preload("res://thorn_affinity.gd")

 c.equip(1,"frost")
 c.own(1,["shatter_rhythm"])
 for slot in [0,1]:
  var rupture := c.action(1,"catalyst")
  rupture.native_slot = slot
  Frost.apply(game,rupture,-1,3,now)
 var shown := card_effects(game,now)
 check(shown.get("shatter_rhythm",{}).get("reach",0)==2,"both prepared class slots share one Shatter Rhythm cue")
 for slot in [0,1]:
  var spend := c.action(1,"catalyst")
  spend.native_slot = slot
  Frost.apply(game,spend,-1,1,now)
  shown = card_effects(game,now)
  check(shown.get("shatter_rhythm",{}).get("reach",0)==1-slot,"each class slot independently retires its preparation")

 c.reset()
 c.equip(1,"water",["form"])
 c.own(1,["refreshing_strikes"])
 var water = preload("res://water_combat.gd")
 var water_hit := c.action(1,"form")
 water.drench(game,water_hit,-1)
 check(card_effects(game,now).has("refreshing_strikes"),"a real Water basic hit shows the pending Surge heal")
 for hit in 6:water.drench(game,water_hit,-1)
 check(not card_effects(game,now).has("refreshing_strikes"),"the admitted Surge spends the visible heal")

 c.reset()
 c.equip(1,"vital")
 c.own(1,["blooming_strength","renewed_vigor","harvest"])
 vital.grant(game,c.action(1,"core"),1,0)
 vital.grant(game,c.action(1,"catalyst"),1,0)
 var active = preload("res://card_active_actions.gd")
 active.command(game,1,player,active.request(game,player,"harvest",Vector2.UP,42))
 shown = card_effects(game,now)
 check(shown.has_all(["blooming_strength","renewed_vigor","harvest"]),"self Vital grants and the accepted Harvest toggle each show their own cue")
 var traveler := Node3D.new()
 game.stage.add_child(traveler)
 traveler.position = game.stage.WILD_OFFSET + player.pos
 game.stage.avatars[1] = traveler
 var fx: Node3D = WorldViewCase.component(game,"combat")
 fx.sync(shown.values(),[],"combined-card-effects",player.pos)
 fx.statuses.step(.10)
 var part_angles := []
 var mote_count := 0
 for item: Dictionary in fx.statuses.active.values():
  if not item.has("aura"):continue
  var motes := item.aura.get_child(0) as CPUParticles3D
  if motes.emitting:mote_count += motes.amount
  part_angles.append(snappedf(item.aura.rotation.y,.05))
 check(part_angles.size()==3 and part_angles.count(part_angles[0])==1 and absf(part_angles[1]-part_angles[2])>1 and mote_count>0 and mote_count<=9,"three simultaneous card effects share the particle budget and occupy separate arcs")
 check(card_effects(game,now+6000).has_all(["blooming_strength","renewed_vigor"]),"paused affinity time keeps real Vital benefits visible")
 c.Clock.advance(game,7.0)
 shown = card_effects(game,now+6000)
 check(shown.has("harvest") and not shown.has("blooming_strength") and not shown.has("renewed_vigor"),"only enabled Harvest survives expiration of actual Vitality")

 c.reset()
 c.equip(1,"thorn")
 c.own(1,["barbed_momentum"])
 thorn.patch(game,c.action(1,"catalyst"),game.tactics.position,1.0,now)
 check(card_effects(game,now).has("barbed_momentum"),"actual Catalyst Bleed shows Barbed Momentum")
 thorn.capture_attack(game,player,{},now)
 check(not card_effects(game,now).has("barbed_momentum"),"capturing the next basic removes Barbed Momentum")

 c.reset()
 c.equip(1,"storm")
 c.own(1,["ionized_rhythm","spellcharge"])
 var hit := {"enemy":-1,"origin":Vector3.ZERO,"point":game.tactics.position}
 c.action(1,"catalyst").publish(game,"class_contact","native","leader",now,hit)
 check(card_effects(game,now).has("spellcharge"),"Storm class contact prepares visible Spellcharge")
 c.action(1,"form").publish(game,"weapon_contact","basic","leader",now+10,hit)
 shown = card_effects(game,now+10)
 check(shown.has("ionized_rhythm") and not shown.has("spellcharge"),"accepted arc consumes Spellcharge and starts Ionized Rhythm")
 var tempo: Dictionary = player[storm.TEMPO]
 check(not card_effects(game,tempo.until).has("ionized_rhythm"),"the tempo cue stops at its actual deadline")

 c.reset()
 c.equip(1,"void")
 c.own(1,["dark_echo"])
 c.action(1,"catalyst").publish(game,"class_action","offense","",now,{"response":"compression","enemies":[-1],"center":Vector3.ZERO})
 check(card_effects(game,now).has("dark_echo"),"a real compression response starts the Dark Echo cue")
 c.action(1,"form").publish(game,"weapon_contact","basic","leader",now,hit)
 check(not card_effects(game,now).has("dark_echo"),"the subsequent compression retires its claimed echo")
 c.action(1,"catalyst").publish(game,"class_action","offense","",now,{"response":"compression","enemies":[-1],"center":Vector3.ZERO})
 player[preload("res://player_lifecycle.gd").STATE]=preload("res://player_lifecycle.gd").start_life()
 check(not card_effects(game,now).has("dark_echo"),"a previous-life source cannot display the preparation")
 game.queue_free()


func persistent_feedback(game: Node, fx: Node3D, player: Dictionary, now: int) -> void:
 var traveler := Node3D.new()
 var old_avatar: Node3D = game.stage.avatars.get(1)
 game.stage.add_child(traveler)
 traveler.position = game.stage.WILD_OFFSET + Vector3(0,0,-1)
 game.stage.avatars[1] = traveler
 player[Protection.STATE] = player[Protection.STATE].grant(now+2000,1,now,game.participation.epoch())
 Status.root(game,-1,now+800)
 Status.sync(game,now)
 fx.sync(game.combat_events_snapshot(),[],"status-test",player.pos)
 fx.statuses.step(.1)
 var rooted: Array = fx.statuses.active.values().filter(func(row):return row.event.shape=="rooted" and row.enemy)
 var wards: Array = fx.statuses.active.values().filter(func(row):return row.event.shape=="guard" and row.event.combo==1)
 check(rooted.size()==1 and wards.size()==1,"authoritative root and Ward each create a persistent aura")
 if rooted.size()==1 and wards.size()==1:
  var roots: MeshInstance3D = rooted[0].aura
  var ward: MeshInstance3D = wards[0].aura
  var motes := ward.get_child(0) as CPUParticles3D
  check(roots.is_visible_in_tree() and roots.get_child(0).emitting and motes.emitting,"visible effects emit particles only near their actors")
  traveler.position.x += .2
  fx.statuses.step(.11)
  check(is_equal_approx(ward.global_position.x,traveler.global_position.x) and ward.global_position.y>roots.global_position.y,"ward follows the traveler and roots hug the floor")
  fx.apply_local_visuals(Visuals.normalize({"reduced_motion":true}))
  fx.statuses.step(.1)
  check(ward.is_visible_in_tree() and not motes.emitting and ward.global_basis.get_scale().is_equal_approx(Vector3.ONE),"reduced motion leaves a steady Ward ring and hides its motes")
  fx.apply_local_visuals(Visuals.normalize({"fragments":.4}))
  fx.statuses.step(.1)
  check(motes.emitting and motes.amount==3,"fragment preference reduces the active mote count")
  traveler.hide()
  fx.statuses.step(.1)
  check(not ward.is_visible_in_tree() and not motes.emitting,"hidden actors stop emitting")
  player[Protection.STATE] = Protection.State.new()
  Status.sync(game,now+800)
  fx.sync(game.combat_events_snapshot(),[],"status-test",player.pos)
  check(not fx.statuses.active.has(rooted[0].event.id) and not fx.statuses.active.has(wards[0].event.id),"expiry and Ward loss retire both effects")
 if is_instance_valid(old_avatar):game.stage.avatars[1] = old_avatar
 else:game.stage.avatars.erase(1)
 traveler.queue_free()
