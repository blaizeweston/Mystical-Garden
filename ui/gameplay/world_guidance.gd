extends RefCounted
## Pure world-facing guidance. Receives display facts, never Game or actors.
## These strings and warning margins cannot authorize an interaction or a hit.
const Enemies = preload("res://enemy_catalog.gd")
const Seeds = preload("res://seed_catalog.gd")
const Encounter = preload("res://encounter_config.gd")
const Gate = preload("res://gate_interaction.gd")
const WARNING_MARGIN_METERS := 0.7
const CHARGE_MARGIN_METERS := 0.4
const SCOUT_FORM_OFFSET := 19 # Existing compact presentation layout.

static func project(facts: Dictionary) -> Dictionary:
	var result := {"prompt":"","details":"","session_text":"","interaction":{}}
	if facts.wild:
		result.session_text="%s  ·  %d player(s)"%[facts.role,facts.party_size]
		if facts.fallen:
			result.prompt="" if facts.get("spectator_visible",false) else "Fallen · awaiting revival"
		elif not facts.cleared:
			var warning := attack_warning(facts.position,facts.leader,facts.scouts,facts.campaign,facts.warnings)
			result.prompt="Dodge out of the marked attack!" if warning.danger else "Root Cage is closing. Move inward." if warning.closing else "Stand at a hatch site to block it." if warning.hatching else ""
	else:
		result.session_text="%s  |  %d player(s)"%[facts.role,facts.party_size]
		result.session_text+="\nDeepest clear %d  ·  Best extraction %d"%[facts.garden.deepest_clear,facts.garden.best_extraction]
	if facts.role=="Host": result.session_text+="\nHosting on UDP %d"%facts.host_port
	if not facts.fallen:
		result.interaction=_interaction(facts)
	return result


# Follow the interaction route's precedence, even when two targets are in reach.
static func _interaction(facts: Dictionary) -> Dictionary:
	var garden: Dictionary=facts.garden
	if not facts.wild and garden.dormant_near:
		return cue("Dormant Heart","Awaken",garden.heart,2.0,1.54)
	if not facts.rescue.is_empty():
		var rescue: Dictionary=facts.rescue
		var command := "Revive" if rescue.allowed else "Ally’s max HP is too low"
		var revive := cue(str(rescue.name),command,rescue.position,.9,1.02,"interact" if rescue.allowed else "")
		revive.show_name=false # The fallen traveler already has a party nameplate.
		revive.revival = {"cost":int(rescue.cost), "allowed":bool(rescue.allowed)}
		return revive
	if not facts.pickup.is_empty():
		return facts.pickup.duplicate(true)
	if facts.wild:
		return _wild_interaction(facts)
	if garden.near_gate:
		return cue("Wilds Gate","Prepare expedition",garden.gate,2.65,1.55)
	if not facts.garden_interaction.is_empty():
		return facts.garden_interaction.duplicate(true)
	if garden.near_heart:
		var heart := cue("Heart","Open",garden.heart,2.2,1.7)
		if garden.development: heart.actions.append({"binding":"","key":"B","text":"Develop"})
		return heart
	if garden.near_altar:
		return cue("Altar","Use",garden.altar,1.48,1.02)
	var bed: Dictionary=garden.bed
	if bed.is_empty():
		return {}
	if int(bed.species)<0:
		return cue("Garden Bed","Plant",garden.bed_position,.74,.87)
	var name_text: String=Seeds.NAMES[int(bed.species)]
	if int(bed.stage)<3:
		var crop := cue(name_text,"Inspect",garden.bed_position,1.12,.75)
		if garden.get("water_shortcut",false):
			crop.actions.append({"binding":"water_plant","text":"Water plant"})
		return crop
	var harvest := cue(name_text,"Harvest seeds" if bed.flowering else "Harvest parts",garden.bed_position,1.36,.87)
	if not bed.flowering:
		harvest.actions.append({"binding":"flower","text":"Harvest seeds"})
	return harvest


static func _wild_interaction(facts: Dictionary) -> Dictionary:
	if not facts.flora.is_empty():
		var plant: Dictionary=facts.flora
		return cue(Seeds.NAMES[int(plant.species)],"Harvest",plant.position,1.38,.85)
	if not facts.root.is_empty():
		return cue("Returning Root","Secure resource",facts.root.position,1.28,.94)
	if facts.cache_near:
		return cue("Abandoned Seed Pod","Search",facts.cache,1.34,.64)
	if facts.graft_near:
		return cue("Grafting Altar","Use",facts.graft,2.15,1.12)
	if not facts.cleared or facts.gate_distance>Gate.RANGE:
		return {}
	var upgrade: bool=facts.upgrade_open and facts.offer_floor!=facts.floor
	var onward := cue("Onward Gate","Choose upgrade" if upgrade else "Continue",facts.gate,2.65,1.58)
	if facts.extraction_open:
		onward.actions.append({"binding":"extract","text":"Extract"})
	return onward


static func cue(object_name: String, action: String, at: Vector3, height: float, width: float, binding: String = "interact") -> Dictionary:
	return {"name":object_name,"position":at,"height":height,"width":width,"actions":[{"binding":binding,"text":action}]}


