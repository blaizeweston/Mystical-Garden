extends SceneTree
const Effects = preload("res://enemy_affinity_effects.gd")
const Case=preload("res://tests/support/affinity_card_case.gd")
const Fire=preload("res://fire_combat.gd")
const Frost=preload("res://frost_combat.gd")
const Sources=preload("res://affinity_status_source.gd")
const Active=preload("res://card_active_actions.gd")
const Status=preload("res://combat_status.gd")
var c:=Case.new()
var failed:=false
var checks:=0
func _initialize():call_deferred("run")
func check(ok: bool,label: String):
 checks+=1
 if not ok:failed=true;printerr("FAIL CE02 Fire: ",label)
func run():
 c.create(self)
 for definition: Dictionary in c.Catalog.DEFINITIONS.values():
  if not definition.has("family") or definition.policy!="stackable":continue
  var label: String=c.Catalog.contribution_label(definition)
  check(not label.is_empty() and not label.contains("milli") and not label.contains("_"),"expanded card preview uses an authored human-readable contribution label")
  for value in definition.values:
   check(not c.Catalog.effect_text(definition,int(value)).contains("%s"),"each rarity resolves its actual contribution text")
 for value in c.Catalog.DEFINITIONS.flashover.values:
  var expected := str(float(value)/100.0).trim_suffix(".0")
  check(c.Catalog.effect_text(c.Catalog.DEFINITIONS.flashover,value).contains(expected+" damage per stack") and c.Catalog.contribution(c.Catalog.DEFINITIONS.flashover,value)==expected+" damage per stack","Flashover shows the same per-stack HP conversion on the card face and in Details")
 var g: Node=c.game
 var now:=preload("res://combat_clock.gd").now()
 c.equip(1,"fire")
 c.own(1,["kindled_roots","feeding_the_flames","lingering_coals","lingering_coals"])
 var event:=c.action(1,"core")
 Fire.ignite(g,event,-1,now)
 check(Fire.count(Effects.read(g,-1)[Fire.BURNING])==19,"Core and affinity application copies add their real stacks")
 var skill: Dictionary=g.combat_build(g.players[1]).core_skill()
 check(int(skill.lifetime_ms)==Fire.FIELD_MS+750+500,"Lingering Coals extends the actual scheduled Core lifetime")
 var cast:={"grown":false,"center":g.tactics.position,"forward":Vector3.FORWARD,"cast_origin":Vector3.ZERO,"owner":1,"skill":skill,"affinity_action":event}
 Fire.field(g,cast,now)
 check(cast.field_until==Fire.FIELD_MS+500,"actual Ember trail and its visual duration use the acquired contribution")
 c.reset();c.equip(1,"fire",["form"])
 c.own(1,["stoking_strikes","feverish_tempo"])
 c.action(1,"form").publish(g,"weapon_contact","one","leader",now,{"enemy":-1})
 event=c.action(1,"form")
 event.publish(g,"weapon_contact","two","leader",now+100,{"enemy":-1})
 var status: Dictionary=Effects.read(g,-1)[Fire.BURNING]
 check(Fire.count(status)==17 and Fire.tempo_percent(g,g.players[1],now+101)==3,"successive hits add one more stack and a real temporary speed benefit")
 Status.sync(g,now+101)
 check(Status.snapshot(g,now+101).any(func(e):return e.shape=="feverish_tempo" and e.combo==1),"confirmed Fire tempo has persistent feedback")
 var old_count:=Fire.count(status)
 event.publish(g,"weapon_contact","two","leader",now+100,{"enemy":-1})
 check(Fire.count(status)==old_count,"duplicate ordinary contact cannot build another sequence step or Burning application")
 var port:=preload("res://weapon_attack_world.gd").new(g)
 var attack: Dictionary=port.capture_attack(1,now+101)
 var baseline: int=g.combat_build(g.players[1]).basic_stats().interval
 check(attack.interval==Fire.interval_with_tempo(baseline,3) and int(attack.interval)<baseline,"real attack capture uses the resolved temporary interval")
 var ui:=preload("res://ui/gameplay/player_build_projection.gd").summary(g.run_summary_ui_data(1))
 check(ui.totals.any(func(row):return row[0]=="Attack speed" and row[1]==g.Life.Preview.attack_speed(int(attack.interval))+" attacks/sec"),"Stats shows the same actual attack speed")
 check(Fire.tempo_percent(g,g.players[1],now+2201)==0,"temporary speed expires independently of the hit sequence")
 Status.sync(g,now+2201)
 check(not Status.snapshot(g,now+2201).any(func(e):return e.shape=="feverish_tempo"),"Fire visuals expire independently of the hit sequence")
 var capped: Dictionary=g.combat_build(g.players[1]).weapon_base_stats()
 capped.interval=230
 check(not c.Cards.ledger(g.players[1]).eligible(capped,g.DODGE_COOLDOWN_MS).has("feverish_tempo"),"a permanently capped weapon is not offered ineffective Tempo")
 check_stoking_targets(now)
 c.reset();c.equip(1,"fire",["catalyst"])
 c.own(1,["incendiary_followthrough","ember_resonance"])
 var side:=c.scout(Vector3(1,0,-2))
 event=c.action(1,"catalyst")
 Fire.ignite(g,event,-1,now)
 check(Fire.count(Effects.read(g,side)[Fire.BURNING])==1,"Catalyst resonance creates a real reduced nearby application")
 Fire.ignite(g,event,-1,now)
 check(Fire.count(Effects.read(g,-1)[Fire.BURNING])==26 and Fire.count(Effects.read(g,side)[Fire.BURNING])==1,"already-Burning bonus is real; one class action cannot repeat resonance")
 c.reset();c.equip(1,"fire");c.own(1,["banked_heat"])
 Fire.ignite(g,c.action(1,"core"),-1,now)
 Fire.tick(g,c.Clock.advance(g,.5),now)
 check(Fire.count(Effects.read(g,-1)[Fire.BURNING])==9,"one Common retention copy saves a real stack at baseline intensity")
 c.reset();c.equip(1,"fire");c.own(1,["banked_heat","banked_heat","banked_heat","banked_heat"],3)
 Fire.ignite(g,c.action(1,"core"),-1,now)
 Fire.tick(g,c.Clock.advance(g,.5),now)
 check(Fire.count(Effects.read(g,-1)[Fire.BURNING])==12,"four Epic retention copies preserve more intensity without removing decay")
 check_manual_fire(now)
 check_numeric_card_actions(now)
 c.reset()
 for peer in [1,2,3,4]:
  c.equip(peer,"fire");c.own(peer,["feeding_the_flames","kindled_roots","kindled_roots","kindled_roots"],3)
  Fire.ignite(g,c.action(peer,"core"),-1,now)
 check(Fire.count(Effects.read(g,-1)[Fire.BURNING])>96 and Effects.read(g,-1)[Fire.BURNING].contributors.size()==4,"four specialized players retain one uncapped shared intensity")
 c.Cards.clear(g.players[1])
 check(not g.players[1].has(Fire.SEQUENCE),"expedition cleanup retires card sequence and speed state")
 c.reset()
 c.equip(1,"thorn",["core"]);c.equip(1,"frost",["form"]);c.equip(1,"fire",["catalyst"])
 var combined: Array=["bloodletting","avalanche","wildfire","sanguine_growth","crystalline_fracture","feeding_the_flames","shatterwave","flashover"]
 c.own(1,combined)
 for id in ["bloodletting","avalanche","wildfire"]:
  check(c.Cards.Ledger.requirement(c.Catalog.DEFINITIONS[id],g.combat_build(g.players[1]).affinity_build()).is_empty(),"mixed locked loadout supports "+id+" without a universal Core requirement")
 side=c.scout(Vector3(1,0,-2))
 var thorn=load("res://thorn_affinity.gd")
 thorn.patch(g,c.action(1,"core"),g.tactics.position,1.0,now)
 var active=load("res://card_active_actions.gd")
 active.command(g,1,g.players[1],active.request(g,g.players[1],"bloodletting",Vector2(0,-1),1000))
 Frost.apply(g,c.action(1,"form"),-1,3,now)
 Fire.ignite(g,c.action(1,"catalyst"),-1,now);cast_action(1,"wildfire",1001)
 check(g.combat_events.any(func(row):return row.shape=="bloodletting") and g.combat_events.any(func(row):return row.shape=="wildfire") and Frost.state(g.encounter.scout(side),now).get("stacks",[]).size()==1,"all three transformations coexist with supporting cards on one legitimate eight-card loadout")
 check(Effects.read(g,-1).has(thorn.BLEED) and Effects.read(g,side).has(Fire.BURNING),"different shared affinity statuses do not overwrite each other")
 var prior:=Active.request(g,g.players[1],"flashover",Vector2.UP,1002)
 c.Expedition.set_world(g,{"combat_epoch":g.participation.epoch()+1})
 Active.command(g,1,g.players[1],prior)
 check(Active.owner_state(g,g.players[1]).all(func(row):return row.remaining==0),"stale prior-floor action cannot claim a cooldown")
 g.queue_free();await process_frame
 if not failed:print("PASS: CE02 Fire ",checks," application, retention, tempo, actual spending, independent spread and four-owner scaling checks")
 quit(int(failed))

