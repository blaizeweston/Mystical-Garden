extends RefCounted
const Traits=preload("res://combat_traits.gd")
const Classes=preload("res://class_catalog.gd")
const Preview=preload("res://combat_balance_preview.gd")
const MONSTER_CARGO_LIMIT := 8
const SLOT_NAMES := ["Core","Form","Catalyst"]

static func add_effects(result: Dictionary,effects: Dictionary,scale: float=1.0) -> void:
	for key in effects:
		if key=="pattern":
			result.pattern=effects[key]
		elif effects[key] is int or effects[key] is float:
			result[key]=float(result.get(key,0))+float(effects[key])*scale

static func tune_affinity_basic(stats: Dictionary, cards: Dictionary = {}) -> void:
	preload("res://expedition_grafts.gd").tune_basic(stats)
	stats.damage = float(stats.damage) + float(cards.get("ordinary_weapon_damage", 0)) / Preview.scale()
	stats.interval = preload("res://affinity_cards.gd").attack_interval(int(stats.interval), int(cards.get("ordinary_weapon_interval", 0)))
	# Freeze applicable techniques in the same basic-attack snapshot as damage and timing.
	var techniques := {}
	var facts := {}
	var eligibility = preload("res://card_eligibility.gd")
	for id: String in cards:
		if not (preload("res://warden_ranger_cards.gd").DEFINITIONS.has(id) or preload("res://weaver_reaper_oracle_cards.gd").DEFINITIONS.has(id)):
			continue
		if facts.is_empty(): facts = eligibility.facts(stats.affinity_build)
		if int(cards[id]) > 0 and eligibility.catalog_requirement(id, facts).is_empty():
			techniques[id] = cards[id]
	if not techniques.is_empty(): stats.weapon_card_values = techniques


static func display_geometry(stats: Dictionary) -> Dictionary:
	var cards = preload("res://weaver_reaper_oracle_cards.gd")
	var weapon = preload("res://weapon_motion.gd")
	var form := str(stats.get("visual",""))
	var targets := ""
	if weapon.is_tether(form): targets = "One selected enemy"
	elif weapon.all_target_spatial(form,str(stats.pattern)): targets = "All intersecting enemies"
	var area := cards.area_profile(form,stats,weapon.autonomous_profile(form)) if weapon.is_autonomous(form) else {}
	var reach := float(area.get("reach",stats.reach))
	if form == "fan": targets = "Up to %d enemies" % cards.lyre_contacts(stats,weapon.profile(form).resonance)
	if form == "ring": reach = preload("res://warden_ranger_cards.gd").disc_reach(stats)
	if form == "bow" and preload("res://warden_ranger_cards.gd").bow_targets(stats,true) > 1: targets = "1 target, 2 on a timed shot"
	return {"area":area,"reach":reach,"target_rule":targets}


