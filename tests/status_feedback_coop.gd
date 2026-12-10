extends SceneTree
const WorldViewCase = preload("res://tests/support/world_presentation_case.gd")
const OutgoingHits = preload("res://outgoing_hits.gd")
const HitSession = preload("res://network_session.gd")
const Conditions = preload("res://player_hit_conditions.gd")
const Protection = preload("res://player_protection.gd")

const SessionCase = preload("res://tests/support/session_case.gd")

const ExpeditionCase = preload("res://tests/support/expedition_case.gd")

const PlayerVitals = preload("res://player_vitals.gd")
const Status=preload("res://combat_status.gd")
const Ranger=preload("res://ranger_combat.gd")
const Attacks=preload("res://enemy_attack.gd")
var game: Node
var base: String
var role: String
var failed:=false
func check(ok: bool,message: String):
 if not ok:failed=true;printerr("FAIL status co-op ",role,": ",message)
func mark(key: String):
 var file=FileAccess.open(base+key,FileAccess.WRITE);file.store_string("ok")
func marked(key: String) -> bool:return FileAccess.file_exists(base+key)
func until(predicate: Callable) -> bool:
 var deadline:=Time.get_ticks_msec()+16000
 while not predicate.call() and Time.get_ticks_msec()<deadline:await process_frame
 return predicate.call()
func _initialize():call_deferred("run")
func run():
 role=OS.get_cmdline_user_args()[0];base="res://.godot/status-net-"+OS.get_cmdline_user_args()[1]
 game=load("res://world.tscn").instantiate();game.progress.path=base+role;game.local_character.path=base+role+".character";game.guest_character.path=base+role+".guest";root.add_child(game)
 if role=="host":await host_run()
 else:await guest_run()
 game.queue_free();await process_frame
 if not failed:print("PASS: status co-op ",role," authoritative player callouts, enemy icons, consumed Tracked Prey and proc paths")
 quit(1 if failed else 0)
func host_run():
 check(game.session_world.host()==OK,"host opens")
 if not await until(func():return game.players.size()==2 and game.players.values().all(func(p):return SessionCase.Session.ready_for(p))):check(false,"registration");return
 var id: int=game.players.keys().filter(func(i):return i!=1)[0];var p: Dictionary=game.players[id]
 p.frame=2
 var tree=game.Classes.connected_tree(2);p.character[tree.profile_key]=tree.state(["wildstalker"])
 for player in game.players.values():ExpeditionCase.set_membership(game, player, true);player[PlayerVitals.STATE] = player[PlayerVitals.STATE].with_hp(10);player.pos=Vector3(0,0,-1)
 game.encounter.clear_scouts();game.encounter.set_hp(-1, 80);game.tactics.position=Vector3(0,0,1);game.tactics.ready_at=Time.get_ticks_msec()+60000;game.tactics.winding_up=false;game.enemy_mutations=0
 check(await until(func():return marked("ready")),"guest sees Wilds")
 var now:=Time.get_ticks_msec();p[Conditions.STATE] = p[Conditions.STATE].with_slow_until(now+12000)
 var stats: Dictionary={"damage":1.0,"reach":4.0,"knockback":-.35,"ranger_direct_hit":true}
 check(Ranger.track(game,id,p,-1,1,now),"source-owned Tracked Prey is accepted")
 p[Protection.STATE] = p[Protection.STATE].grant(now+12000,1,now,game.participation.epoch())
 Status.root(game,-1,now+12000)
 var c := preload("res://tests/support/affinity_card_case.gd").new()
 c.game = game
 c.equip(id,"water",["form"])
 c.own(id,["refreshing_strikes"])
 var water = preload("res://water_combat.gd")
 var basic := c.action(id,"form")
 water.drench(game,basic,-1)
 Status.sync(game,now)
 check(await until(func():return marked("icons")),"guest sees Slow and Tracked Prey")
 p[Protection.STATE] = Protection.State.new()
 for hit in 6:water.drench(game,basic,-1)
 check(not p.has(water.REFRESH),"the accepted Water Surge spends the guest's healing preparation")
 OutgoingHits.hit_world(game, HitSession.peer_for(p), -1, p.pos, stats, Time.get_ticks_msec());Status.sync(game,Time.get_ticks_msec())
 Status.proc(game,"echo",p.pos,game.tactics.position,-1)
 check(await until(func():return marked("consumed")),"guest sees consumption")
 var guard: Dictionary=game.make_scout(0,Vector3(0,0,1),1)
 guard.variant="bark_guard"
 game.encounter.clear_scouts();game.encounter.register_scout(guard)
 now=Time.get_ticks_msec()
 Attacks.lock(game,guard,"swipe",p.pos,now+12000)
 Status.sync(game,now)
 check(await until(func():return marked("guard-seen")),"guest sees Bark Guard and its sector")
 guard.windup=0;guard.erase("attack");guard.ready=Time.get_ticks_msec()+60000
 Status.sync(game,Time.get_ticks_msec())
 check(await until(func():return marked("guard-ended")),"guest removes expired Bark Guard")
 mark("done");check(await until(func():return game.players.size()==1),"disconnect")