func cast_action(peer:int,id:String,serial:int) -> void:
 var g:Node=c.game
 Active.command(g,peer,g.players[peer],Active.request(g,g.players[peer],id,Vector2.UP,serial))

func check_numeric_card_actions(now: int) -> void:
 var g: Node=c.game
 c.reset();g.combat_events.clear()
 c.equip(1,"fire",["form"]);c.own(1,["wildfire","flashover"])
 c.scout(Vector3(1,0,-2))
 add_burning(1,-1,100,now)
 var one := InputEventKey.new();one.physical_keycode=KEY_1;one.pressed=true
 var two := InputEventKey.new();two.physical_keycode=KEY_2;two.pressed=true
 var selection := []
 var observe := func(command: String,data: Dictionary):
  if command=="checkpoint":selection.append(data.choice)
 g.ui.requested.connect(observe)
 g.ui.show_checkpoint_offer({"revision":1,"choices":[],"closed":false,"acquired":0,
  "reroll_cost":0,"reroll_enabled":false,"reroll_reason":""},0,3,false)
 g._unhandled_key_input(one);g._unhandled_key_input(two)
 check(selection==["0","1"] and not g.players[1].has(Active.STATE),"both numeric keys route exclusively to the open checkpoint")
 g.ui.requested.disconnect(observe)
 g.ui.close_panels()
 g._unhandled_key_input(one);g._unhandled_key_input(two)
 var actions: Dictionary=g.players[1].get(Active.STATE,{}).get("actions",{})
 check(actions.has("wildfire") and actions.has("flashover"),"1 and 2 activate both acquired skills during combat")

