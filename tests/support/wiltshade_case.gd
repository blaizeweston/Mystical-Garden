extends RefCounted
const Clock=preload("res://combat_clock.gd")
const Vitals=preload("res://player_vitals.gd")
const Cond=preload("res://player_hit_conditions.gd")
const Outgoing=preload("res://outgoing_hits.gd")
const Codec=preload("res://expedition_suspend_codec.gd")
const Lob=preload("res://tests/support/nightbloom_lob_case.gd")
const Manifest=preload("res://mob_sim/abilities/manifestations.gd")
const Wilt=preload("res://enemy_wiltshade.gd")
const Catalog=preload("res://enemy_catalog.gd")
const BASIC="glasscap_volley"
const LINK="glasscap_crossfire"

static func lock(game:Node,slot:int,ability:String)->bool:
	for i in 420:
		var body:Dictionary=game.encounter.scout(slot)
		if int(body.windup)>0:return body.attack.get("framework_release",{}).get("ability","")==ability
		Lob.step(game)
	return false

static func point_for(game:Node,origin:Vector3,nodes:Array=[],avoid:Vector3=Vector3.INF)->Vector3:
	for radius in [4.0,4.5,3.0,5.0,5.6]:
		for i in 24:
			var at:=origin+Vector3(cos(i*TAU/24),0,sin(i*TAU/24))*float(radius)
			if avoid.is_finite() and avoid.distance_to(at)<2.0:continue
			if not game.battlefield.can_spawn(at) or not game.battlefield.clear_line(origin,at):continue
			if nodes.any(func(n):return Wilt.v3(n.point).distance_to(at)<1.75):continue
			return at
	return Vector3.INF

static func warns(game:Node)->Array:
	return game.attack_hints_snapshot().filter(func(h):return h.role=="wilt_link")

static func releases(game:Node,since:int)->Array:
	return game.combat_events.filter(func(e):return e.id>since and e.kind=="enemy_release")

static func leaf(nodes:Array,links:Array)->int:
	for node in nodes.slice(1):
		if links.filter(func(e):return e.a.slot==node.slot or e.b.slot==node.slot).size()==1:return node.slot
	return -1

static func survives(links:Array,broken:int)->Array:
	return links.filter(func(e):return e.a.slot!=broken and e.b.slot!=broken)

static func visible_model(game:Node,slot:int,copy:bool)->bool:
	var visual:Dictionary=game.stage.scout_models[slot]
	game.stage.ensure_enemy(game.stage.support_models[slot],visual,game.encounter.scout_codes(Clock.now())[slot])
	return visual.model.get_meta("prototype_enemy_id","")=="glasscap" and visual.get("wilt_copy",false)==copy and visual.model.get_node("TwistedTree/WiltCrown/OriginalBloom").visible!=copy

static func defeat_count(game:Node)->int:
	var data:Dictionary=game.expedition_statistics.savepoint()
	return int(data.get("party",{}).get("kills",0))

