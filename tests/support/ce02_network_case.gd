extends RefCounted
const Effects = preload("res://enemy_affinity_effects.gd")
## Explicit runtime setup only; real RPCs, identity and owner details remain authoritative.
const Cards=preload("res://affinity_cards.gd")
const Catalog=preload("res://affinity_card_catalog.gd")
const Build=preload("res://affinity_build.gd")
const Events=preload("res://combat_action_events.gd")
const Core=preload("res://core_combat.gd")
const Active=preload("res://card_active_actions.gd")
const Fire=preload("res://fire_combat.gd")
static func host(test: RefCounted,game: Node,guests: Array) -> bool:
 var family: String=test.ce02_family
 var actors: Array=[1]+guests
 var saved:={}
 var part:=0
 for index in range(1,Build.Materials.DEFINITIONS.size()):
  if Build.Affinities.for_part(index).get("primary_affinity")==family:part=index;break
 var ids: Array={"thorn":["sanguine_growth","bloodletting"],"frost":["crystalline_fracture","avalanche","shatterwave"],"fire":["feeding_the_flames","flashover","wildfire"]}.get(family,[])
 for peer in actors:
  var p: Dictionary=game.players[peer]
  saved[peer]=[p.weapon,p.secondary,p.catalyst,p.get(Cards.STATE)]
  p.weapon=part;p.secondary=part;p.catalyst=part
  var copies: Array[Dictionary]=[]
  for id in ids:
   var d: Dictionary=Catalog.DEFINITIONS[id]
   copies.append({"id":id,"amount":d.get("fixed",0) if d.policy=="unique" else d.values[0],"rarity":"" if d.policy=="unique" else "Common","floor":game.participation.floor(),"acquisition_id":1000+peer*10+copies.size()})
  p[Cards.STATE]=Cards.Ledger.new(copies)
  if family=="fire" and peer!=1:
   if not test.check(preload("res://tests/support/checkpoint_card_acquisition.gd").take(game,peer,"cinder_clutch"),"guest acquires Cinder Clutch after Wildfire"):return false
 var now:=preload("res://combat_clock.gd").now()
 var effects := Effects.edit(game,-1)
 var thorn=load("res://thorn_affinity.gd")
 effects.erase(thorn.BLEED)
 game.encounter.set_hp(-1,10000)
 for peer in actors:
  var build: Dictionary=game.combat_build(game.players[peer]).affinity_build()
  var material: Dictionary=build.core
  var event=Events.begin(game,peer,"core",material,material.potency_profile.values,["core_action"],now+30000)
  if family=="thorn":thorn.patch(game,event,game.tactics.position,1.0,now)
  elif family=="frost":load("res://frost_combat.gd").apply(game,event,-1,2,now)
  else: Fire.ignite(game,event,-1,now)
  game.players[peer].core_ready_at=0;game.players[peer].core_cast_until=0;game.players[peer].cast_until=0
 if family=="thorn" and not test.check(effects.get(thorn.BLEED,{}).get("contributors",{}).size()==actors.size(),"CE02 contributors share one owner-scaled Bleed"):return false
 for peer in guests:test.mark("ce02-start-"+str(peer),family)
 if not test.check(await test.until(func():return guests.all(func(peer):return test.read("ce02-seen-"+str(peer))=="ok")),"all guests receive acquired CE02 cards and additional action data"):return false
 var temporary:=-1
 var original_scouts:int=game.encounter.scout_count()
 if family=="fire":
  # Prepare the live targets immediately before the RPC exchange. Each
  # guest has an isolated source contribution and both real action buttons.
  var entry:Vector3=game.battlefield.entry
  var point:Vector3=game.tactics.position
  var site:=Vector3.INF
  for direction in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
   var at:Vector3=game.battlefield.dash(point,point+direction*1.5)
   if at.distance_to(point)>.7 and entry.distance_to(at)<4.5 and game.battlefield.clear_line(entry,at):site=at;break
  if not test.check(site.is_finite() and entry.distance_to(point)<4.5 and game.battlefield.clear_line(entry,point),"Fire fixture has both targets within the real shared cast area"):return false
  var scout:Dictionary=game.make_scout(0,site,1)
  scout.hp=10000;scout.stagger_until=Time.get_ticks_msec()+18000
  temporary=game.encounter.register_scout(scout)
  if not test.check(temporary>=0,"register the temporary Wildfire recipient"):return false
  effects.erase(Fire.BURNING)
  game.tactics.stagger_until=Time.get_ticks_msec()+18000
  for peer in actors:
   game.players[peer].pos=entry
   var material:Dictionary=game.combat_build(game.players[peer]).affinity_build().core
   var event=Events.begin(game,peer,"core",material,material.potency_profile.values,["core_action"],Time.get_ticks_msec()+30000)
   Fire.apply_stacks(game,Fire.Sources.capture(event),-1,160,{},Time.get_ticks_msec())
 var before:int=game.enemy_health()
 for peer in guests:test.mark("ce02-cast-"+str(peer))
 if not test.check(await test.until(func():return guests.all(func(peer):
  if family=="fire":return game.players[peer].get(Active.STATE,{}).get("actions",{}).has("wildfire") and game.players[peer].get(Active.STATE,{}).get("actions",{}).has("flashover")
  return game.players[peer].has(Active.STATE) if family=="thorn" else int(game.players[peer].get("core_ready_at",0))>now)),"guest active requests pass host identity and ownership checks"):return false
 if not test.check(await test.until(func():return game.enemy_health()<before),"host resolves guest card-enhanced damage after actual cast release"):return false
 if family=="fire" and not test.check(game.encounter.scout(temporary).get("rooted_until",0)>now and Cards.amount(game.players[1],"cinder_clutch")==0,"guest Wildfire roots the newly lit recipient independently of host ownership"):return false
 for peer in guests:test.mark("ce02-accepted-"+str(peer))
 if not test.check(await test.until(func():return guests.all(func(peer):return test.read("ce02-finished-"+str(peer))=="ok")),"guests see host cooldown feedback after duplicate requests"):return false
 if family=="frost" and not test.check(await test.until(func():return game.effect_timeline.core_records().is_empty()),"all card-enhanced Core phases finish before fixture cleanup"):return false
 if family=="fire":
  if not test.check(not game.players[1].has(Active.STATE) and Fire.owned_row(game,effects.get(Fire.BURNING,{}),1).get("eligible_stacks",0)>0,"guest casts leave the host's unspent Burning and cooldowns intact"):return false
  if original_scouts==0:game.encounter.clear_scouts()
  else:game.encounter.set_hp(temporary,0)
 for peer in actors:
  var p: Dictionary=game.players[peer]
  p.weapon=saved[peer][0];p.secondary=saved[peer][1];p.catalyst=saved[peer][2]
  Cards.clear(p)
  if saved[peer][3]!=null:p[Cards.STATE]=saved[peer][3]
 if game.has_meta(thorn.FIELDS):game.remove_meta(thorn.FIELDS)
 effects.erase(thorn.BLEED);effects.erase("affinity_brittle");effects.erase("affinity_burning");effects.erase("fire_flashover_ready");effects.erase("fire_wildfire_ready")
 Core.reset(game)
 test.mark("ce02-done")
 return not test.failed
