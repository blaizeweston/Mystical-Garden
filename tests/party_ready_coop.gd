extends SceneTree
const UIFixture = preload("res://tests/support/gameplay_ui_case.gd")

const SessionCase = preload("res://tests/support/session_case.gd")

const ExpeditionCase = preload("res://tests/support/expedition_case.gd")
const Growth = preload("res://garden_growth_service.gd")
const Gate = preload("res://gate_interaction.gd")
const LOOT_ID := "vote-ground-loot"
var game: Node
var failed:=false
func check(ok: bool,message: String):
 if not ok: failed=true;printerr("FAIL party ready co-op: ",message)
func _initialize(): call_deferred("run")
func until(predicate: Callable) -> bool:
 var deadline:=Time.get_ticks_msec()+18000
 while not predicate.call() and Time.get_ticks_msec()<deadline: await process_frame
 return predicate.call()
func cleared(number: int):
 ExpeditionCase.set_world(game, {"encounter_number": number});game.deepest_milestone=number;game.encounter.set_hp(-1, 0);game.encounter.clear_scouts()
 for p in game.players.values():
  if ExpeditionCase.is_wild(p): p.pos=game.battlefield.advance
func run():
 var role: String=OS.get_cmdline_user_args()[0]
 game=load("res://world.tscn").instantiate();game.progress.path="res://.godot/party_net_"+role+Crypto.new().generate_random_bytes(8).hex_encode()+".cfg";game.local_character.path=game.progress.path+".character";game.guest_character.path=game.progress.path+".guest";root.add_child(game)
 if role=="host":
  if not game.heart_awakened():
   if game.stage.experimental_garden == null:
    game.progress.awaken()
   else:
    game.players[1].pos = Vector3(0,0,1.5)
    game.act(1,false)
  var opening: Array = Growth.projection(game,1).pending
  if not game.heart_awakened():
   check(false,"the disposable Garden awakens before testing its gate")
   quit(1)
   return
  if not opening.is_empty():
   check(Growth.acknowledge(game,1,str(opening[0].sequence)),"the opening is acknowledged before co-op")
  check(game.session_world.host()==OK,"host starts")
  if not await until(func():return game.players.size()==2 and game.players.values().all(func(p):return SessionCase.Session.ready_for(p))): check(false,"guest registers");quit(1);return
  var id: int=game.players.keys()[1];var host: Dictionary=game.players[1];var guest: Dictionary=game.players[id]
  host.pos=game.stage.gate_position();guest.pos=game.stage.gate_position()
  for actor in [host,guest]:
   var tree=game.Classes.connected_tree(int(actor.frame))
   actor.character[tree.profile_key]=tree.state([tree.nodes[0].id])
  game.expedition_transitions.enter(1)
  check(not ExpeditionCase.is_wild(host) and not ExpeditionCase.is_wild(guest),"host cannot depart alone")
  game.garden_action(1,"travel_unready:"+str(game.participation.travel_epoch()))
  var party=UIFixture.control(game,"player_hud").party_panel
  check(await until(func():return party.visible and party.rows.any(func(row):return row.id==id and row.get("ready")==true)),"guest readiness reaches the host's party list")
  check(await until(func():return party.rows.any(func(row):return row.id==id and row.get("ready")==false)),"withdrawing readiness updates the guest's row on the host")
  check(await until(func():return game.participation.has_vote(id)),"guest can confirm again")
  check(not ExpeditionCase.is_wild(host) and not ExpeditionCase.is_wild(guest),"guest cannot depart without host")
  game.expedition_transitions.enter(1)
  check(ExpeditionCase.is_wild(host) and ExpeditionCase.is_wild(guest),"party departs simultaneously")
  cleared(1);game.expedition_transitions.checkpoint(1,true)
  check(game.participation.floor()==1,"ordinary gate waits")
  check(await until(func():return game.participation.floor()==2),"both confirmations advance stage")
  cleared(6);game.expedition_transitions.checkpoint(1,true);game.garden_action(1,game.affinity_checkpoint_action(int(game.checkpoint_card_data(host)[0].revision),"skip"))
  check(await until(func():return game.checkpoint_all_ready()),"both upgrade decisions arrive")
  check(game.participation.floor()==6,"cards do not advance without host travel consent")
  game.expedition_transitions.checkpoint(1,true)
  check(await until(func():return game.participation.floor()==7),"checkpoint advances after both ready")
  var knowledge: int=game.progress.knowledge
  cleared(12);game.encounter_rewarded=true;host.carried_seeds=[0];guest.carried_seeds=[1];game.expedition_transitions.checkpoint(1,false)
  check(ExpeditionCase.is_wild(host) and ExpeditionCase.is_wild(guest),"host cannot extract guest without consent")
  var rejected_epoch: int=game.participation.travel_epoch()
  check(await until(func():return game.participation.travel_kind().is_empty()),"guest can decline the host's extraction proposal")
  check(ExpeditionCase.is_wild(host) and ExpeditionCase.is_wild(guest) and game.progress.knowledge==knowledge,"declining leaves both players and rewards in the expedition")
  if not place_vote_loot(id):
   check(false,"the cleared floor has a reachable pickup beyond the gate range")
   quit(1)
   return
  game.expedition_transitions.checkpoint(1,false)
  check(game.participation.travel_epoch()>rejected_epoch,"a new extraction proposal has a fresh identity")
  check(await until(func():return guest.carried_seeds.has(2)) and game.participation.travel_kind()=="extract"
   and not game.participation.has_vote(id),"movement and the regular pickup action collect the seed before the guest votes")
  check(await until(func():return not ExpeditionCase.is_wild(guest)) and not ExpeditionCase.is_wild(host) and game.progress.knowledge==knowledge+6,
   "unanimous extraction returns both players and awards Garden Knowledge once")
  check(game.progress.unknown.has(0) and game.seed_reserve(guest).unknown.has(1)
   and game.seed_reserve(guest).unknown.has(2),"both inventories bank separately, including the seed collected during the vote")
  host.pos=game.stage.gate_position();guest.pos=game.stage.gate_position();game.expedition_transitions.enter(1)
  check(await until(func():return game.players.size()==1),"guest disconnect processed")
  check(not ExpeditionCase.is_wild(host) and game.participation.travel_kind().is_empty(),"disconnect never silently launches remaining player")
 else:
  game.guest_character.data.name="Fern";game.guest_character.save_profile();check(game.session_world.join()==OK,"guest starts")
  check(await until(func():return game.network_session.role()=="Guest" and game.party_travel_state().get("kind","")=="depart"),"party ready state reaches guest")
  var ready: Button=UIFixture.control(game,"ready_roster_action")
  var destination: Label=UIFixture.control(game,"ready_roster_destination")
  check(await until(func():return ready.is_visible_in_tree() and not ready.disabled and ready.text=="Ready at gate" and destination.text=="The Outer Grove"),"guest can confirm departure through the roster at the Garden gate")
  ready.pressed.emit()
  check(await until(func():return game.party_travel_state().get("ready",false) and ready.text=="Withdraw readiness"),"guest sees its confirmation")
  ready.pressed.emit()
  check(await until(func():return not game.party_travel_state().get("ready",true) and ready.text=="Ready at gate" and not ready.disabled),"withdrawal synchronizes")
  ready.pressed.emit()
  check(await until(func():return ExpeditionCase.is_wild(game.players.get(game.multiplayer.get_unique_id(),{}))),"guest enters with host")
  check(await until(func():return game.party_travel_state().get("kind","")=="advance" and game.participation.floor()==1),"ordinary stage ready prompt arrives")
  var party=UIFixture.control(game,"player_hud").party_panel
  check(await until(func():return party.visible and party.rows.any(func(row):return row.id==1 and row.get("ready")==true) and party.rows.any(func(row):return row.get("local",false) and not row.ready)),"guest sees the host ready and themselves not ready in the left party list")
  check(await until(func():return ready.is_visible_in_tree() and not ready.disabled and destination.text=="The Outer Grove · Floor 2"),"guest sees the next floor and can confirm at its gate")
  ready.pressed.emit()
  check(await until(func():return game.participation.floor()==6 and game.party_travel_state().get("kind","")=="advance"),"checkpoint ready prompt arrives")
  game.send_action(false)
  check(await until(func():return UIFixture.control(game,"checkpoint_menu").visible and game.participation.floor()==6),"upgrade cards arrive")
  game.send_garden_action(game.affinity_checkpoint_action(game.ui.checkpoint_revision(),"skip"))
  check(await until(func():return not UIFixture.control(game,"checkpoint_menu").visible),"card confirmation closes cards")
  game.send_travel_ready(false)
  check(await until(func():return game.party_travel_state().get("kind","")=="extract" and game.participation.floor()==12),"extraction ready check arrives")
  var old_epoch: int=game.party_travel_state().epoch
  var agree: Button=UIFixture.control(game,"extraction_agree")
  var decline: Button=UIFixture.control(game,"extraction_decline")
  check(await until(func():return agree.is_visible_in_tree() and agree.text=="Agree to extract" and decline.text=="Decline"),"guest sees the extraction vote actions")
  decline.pressed.emit()
  check(await until(func():return game.party_travel_state().get("kind","")=="extract" and int(game.party_travel_state().epoch)>old_epoch),"guest sees a fresh extraction proposal")
  game.send_garden_action("travel_ready:"+str(old_epoch))
  game.send_garden_action("extract_one:%d:retired"%old_epoch)
  if not await collect_before_voting(agree):
   quit(1)
   return
  check(ExpeditionCase.is_wild(game.players[game.local_player_id()]),"the guest remains in the Wilds before agreeing")
  agree.pressed.emit()
  check(await until(func():return game.players.has(game.local_player_id()) and not ExpeditionCase.is_wild(game.players[game.local_player_id()])),"guest returns to Garden with party")
  check(await until(func():return game.ui.visible_expedition_result().get("outcome","")=="Extraction"),"guest receives the committed report")
  var report: Dictionary=game.ui.visible_expedition_result()
  check(report.players.size()==2 and report.players.all(func(row):return row.outcome=="Extraction"),"the report shows both agreed travelers' outcomes")
  check(await until(func():return game.party_travel_state().get("kind","")=="depart"),"next departure needs new confirmations")
  game.session_world.leave("Ready-check disconnect fixture")
 if not failed: print("PASS: party ready "+role+" departure, withdrawal, stages, cards, extraction and disconnect")
 quit(1 if failed else 0)


