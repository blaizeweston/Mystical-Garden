extends RefCounted
## Actual generated-tree placement and value-only perch ownership. This
## service chooses a legal starting place, not an enemy intent or hit.
const Catalog=preload("res://enemy_catalog.gd")
const Clock=preload("res://combat_clock.gd")
const Attacks=preload("res://enemy_attack.gd")
const KIND:=4
const SEARCH_RADIUS:=12.0
## A normal initial scout may never be relocated into the entry safety lane.
const INITIAL_ENTRY_CLEARANCE:=8.0
const TREE_FACE_OFFSETS:=[.40,.60,.80,1.0]
## Normal gameplay camera's horizontal offset per metre of elevation. Used
## only to prefer a readable initial perch; never changes collision/sight.
const CAMERA_SLOPE:=Vector2(3.3/14.0,1.0)
const OPENING_DIRECTIONS:=[0,1,-1,2,-2,3,-3,4,-4,5,-5,6]

static func v2(point:Vector3)->Vector2:return Vector2(point.x,point.z)
static func v3(point:Vector2)->Vector3:return Vector3(point.x,0,point.y)
static func body_radius()->float:return float(Catalog.get_kind(KIND).hitbox.radius)

static func tree(field:RefCounted,identity:String)->Dictionary:
	if field.ground==null:return {}
	for prop:Dictionary in field.ground.layout.get("plants",[]):
		if prop.get("kind","")=="tree" and prop.get("id","")==identity and not prop.has("on_mass"):return prop
	return {}

static func face_radius(prop:Dictionary)->float:return float(prop.height)*.105

static func valid(field:RefCounted,record:Variant)->bool:
	if not record is Dictionary or record.size()!=2 or not record.get("tree") is String or not record.get("anchor") is Vector3:return false
	var at:Vector3=record.anchor
	if not at.is_finite() or at.y!=0.0:return false
	var trunk:=tree(field,record.tree)
	if trunk.is_empty():return false
	return valid_anchor(field,trunk,at)

static func valid_anchor(field:RefCounted,trunk:Dictionary,at:Vector3)->bool:
	var distance:=v2(at).distance_to(trunk.center)
	if distance<face_radius(trunk)+TREE_FACE_OFFSETS[0]-.01 or distance>face_radius(trunk)+TREE_FACE_OFFSETS.back()+.01:return false
	if field.occupied(at,body_radius()) or not field.can_spawn(at):return false
	var facing:Vector2=(v2(at)-Vector2(trunk.center)).normalized()
	var end:=v2(at)+facing*2.0
	return field.ground.travel(v2(at),end,body_radius()).distance_to(end)<.002

## The valid path must lead out from the trunk to open ground. Avoid
## starting under a neighboring crown that covers the landing tell at the
## ordinary camera; the actor can still launch to other real legal targets.
## This is a conservative placement preference, not a terrain visibility rule.
static func readable_clearance(trees:Array,point:Vector2,height_offset:=0.0)->float:
	var result:=12.0
	for prop:Dictionary in trees:
		var height:float=float(prop.height)+float(prop.get("elevation",0.0))
		var projected:Vector2=Vector2(prop.center)-CAMERA_SLOPE*maxf(0.0,height*.80-height_offset)
		# Authored canopies can be broader than generation's exclusion band.
		var crown:float=maxf(float(prop.get("clearance",height*.4)),height*(.55 if int(prop.get("family",0))==0 else .40))
		result=minf(result,point.distance_to(projected)-crown)
	return result

static func anchor_available(game:Node,slot:int,at:Vector3)->bool:
	if not game.is_practice_world() and (at.distance_to(game.battlefield.entry)<INITIAL_ENTRY_CLEARANCE or at.distance_to(game.battlefield.advance)<2.4):return false
	for other in range(-1,game.encounter.scout_count()):
		if other!=slot and game.encounter.alive(other) and game.enemy_position(other).distance_to(at)<1.0:return false
	return true


## The standard formation already certified required escorts. Perching
## must not relocate the only qualifying fighter(s) out of that formation.
static func required_escorts(game:Node,slot:int)->Array:
	var result:Array=[]
	var fighter:Vector3=game.encounter.combat_body(slot).pos
	for index in game.encounter.scout_count():
		if not game.encounter.alive(index) or index==slot:continue
		var scout:Dictionary=game.encounter.scout(index)
		if not Catalog.is_support(int(scout.kind)):continue
		var spec:=Catalog.get_kind(int(scout.kind))
		var support:Vector3=scout.pos
		var radius:float=float(spec.get("escort_radius",3.8))
		if fighter.distance_to(support)>radius or not game.battlefield.clear_line(fighter,support,.34):continue
		var others:=0
		for other in range(-1,game.encounter.scout_count()):
			if other==slot or other==index or not game.encounter.alive(other):continue
			var kind:int=game.enemy_kind if other==-1 else int(game.encounter.scout(other).kind)
			if Catalog.is_support(kind):continue
			var point:Vector3=game.enemy_position(other)
			if point.distance_to(support)<=radius and game.battlefield.clear_line(point,support,.34):others+=1
		if others<int(spec.get("escort_min",2)):result.append({"point":support,"radius":radius})
	return result

