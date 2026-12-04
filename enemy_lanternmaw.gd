extends RefCounted
## A Lanternmaw's bait is an appendage, not a collectible specimen or a
## second enemy. The live roster owns its concealment, line and contact
## receipts. All displacement uses the actual host terrain solver.
const KIND:=12
const OFFSET:=2.20
const MIN_OFFSET:=1.65
const CONTACT:=.42
const RELEASE_CONTACT:=.64
const AMBUSH_PULL:=.90
const TOUCH_PULL:=1.80
const REVEAL_RECOVERY:=750
const KEY:="framework_lantern"
const PREFIX:="lantern:"
const Flora=preload("res://wild_flora.gd")
const Seeds=preload("res://seed_catalog.gd")
const Life=preload("res://player_lifecycle.gd")
const Clock=preload("res://combat_clock.gd")
const Feedback=preload("res://enemy_move_feedback.gd")

static func fresh()->Dictionary:
	return {"offset":Vector2.ZERO,"concealed":false,"contacts":[]}

static func xz(at:Vector3)->Vector2:return Vector2(at.x,at.z)
static func v3(at:Vector2)->Vector3:return Vector3(at.x,0,at.y)

static func valid(value:Variant)->bool:
	if not value is Dictionary or value.size()!=3 or not value.get("offset") is Vector2 or not value.offset.is_finite() or not value.get("concealed") is bool or not value.get("contacts") is Array or value.contacts.size()>4:return false
	var length:float=value.offset.length()
	if not is_zero_approx(length) and (length<MIN_OFFSET-.001 or length>OFFSET+.001):return false
	if value.concealed and (is_zero_approx(length) or not value.contacts.is_empty()):return false
	var seen:Array=[]
	for contact in value.contacts:
		if not contact is int or contact<=0 or seen.has(contact):return false
		seen.append(contact)
	return true

static func active(scout:Dictionary)->bool:
	return int(scout.get("kind",-1))==KIND and scout.has(KEY)

static func concealed(scout:Dictionary)->bool:
	return active(scout) and scout[KEY].concealed

static func clear_point(game:Node,body:Vector3,point:Vector3)->bool:
	return point.is_finite() and game.battlefield.can_spawn(point) and game.battlefield.clear_line(body,point,.12)

static func point(game:Node,scout:Dictionary)->Vector3:
	if not active(scout) or Vector2(scout[KEY].offset).is_zero_approx():return Vector3.INF
	var at:Vector3=scout.pos+v3(scout[KEY].offset)
	return at if clear_point(game,scout.pos,at) else Vector3.INF

static func offset_for(game:Node,slot:int,avoid:Array[Vector3]=[])->Vector2:
	var body:Vector3=game.encounter.position(slot)
	var token:int=game.encounter.token(slot)
	for radius in [OFFSET,1.85,MIN_OFFSET]:
		for i in 16:
			var angle:=TAU*posmod(token*7+i,16)/16.0
			var dir:=Vector2(cos(angle),sin(angle))*float(radius)
			var at:=body+v3(dir)
			if not clear_point(game,body,at):continue
			if avoid.any(func(other):return at.distance_to(other)<.9):continue
			return dir
	return Vector2.ZERO

## Called after actual formation. Keep natural specimen/RR generation
## independent; their existing occupied-point admission avoids this lure.
static func assign(game:Node,practice:=false)->void:
	var occupied:Array[Vector3]=[game.tactics.position]
	for slot in game.encounter.scout_count():
		if game.encounter.alive(slot):occupied.append(game.encounter.position(slot))
	for slot in game.encounter.scout_count():
		var scout:Dictionary=game.encounter.scout(slot)
		if not game.encounter.alive(slot) or not active(scout):continue
		var direction:=offset_for(game,slot,occupied)
		scout[KEY].offset=direction
		scout[KEY].concealed=not direction.is_zero_approx() and (practice or posmod(int(game.encounter.token(slot)),2)==0)
		if not direction.is_zero_approx():occupied.append(scout.pos+v3(direction))

static func occupied(game:Node)->Array[Vector3]:
	var result:Array[Vector3]=[]
	for slot in game.encounter.scout_count():
		if not game.encounter.alive(slot):continue
		var at:=point(game,game.encounter.scout(slot))
		if at.is_finite():result.append(at)
	return result

static func identity(game:Node,slot:int)->String:
	return "%s%d:%d"%[PREFIX,game.participation.epoch(),game.encounter.token(slot)]

static func reveal(scout:Dictionary,now:int)->bool:
	if not concealed(scout):return false
	scout[KEY].concealed=false
	scout.engaged=true
	scout.ready=maxi(int(scout.ready),now+REVEAL_RECOVERY)
	return true