func guest_run():
 game.guest_character.save_profile();check(game.session_world.join()==OK,"guest connects")
 var id:=game.multiplayer.get_unique_id()
 if not await until(func():return game.network_session.role()=="Guest" and game.guest_replication.has_details() and ExpeditionCase.is_wild(game.players.get(id,{}))):check(false,"Wilds arrives");return
 mark("ready")
 check(await until(func():return WorldViewCase.component(game,"combat").statuses.active.values().any(func(item):return item.event.shape==Ranger.PREY) and WorldViewCase.component(game,"combat").statuses.active.values().any(func(item):return item.event.shape=="slow" and item.event.combo==id)),"guest renderer has authoritative icons")
 var visuals: Node3D=WorldViewCase.component(game,"combat")
 var active: Dictionary=visuals.statuses.active
 check(await until(func():return active.values().any(func(item):return item.event.shape=="guard" and item.event.combo==id and item.has("aura"))),"guest creates the aura for its host-owned Ward")
 check(await until(func():return active.values().any(func(item):return item.enemy and item.event.shape=="rooted" and item.has("aura"))),"guest creates the aura for the rooted enemy")
 check(await until(func():return active.values().any(func(item):return item.event.shape=="refreshing_strikes" and item.event.combo==id and item.has("aura"))),"guest sees the correct traveler's prepared Surge heal")
 var repeated: Array=[]
 for item in active.values():
  if item.event.shape==Ranger.PREY or (item.event.shape=="slow" and int(item.event.combo)==id):
   repeated.append(item.event.duplicate(true))
 var count:=active.size()
 var hints: Array=visuals.hints.values().map(func(item):return item.event)
 visuals.sync(repeated,hints,visuals.floor_key,visuals.observer,visuals.sight)
 check(repeated.size()==2 and active.size()==count and repeated.all(func(event):return active.has(event.id)),"replaying the same status snapshot preserves both icons")
 mark("icons")
 check(await until(func():return not WorldViewCase.component(game,"combat").statuses.active.values().any(func(item):return item.event.shape==Ranger.PREY) and game.guest_replication.received_events().any(func(e):return e.event.kind=="proc" and e.event.shape=="Tracked Prey triggered")),"Tracked Prey consumed with its source-owned proc")
 check(await until(func():return game.guest_replication.received_events().any(func(e):return e.event.kind=="proc" and e.event.shape=="echo")),"echo path replicated")
 check(await until(func():return not active.values().any(func(item):return item.event.shape=="guard" and item.event.combo==id)),"host Ward loss removes the guest aura")
 check(await until(func():return not active.values().any(func(item):return item.event.shape=="refreshing_strikes")),"the host's accepted Surge retires the guest preparation")
 mark("consumed")
 check(await until(func():return WorldViewCase.component(game,"combat").statuses.active.values().any(func(item):return item.event.shape=="bark_guard" and item.label.text=="Bark Guard") and game.players[id].get("attack_hints",[]).any(func(h):return h.get("actor",-1)==0 and h.role=="enemy_sweep" and h.span>0)),"guest renders named guard and matching sweep")
 mark("guard-seen")
 check(await until(func():return not WorldViewCase.component(game,"combat").statuses.active.values().any(func(item):return item.event.shape=="bark_guard")),"guard indicator clears with its effect")
 mark("guard-ended")
 check(await until(func():return marked("done")),"host finishes");game.session_world.leave("Status fixture")