static func exercise(game:Node,slot:int=0)->String:
	var scout:Dictionary=game.encounter.scout(slot)
	var player:Dictionary=game.players[1];var origin:Vector3=scout.pos
	var token:int=game.encounter.token(slot)
	player.pos=point_for(game,origin)
	if not Vector3(player.pos).is_finite() or not lock(game,slot,BASIC):return "actual scripted base spell"
	var capture:Dictionary=scout.attack.framework_release.duplicate(true)
	var mark:Vector3=scout.attack.patches[0]
	if capture.manifest.sites.size()!=2 or not Manifest.valid(capture.manifest,"spell",capture.origin) or not capture.manifest.links.is_empty() or game.encounter.scout_count()<1:return "two exact planned sites, direct ground mark"
	var hints:Array=game.attack_hints_snapshot()
	if hints.filter(func(h):return h.get("cue","")=="Copy bloom").size()!=2 or not hints.any(func(h):return h.get("cue","")=="Wilt spell" and is_equal_approx(float(h.radius),1.25)):return "separate true ground and non-damaging copy-site warnings"
	if not visible_model(game,slot,false):return "original identifying bloom"
	var view:Dictionary=game.stage.scout_models[slot]
	game.stage.animate_enemy(game.stage.support_models[slot],view,game.stage.WILD_OFFSET+origin,true,.2,scout.attack)
	if not view.model.get_node("TwistedTree/WiltCrown/SpellCharge").visible:return "flowers flare on actual copy birth warning"
	player.pos=mark
	var due:int=scout.windup;var hp:=Vitals.current_hp(player);var start:int=game.combat_event_serial
	Lob.advance_to(game,due-20)
	if Vitals.current_hp(player)!=hp or Wilt.nodes(game,slot).size()!=1:return "no early damage or phantom copy"
	var saved:=Codec.new().encode(game.encounter.savepoint())
	scout.attack.framework_release.manifest.sites[0]+=Vector2(8,0)
	game.enemy_framework.invalidate()
	if game.enemy_framework.prepare():return "malformed captured site refuses rebuild"
	game.encounter.restore_savepoint(Codec.new().decode(saved));game.enemy_framework.invalidate();scout=game.encounter.scout(slot)
	if not game.prepare_resumed_enemy_framework() or scout.attack.framework_release!=capture:return "exact capture restored, no new procedural sites"
	Lob.advance_to(game,due)
	var nodes:=Wilt.nodes(game,slot)
	if Vitals.current_hp(player)>=hp or nodes.size()!=3 or scout.pos!=origin or not game.enemy_hazards.is_empty():return "real ground hit, two live copies, no additional damage geometry or swap yet"
	for node in nodes.slice(1):
		if not game.encounter.scout(node.slot).summoned or game.encounter.hp(node.slot)!=maxi(1,roundi(float(scout.max_hp)*.25)) or not visible_model(game,node.slot,true):return "actual reduced-health copy without identifying bloom"
	player.pos=point_for(game,origin,nodes)
	if not Vector3(player.pos).is_finite() or not lock(game,slot,LINK):return "scripted real independent links (got %s)"%scout.get("attack",{}).get("framework_release",{}).get("ability","none")
	var links:Array=scout.attack.framework_release.manifest.links.duplicate(true)
	if links.size()!=2 or warns(game).size()!=2:return "two real nearest-neighbor committed warning bands"
	var mesh:=ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var first:Dictionary=links[0];var from:=Wilt.v3(first.a.point);var to:=Wilt.v3(first.b.point)
	if not preload("res://enemy_move_feedback.gd").paint_wilt_link(game.stage.get_node("CombatEffects"),mesh,from,to,1.0,.55,from,1.4):return "near visible portion of actual linked tell"
	mesh.surface_end()
	var verts:PackedVector3Array=mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for v in verts:
		if Vector2(v.x-from.x,v.z-from.z).length()>1.49:return "current-sight clipping of actual linked tell"
	var broken:=leaf(nodes,links)
	if broken<0:return "leaf copy exists"
	var keep:=survives(links,broken)
	var old_count:int=game.encounter_kill_records.size()
	var defeats:=defeat_count(game)
	var broken_pos:Vector3=game.encounter.position(broken)
	var defeated:=Outgoing.hit_world(game,1,broken,broken_pos,{"damage":1000.0,"knockback":0.0},Clock.now())
	if defeated.get("after_hp",-1)!=0 or game.encounter.alive(broken) or game.encounter_kill_records.size()!=old_count or defeat_count(game)!=defeats:return "real copy defeat yields no monster defeat/trophy"
	if warns(game).size()!=1 or keep.size()!=1 or scout.attack.framework_release.manifest.links!=links:return "broken copy clears only its own warning; original capture is not rewritten"
	var edge:Dictionary=keep[0];player.pos=Wilt.v3(edge.a.point.lerp(edge.b.point,.5));player[Cond.STATE]=player[Cond.STATE].clear_grace()
	hp=Vitals.current_hp(player);start=game.combat_event_serial
	due=scout.windup
	Lob.advance_to(game,due)
	var events:=releases(game,start).filter(func(e):return e.shape=="wilt_link")
	if events.size()!=1 or Vitals.current_hp(player)>=hp:return "only surviving exact link releases and hits"
	if not Lob.world_point(events[0].from).is_equal_approx(Wilt.v3(edge.a.point)) or not Lob.world_point(events[0].to).is_equal_approx(Wilt.v3(edge.b.point)) or not is_equal_approx(float(events[0].reach),1.0):return "accepted petal band uses true original link geometry"
	# After the actual link cooldown begins, an independently aimed spell
	# may swap with the remaining copy; capacity of unrelated hazards is irrelevant.
	nodes=Wilt.nodes(game,slot);var other:Dictionary=nodes[1]
	if game.is_practice_world():game.set_control("movement",true)
	scout.rooted_until=Clock.now()+20000
	for i in 32:game.Bosses.hazard(game,Vector3.ZERO,.2,Clock.now(),200,"web",100000)
	player.pos=point_for(game,origin,nodes,mark)
	if not Vector3(player.pos).is_finite() or not lock(game,slot,BASIC):return "real next ground spell with one remaining copy and full unrelated hazards"
	capture=scout.attack.framework_release
	if capture.manifest.swaps.size()!=1 or capture.manifest.swaps[0].token!=other.token or not capture.manifest.sites.is_empty():return "only current surviving copy is captured for possible swap"
	player.pos=scout.attack.patches[0]
	Lob.advance_to(game,int(scout.windup))
	if game.encounter.token(slot)!=token or not scout.pos.is_equal_approx(Wilt.v3(other.point)) or game.encounter.position(other.slot)!=origin or not visible_model(game,slot,false) or not visible_model(game,other.slot,true):return "actual swap preserves original identity, mark and independently damageable copy"
	if game.enemy_hazards.size()!=32:return "no alteration of unrelated hazard capacity"
	var source:Vector3=scout.pos
	Outgoing.hit_world(game,1,slot,source,{"damage":1000.0,"knockback":0.0},Clock.now())
	if game.encounter.alive(slot) or not Wilt.nodes(game,slot).is_empty() or game.encounter.alive(other.slot) or game.encounter_kill_records.size()!=old_count+1:return "original dies once and all copies dissipate"
	game.enemy_hazards.clear()
	return ""