func place_vote_loot(peer: int) -> bool:
 var gate: Vector3=game.battlefield.advance
 for axis in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT,Vector2(1,-1),Vector2(-1,1),Vector2(1,1),Vector2(-1,-1)]:
  var at: Vector3=game.battlefield.dash(gate,gate+game.world_direction(axis.normalized())*5.2)
  if at.distance_to(gate)<=Gate.RANGE+1.5 or not game.battlefield.clear_line(gate,at): continue
  game.wild_item_drops.append({"id":LOOT_ID,"owner":peer,"position":[at.x,at.y,at.z],
   "stack":{"item":"unidentified_seed","quantity":1,"seeds":[2]}})
  return true
 return false

func collect_before_voting(agree: Button) -> bool:
 var local: int = game.local_player_id()
 if not await until(func():return game.players.get(local,{}).get("ground_items",[]).any(func(entry):return entry.id==LOOT_ID)):
  check(false,"the guest receives the placed ground item")
  return false
 var guest: Dictionary = game.players[local]
 var drops: Array = guest.ground_items.filter(func(entry):return entry.id==LOOT_ID)
 var values: Array = drops[0].position
 var loot := Vector3(values[0],values[1],values[2])
 var gate: Vector3=game.stage.visual_field.advance
 var moved := await walk_to(loot,.75)
 check(moved and agree.is_visible_in_tree() and agree.disabled and not game.ui.is_overlay_open(),
  "the vote card remains visible during ordinary walking, and agreement waits for the gate")
 if not moved: return false
 var interact := InputEventAction.new()
 interact.action = &"interact"
 interact.pressed = true
 game._unhandled_key_input(interact)
 var collected := await until(func():return not game.players.get(local,{}).get("ground_items",[]).any(func(entry):return entry.id==LOOT_ID))
 check(collected,"normal Interact removes the ground item with the card open")
 var returned := await walk_to(gate,1.25)
 var can_agree := returned and await until(func():return agree.is_visible_in_tree() and not agree.disabled)
 check(can_agree,"returning to the gate re-enables agreement for the same vote")
 return collected and can_agree

func walk_to(target: Vector3,radius: float) -> bool:
 var actions: Array[StringName]=[&"right",&"left",&"down",&"up"]
 var directions: Array[Vector2]=[Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN,Vector2.UP]
 var deadline := Time.get_ticks_msec()+6000
 var reached := false
 while Time.get_ticks_msec()<deadline:
  var actor: Dictionary=game.players.get(game.local_player_id(),{})
  if actor.is_empty(): break
  var offset: Vector3=target-actor.pos
  if offset.length()<radius:
   reached = true
   break
  for index in actions.size():
   var along: Vector3=game.world_direction(directions[index])
   if along.dot(offset.normalized())>.42: Input.action_press(actions[index])
   else: Input.action_release(actions[index])
  await physics_frame
 for action in actions: Input.action_release(action)
 return reached