## Existing leader, scout and charge warning tests; display margins only.
# Guidance indexes whole stride groups.
@warning_ignore_start("integer_division")
static func attack_warning(at: Vector3, leader: Dictionary, pack: PackedFloat32Array, campaign: PackedInt32Array, hints: Array) -> Dictionary:
	var hatching: bool=leader.boss_kind==22 and hints.any(func(hint):return hint.role=="nursery_exit")
	var modern_orchard:bool=leader.boss_kind==20 and campaign.size()>18 and (campaign[18]&Enemies.ORCHARD_PRESENTATION)!=0
	var modern_bloom:bool=leader.boss_kind==23 and campaign.size()>18 and Enemies.bloom_presentation(campaign[18])
	var modern_matriarch:bool=leader.boss_kind==22 and campaign.size()>18 and Enemies.matriarch_presentation(campaign[18])
	var modern_drowned:bool=leader.boss_kind==21 and campaign.size()>18 and Enemies.drowned_presentation(campaign[18])
	hatching=hatching or (modern_matriarch and hints.any(func(hint):return hint.role=="matriarch_hatch"))
	var warning: bool=not hatching and not modern_orchard and not modern_bloom and not modern_matriarch and not modern_drowned and leader.winding_up and (leader.landing if leader.attack_mode=="vault" else leader.position).distance_to(at)<float(leader.radius)+WARNING_MARGIN_METERS
	var closing:=false
	var exact_actors:Dictionary={}
	for hint in hints:
		if modern_drowned:
			var point:=Vector3(hint.to[0],0,hint.to[2])
			var active:bool=hint.get("active",false)
			match str(hint.role):
				"drowned_breach":warning=warning or (not active and at.distance_to(point)<=float(hint.radius))
				"drowned_bank_sweep":
					var face:=Vector3(hint.face[0],0,hint.face[2]);warning=warning or (not active and preload("res://boss_lair_fights.gd").inside_sweep({"from":point,"face":face,"radius":hint.radius,"inner":0.0,"span":hint.span},at))
				"drowned_crossing_surge":warning=warning or preload("res://drowned_moves.gd").crossing(int(hint.slot)).has_point(Vector2(at.x,at.z))
				"drowned_collapse":warning=warning or at.length()<=float(hint.radius)
				"drowned_crest":warning=warning or (absf(at.distance_to(point)-float(hint.front))<=WARNING_MARGIN_METERS+.3 if active else at.distance_to(point)<=float(hint.inner))
		if modern_matriarch and not hint.get("active",false):
			if hint.role=="matriarch_ribs":warning=warning or preload("res://matriarch_moves.gd").in_strip(int(hint.slot),at)
			elif hint.role=="matriarch_rake":
				var from:=Vector3(hint.from[0],0,hint.from[2]);var face:=Vector3(hint.face[0],0,hint.face[2])
				warning=warning or preload("res://boss_lair_fights.gd").inside_sweep(preload("res://matriarch_moves.gd").rake(from,face),at)
		if modern_bloom and not hint.get("active",false):
			if hint.role=="bloom_ring":warning=warning or preload("res://bloom_moves.gd").contains_ring(float(hint.inner),float(hint.radius),at)
			elif hint.role=="bloom_lane":warning=warning or preload("res://bloom_moves.gd").contains_lane(preload("res://bloom_moves.gd").shape_from_hint(hint),at)
		if modern_orchard:
			var origin:=Vector3(hint.from[0],0,hint.from[2])
			match str(hint.role):
				"orchard_sweep":
					if hint.has("actor"):exact_actors[hint.actor]=true
					var face:=Vector3(hint.face[0],0,hint.face[2])
					var plan:Dictionary={"from":origin,"face":face,"radius":hint.radius,"inner":hint.inner,"span":hint.span}
					warning=warning or preload("res://boss_lair_fights.gd").inside_sweep(plan,at)
				"orchard_wave_pending":warning=warning or (not hint.get("future",false) or float(hint.remaining)<=1.5) and at.distance_to(origin)<=float(hint.inner)
				"orchard_wave":warning=warning or absf(at.distance_to(origin)-float(hint.radius))<WARNING_MARGIN_METERS+.3
				"orchard_rockfall":warning=warning or at.distance_to(origin)<=float(hint.radius)
				"orchard_cage_rise":closing=closing or at.length()>float(hint.radius)-.5
		if hint.get("role","")=="shell_ring" and hint.has("actor") and hint.get("ring_points",[]).size()==8:
			exact_actors[hint.actor]=true
			# A catalogue-radius disk would warn the deliberately safe
			# middle. Its warning is the same union as the actual attack.
			for point in hint.ring_points:
				warning=warning or at.distance_to(Vector3(point[0],0,point[2]))<=float(hint.width)
		elif hint.get("pose","")=="husk_drop" and hint.has("actor"):
			exact_actors[hint.actor]=true
			warning=warning or at.distance_to(Vector3(hint.to[0],0,hint.to[2]))<float(hint.radius)+WARNING_MARGIN_METERS
	for offset in range(2,pack.size(),Encounter.PACK_STRIDE):
		var impact:=Vector3(pack[offset+4],0,pack[offset+5])
		var slot: int=(offset-2)/Encounter.PACK_STRIDE
		if exact_actors.has(slot):continue
		var code: int=campaign[SCOUT_FORM_OFFSET+slot] if campaign.size()>SCOUT_FORM_OFFSET+slot else 0
		var form:=Enemies.decode(code)
		var radius:=Enemies.radius(int(form.kind),int(form.mask))
		warning=warning or (Enemies.get_kind(form.kind).role!="chant" and pack[offset]>0.0 and pack[offset+1]>0.0 and impact.distance_to(at)<radius+WARNING_MARGIN_METERS)
	for hint in hints:
		if hint.role=="charge":
			var start:=Vector3(hint.from[0],0,hint.from[2]);var finish:=Vector3(hint.to[0],0,hint.to[2])
			warning=warning or at.distance_to(Geometry3D.get_closest_point_to_segment(at,start,finish))<=float(hint.width)+CHARGE_MARGIN_METERS
	return {"danger":warning,"hatching":hatching,"closing":closing}
@warning_ignore_restore("integer_division")