static func choose(game:Node,slot:int,origin:Vector3)->Dictionary:
	var field=game.battlefield
	var escorts:=required_escorts(game,slot)
	var trees:Array=[]
	var crowns:Array=[]
	for prop:Dictionary in field.ground.layout.get("plants",[]):
		if prop.get("kind","")!="tree":continue
		if v2(origin).distance_to(prop.center)<=SEARCH_RADIUS+9.0:crowns.append(prop)
		if prop.has("on_mass") or v2(origin).distance_to(prop.center)>SEARCH_RADIUS:continue
		var others:Array=game.encounter.scout_tactics()
		others.append(game.encounter.leader_tactics())
		if others.any(func(body):return body.get("framework_perched",false) and body.get("framework_perch",{}).get("tree","")==prop.id):continue
		trees.append(prop)
	trees.sort_custom(func(a,b):
		var aa:=v2(origin).distance_squared_to(a.center);var bb:=v2(origin).distance_squared_to(b.center)
		return aa<bb if not is_equal_approx(aa,bb) else str(a.id)<str(b.id))
	var candidates:Array=[]
	for prop:Dictionary in trees:
		# Try the camera-facing side first so the host trunk doesn't hide
		# the landing from its own approaching player.
		for offset:float in [.8,.6,1.0,.4]:
			for step:int in OPENING_DIRECTIONS:
				var facing:=CAMERA_SLOPE.normalized().rotated(step*TAU/12.0)
				var at:=v3(Vector2(prop.center)+facing*(face_radius(prop)+offset))
				var landing:=v2(at)+facing*2.0
				var readable:=readable_clearance(crowns,landing)
				if readable<.55:continue
				if escorts.any(func(escort):return at.distance_to(escort.point)>float(escort.radius) or not field.clear_line(at,escort.point,.34)):continue
				var perch_view:=readable_clearance(crowns,v2(at),clampf(float(prop.height)*.24,.55,1.2))
				if not anchor_available(game,slot,at):continue
				# A broad dry landing supports the promised sidestep/recovery;
				# don't place the opener on a narrow bridge next to opaque cover.
				if not field.ground.walkable(landing,1.45):continue
				var score:float=2.0*readable+perch_view-.05*origin.distance_to(at)
				candidates.append({"score":score,"prop":prop,"anchor":at})
	candidates.sort_custom(func(a,b):return a.score>b.score)
	for candidate:Dictionary in candidates:
		if valid_anchor(field,candidate.prop,candidate.anchor):return {"tree":candidate.prop.id,"anchor":candidate.anchor}
	return {}

## Initial ordinary/real-terrain practice composition only. A pressure
## reinforcement already has a separately warned entry point; it remains
## detached rather than silently moving that established spawn elsewhere.
static func assign(game:Node)->void:
	for slot in range(-1,game.encounter.scout_count()):
		if not game.encounter.alive(slot):continue
		var scout:Dictionary=game.encounter.combat_body(slot)
		if int(scout.get("kind",-1))!=KIND or not scout.has("framework_perched") or scout.has("framework_perch"):continue
		var record:=choose(game,slot,scout.pos)
		if record.is_empty():continue
		scout.framework_perch=record;scout.framework_perched=true;scout.pos=record.anchor
		if slot==-1:game.tactics.position=scout.pos

static func hints(game:Node)->Array:
	var result:Array=[]
	if not game.participation.active():return result
	var now:=Clock.now()
	for slot in range(-1,game.encounter.scout_count()):
		if not game.encounter.alive(slot):continue
		var scout:Dictionary=game.encounter.combat_body(slot)
		if int(scout.get("kind",-1))==KIND and not scout.get("framework_perched",false) and int(scout.get("windup",0))<=0 and int(scout.get("framework_recovery",0))>now:
			var release:Dictionary=scout.get("wicker_visual_release",{})
			var age:float=float(now-int(release.get("at",-1000000)))*.001
			if age>=0.0 and age<1.0 and release.get("kind","") in ["land","stab"] and release.get("face") is Vector3 and release.face.is_finite():
				var recovery:=Attacks.warning(-4750-slot,"wicker_pose",scout.pos,release.face,0.0,0.0,1.-age)
				recovery.actor=slot;recovery.pose="wicker_land" if release.kind=="land" else "wicker_recover"
				recovery.elapsed=age;recovery.total=1.0;recovery.wicker_side=clampi(int(release.get("side",0)),0,1)
				result.append(recovery)
		if not scout.has("framework_perch"):continue
		var record:Dictionary=scout.get("framework_perch",{})
		var trunk:=tree(game.battlefield,str(record.get("tree","")))
		if trunk.is_empty():continue
		var at:Vector3=scout.pos
		var still_perched:bool=scout.framework_perched and at.distance_to(record.anchor)<=.002
		var hint:=Attacks.warning(-4700-slot,"perch_pose",at,v3(trunk.center),0.0,0.0,maxf(0.0,(int(scout.windup)-Clock.now())/1000.0))
		hint.actor=slot;hint.pose="perched" if still_perched else "wicker_ground";hint.perch_active=still_perched;hint.perch_height=clampf(float(trunk.height)*.24,.55,1.2)
		hint.perch_tree=record.tree;hint.perch_family=int(trunk.get("family",0));hint.perch_variant=int(trunk.get("variant",0));hint.perch_tone=float(trunk.get("tint",.5))
		hint.perch_radius=face_radius(trunk)
		result.append(hint)
	return result
