extends RefCounted
## Each predicate identifies an executable slot action. The receiving family owns
## the live status check, outcome and feedback at the actual point of contact.

const FIRE_CORE := {"capability":{"producer":"core","id":"ember_wake"}}
const FROST_CORE := {"capability":{"producer":"core","id":"rime_bloom"}}
const WOOD_CORE := {"capability":{"producer":"core","id":"ironbark"}}
const WATER_CORE := {"capability":{"producer":"core","id":"dewfall"}}
const STORM_CORE := {"capability":{"producer":"core","id":"chain_spark"}}
const SPIRIT_CORE := {"capability":{"producer":"core","id":"phantom_step"}}
const FIRE_FORM := {"capability":{"producer":"form","id":"burning_strikes"}}
const WOOD_FORM := {"capability":{"producer":"form","id":"splintering_strikes"}}
const FROST_FORM := {"capability":{"producer":"form","id":"brittle_strikes"}}
const THORN_FORM := {"capability":{"producer":"form","id":"barbed_strikes"}}
const WATER_FORM := {"capability":{"producer":"form","id":"drenching_strikes"}}
const STORM_FORM := {"capability":{"producer":"form","id":"arcing_strikes"}}
const SPIRIT_CATALYST := {"any":[
	{"capability":{"producer":"catalyst","id":"self_stride"}},
	{"capability":{"producer":"catalyst","id":"recipient_stride"}},
	{"capability":{"producer":"catalyst","id":"radial_stride_and_trace"}},
	{"capability":{"producer":"catalyst","id":"departure_trace_and_landing_stride"}},
]}
const VITAL_CATALYST := {"any":[
	{"capability":{"producer":"catalyst","id":"self_vitality"}},
	{"capability":{"producer":"catalyst","id":"radial_vitality"}},
	{"capability":{"producer":"catalyst","id":"recipient_vitality"}},
	{"capability":{"producer":"catalyst","id":"landing_vitality"}},
]}
const VOID_MOVEMENT := {"any":[
	{"capability":{"producer":"catalyst","id":"unopposed_compression"}},
	{"capability":{"producer":"catalyst","id":"radial_repulsion"}},
	{"capability":{"producer":"catalyst","id":"healing_repulsion"}},
	{"capability":{"producer":"catalyst","id":"landing_repulsion"}},
]}