static func describe(stats: Dictionary) -> String:
	var damage := str(stats.damage)
	if stats.has("damage_min"):
		damage = Preview.range_label(Preview.weapon_range(stats, int(stats.get("class_power", 0))))
	var cards = preload("res://weaver_reaper_oracle_cards.gd")
	var weapon = preload("res://weapon_motion.gd")
	var form := str(stats.get("visual",""))
	var held:=weapon.maintained_profile(form)
	var geometry := display_geometry(stats)
	var reach := float(geometry.reach)
	var area: Dictionary = geometry.area
	var targets: String = geometry.target_rule if not geometry.target_rule.is_empty() else "%d target(s)" % stats.targets
	var text := "%s\n%s · %s\n%s damage · %.1f m reach\nAttack speed: %s attacks/sec" % [
		stats.name, str(stats.pattern).capitalize(), targets, damage, reach, Preview.attack_speed(int(stats.interval))]
	var charge:=weapon.charge_profile(form)
	if held.get("tether",false):
		text+="\nAim at an enemy and hold attack to maintain a damaging tether. Release or break clear range to sever it."
	elif not held.is_empty():
		text+="\nHold attack to maintain a moving root front. Release to stop."
	elif not area.is_empty():
		if area.kind=="cloud":
			var movement := "Takes root at the aimed ground" if area.get("stationary",false) else "Drifts forward"
			text+="\n%s and pulses within %.2f m every %.1f s for %.1f s. Up to %d clouds active."%[movement,float(area.radius),float(area.pulse_ms)/1000.0,float(area.lifetime_ms)/1000.0,int(area.max_active)]
		elif area.kind=="seed":
			text+="\nLaunches a seed that erupts after landing and %.2f s of growth, striking all enemies within %.1f m."%[float(area.grow_ms)/1000.0,float(area.radius)]
		elif area.kind=="wave":
			text+="\nA ring spreads %.1f m over %.2f s and hits each enemy once." % [float(area.get("reach",reach)),float(area.lifetime_ms)/1000.0]
		elif area.kind=="omen":
			text+="\nProject an omen directly onto the aimed ground. After %.2f s, it blooms once and damages all enemies within %.1f m."%[float(area.grow_ms)/1000.0,float(area.radius)]
	if not charge.is_empty():
		text+="\nHold for %.1f s: +%d HP, +%.1f m reach; release to strike." % [int(charge.max_ms)/1000.0,Preview.effect_hp(float(charge.bonus_damage)),float(charge.bonus_reach)]
		if charge.has("timed_min_ms"):text+="\nRelease as the draw glows for an extra +%d HP."%Preview.effect_hp(float(charge.timed_bonus_damage))
	if form=="spear":
		var thrust:=preload("res://warden_ranger_cards.gd").spear_reach(stats,"Attack_spear")
		if thrust>reach: text+="\nOpening thrust gains %.2f m of reach."%(thrust-reach)
	if str(stats.visual)=="ring":text+="\nReturns toward you after outbound travel. Each leg can strike a target once; catch the disc before throwing again."
	if str(stats.visual)=="whip":text+="\nProject roots along the ground, damaging every eligible enemy in the path and drawing eligible lesser enemies closer."
	if str(stats.visual)=="fan":
		var hymn:Dictionary=preload("res://weapon_motion.gd").profile("fan").resonance
		text+="\nEach note can jump up to %.2f m to a new enemy for %d%% damage."%[cards.lyre_reach(stats,hymn),roundi(float(hymn.damage_fraction)*100)]
	if str(stats.visual)=="knives":
		var mark:Dictionary=preload("res://weapon_motion.gd").profile("knives").mark
		text+="\nConsecutive hits on an enemy build its own mark for %.1f s; every %d strikes release %d bonus damage."%[cards.talon_window(stats,mark)/1000.0,int(mark.threshold),int(mark.payoff_hp)]
	if str(stats.visual)=="scythe":
		var echo:Dictionary=preload("res://weapon_motion.gd").profile("scythe").echo
		var direction := "behind the original swing" if cards.value(stats,"cross_reap")>0 else "through the original swing"
		text+="\nAfter %.3f s, a spectral blade sweeps %s for %d%% damage."%[cards.scythe_delay(stats,echo)/1000.0,direction,roundi(float(echo.damage_fraction)*100)]
	if form in ["whip","threadbloom"]:
		var added_pull := cards.value(stats,"graves_tow" if form=="whip" else "spindle_draw")*.01
		if added_pull>0.0: stats=stats.merged({"pull":float(stats.get("pull",0.0))+added_pull},true)
	for key in ["recovery","pull","knockback","stagger","heal_on_kill","windup_damage","skill_heal","skill_cooldown","skill_duration","dodge_cooldown"]:
		if float(stats.get(key,0))!=0:
			var amount=stats[key]
			if stats.has("damage_min") and key=="heal_on_kill":
				var limit: int=preload("res://expedition_sustain.gd").KILL_BUDGET_HP
				text+="\n"+Preview.heal_label(float(amount))+" per eligible kill · %d HP per floor"%limit
			else:
				text+="\n"+Classes.effect_text({key:amount},stats.has("damage_min"))
	if stats.has("damage_min") and float(stats.get("max_health",0))>0:
		text+="\n+%d Max HP"%Preview.effect_hp(float(stats.max_health))
	if not stats.interactions.is_empty():
		text+="\n\nInteractions: "+", ".join(stats.interactions)
	var behavior:=Traits.describe(stats,true)
	if not behavior.is_empty(): text+="\n"+behavior
	return text