static func guest(test: RefCounted,game: Node,peer: int) -> bool:
 if not test.check(await test.until(func():return not test.read("ce02-start-"+str(peer)).is_empty()),"CE02 episode begins"):return false
 var family: String=test.ce02_family
 var unique: String={"thorn":"bloodletting","frost":"avalanche","fire":"wildfire"}[family]
 var local: Dictionary=game.players[peer]
 if not test.check(await test.until(func():return game.players.get(peer,{}).get("affinity_run_cards",[]).any(func(row):return row.id==unique) and (family=="frost" or game.players.get(peer,{}).get("card_actions_state",[]).any(func(row):return row.id==unique)) and (family!="fire" or game.players.get(peer,{}).get("card_actions_state",[]).any(func(row):return row.id=="flashover"))),"guest receives unique acquisition and additional skill-bar action"):return false
 test.mark("ce02-seen-"+str(peer))
 if not test.check(await test.until(func():return test.read("ce02-cast-"+str(peer))=="ok"),"host requests actual extra-action input"):return false
 local=game.players[peer]
 var offset: Vector3=game.tactics.position-local.pos
 var request:=Active.request(game,local,"wildfire" if family=="fire" else "bloodletting",Vector2(offset.x,offset.z).normalized(),100000+peer) if family!="frost" else Core.request(game,local,Vector2(offset.x,offset.z).normalized(),1.1)
 game.send_garden_action(request);game.send_garden_action(request)
 if family=="fire":
  var flash:=Active.request(game,local,"flashover",Vector2.UP,200000+peer)
  game.send_garden_action(flash);game.send_garden_action(flash)
 if not test.check(await test.until(func():
  if test.read("ce02-accepted-"+str(peer))!="ok":return false
  var state:Array=game.players.get(peer,{}).get("card_actions_state",[])
  if family=="fire":return ["wildfire","flashover"].all(func(id):return state.any(func(row):return row.id==id and row.remaining>0))
  return state.any(func(row):return row.id=="bloodletting" and row.remaining>0) if family=="thorn" else float(game.players.get(peer,{}).get("core_state",{}).get("remaining",0))>0),"duplicate input yields one host-owned cooldown per action"):return false
 test.mark("ce02-finished-"+str(peer))
 return test.check(await test.until(func():return test.read("ce02-done")=="ok"),"CE02 fixture restores equipment before normal floor progression")
