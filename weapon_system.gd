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


static func describe(stats: Dictionary) -> String:
	var damage := str(stats.damage)
	if stats.has("damage_min"):
		damage = Preview.range_label(Preview.weapon_range(stats, int(stats.get("class_power", 0))))
	var held:=preload("res://weapon_motion.gd").maintained_profile(str(stats.get("visual","")))
	var targets := "One selected enemy" if held.get("tether",false) else "All intersecting enemies" if preload("res://weapon_motion.gd").all_target_spatial(str(stats.get("visual","")),str(stats.pattern)) else "%d target(s)" % stats.targets
	var text := "%s\n%s · %s\n%s damage · %.1f m reach\nAttack speed: %s attacks/sec" % [
		stats.name, str(stats.pattern).capitalize(), targets, damage, stats.reach, Preview.attack_speed(int(stats.interval))]
	var charge:=preload("res://weapon_motion.gd").charge_profile(str(stats.get("visual","")))
	if held.get("tether",false):
		text+="\nAim at an enemy and hold attack to maintain a damaging tether. Release or break clear range to sever it."
	elif not held.is_empty():
		text+="\nHold attack to maintain a moving root front. Release to stop."
	elif preload("res://weapon_motion.gd").is_autonomous(str(stats.get("visual",""))):
		var area:=preload("res://weapon_motion.gd").autonomous_profile(str(stats.visual))
		if area.kind=="cloud":
			text+="\nLaunches a moving area; pulses every %.1f s for %.1f s. Up to %d active."%[float(area.pulse_ms)/1000.0,float(area.lifetime_ms)/1000.0,int(area.max_active)]
		elif area.kind=="seed":
			text+="\nLaunches a seed that erupts after landing and %.2f s of growth, striking all enemies within %.1f m."%[float(area.grow_ms)/1000.0,float(area.radius)]
		elif area.kind=="wave":
			text+="\nRing the bell to send out an expanding resonance over %.2f s. Each enemy contacted by the wave takes damage once." % (float(area.lifetime_ms)/1000.0)
		elif area.kind=="omen":
			text+="\nProject an omen directly onto the aimed ground. After %.2f s, it blooms once and damages all enemies within %.1f m."%[float(area.grow_ms)/1000.0,float(area.radius)]
	if not charge.is_empty():
		text+="\nHold for %.1f s: +%d HP, +%.1f m reach; release to strike." % [int(charge.max_ms)/1000.0,Preview.effect_hp(float(charge.bonus_damage)),float(charge.bonus_reach)]
		if charge.has("timed_min_ms"):text+="\nRelease as the draw glows for an extra +%d HP."%Preview.effect_hp(float(charge.timed_bonus_damage))
	if str(stats.visual)=="ring":text+="\nReturns toward you after outbound travel. Each leg can strike a target once; catch the disc before throwing again."
	if str(stats.visual)=="whip":text+="\nProject roots along the ground, damaging every eligible enemy in the path and drawing eligible lesser enemies closer."
	if str(stats.visual)=="fan":
		var hymn:Dictionary=preload("res://weapon_motion.gd").profile("fan").resonance
		text+="\nLaunch one note; after the first hit, it cascades to nearby clear enemies within %.1f m for %d%% damage per additional contact, never repeating a target."%[float(hymn.hop_range),roundi(float(hymn.damage_fraction)*100)]
	if str(stats.visual)=="knives":
		var mark:Dictionary=preload("res://weapon_motion.gd").profile("knives").mark
		text+="\nConsecutive hits on an enemy build its own mark for %.1f s; every %d strikes release %d bonus damage."%[float(mark.duration_ms)/1000.0,int(mark.threshold),int(mark.payoff_hp)]
	if str(stats.visual)=="scythe":
		var echo:Dictionary=preload("res://weapon_motion.gd").profile("scythe").echo
		text+="\nLeaves a spectral crescent that repeats the captured footprint after %.2f s for %d%% of its damage."%[float(echo.delay_ms)/1000.0,roundi(float(echo.damage_fraction)*100)]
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