func row(peer:int,target:int) -> Dictionary:
 return Fire.owned_row(c.game,Effects.read(c.game,target).get(Fire.BURNING,{}),peer)

func add_burning(peer:int,target:int,amount:int,now:int,native:=true) -> void:
 Fire.apply_stacks(c.game,Sources.capture(c.action(peer,"form")),target,amount,{},now,native)

func check_manual_fire(now:int) -> void:
 var g:Node=c.game
 c.reset();g.combat_events.clear()
 c.equip(1,"fire",["form"]);c.own(1,["wildfire","flashover"])
 var passive_side:=c.scout(Vector3(1,0,-2))
 Fire.ignite(g,c.action(1,"form"),-1,now)
 Fire.ignite(g,c.action(1,"form"),passive_side,now)
 Fire.tick(g,0,now)
 check(row(1,-1).stacks==8 and row(1,passive_side).stacks==8 and not g.combat_events.any(func(e):return e.shape in ["wildfire","flashover"]),"native attacks and periodic ticks no longer activate either original passive")
 c.reset();g.combat_events.clear()
 c.equip(1,"fire",["form"]);c.own(1,["wildfire","flashover","flashover"],2)
 c.equip(2,"fire",["form"]);c.own(2,["flashover"])
 check(Active.actions(g.players[1])==["wildfire","flashover"],"both manual actions are independently available; multiple numerical copies deduplicate")
 var a:=c.scout(Vector3(1,0,-2))
 var b:=c.scout(Vector3(-1,0,-2))
 var distant:=c.scout(Vector3(0,0,-5.2))
 cast_action(1,"wildfire",1);cast_action(1,"flashover",2)
 check(not g.players[1].has(Active.STATE),"no valid Burning casts spend no cooldown")
 # Admit real ER01 rows so the combined effect must use applied outcomes.
 var run:int=g.participation.run_id()
 c.Expedition.Sessions.set_identity(g,g.players[2],"6a7c3d11180b4c4281f6bb8aef799a51")
 var first:String=g.expedition_stat_identity(1)
 var second:String=g.expedition_stat_identity(2)
 g.expedition_statistics.bind_session("fire-actions")
 g.expedition_statistics.admit(run,first,"First","Ranger",1,now)
 g.expedition_statistics.admit(run,second,"Second","Ranger",1,now)
 add_burning(2,-1,140,now)
 cast_action(1,"wildfire",1);cast_action(1,"flashover",2)
 check(not g.players[1].has(Active.STATE) and row(2,-1).stacks==140,"another player's Burning cannot provide a valid source or expenditure")
 add_burning(1,-1,160,now)
 add_burning(1,a,8,now);add_burning(1,a,180,now,false)
 add_burning(1,distant,200,now)
 Fire.tick(g,0,now)
 check(row(1,-1).stacks==160 and row(1,a).stacks==188 and row(1,b).is_empty(),"large mixed Burning does not trigger either obsolete passive action")
 cast_action(1,"wildfire",3)
 check(row(1,-1).stacks==160 and row(1,a).stacks==268 and row(1,b).stacks==80 and row(1,distant).stacks==200,"highest eligible in player radius copies exactly half without consuming original; excludes outside range")
 check(Fire.eligible(row(1,a))==8 and Fire.eligible(row(1,b))==0 and row(2,-1).stacks==140,"copied stacks retain provenance and ownership, even with a larger mixed total")
 var ready:int=g.players[1][Active.STATE].actions.wildfire.ready
 check(ready>preload("res://combat_clock.gd").now()+3700,"Wildfire has a four-second independent cooldown")
 cast_action(1,"wildfire",3);cast_action(1,"wildfire",4)
 check(row(1,a).stacks==268,"duplicate and cooldown-limited casts cannot spread")
 add_burning(1,a,8,now)
 check(Fire.eligible(row(1,a))==16,"new direct application does not reclassify existing copies")
 # Native and copied stacks both decay; mixed provenance remains stable.
 Fire.tick(g,c.Clock.advance(g,.5),now)
 check(Fire.eligible(row(1,a))<16 and Fire.eligible(row(1,b))==0 and Fire.eligible(row(1,-1))==160 and row(2,-1).stacks<140,"mixed decay reduces eligible and copied stacks without promotion; older owner still decays first")
 var own_before:=[int(row(1,-1).stacks),int(row(1,a).stacks),int(row(1,b).stacks)]
 var other_before:int=row(2,-1).stacks
 var distant_before:int=row(1,distant).stacks
 var hp_before:=[g.encounter.hp(-1),g.encounter.hp(a),g.encounter.hp(b)]
 var conversion:int=c.Cards.ledger(g.players[1]).amount("flashover")
 var expected:=0
 for amount:int in own_before:expected+=roundi(float(maxi(1,floori(amount*.25)))*conversion/100.)
 cast_action(1,"flashover",5)
 for i:int in 3:
  var victim:int=[-1,a,b][i]
  check(row(1,victim).stacks==own_before[i]-maxi(1,floori(own_before[i]*.25)) and g.encounter.hp(victim)==hp_before[i]-expected,"each cluster member spends its own Burning and receives three independent overlapping blasts")
 check(row(2,-1).stacks==other_before and row(1,distant).stacks==distant_before,"Flashover cannot consume another player's stacks or an out-of-range enemy")
 check(g.players[1][Active.STATE].actions.wildfire.ready==ready and g.players[1][Active.STATE].actions.flashover.ready>preload("res://combat_clock.gd").now(),"Flashover is usable while Wildfire remains on cooldown")
 var report:Dictionary=g.expedition_statistics.current_report(run,first,now)
 check(report.party.affinity.get("Flashover",0)==expected*3 and report.players[0].affinity.get("Flashover",0)==expected*3 and report.players[1].affinity.get("Flashover",0)==0,"all actual overlapping HP events credited to the activating character by ER01")
 var before_second:int=row(1,-1).stacks
 cast_action(2,"flashover",6)
 check(row(1,-1).stacks==before_second and row(2,-1).stacks==other_before-maxi(1,floori(other_before*.25)),"a second player can detonate independently without consuming the first player's contribution")
 var copies:int=g.combat_events.filter(func(e):return e.shape=="wildfire").size()
 check(copies==2,"only actual in-range recipients emit Wildfire streams")
 c.Cards.clear(g.players[1])
 check(Active.actions(g.players[1]).is_empty() and not g.players[1].has(Active.STATE),"removing cards retires both actions and their cooldowns")
 # Original feedback loop: alternating native applications on two targets
 # never turn their copied stacks into eligible input.
 c.reset();c.equip(1,"fire",["form"]);c.own(1,["wildfire"])
 a=c.scout(Vector3(1,0,-2))
 add_burning(1,-1,80,now);add_burning(1,a,80,now)
 cast_action(1,"wildfire",10)
 check(row(1,-1).stacks==80 and row(1,a).stacks==120,"equal direct contributions choose the stable lowest roster slot")
 for i:int in 5:
  Fire.tick(g,c.Clock.advance(g,.25),now)
  add_burning(1,a,8,now);add_burning(1,-1,8,now)
  var source_max:=maxi(Fire.eligible(row(1,a)),Fire.eligible(row(1,-1)))
  var sum_before:=int(row(1,a).stacks)+int(row(1,-1).stacks)
  g.players[1][Active.STATE].actions.wildfire.ready=0 # Model elapsed cooldown without delaying the unit fixture.
  cast_action(1,"wildfire",11+i)
  check(int(row(1,a).stacks)+int(row(1,-1).stacks)==sum_before+roundi(source_max*.5),"repeat cast copies only surviving native intensity, never previous spread")
 var historic:Dictionary=row(1,a)
 historic.erase("eligible_stacks")
 check(Fire.eligible(historic)==0,"ambiguous historical mixed stack provenance never becomes eligible")
 add_burning(1,a,8,now)
 check(Fire.eligible(row(1,a))==8,"later native application restores only its new known direct contribution")
 c.reset();c.equip(1,"fire",["form"]);c.own(1,["wildfire","flashover"])
 a=c.scout(Vector3(1,0,-2));b=c.scout(Vector3(-1,0,-2))
 add_burning(1,-1,160,now);cast_action(1,"wildfire",40)
 g.encounter.set_hp(-1,0)
 g.players[1][Active.STATE].actions.wildfire.ready=0
 cast_action(1,"wildfire",41)
 check(g.players[1][Active.STATE].actions.wildfire.sequence==40 and row(1,a).stacks==80 and row(1,b).stacks==80,"pure Wildfire copies cannot spread when their direct source is gone")
 cast_action(1,"flashover",42)
 check(row(1,a).stacks==60 and row(1,b).stacks==60,"propagated-only contributions retain normal Flashover spending")