const DEFINITIONS := {
	"winters_hinge": {
		"title":"Winter’s Hinge", "family":"frost", "scope":"form", "scopes":["Frost Core","Frost Form"],
		"policy":"unique", "requires":{"all":[FROST_CORE,FROST_FORM]}, "limit":1,
		"consumer":["res://frost_combat.gd","redirect_closing_petals"], "trigger":"An owner's direct Frost Form rupture inside their open Rime Bloom",
		"parameter":"redirect_closing_petals", "fixed":1, "unit":"unlock",
		"description":"Rupture Brittle with a basic hit inside your Rime Bloom to move its closing petals there.",
		"detail":"Once per cast. Strike while the petals are open. The bloom must have clear sight of the target and closes at its usual time.",
	},
	"bed_of_embers": {
		"title":"Bed of Embers", "family":"fire", "scope":"core", "scopes":["Fire Core","Fire Form"],
		"policy":"stackable", "requires":{"all":[FIRE_CORE,FIRE_FORM]}, "limit":4,
		"consumer":["res://fire_combat.gd","ignite"], "trigger":"Ember Wake applies Burning to a burning target",
		"parameter":"rekindled_stacks", "values":[2,3,4,5], "unit":"stacks", "label":"Extra Burning",
		"description":"Ember Wake adds +%s Burning stacks to enemies already Burning.",
		"detail":"Ignite an enemy with Burning Strikes before placing the trail. Later trail applications can also feed the same fire.",
	},
	"heartwood_knuckle": {
		"title":"Heartwood Knuckle", "family":"wood", "scope":"form", "scopes":["Wood Core","Wood Form"],
		"policy":"stackable", "requires":{"all":[WOOD_CORE,WOOD_FORM]}, "limit":4,
		"consumer":["res://wood_affinity.gd","splinters"], "trigger":"Splintering Strikes impacts while the attacker has Bark",
		"parameter":"armored_impact_hp", "values":[2,3,4,5], "unit":"hp", "label":"Splinter impact",
		"description":"While Bark protects you, Splintering Strikes deals +%s damage to its first target.",
		"detail":"Cast Ironbark before striking. The bonus ends when your last Bark is spent or expires.",
	},
	"winter_runoff": {
		"title":"Winter Runoff", "family":"water", "scope":"core", "scopes":["Water Core","Frost Form"],
		"policy":"stackable", "requires":{"all":[WATER_CORE,FROST_FORM]}, "limit":4,
		"consumer":["res://water_combat.gd","on_event"], "trigger":"Dewfall hits an enemy with live Brittle",
		"parameter":"brittle_impact_hp", "values":[2,3,4,5], "unit":"hp", "label":"Dewfall impact",
		"description":"Dewfall deals +%s damage to enemies carrying Brittle.",
		"detail":"Strike with Brittle Strikes first, then send the curtain through the target before its stacks rupture or expire.",
	},
	"sapfed_briars": {
		"title":"Sapfed Briars", "family":"thorn", "scope":"form", "scopes":["Thorn Form","Vital Catalyst"],
		"policy":"stackable", "requires":{"all":[THORN_FORM,VITAL_CATALYST]}, "limit":4,
		"consumer":["res://thorn_affinity.gd","grow"], "trigger":"Barbed Strikes grows a thicket while its owner has Vitality",
		"parameter":"vital_thicket_ms", "values":[250,400,550,700], "unit":"ms", "label":"Thicket lifetime",
		"description":"While you have Vitality, thickets grown by Barbed Strikes last +%s s.",
		"detail":"The thicket keeps the longer lifetime even if your Vitality fades. The usual limit on active thickets still applies.",
	},
	"storm_in_the_hollow": {
		"title":"Storm in the Hollow", "family":"storm", "scope":"core", "scopes":["Storm Core","Void Catalyst"],
		"policy":"stackable", "requires":{"all":[STORM_CORE,VOID_MOVEMENT]}, "limit":4,
		"consumer":["res://storm_affinity.gd","on_event"], "trigger":"Chain Spark starts on a Void-controlled enemy",
		"parameter":"controlled_spark_hp", "values":[2,3,4,5], "unit":"hp", "label":"Starting spark",
		"description":"Chain Spark starts with +%s damage when its first target is under Void control.",
		"detail":"Use a Void push or pull to move the target, or catch it inside a Gravity Well. Later jumps inherit the stronger spark.",
	},
	"fleetwater": {
		"title":"Fleetwater", "family":"water", "scope":"form", "scopes":["Water Form","Spirit Catalyst"],
		"policy":"stackable", "requires":{"all":[WATER_FORM,SPIRIT_CATALYST]}, "limit":4,
		"consumer":["res://water_combat.gd","drench"], "trigger":"A direct Drenching Strikes contact during Spiritstride",
		"parameter":"stride_saturation", "values":[3,5,7,9], "unit":"pressure", "label":"Extra Saturation",
		"description":"During Spiritstride, Drenching Strikes builds +%s Saturation per direct hit.",
		"detail":"Use a Spirit Catalyst class skill to gain Spiritstride. The extra pressure counts toward the same Tidal Return.",
	},
	"canopy_circuit": {
		"title":"Canopy Circuit", "family":"storm", "scope":"form", "scopes":["Wood Core","Storm Form","Vital Catalyst"],
		"policy":"stackable", "requires":{"all":[WOOD_CORE,STORM_FORM,VITAL_CATALYST]}, "limit":4,
		"consumer":["res://storm_affinity.gd","on_event"], "trigger":"Arcing Strikes discharges while the attacker has both Bark and Vitality",
		"parameter":"canopy_arc_hp", "values":[3,4,5,6], "unit":"hp", "label":"Starting arc",
		"description":"While you have Bark and Vitality, Arcing Strikes starts with +%s damage.",
		"detail":"Use Ironbark and a Vital Catalyst skill before attacking. The arc checks both benefits on contact and carries the bonus into its jump.",
	},
	"moonlit_relay": {
		"title":"Moonlit Relay", "family":"spirit", "scope":"catalyst", "scopes":["Spirit Core","Spirit Catalyst"],
		"policy":"stackable", "requires":{"all":[SPIRIT_CORE,SPIRIT_CATALYST]}, "limit":4,
		"consumer":["res://spirit_affinity.gd","grant"], "trigger":"Spirit Catalyst grants Spiritstride to an already striding traveler",
		"parameter":"relay_stride_ms", "values":[250,400,550,700], "unit":"ms", "label":"Spiritstride lifetime",
		"description":"Your Spirit Catalyst grants +%s s of Spiritstride to travelers already striding.",
		"detail":"Start Spiritstride with Phantom Step, then renew it with a class skill. Each grant measures its duration from that skill.",
	},
}
