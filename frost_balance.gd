extends RefCounted

# Provisional CR03 tuning. Movement values are fractions and damage is HP
# before the target's existing mitigation.
const STACKS_TO_RUPTURE := 3
const BRITTLE_MS := 3600
const BOSS_SLOW_SCALE := .5
const BLOOM_RADIUS := 2.25
const BLOOM_OPEN_HP := 9
const BLOOM_DELAY_MS := 625
const BLOOM_COOLDOWN_MS := 8000
const WARD_RADIUS := 2.4
const RESPONSE_MS := 4500
const QUALITY := {
	"ordinary": {"move_slow": .08, "max_shatter_hp": 12},
	"refined": {"move_slow": .13, "max_shatter_hp": 21},
}
const VERSION_DATA := [STACKS_TO_RUPTURE, BRITTLE_MS, BOSS_SLOW_SCALE,
	BLOOM_RADIUS, BLOOM_OPEN_HP, BLOOM_DELAY_MS, BLOOM_COOLDOWN_MS, WARD_RADIUS, RESPONSE_MS, QUALITY]


static func description(slot: String, quality: String, resolved: Dictionary = {}) -> String:
	var potency: Dictionary = QUALITY[quality] if resolved.is_empty() else resolved
	var line: String = {
		"core": "Rime Bloom · Opening petals deal %d HP and apply two stacks. Closing petals apply %d stacks after %.3f s within %.2f m. %.1f s cooldown." % [BLOOM_OPEN_HP+int(potency.get("opening_bonus_hp",0)), 1+int(potency.get("closing_stacks",0)), BLOOM_DELAY_MS / 1000.0, BLOOM_RADIUS, BLOOM_COOLDOWN_MS / 1000.0],
		"form": "Brittle Strikes · One stack per enemy per direct weapon attack.",
		"catalyst": "Frost Catalyst · One stack per mapped offensive contact or actual block burst (%.1f m). Healing and movement can grant a %.1f s single-use response to an unblocked enemy hit you survive." % [WARD_RADIUS, RESPONSE_MS / 1000.0],
	}[slot]
	if slot == "form" and int(potency.get("extra_stack_milli", 0)) > 0:
		var stacks_per_hit := 1.0 + int(potency.extra_stack_milli) / 1000.0
		line = "Brittle Strikes · Each direct basic hit builds %s Brittle stacks per enemy. Partial stacks carry over." % String.num(stacks_per_hit, 3)
	var root_note := " Rime Lock roots surviving rupture victims for %.3f s." % (int(potency.get("rupture_root_ms",0))/1000.0) if int(potency.get("rupture_root_ms",0))>0 else ""
	return line + root_note + "\nEach stack slows movement by %d%% and stores one third of your current maximum shatter damage (%.2f resolved). Three shared stacks rupture once; baseline rupture has no root. Stacks expire after %.1f s without application. Bosses take half the slow." % [
		roundi(100 * potency.move_slow)+int(potency.get("slow_bonus_percent",0)), float(potency.get("personal_cap_hp",potency.max_shatter_hp))+float(potency.get("source_shatter_hp",0)), BRITTLE_MS / 1000.0,
	]