static func projections(game:Node)->Array:
	var result:Array=[]
	for slot in game.encounter.scout_count():
		var scout:Dictionary=game.encounter.scout(slot)
		if not game.encounter.alive(slot) or not active(scout):continue
		var at:=point(game,scout)
		result.append({"identity":identity(game,slot),"slot":slot,"position":at,"body":scout.pos,"concealed":concealed(scout),"claimed":not concealed(scout),"species":Seeds.index_of("lantern_moss")})
	return result

## Select the closest legitimately actionable visible plant. The same
## ordinary interaction is used for a real specimen and an imitation.
static func select(specimen:Dictionary,lures:Array,at:Vector3,clear:Callable)->Dictionary:
	var selected:Dictionary=specimen if Flora.within_reach(specimen,at,clear) else {}
	var distance:float=INF if selected.is_empty() else at.distance_to(selected.position)
	for lure in lures:
		if not lure.get("concealed",false) or not Flora.within_reach(lure,at,clear):continue
		var next:float=at.distance_to(lure.position)
		if next<distance:
			selected=lure
			distance=next
	return selected

static func enabled(game:Node)->bool:
	return game.multiplayer.is_server() and game.participation.active() and (not game.is_practice_world() or game.session.settings.attacks)

static func pull(game:Node,slot:int,peer:int,distance:float,reason:String)->bool:
	if not enabled(game) or not game.encounter.alive(slot):return false
	var scout:Dictionary=game.encounter.scout(slot)
	var actor:Dictionary=game.players.get(peer,{})
	if not active(scout) or not game.participation.contains(peer) or not game.Life.alive(actor):return false
	var before:Vector3=actor.pos
	var to:Vector3=game.battlefield.dash(before,before.move_toward(scout.pos,distance))
	if not to.is_finite() or to.is_equal_approx(before):return false
	actor.pos=to
	Feedback.release(game,"pulled",before,to,0.0,Color("#f0d09a"),.18)
	game.Journal.event("combat","enemy_pull_applied",{"species":"lantern_lure","actor":game.encounter.token(slot),"move":reason,"target_peer":peer,"target_life":Life.generation(actor),"distance":before.distance_to(to),"floor":game.participation.floor()})
	return true

## No inventory callback or Archive harvest receipt exists for bait.
## An identity minted for another floor, taken bait or an old token cannot
## resolve a second ambush. Ordinary harvest validation occurs first.
static func harvest(game:Node,peer:int,requested:String)->bool:
	if not enabled(game):return false
	var actor:Dictionary=game.players.get(peer,{})
	for slot in game.encounter.scout_count():
		if not game.encounter.alive(slot) or identity(game,slot)!=requested:continue
		var scout:Dictionary=game.encounter.scout(slot)
		if not concealed(scout):return false
		var at:=point(game,scout)
		if not at.is_finite() or not Flora.within_reach({"position":at,"claimed":false},actor.pos,game.battlefield.clear_line):return false
		reveal(scout,Clock.now())
		var life:=Life.generation(actor)
		if life>0:scout[KEY].contacts.append(life)
		pull(game,slot,peer,AMBUSH_PULL,"harvest_ambush")
		game.tell(peer,"The plant was a Lanternmaw's lure!")
		game.Journal.event("combat","lanternmaw_ambush",{"actor":game.encounter.token(slot),"target_life":life,"floor":game.participation.floor()})
		return true
	return false

## Called from the established host turn before the shared brain is
## evaluated. Concealed actors neither move nor attack; revealed actors
## use the normal executor. The separate contact pull is edge-triggered.
static func tick(game:Node,slot:int,now:int)->bool:
	var scout:Dictionary=game.encounter.scout(slot)
	if not active(scout):return false
	var state:Dictionary=scout[KEY]
	var at:=point(game,scout)
	if not at.is_finite() and state.concealed:
		reveal(scout,now)
	if not at.is_finite() and not state.concealed:
		state.offset=offset_for(game,slot)
		at=point(game,scout)
	var retained:Array=[]
	if at.is_finite():
		for peer in game.players.keys():
			var actor:Dictionary=game.players[peer]
			if not game.participation.contains(peer) or not game.Life.alive(actor):continue
			var life:=Life.generation(actor)
			if life<=0:continue
			var distance:float=actor.pos.distance_to(at)
			if life in state.contacts and distance<=RELEASE_CONTACT:
				retained.append(life)
				continue
			if not enabled(game) or distance>CONTACT or not game.battlefield.clear_line(actor.pos,at):continue
			reveal(scout,now)
			retained.append(life)
			pull(game,slot,int(peer),TOUCH_PULL,"appendage_contact")
	state.contacts=retained
	return state.concealed