func strike(peer: int,target: int,now: int,event: RefCounted=null) -> int:
 var g: Node=c.game
 var before:=Fire.count(Effects.read(g,target).get(Fire.BURNING,{}))
 if event==null:event=c.action(peer,"form")
 # Ordinary contact uses the actual stable target identity and action deduplication.
 c.Events.contact(g,{c.Events.CONTEXT:event},target,now)
 return Fire.count(Effects.read(g,target).get(Fire.BURNING,{}))-before

func check_stoking_targets(now: int) -> void:
 c.reset();c.equip(1,"fire",["form"]);c.own(1,["stoking_strikes","feverish_tempo"])
 var g: Node=c.game
 var a:=c.scout(Vector3(1,0,-2))
 var b:=c.scout(Vector3(2,0,-2))
 check(strike(1,-1,now)==8 and strike(1,-1,now+100)==9 and strike(1,-1,now+200)==10,"Stoking ramps only successive hits on the first enemy")
 var volley:=c.action(1,"form")
 check(strike(1,-1,now+300,volley)==11 and strike(1,a,now+300,volley)==8 and strike(1,b,now+300,volley)==8,"one multi-target strike applies each enemy's own step and new enemies receive base stacks")
 check(strike(1,a,now+300,volley)==0 and strike(1,-1,now+300,volley)==0,"duplicate volley contacts cannot advance or reapply any target sequence")
 check(strike(1,a,now+400)==9 and strike(1,b,now+500)==9 and strike(1,-1,now+600)==12,"switching and returning retains each enemy's own independent three-second streak")
 var codec=preload("res://expedition_suspend_codec.gd").new()
 var saved: Dictionary=codec.decode(codec.encode({"targets":g.players[1][Fire.STOKING]}))
 check(saved.get("targets",{})==g.players[1][Fire.STOKING],"suspension codec preserves only the identified per-target streaks")
 g.players[1][Fire.STOKING]=saved.targets
 check(Fire.tempo_percent(g,g.players[1],now+601)>0,"Feverish Tempo still supplies the existing temporary player-wide attack speed")
 c.equip(2,"fire",["form"]);c.own(2,["stoking_strikes"])
 check(strike(2,-1,now+700)==8 and strike(2,-1,now+800)==9 and strike(1,-1,now+900)==13,"party members maintain separate hit sequences even on the same shared Burning enemy")
 check(strike(1,a,now+3400)==8 and strike(1,-1,now+3400)==14,"an enemy's own three-second timeout resets it without resetting other targets")
 # An enemy slot can be reused; its successor and the next floor must start fresh.
 check(strike(1,b,now+3401)==10,"the soon-to-be-replaced enemy still has an active streak")
 var prior: int=g.encounter.spawn_identity(b)
 g.encounter.set_hp(b,0)
 var replacement: Dictionary=g.make_scout(0,Vector3(2,0,-2),1)
 replacement.hp=10000
 check(g.encounter.register_scout(replacement,b)==b and g.encounter.spawn_identity(b)!=prior and strike(1,b,now+3500)==8,"a new spawn in a recycled slot cannot inherit the previous target's bonus")
 # Use a still-active old-format global sequence to model an existing suspended run.
 g.players[1].erase(Fire.STOKING)
 check(strike(1,-1,now+3600)==8,"historical global Stoking sequences cannot seed a new per-enemy streak")
 c.Expedition.set_world(g,{"combat_epoch":g.participation.epoch()+1})
 Fire.ignite(g,c.action(1,"form"),-1,now+3700)
 check(Fire.count(Effects.read(g,-1)[Fire.BURNING])==8,"floor transition cannot carry a leader's sequence to the next leader")
 c.Cards.clear(g.players[1])
 check(not g.players[1].has(Fire.STOKING) and not g.players[1].has(Fire.SEQUENCE),"card/build cleanup retires all target and speed sequences")
