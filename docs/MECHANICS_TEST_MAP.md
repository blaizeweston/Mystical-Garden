# Mechanics and test coverage map

Generated from `tools/test_map.json` by `test_workflow.py document`. Ownership stays in that readable map; retained matching snapshots live in `tools/validation_scope_matches.json`.

Edges describe gameplay/data relationships. Selection uses explicit suite coverage and resource dependencies; it does not follow every visual edge recursively.

```mermaid
flowchart LR
  solo_menu_pause["Solo Game Menu pause<br/> combat deadlines and active expedition time"]
  title_play["Garden Vista title landing<br/> named Gardens<br/> and Traveler List selection"]
  collection_feedback["Confirmed pickup and harvest receipts above the local inventory HUD"]
  wilds_upgrade_ui["Roots of Strength presentation and graft offer comparison"]
  wilds_bestiary["Encounter-only enemy and boss discovery and centered model inspection"]
  boss_health_hud["Authoritative first-sighting boss discovery<br/> encounter-local restore<br/> shared HP and four ornamental health meters"]
  drowned_encounter["Drowned flooded basin<br/> certified causeway and final bank routes<br/> phased shared-life fight"]
  matriarch_encounter["Hollow Matriarch planted nursery<br/> eight awake bed sites<br/> worn earth and snapping temporary collision rows<br/> pursuit<br/> wide rake and party-bounded brood"]
  bloom_encounter["Nameless planted root garden and six guardian beds<br/> authored flowers<br/> reversible rings<br/> alternating petals and meeting-time paired cones<br/> fixed guardian lives and enhanced restoration"]
  orchard_encounter["Orchard planted root locomotion<br/> torn orchard<br/> contracting root wall and escape routes<br/> authored ten-tree motion<br/> committed circular spin and anchored sweep and traveling waves<br/> delayed rockfall<br/> final rooted cage and destructible tendrils"]
  corpse_reanimation["Confirmed defeated life<br/> captured interruptible rite<br/> atomic caster health expenditure and fresh no-reward combat identity"]
  bounded_brood["Encounter-only independently defined offspring<br/> captured hatch and certified child contact<br/> bounded no-reward source budget"]
  manifestations["Living damageable copies<br/> exact swaps<br/> captured linked attack endpoints and reward exclusion"]
  lantern_bait["Roster-owned concealed flora imitation<br/> separate appendage contact<br/> genuine harvest isolation and shared reveal"]
  sonic_relay["Optional actual fighter relay<br/> charged pulse<br/> independently aimed three-beat chain and retained identity/cooldowns"]
  runner_path["Captured continuous runner geometry<br/> per-life advancing receipts<br/> settled global pulses and non-damaging retraction"]
  health_pressure["Per-life HP threshold receipts<br/> queued full warnings and actual accepted movement ember cadence"]
  certified_landing["Exact committed terrain-certified landing<br/> blocked route and rooted refusal<br/> held recovery and range-safe or stationary success-gated follow-up"]
  phase_shell["Conditional closed-shell damage protection<br/> independent accepted lash beats and exact exposed recovery"]
  expanding_wave["Exclusive heavy center and weaker timed swept outer front with life receipts<br/> guarded retry and replicated geometry"]
  directional_cover["Damage-bearing directional curtain<br/> projectile interception<br/> targeted sight and independent root-only grasp"]
  enemy_redesign_models["Botanical prototype presentation and approved normal roster identities"]
  brambleknot_motion["Brambleknot shared knot and twelve vines<br/> planted brake and private airborne net"]
  huskwhorl_presentation["Imported seed and independent shell pivots; captured drop and ring poses<br/> grounded melee opening<br/> socket strands and private comparison"]
  thornweft_motion["Imported connected Thornweft mantle and tips<br/> exact captured runner presentation and private replay"]
  nightbloom_presentation["Nightbloom imported directional poses<br/> vine sockets<br/> render-only charge and shared accepted flight and impact cues<br/> independent private enemy presentation styles"]
  look_lab["Developer Look Lab: author-owned lighting and shader styles chosen independently<br/> live shader settings and shareable presets<br/> on a wandering presentation-only cast"]
  sustained_support["Living escort-dependent support fields<br/> recipient-local movement and recovery<br/> shared native route ownership and replicated field state"]
  husk_presentation["Sporemidden Husk hatch and independent Stalkling"]
  cantor_presentation["Chorusreed Cantor walking roots<br/> three singing bells and unison"]
  windfall_presentation["Rootwrought Colossus Windfall stride<br/> sweep and locked boulder"]
  wiltshade_presentation["Wiltshade Widow's Fan<br/> lily<br/> two copies and exchange"]
  hookthief_presentation["Hookthief Devil's Purse<br/> grasping stems<br/> loaded escape and rake"]
  gravegraft_presentation["Gravegraft Pallveil<br/> flowering tether<br/> wilt and lash"]
  lanternmaw_presentation["Lanternmaw Split Husk<br/> concealed bait<br/> pull and bite"]
  seamroot_presentation["Seamroot copper and plum<br/> marked emergence and braided root sweep"]
  coilpod_presentation["Coilpod Ivory Rift<br/> independent lash poses<br/> exposed recovery and shell reclosure"]
  mantlefern_presentation["Mantlefern Weeping Arch<br/> aligned frond screen<br/> knockback collapse and recovery"]
  pollenveil_presentation["Pollenveil Lace Wake<br/> three strain markings<br/> moving roots and planted pollen"]
  blightbell_presentation["Blightbell hanging veil<br/> committed high cast and admitted venom trajectories"]
  mouldmass_presentation["Rootglass rock<br/> waking gel<br/> contact and regrouping in live encounters and the presentation lab"]
  committed_front_trail["Dormant wake<br/> locked leading contact<br/> actual occupied slowing body<br/> stationary regrouping and guarded restoration"]
  stationary_opening["Actual tree perch<br/> one-shot stationary opening with certified ground landing<br/> detached legal attack and terrain-matched bark"]
  enemy_native_backend["Shared compiled creature executor<br/> navigation and observation runtime input identity"]
  wickerthorn_presentation["Imported woven body<br/> actual tree skin and masked face reveal<br/> distance-driven root gait<br/> committed peel/landing and alternating narrow stab poses"]
  cinderbole_presentation["Imported connected Cinderbole skin<br/> captured planted bough and rupture motion<br/> persistent fissures<br/> host-owned ember particles and private comparison"]
  developer_scenarios["Reproducible developer practice scenarios"]
  developer_live_tuning["Developer Workbench property tuning and presets"]
  developer_testing_arena["Isolated Developer Testing Arena"]
  living_archive["Living Archive records and character copies"]
  wild_flora["Natural Wilds specimens<br/> deterministic selection<br/> party-wide harvest and individual Returning Roots"]
  expedition_statistics["Host expedition statistics<br/> committed results and summary tabs"]
  actor_collision["Shared tangent sliding<br/> mesh-fitted walking bodies and low-stone step-over"]
  garden_development["Terrain-only Garden water<br/> movable owned structures and transactional saved development"]
  garden_heart_view["Garden Heart stages<br/> canopy<br/> root sockets and source preparation"]
  garden_canopy["Foliage-only Garden canopy<br/> spatial visibility and rounded reclamation joins"]
  combat_effects["Owned Core/native effect timelines<br/> lifecycle<br/> bounded execution and rollback"]
  actor_presentation["Detached avatar<br/> spectator and dropped-item presentation"]
  garden_view_ports["Detached Garden water<br/> crop<br/> station and ambience presentation ports"]
  world_presentation["Ordered effects<br/> event audio<br/> exploration and Garden scene presentation"]
  garden_hud["Local Garden HUD layouts and Storage shortcut"]
  world_guidance["Proximity interaction cues<br/> revival Ground Ring<br/> warnings and session labels"]
  guest_replication["Accepted guest state<br/> health reconciliation<br/> owner details and transient events"]
  combat_builds["Shared resolved native<br/> basic<br/> class and preview values"]
  weapon_attacks["Owned ordinary-attack launch<br/> release<br/> projectile/held lifecycle and rollback"]
  arena_combat_bridge["Neural Arena and shared host framework action integration"]
  neural_arena["Isolated Neural Arena practice and network admission<br/> setup<br/> view and trained movement pace"]
  mob_simulation["Enemy framework simulation<br/> definitions and native core (own checks: ai/tests/run_checks.ps1)"]
  mob_neural_brain["Neural enemy observations<br/> independent training pace<br/> rewards and training environment (optional training checks remain separate)"]
  enemy_framework_live["Botanical normal encounter admission<br/> locked attacks<br/> presentation and continuation"]
  progression_ui["Detached seed<br/> Heart research and connected-class views"]
  player_build_ui["Detached inventory and Quick Tags<br/> gate loadout<br/> and Tab stat presentation"]
  garden_feature_ui["Detached Altar<br/> expedition graft and seed planting views"]
  local_gameplay_input["World input priority<br/> menu shortcuts and local command routing"]
  field_guide["Tabbed Field Guide and active key labels"]
  gameplay_ui["Owned HUD<br/> overlay lifecycle<br/> Exit Sheet<br/> checkpoint offers and travel presentation"]
  player_hit_conditions["Owned ordinary Slow<br/> root-only grasp<br/> incoming-hit grace and cleansing"]
  player_protection["Owned native Guard/Ward claims<br/> directional windows and counters"]
  player_weapon_actions["Host weapon action recovery<br/> sequence<br/> aim and pose state"]
  persistence_cutover["Separate guarded save root and explicit offline copy migration"]
  encounter_roster["Host encounter membership<br/> HP<br/> stable target identities and defeat"]
  expedition_grafts["Expedition graft ledgers<br/> altar quotes and source-owned adaptations"]
  departure_settlement["Detached profiles<br/> protected cargo and guarded disconnect settlement"]
  player_lifecycle["Host-owned player life generations and fallen phase"]
  player_vitals["Host-owned current HP<br/> native capacity and temporary Vital capacity"]
  player_cooldowns["Host-owned native Q<br/> R and dodge cooldown deadlines"]
  expedition_wallet["Run-only Essence sparks<br/> floor grants and spending"]
  affinity_cards["Affinity expedition card ledger<br/> rarity<br/> Essence rerolls and owned effects"]
  oracle_progression["Connected Oracle<br/> native Omens and first-run focus admission"]
  void_affinity["Void wells<br/> compression and bounded displacement"]
  spirit_affinity["Spirit stride<br/> traces and attack claims"]
  storm_affinity["Storm discharge and source-owned charges"]
  world_snapshot["Protocol 41 bounded unreliable world snapshots<br/> roster metadata and receive convergence"]
  wood_affinity["CR04B Wood<br/> finite Bark absorption and secondary splinters"]
  thorn_affinity["CR04B Thorn fields<br/> Bleed cadence and stationary patches"]
  vital_affinity["CR04A Vital<br/> native capacity and expedition regeneration"]
  water_affinity["CR04A Water<br/> Drenched impact-time damage and ordinary Slow cleansing"]
  fire_affinity["CR04A Fire<br/> Burning cadence and shared affinity combat clock"]
  frost_affinity["CR03 Frost and native Ward response ownership"]
  combat_affinity_contracts["CR02 development build resolution<br/> Catalyst contracts and event provenance"]
  plant_affinities["Explicit plant affinities and material quality for the inactive combat rework"]
  hex_terrain["Standalone M02 hex grid<br/> terrain data<br/> generator and welded surface"]
  persistence_operations["Guarded release saves<br/> session leases<br/> recovery holds and migrated-save admission"]
  health_pool_hud["Main health pool and floor map layout"]
  persistence_save_access["Opt-in save directory bootstrap and passive inspection"]
  persistence_recovery_plan["Read-only save participant and journal discovery"]
  persistence_authorization["Native persistence operation authorization and legacy mutation containment"]
  foundation["Save formats<br/> identity<br/> transactions and global contracts"]
  seeds["Seed species<br/> cultivation and crossbreeding"]
  plant_growth_models["Species growth meshes<br/> Garden beds<br/> wild specimens<br/> imitations and temporary field plants"]
  items["Item definitions<br/> stacks<br/> stash<br/> safe pouch<br/> Transfer Rail and Quick Tags"]
  inventory_custody["Exclusive personal inventory custody<br/> guarded checkout<br/> return and recovery"]
  weapons["Crafting<br/> grafting<br/> part tags and weapon effects"]
  classes["Class levels<br/> choices and abilities"]
  combat["Cursor aiming<br/> hit shapes<br/> cooldowns and damage"]
  enemies["Enemy families<br/> bosses and adaptation"]
  terrain["Procedural paths<br/> collision and floor exploration"]
  garden["Garden beds<br/> care<br/> scenery and Heart appearance"]
  knowledge["Immediate Heart research<br/> Knowledge accounting and Garden unlocks"]
  progression["Reusable progression tree UI"]
  expeditions["Gates<br/> ready checks<br/> cards and extraction"]
  loot["Individual monster rewards and loot ownership"]
  life["Damage<br/> fallen state<br/> revival and spectating"]
  characters["Character roster<br/> models and customization"]
  menus["Main Menu and connections panel"]
  settings["Bindings<br/> audio<br/> display and aim settings"]
  presentation["HUD<br/> world drawing<br/> animation and effects"]
  diagnostics["Saved diagnostic logs and report export"]
  party_ui["Party portraits<br/> health<br/> disconnected travelers<br/> the Ready Roster and the extraction Vote Card"]
  gate_access["Gate interaction distances<br/> prompts and readiness boundaries"]
  garden_interactions["Garden shoreline interaction<br/> station focus and crop request routing"]
  garden_costs["Garden offering previews and existing party material claims"]
  garden_zones["Garden footprints<br/> Shoreline access and paths"]
  garden_life["Cosmetic Garden wind<br/> water<br/> bounded moths and motion control"]
  garden_cinematics["Saved Garden expansion reveals<br/> growing roots and tracking camera"]
  garden_care["Crop-cycle identity<br/> optional care<br/> delayed rare harvest and flowering exclusion"]
  cultivation_growth["Tier growth times<br/> Wilds/Knowledge rates<br/> spring watering and seed harvest choice"]
  avatar_motion_view["Visible traveller gait<br/> weapon poses and grips"]
  garden_returns["Shared expedition settlement<br/> extraction rewards and banking"]
  garden_cultivation_structures["Localized cultivation structures<br/> harvest benefits and configured bud care"]
  expedition_pressure["Avoidable escalating reinforcement waves and replicated spawn warnings"]
  expedition_ui["Numbered Wilds floor track<br/> revealed history and checkpoint icons"]
  heart_growth_visual["Per-technology Heart growth<br/> sapling/tree model and local cinematic interpolation"]
  garden_stations["Physical Garden stations<br/> trophy offerings<br/> reclamation and spring-water pickup"]
  menu_layout["Title navigation<br/> Save Ledger<br/> categorized settings and in-game menu layout"]
  ui_copy["Player-facing labels<br/> prompts<br/> help and upgrade descriptions"]
  enemy_attack_plan["Locked ordinary and elite attack geometry<br/> pose cues and tactic pressure selection"]
  encounter_composition["Biome-legal mixed packs<br/> reachable escorts<br/> gate access and terrain-aware reinforcements"]
  boss_lair_fights["Orchard and Drowned committed moves<br/> seeded crossing routes<br/> phase cues and exposure"]
  boss_phase_fights["Matriarch rib and hatch previews<br/> Nameless phase growth and committed memory attacks"]
  core_combat["Slot-aware Core builds<br/> aimed casts<br/> thorn contact and owner cooldowns"]
  ability_aim["Hold-to-aim<br/> release-to-cast previews and commands"]
  thorn_adaptation["Thorn Line evidence and the Thornmaw Hound's learned vault"]
  wilds_skill_tactics["Core interference evidence and learned enemy responses"]
  enemy_move_feedback["Resolved Wilds enemy move cues<br/> hazards and combat conditions"]
  warden_progression["Class subclasses<br/> neighboring skill branches<br/> cast presentation and checkpoint interactions"]
  weaver_progression["Connected Weaver progression<br/> native spells and Ward ownership"]
  ranger_progression["Connected Ranger choices<br/> Tracked Prey<br/> release-time projectiles and legal trap corridors"]
  reaper_progression["Connected Reaper choices<br/> native Death Charges and source-owned melee and Siphon effects"]
  connection_flow["Direct co-op endpoint sharing<br/> Crossing Card and Rejoin Card"]
  developer_garden["Single-player developer settings<br/> isolated test Garden<br/> material stock and research tools"]
  thief_escape["Graft Thief trophy escape<br/> encounter completion and map trails"]
  soundscape["Garden and Wilds music<br/> biome ambience<br/> spatial emitters and volume controls"]
  event_audio["Event-driven party and spatial cues<br/> priority<br/> playback receipts and source events"]
  ranged_release["Cursor tracking through ranged wind-up and committed projectile launch"]
  class_tree_access["Class tree purchases and crafting navigation at the Wilds Gate"]
  class_skill_icons["Distinct Wilds HUD icons for equipped class skills"]
  expedition_summary["Wilds run summary<br/> private upgrade ranks<br/> combined stats and active bonuses"]
  glasscap_feints["Glasscap placement<br/> authoritative swaps and matching decoy models"]
  combat_vitals["HP units<br/> health resolution<br/> learning thresholds and capacity parity"]
  combat_balance_preview["Optional 100 HP combat preview<br/> Warden damage rolls and player/party health orbs"]
  weapon_balance["Weapon damage ranges<br/> fractional component bonuses<br/> hit snapshots and equipment previews"]
  class_balance["Class ability HP<br/> effects and progression previews"]
  core_balance["Core skill HP<br/> slot effects and checkpoint values"]
  healing_rolls["Healing rolls<br/> shared pulses and resolved HP ranges"]
  enemy_balance["Preview enemy durability<br/> damage and reinforcement budgets"]
  expedition_sustain["Expedition sustain<br/> heal feedback and health transitions"]
  spectator_layout["Follow Strip placement<br/> watched ally vitals and revival guidance"]
  enemy_tactics["Host enemy tactics<br/> behavior decisions and attack intent validation"]
  enemy_attack_execution["Host enemy attack execution<br/> scheduled identity and detached contacts"]
  incoming_player_hit["Host incoming hit defenses<br/> guarded health loss and life outcomes"]
  expedition_continuation["Save & Quit<br/> mid-fight restore<br/> disconnected seats and preserved expedition builds"]
  expedition_participation["Expedition membership<br/> run/floor identity and travel consent"]
  network_session["Peer authorization<br/> session lifecycle<br/> explicit RPC contract and action identity"]
  gameplay_ui -->|"Opening the Game Menu in solo play suspends simulation until its pages close"| solo_menu_pause
  solo_menu_pause -->|"Paused menu time is excluded from active expedition duration"| expedition_statistics
  neural_arena -->|"Arena uses the shared native simulation and authoritative player-hit owners via the shared bridge"| mob_simulation
  mob_simulation -->|"Framework definitions use stable enemy catalog identities; game movement remains ordinary balance"| enemies
  mob_neural_brain -->|"Training and Neural Arena share their independent movement multiplier and cap; ordinary Wilds does not import training code"| neural_arena
  boss_health_hud -->|"Host first-sighting bit and existing leader HP/max travel in the accepted campaign frame"| world_snapshot
  boss_health_hud -->|"Host discovery shares ordinary sight margins and directional curtain visibility with Stage"| world_presentation
  boss_health_hud -->|"Tactical memory restores discovered encounters without replaying the reveal"| expedition_continuation
  boss_health_hud -->|"Clear Effects retains discovery; fresh practice rounds begin anew"| developer_testing_arena
  matriarch_encounter -->|"Host raises and sinks authored rib rows; ordinary navigation and guest prediction share the current bounded collision mask"| terrain
  matriarch_encounter -->|"Hatched encounter-only saplings use existing life tokens and party-scaled admission"| encounter_roster
  matriarch_encounter -->|"Scheduled single-contact rake and rib receipts reuse rollback-safe hit delivery"| expanding_wave
  wild_flora -->|"One shared specimen uses the botanical catalog for species, minimum encounter, rarity and biome preference"| seeds
  plant_growth_models -->|"Host stage snapshots select shared Garden meshes without advancing the growth clock"| cultivation_growth
  plant_growth_models -->|"Party harvest swaps mature specimens to picked growth"| wild_flora
  plant_growth_models -->|"A concealed lure borrows the same mature mesh without becoming a harvestable plant"| lantern_bait
  plant_growth_models -->|"Field receipts reuse young crops for temporary spell visuals"| world_presentation
  wild_flora -->|"Biomes use the existing walkable terrain, navigation and placement exclusions"| terrain
  wild_flora -->|"The first successful party-wide claim admits the identified fixed-species seed and researched rewards to the harvester's carried inventory"| items
  wild_flora -->|"Reliable owner details expose the current specimen and its shared party-wide harvest state"| guest_replication
  progression_ui -->|"One feature presents detached research/class/seed facts and emits explicit refresh and existing action requests"| gameplay_ui
  progression_ui -->|"Research offering previews and authoritative spending share HeartProgress material planning"| knowledge
  player_hit_conditions -->|"Validated unblocked contacts update Slow and grace through one immutable owner"| incoming_player_hit
  player_hit_conditions -->|"Only an eligible stronger Slow asks the Omen owner to consume Quiet Ground"| oracle_progression
  player_hit_conditions -->|"Entry, revival and Garden return retain their distinct condition lifetimes"| life
  player_hit_conditions -->|"Host movement and status use the same resolved condition state; guests receive existing projections"| world_snapshot
  player_protection -->|"A validated block consumes one native charge and one source-owned claim before response publication"| incoming_player_hit
  player_protection -->|"Native Q/R grants and counters use one immutable protection state"| classes
  player_protection -->|"Fall/revival and entry/return use explicit, behavior-preserving resets"| life
  player_protection -->|"Existing status and movement projections expose no host component"| world_snapshot
  player_weapon_actions -->|"One immutable timeline admits weapon actions and captures sequence-bound aim"| combat
  player_weapon_actions -->|"Core uses the existing attack exclusion deadline and pose without owning the weapon state"| core_combat
  player_weapon_actions -->|"Fall and Garden return cancel active presentation through the owner"| life
  player_weapon_actions -->|"Guests receive existing detached attack_anim and compact pose projections"| world_snapshot
  life -->|"Falling, revival and expedition transitions replace host lifecycle state"| player_lifecycle
  player_lifecycle -->|"Delayed combat checks the captured player generation"| combat
  player_lifecycle -->|"Guest packets retain the fallen projection and existing movement epoch"| world_snapshot
  combat_vitals -->|"Health uses existing HP rules and resolved native capacity"| player_vitals
  life -->|"Falling and revival operate on the same host health value"| player_vitals
  player_vitals -->|"Fast and reliable channels project the existing health fields"| world_snapshot
  player_cooldowns -->|"Native class casts and refunds use each actor’s Q and R deadlines"| classes
  life -->|"New actors and expedition entry initialize native readiness"| player_cooldowns
  player_cooldowns -->|"Guests receive projected readiness and remaining Q and R seconds"| world_snapshot
  expedition_grafts -->|"Basic attacks capture purchased adaptations and resolve bounded secondary effects"| combat_affinity_contracts
  expedition_grafts -->|"Reinforced Frame previews share the resolved maximum-health calculation"| life
  expeditions -->|"Earned choices, owner revisions and expedition-only currency"| affinity_cards
  expeditions -->|"The latest cleared floor determines the shared milestone grant"| expedition_wallet
  loot -->|"Monster rewards credit sparks separately from permanent rewards"| expedition_wallet
  connection_flow -->|"Capture a disconnected profile and protect its identity until settlement"| departure_settlement
  loot -->|"Frozen kill credits settle against detached profile identities"| departure_settlement
  persistence_operations -->|"Verified save outcomes govern retry, cleanup and release of detached records"| departure_settlement
  affinity_cards -->|"Accepted rerolls replace the owner wallet and ledger together"| expedition_wallet
  expedition_wallet -->|"Guests receive the host wallet balance without its private state"| world_snapshot
  affinity_cards -->|"Source-scoped contributions captured by existing combat actions"| combat_affinity_contracts
  affinity_cards -->|"Acquired copy totals and inactive requirements in owner details"| expedition_summary
  affinity_cards -->|"Graft previews and card effects share resolved attack and health values"| expedition_grafts
  class_tree_access -->|"level one focus admission and earned Oracle choices"| oracle_progression
  oracle_progression -->|"owned attack recovery and conditional support"| combat
  oracle_progression -->|"host-owned Omen details and status feedback"| world_snapshot
  class_tree_access -->|"earned connected Reaper choices"| reaper_progression
  reaper_progression -->|"Veil Dance uses actor clearance"| terrain
  reaper_progression -->|"one shared class and graft Death Charge budget and native hit lineage"| combat
  class_tree_access -->|"earned connected Ranger choices"| ranger_progression
  ranger_progression -->|"native corridor requires supported ground"| terrain
  ranger_progression -->|"precise direct hit and release-time prepared effects"| combat
  combat_affinity_contracts -->|"Host Frost responses and effect ownership"| frost_affinity
  plant_affinities -->|"Explicit material identities"| combat_affinity_contracts
  classes -->|"Native skill and focus adapters"| combat_affinity_contracts
  combat_affinity_contracts -->|"Development ruleset compatibility"| connection_flow
  seeds -->|"Stable species and ordinary material"| plant_affinities
  weapons -->|"Refined material and stable inventory identity"| plant_affinities
  seeds -->|"Parts and tags alter crafted weapons"| weapons
  seeds -->|"Discoveries and cultivation support Garden research"| knowledge
  items -->|"Seed stacks, storage and safe pouch"| seeds
  items -->|"Reservations, crafting costs and graft cargo"| weapons
  classes -->|"Class weapon families and traits"| weapons
  weapons -->|"Resolved damage, reach, cooldown and effects"| combat
  classes -->|"Abilities, upgrades and combat XP"| combat
  expeditions -->|"Checkpoint cards depend on installed components"| weapons
  enemies -->|"Attacks, defenses and adaptation"| combat
  enemies -->|"Per-monster reward tables"| loot
  loot -->|"Private dropped items and pickup"| items
  loot -->|"Monster trophies enable grafts and upgrades"| weapons
  terrain -->|"Movement, line of sight and projectile collision"| combat
  terrain -->|"Spawn placement and boss lairs"| enemies
  knowledge -->|"Research expands beds and unlocks services"| garden
  progression -->|"Discovery tree"| seeds
  progression -->|"Research tree"| knowledge
  progression -->|"Class choices"| classes
  life -->|"Revival, wipe, extraction and travel readiness"| expeditions
  settings -->|"Remapped strike and cursor aim"| combat
  characters -->|"Creation, selection, deletion and world entry"| menus
  presentation -->|"Hearts and spectator feedback"| life
  foundation -->|"Saved inventories and atomic transactions"| items
  foundation -->|"Stable identity, leases and saves"| characters
  foundation -->|"Authoritative state and network protocol"| expeditions
  diagnostics -->|"Crash, save and network diagnostics"| foundation
  diagnostics -->|"Damage and action traces"| combat
  diagnostics -->|"Issue markers and report export"| settings
  party_ui -->|"Public health, fallen state and revival"| life
  gate_access -->|"Prompts, readiness, crafting and cleared checkpoints"| expeditions
  foundation -->|"Existing transactions own Garden changes and load old saves"| garden_interactions
  knowledge -->|"Technology capabilities unlock physical Garden stations"| garden_interactions
  garden_interactions -->|"Read-only state drives prompts, station focus and crop care"| presentation
  weapons -->|"Party loadout claims constrain shared and personal offerings"| garden_costs
  garden_costs -->|"Preview existing inventory availability; retain transactional payment"| items
  knowledge -->|"Completed existing technologies expose registered Garden places"| garden_zones
  garden_zones -->|"Shoreline reach and terrain clearance govern vessel fills"| garden_interactions
  garden_zones -->|"Read-only places bound cosmetic populations and water"| garden_life
  settings -->|"Local motion preference controls shaders and fauna"| garden_life
  knowledge -->|"Committed research queues a presentation"| garden_cinematics
  garden_cinematics -->|"Root destinations use registered beds and spring"| garden_zones
  garden_cinematics -->|"Water and fauna reveal after root arrival"| garden_life
  garden_cinematics -->|"Wilds and ready travel defer local presentation"| expeditions
  seeds -->|"Growth stages create a bounded crop opportunity"| garden_care
  garden_care -->|"One existing harvest pays ordinary/rare parts or seeds"| items
  garden_care -->|"Familiarity remains a harvest-only reward"| characters
  garden_care -->|"Existing Garden route and private cultivation projection"| garden_interactions
  cultivation_growth -->|"Time-based watering and preservation share one crop clock"| garden_care
  expeditions -->|"One world-level Wilds multiplier; no per-player stacking"| cultivation_growth
  knowledge -->|"Irrigation/nursery remain growth-rate modifiers"| cultivation_growth
  avatar_motion_view -->|"Rendered travel drives synchronized gait phases, hip motion and facing"| presentation
  expeditions -->|"One saved run identity and bank/outcome receipts"| garden_returns
  garden_returns -->|"Only identified banked discoveries trigger persistent cosmetic responses"| garden_life
  garden_returns -->|"Existing local scene queue and per-viewer acknowledgements"| garden_cinematics
  knowledge -->|"Existing focused research unlocks a usable terrace tool"| garden_cultivation_structures
  garden_zones -->|"Catalog footprint and existing universal bed membership"| garden_cultivation_structures
  garden_cultivation_structures -->|"Host setting snapshots a bounded policy for future crop cycles"| garden_care
  characters -->|"Shared rig and palm sockets align customized bodies with authored weapon poses"| weapons
  expedition_pressure -->|"Normal enemy attacks, bounded populations and safe spawn sites"| enemies
  expedition_pressure -->|"Clear/travel cancels pending waves"| expeditions
  expedition_pressure -->|"Owner snapshots replicate labeled spawn warnings"| presentation
  expeditions -->|"Authoritative global floor drives the read-only HUD"| expedition_ui
  expedition_ui -->|"Root-connected numbered nodes and checkpoint icons"| presentation
  knowledge -->|"Completed technologies determine persistent visual size"| heart_growth_visual
  garden_cinematics -->|"Completed research sets Heart size independently of the Build expansion camera"| heart_growth_visual
  knowledge -->|"researched landmarks"| garden_stations
  garden_stations -->|"spring water carried to a bed"| garden_care
  garden_stations -->|"local station transactions"| items
  menu_layout -->|"screen navigation and existing menu actions"| menus
  ui_copy -->|"screen labels and help"| menus
  ui_copy -->|"research and class descriptions"| progression
  ui_copy -->|"checkpoint prompts and cards"| expeditions
  enemies -->|"host move choice and warning geometry"| enemy_attack_plan
  enemy_attack_plan -->|"locked attack posture and telegraph"| presentation
  enemy_attack_plan -->|"committed landing and hit area"| combat
  enemy_attack_plan -->|"Support intents lock corpses, broods, allies and trophy drops by stable IDs"| enemies
  encounter_composition -->|"Gate elites and their complements use the same move and warning data"| enemy_attack_plan
  encounter_composition -->|"Escorts and modifiers need a reachable site with room near the gate"| terrain
  encounter_composition -->|"Reinforcements select mobile roles for narrow terrain"| expedition_pressure
  boss_lair_fights -->|"Host and guest use the same dry crossing landmarks and test escape routes against floor collision"| terrain
  boss_lair_fights -->|"Boss wind-ups and active hazards use the host-committed radius, sector and timing"| presentation
  boss_lair_fights -->|"Uprooting and exposed core windows use the shared status and weapon hit flow"| combat
  boss_lair_fights -->|"Lair move plans share the existing rare boss selection and reward flow"| loot
  boss_phase_fights -->|"Rib previews and host and guest collision share exact phase rectangles"| terrain
  boss_phase_fights -->|"The phase fights reuse escape checks and the host-owned exposure window"| boss_lair_fights
  boss_phase_fights -->|"Replicated lane and hatch warnings use the committed attack geometry"| enemy_attack_plan
  boss_phase_fights -->|"Matriarch young use the same nonrewarding summon path"| loot
  gate_access -->|"Overlapping onward gates and grafting shrines use nearest interaction for both prompt and authority"| terrain
  weapons -->|"Resolve the Core part and delivery alongside slot-qualified tags"| core_combat
  settings -->|"Rebindable mouse-aimed Core cast"| core_combat
  life -->|"Living casters only, with cooldown carried through revival"| core_combat
  expeditions -->|"Expire Core growth on floor change and reset cooldown on departure"| core_combat
  terrain -->|"Validate placement and match swept contact to the displayed footprint"| core_combat
  enemies -->|"Root the first living enemy whose movement crosses the line"| core_combat
  foundation -->|"Validate the host's world and owner scope before accepting a cast"| core_combat
  presentation -->|"Show the committed line, rooted status and private cooldown"| core_combat
  diagnostics -->|"Record authoritative casts and trips by stable skill and cast IDs"| core_combat
  classes -->|"Root Quake can trip a Catalyst-primed thorn line"| core_combat
  core_combat -->|"Slot-qualified checkpoint offers and purchased Thorn Line behaviors"| expeditions
  weapons -->|"All weapon motions supply placement, delivery and timing"| core_combat
  items -->|"Equipped Core and graft effects appear in private inventory"| core_combat
  core_combat -->|"Monster graft can change later Thorn Line casts"| loot
  seeds -->|"Species signatures survive ordinary and refined harvests"| core_combat
  core_combat -->|"One resolved tooltip and icon for the crafting bench and the Wilds"| presentation
  core_combat -->|"Signature projectile marks consume on allied direct hits and anchored beams reuse swept contact"| combat
  ability_aim -->|"Class target selection shares its range and landing geometry with the cast"| classes
  ability_aim -->|"Core aiming projects its placement and recast geometry"| core_combat
  ability_aim -->|"The host commits the guest's release direction in the same floor and life"| combat
  core_combat -->|"Armed Thorn Lines and successful ground crossings supply evidence"| thorn_adaptation
  thorn_adaptation -->|"Eligible Thornmaw Hounds can lock a warned vault over a live line"| enemy_attack_plan
  core_combat -->|"Confirmed Core hits and cancellations contribute to host-world learning"| wilds_skill_tactics
  wilds_skill_tactics -->|"Eligible regular enemies lock one response using the shared warning geometry"| enemy_attack_plan
  enemy_attack_plan -->|"Committed and resolved move geometry drives warnings, effects and status callouts"| enemy_move_feedback
  classes -->|"The Warden subclass defines its first class skill and connected nodes change the block and Quake interactions"| warden_progression
  core_combat -->|"Root Quake can trip an armed Force Catalyst Thorn Line to activate Thorn Shelter"| warden_progression
  warden_progression -->|"Skill tooltips, owner anchor previews and the prepared Quake status use the host result"| presentation
  warden_progression -->|"An affordable eligible Warden branch card competes with an equipped Core and a flexible card"| expeditions
  connection_flow -->|"Host and Join share a copyable endpoint and preserve the form when a connection fails"| menus
  connection_flow -->|"Join progress and retry follow compatibility and character registration without claiming a Garden slot"| characters
  connection_flow -->|"Direct transport, compatibility, registration and first world state are distinct join stages"| diagnostics
  developer_garden -->|"Settings launches a test Garden with its own save lease and restores the normal menu on exit"| menus
  developer_garden -->|"Developer tools use the normal research completion and Garden save path"| knowledge
  developer_garden -->|"The test Garden rejects hosting and joining before transport starts"| connection_flow
  thief_escape -->|"Escape paths use connected floor navigation and waypoints that the thief can reach"| terrain
  thief_escape -->|"An escaped actor leaves the floor count without a kill or its trophy reward"| expeditions
  thief_escape -->|"Host escape routes drive the party minimap and local tunnel marker"| presentation
  soundscape -->|"Music and Ambience buses use independent persistent volume settings"| settings
  soundscape -->|"The spring emitter follows its unlocked Garden capability"| garden_zones
  soundscape -->|"The mix follows local Garden or Wilds state, biome, floor depth and boss state"| expeditions
  event_audio -->|"One-shot cues use the effects bus while ambience and score stay independent"| soundscape
  event_audio -->|"A committed trophy theft emits one alert to the party"| thief_escape
  event_audio -->|"A committed clear plays the gate or extraction cue once"| expeditions
  event_audio -->|"Committed research plays its completion cue without taking the camera"| garden_cinematics
  weapons -->|"Weapon delivery and contact phase drive the two grips and the displayed shaft"| avatar_motion_view
  ranged_release -->|"Cursor updates steer the draw pose through release, then the projectile follows the committed aim"| avatar_motion_view
  weapons -->|"Crafting opens the Class tree and returns to the prepared loadout"| class_tree_access
  class_tree_access -->|"Learning uses one location rule in the panel and on the host"| classes
  developer_garden -->|"The material tool stocks shared parts and personal seeds through the ordinary inventory and Garden save paths"| items
  developer_garden -->|"Stocked parts are available to the weapon bench and monster cargo selection"| weapons
  classes -->|"Equipped skill identity selects the icon, including subclass and saved replacement skills"| class_skill_icons
  weapons -->|"Resolved combat stats and active weapon interactions feed the summary"| expedition_summary
  expeditions -->|"Purchased checkpoint ranks feed owner-only cards and their tooltips"| expedition_summary
  settings -->|"The Wilds summary uses the configurable Tab action"| expedition_summary
  glasscap_feints -->|"Decoy placement and swap destinations must be open"| terrain
  glasscap_feints -->|"Completed Watcher volleys can move the real actor"| enemy_attack_plan
  glasscap_feints -->|"Host formation state drives identical scout and elite decoy bodies"| presentation
  combat_vitals -->|"Damage, healing, maximum HP and revival cost"| life
  combat_vitals -->|"Party-scaled pools and percentage phase thresholds"| enemies
  combat_vitals -->|"Normalized burst and ranged evidence"| wilds_skill_tactics
  combat_vitals -->|"Applied amounts and capacity drive health feedback"| presentation
  combat_balance_preview -->|"Maps authored damage and healing to the preview health scale"| combat_vitals
  combat_balance_preview -->|"Locks one roll at commitment and publishes matching stat ranges"| weapons
  combat_balance_preview -->|"Local feedback and simplified authoritative party orbs"| party_ui
  combat_balance_preview -->|"Rejects mixed health scales before registration"| connection_flow
  combat_balance_preview -->|"Guaranteed Orchard preview floor and unchanged phase ratios"| boss_lair_fights
  weapon_balance -->|"Each class weapon authors its own roll spread and components use the existing slots"| weapons
  weapon_balance -->|"Projects authored amounts at hit and heal resolution"| combat_balance_preview
  weapon_balance -->|"Direct contacts share one roll and delayed effects use the captured strike"| combat
  weapon_balance -->|"Component IDs are stable and inventory describes full-strength HP bonuses"| items
  weapon_balance -->|"The equipped and projected weapon ranges use the same calculation"| expedition_summary
  class_balance -->|"Resolves class damage, healing and guard from learned skills"| classes
  class_balance -->|"Uses equipped modifiers and the committed weapon roll for empowered strikes"| weapon_balance
  class_balance -->|"Projects authored class effects onto preview HP and preserves legacy profiles"| combat_balance_preview
  core_balance -->|"Keeps authored points through Core contact and converts once at the HP boundary"| core_combat
  core_balance -->|"Projects the resolved Core and aggregate card ranks"| expedition_summary
  core_balance -->|"Adds marks and links to the committed strike through the shared hit path"| weapon_balance
  healing_rolls -->|"Rolls healing on its own stream and clamps the result to current capacity"| combat_balance_preview
  healing_rolls -->|"Shares direct heals and rolls each Renewal tick"| class_balance
  healing_rolls -->|"Keeps one heal roll for the whole wave or canopy"| core_balance
  healing_rolls -->|"Shows resolved healing ranges and flat stat bonuses"| expedition_summary
  healing_rolls -->|"Rolls floor recovery once for the living party"| expeditions
  enemy_balance -->|"Applies species HP, contact damage and body budgets"| enemies
  enemy_balance -->|"Limits and tunes telegraphed waves in later loops"| expedition_pressure
  enemy_balance -->|"Scales phase pressure, hazards and exposure without changing telegraph shapes"| boss_lair_fights
  enemy_balance -->|"Applies native preview HP and retains ordinary combat rules"| combat_balance_preview
  expedition_sustain -->|"Applies shared recovery rolls with healing limits and actual amounts"| healing_rolls
  expedition_sustain -->|"Distinguishes healing from earned or lost maximum HP"| life
  expedition_sustain -->|"Shows the kill budget and the next gate recovery range"| expedition_summary
  expedition_sustain -->|"Keeps health readouts and fallen state authoritative"| party_ui
  spectator_layout -->|"Keeps watched ally health and the floor legend visible together"| party_ui
  encounter_roster -->|"Tick and release against the live floor epoch and spawn identity"| enemy_tactics
  enemy_tactics -->|"Validate and commit a world-aware intent through ordinary telegraphs and attack plans"| enemy_attack_plan
  enemy_tactics -->|"Project leader position, warning geometry and active boss phase"| world_snapshot
  enemy_tactics -->|"Claim the scheduled attack with current floor and spawn identity"| enemy_attack_execution
  enemy_attack_execution -->|"Submit a current player-life contact and its combat facts"| incoming_player_hit
  incoming_player_hit -->|"Apply one HP outcome after Guard, Ward, Brace, and damage mitigation"| player_vitals
  incoming_player_hit -->|"Reject stale life and report falling through the existing life boundary"| player_lifecycle
  expedition_participation -->|"One host membership and floor identity governs entry, votes, advance and return"| expeditions
  expedition_participation -->|"Pending settlement still holds character readmission"| departure_settlement
  expedition_participation -->|"Protocol 41 retains detached membership and existing world fields"| world_snapshot
  expedition_participation -->|"Run/floor identity remains distinct from player life generation"| player_lifecycle
  network_session -->|"One accepted peer/character binding governs registration and RPC authorization"| connection_flow
  network_session -->|"Session admission and expedition participation retain separate owners"| expedition_participation
  network_session -->|"Settlement owner remains authoritative for unsafe readmission holds"| departure_settlement
  network_session -->|"Protocol 41 stays fixed; accepted owner details carry the connection binding"| world_snapshot
  network_session -->|"Current session, character, life and floor identify native action requests"| player_lifecycle
```

## System ownership and tests

| System | Source files | Covering suites |
|---|---|---|
| solo_menu_pause | `combat_clock.gd`, `combat_clock.gd.uid` | `expedition_suspend`, `expedition_statistics`, `menu_coop`, `start_menu` |
| title_play | `main_menu.gd`, `ui/menus/title_menu_theme.gd`, `ui/menus/title_menu_theme.gd.uid`, `assets/ui/title_checkbox_empty.svg`, `assets/ui/title_checkbox_empty.svg.import`, `ui/menus/title_garden_vista.gd`, `ui/menus/title_garden_vista.gd.uid`, `ui/menus/title_garden_scene.gd`, `ui/menus/title_garden_scene.gd.uid`, `ui/menus/traveler_list.gd`, `ui/menus/traveler_list.gd.uid`, `garden_save_details.gd`, `garden_save_details.gd.uid`, `title_traveler_preview.gd`, `title_traveler_preview.gd.uid`, `assets/ui/title_garden_awakened.webp`, `assets/ui/title_garden_awakened.webp.import`, `assets/ui/title_garden_dormant.webp`, `assets/ui/title_garden_dormant.webp.import` | `rejoin_card_coop`, `garden_layout_persistence`, `production_persistence`, `guarded_title_session`, `save_recovery_card`, `persistence_save_access`, `character_roster`, `delete_saves`, `menu_controls`, `start_menu` |
| collection_feedback | `ui/gameplay/collection_feedback.gd`, `ui/gameplay/collection_feedback.gd.uid` | `wild_flora_harvest`, `gameplay_ui`, `guarded_garden_actions`, `guarded_garden_actions_coop`, `garden_crop_care`, `loot_revival_coop`, `party_ready_coop` |
| wilds_upgrade_ui | `ui/gameplay/wilds_upgrade_style.gd`, `ui/gameplay/wilds_upgrade_style.gd.uid`, `ui/gameplay/checkpoint_corruption.gdshader`, `ui/gameplay/checkpoint_corruption.gdshader.uid` | `ce02_fire`, `gameplay_ui`, `cr05_native_grafts` |
| wilds_bestiary | `wilds_bestiary.gd`, `wilds_bestiary.gd.uid`, `ui/gameplay/bestiary_model_view.gd`, `ui/gameplay/bestiary_model_view.gd.uid`, `ui/gameplay/bestiary_encounter_list.gd`, `ui/gameplay/bestiary_encounter_list.gd.uid`, `enemy_display_models.gd`, `enemy_display_models.gd.uid`, `enemy_scene_sources.gd`, `enemy_scene_sources.gd.uid` | `orchard_coop`, `wilds_bestiary`, `gameplay_ui`, `character_roster` |
| boss_health_hud | `boss_discovery.gd`, `boss_discovery.gd.uid`, `boss_health_hud.gd`, `boss_health_hud.gd.uid`, `encounter_config.gd`, `enemy_tactics.gd`, `world_snapshot.gd`, `network_contract.gd`, `root_ui.gd`, `ui/gameplay/gameplay_ui.gd`, `stage.gd`, `developer_arena/practice_world.gd`, `tests/support/boss_health_render.gd`, `tests/support/bloom_practice_case.gd`, `tests/support/drowned_suspend_process.gd` | `dev02_lifecycle`, `boss_health_hud`, `drowned_coop`, `drowned_party`, `drowned_suspend`, `world_snapshot_codec`, `network_contract` |
| drowned_encounter | `drowned_moves.gd`, `drowned_moves.gd.uid`, `assets/terrain_m02/drowned_basin_layout.gd`, `assets/terrain_m02/drowned_basin_layout.gd.uid`, `drowned_basin_visuals.gd`, `drowned_basin_visuals.gd.uid`, `assets/shaders/drowned_basin_water.gdshader`, `assets/shaders/drowned_basin_water.gdshader.uid`, `drowned_fight.gd`, `drowned_fight.gd.uid`, `drowned_hazards.gd`, `drowned_hazards.gd.uid`, `drowned_model.gd`, `drowned_model.gd.uid`, `assets/enemies/drowned_congregation/congregation.res`, `assets/enemies/drowned_congregation/shore_brood.res`, `assets/shaders/drowned_tide.gdshader`, `assets/shaders/drowned_tide.gdshader.uid`, `tools/export_drowned_tide.py`, `tools/pack_drowned_tide.gd`, `tools/pack_drowned_tide.gd.uid`, `drowned_combat_visuals.gd`, `drowned_combat_visuals.gd.uid`, `assets/terrain_m02/wilds_boss_layout.gd`, `battlefield.gd`, `boss_lair_visuals.gd`, `boss_encounters.gd`, `enemy_hurtbox.gd`, `enemy_expanding_waves.gd`, `encounter_roster.gd`, `enemy_catalog.gd`, `enemy_balance.gd`, `enemy_death_effects.gd`, `stage.gd`, `combat_effects.gd`, `ui/gameplay/world_guidance.gd`, `combat_audio.gd`, `network_contract.gd`, `assets/terrain_m02/terrain_natural.gdshader`, `assets/terrain_m02/experimental/experiment_terrain_view.gd`, `outgoing_hit_context.gd`, `warden_combat.gd`, `subclass_combat.gd`, `developer_arena/practice_world.gd`, `expedition_continuation.gd`, `world_snapshot.gd`, `guest_replication_world.gd`, `tests/support/drowned_case.gd`, `tests/support/drowned_basin_render.gd`, `tests/support/drowned_practice_case.gd`, `tests/support/drowned_suspend_process.gd` | `dev02_lifecycle`, `drowned_basin`, `drowned_live`, `boss_health_hud`, `drowned_coop`, `drowned_party`, `drowned_suspend`, `boss_pressure`, `world_guidance`, `combat_readability`, `network_contract` |
| matriarch_encounter | `matriarch_moves.gd`, `matriarch_moves.gd.uid`, `matriarch_fight.gd`, `matriarch_fight.gd.uid`, `matriarch_hazards.gd`, `matriarch_hazards.gd.uid`, `matriarch_model.gd`, `matriarch_model.gd.uid`, `tools/author_hollow_matriarch.py`, `tools/author_nursery_ribs.py`, `tools/author_nursery_beds.py`, `assets/enemies/hollow_matriarch/nursery_beds.glb`, `assets/enemies/hollow_matriarch/nursery_beds.glb.import`, `assets/shaders/matriarch_nursery_growth.gdshader`, `assets/shaders/matriarch_nursery_growth.gdshader.uid`, `assets/enemies/hollow_matriarch/nursery_ribs.glb`, `assets/enemies/hollow_matriarch/nursery_ribs.glb.import`, `assets/enemies/hollow_matriarch/briar_widow.glb`, `assets/enemies/hollow_matriarch/briar_widow.glb.import`, `assets/enemies/hollow_matriarch/cambium.gdshader`, `assets/enemies/hollow_matriarch/cambium.gdshader.uid`, `assets/enemies/hollow_matriarch/nursery_sapling.glb`, `assets/enemies/hollow_matriarch/nursery_sapling.glb.import`, `matriarch_arena_visuals.gd`, `matriarch_arena_visuals.gd.uid`, `assets/shaders/matriarch_nursery_floor.gdshader`, `assets/shaders/matriarch_nursery_floor.gdshader.uid`, `battlefield.gd`, `boss_encounters.gd`, `boss_lair_visuals.gd`, `assets/terrain_m02/wilds_boss_layout.gd`, `enemy_expanding_waves.gd`, `enemy_hurtbox.gd`, `encounter_roster.gd`, `enemy_catalog.gd`, `developer_arena/practice_world.gd`, `expedition_continuation.gd`, `world_snapshot.gd`, `guest_replication_world.gd`, `network_movement.gd`, `tests/support/matriarch_case.gd`, `tests/support/matriarch_practice_case.gd`, `tests/support/matriarch_suspend_process.gd`, `tests/support/matriarch_render.gd` | `dev02_lifecycle`, `boss_health_hud`, `matriarch_model`, `matriarch_live`, `matriarch_coop`, `matriarch_party`, `matriarch_suspend`, `boss_pressure`, `world_guidance`, `combat_readability`, `network_presentation` |
| bloom_encounter | `bloom_moves.gd`, `bloom_moves.gd.uid`, `bloom_fight.gd`, `bloom_fight.gd.uid`, `bloom_hazards.gd`, `bloom_hazards.gd.uid`, `bloom_model.gd`, `bloom_model.gd.uid`, `tools/author_nameless_bloom.py`, `assets/enemies/nameless_bloom/mourning_star.glb`, `assets/enemies/nameless_bloom/mourning_star.glb.import`, `assets/enemies/nameless_bloom/bed_guardian.glb`, `assets/enemies/nameless_bloom/bed_guardian.glb.import`, `assets/enemies/nameless_bloom/silk.gdshader`, `assets/enemies/nameless_bloom/silk.gdshader.uid`, `bloom_arena_visuals.gd`, `bloom_arena_visuals.gd.uid`, `assets/shaders/bloom_garden_floor.gdshader`, `assets/shaders/bloom_garden_floor.gdshader.uid`, `boss_encounters.gd`, `boss_lair_visuals.gd`, `assets/terrain_m02/wilds_boss_layout.gd`, `enemy_expanding_waves.gd`, `enemy_hurtbox.gd`, `encounter_roster.gd`, `enemy_catalog.gd`, `developer_arena/practice_encounter.gd`, `developer_arena/practice_world.gd`, `tests/support/bloom_case.gd`, `tests/support/bloom_practice_case.gd`, `tests/support/bloom_suspend_process.gd`, `tests/support/bloom_render.gd` | `dev02_lifecycle`, `boss_health_hud`, `bloom_model`, `boss_pressure`, `bloom_live`, `bloom_coop`, `bloom_party`, `bloom_suspend`, `world_guidance`, `combat_readability` |
| orchard_encounter | `orchard_moves.gd`, `orchard_fight.gd`, `orchard_fight.gd.uid`, `orchard_hazards.gd`, `orchard_hazards.gd.uid`, `orchard_model.gd`, `orchard_model.gd.uid`, `orchard_motion.gd`, `orchard_motion.gd.uid`, `orchard_earth.gd`, `orchard_earth.gd.uid`, `assets/shaders/orchard_cage.gdshader`, `assets/shaders/orchard_cage.gdshader.uid`, `assets/shaders/orchard_lash.gdshader`, `assets/shaders/orchard_lash.gdshader.uid`, `assets/shaders/orchard_furrow.gdshader`, `assets/shaders/orchard_furrow.gdshader.uid`, `orchard_arena_visuals.gd`, `orchard_arena_visuals.gd.uid`, `orchard_arena_environment.gd`, `orchard_arena_environment.gd.uid`, `assets/shaders/orchard_floor.gdshader`, `assets/shaders/orchard_floor.gdshader.uid`, `boss_encounters.gd`, `boss_lair_visuals.gd`, `assets/terrain_m02/wilds_boss_layout.gd`, `battlefield.gd`, `guest_replication_world.gd`, `network_contract.gd`, `ui/gameplay/world_guidance.gd`, `enemy_expanding_waves.gd`, `enemy_attack.gd`, `enemy_hurtbox.gd`, `encounter_roster.gd`, `enemy_catalog.gd`, `expedition_continuation.gd`, `developer_arena/practice_world.gd`, `tests/support/orchard_case.gd`, `tests/support/orchard_practice_case.gd`, `tests/support/orchard_suspend_process.gd`, `tests/support/orchard_render.gd` | `dev02_lifecycle`, `boss_health_hud`, `boss_pressure`, `orchard_model`, `orchard_arena`, `orchard_live`, `orchard_coop`, `orchard_party`, `orchard_suspend`, `world_guidance`, `combat_readability` |
| corpse_reanimation | `enemy_gravegraft.gd`, `mob_sim/abilities/reanimation.gd`, `mob_sim/abilities/corpse_tether.gd`, `mob_sim/abilities/handler_port.gd`, `mob_sim/abilities/sim_handler_port.gd`, `mob_sim/data/abilities.json`, `mob_sim/definitions/ability_def.gd`, `mob_sim/definitions/definition_loader.gd`, `mob_sim/definitions/definition_tables.gd`, `mob_sim/mob_abilities.gd`, `mob_sim/mob_pool.gd`, `mob_sim/mob_rules.gd`, `mob_sim/mob_sim.gd`, `mob_sim/mob_species.gd`, `mob_sim/tests/mob_definition_checks.gd`, `mob_sim/tests/mob_handler_checks.gd`, `encounter_roster.gd`, `enemy_framework_encounter.gd`, `enemy_framework_bridge.gd`, `enemy_framework_abilities.gd`, `enemy_framework_handler_port.gd`, `enemy_death_effects.gd`, `enemy_move_feedback.gd`, `enemy_redesign_prototype_models.gd`, `developer_arena/practice_encounter.gd`, `tests/support/gravegraft_case.gd`, `tests/support/gravegraft_world_case.gd`, `tests/support/suspended_process.gd`, `tests/support/cinder_wilt_preview_case.gd`, `tests/support/botanical_render.gd` | `dev02_lifecycle`, `gravegraft_suspend`, `expedition_statistics`, `gravegraft_live`, `gravegraft_live_coop`, `enemy_framework_mixed_party`, `enemy_framework_definition_contract`, `encounter_roster`, `enemy_support`, `support_deaths`, `support_rite_responses` |
| bounded_brood | `assets/enemies/summoned.json`, `enemy_sporemidden.gd`, `enemy_catalog.gd`, `wilds_composition.gd`, `mob_sim/abilities/brood_hatch.gd`, `mob_sim/abilities/handler_port.gd`, `mob_sim/abilities/sim_handler_port.gd`, `mob_sim/data/abilities.json`, `mob_sim/data/species.json`, `mob_sim/definitions/definition_loader.gd`, `mob_sim/mob_abilities.gd`, `mob_sim/mob_pool.gd`, `mob_sim/mob_rules.gd`, `mob_sim/mob_species.gd`, `mob_sim/tests/mob_definition_checks.gd`, `mob_sim/tests/mob_sim_contracts.gd`, `mob_sim/tests/mob_handler_checks.gd`, `enemy_framework_encounter.gd`, `enemy_framework_bridge.gd`, `enemy_framework_abilities.gd`, `enemy_framework_handler_port.gd`, `enemy_redesign_prototype_models.gd`, `tests/support/sporemidden_world_case.gd`, `tests/support/sporemidden_case.gd`, `tests/support/cinder_wilt_preview_case.gd`, `tests/support/botanical_render.gd`, `tests/support/suspended_process.gd` | `dev02_lifecycle`, `botanical_elites`, `sporemidden_suspend`, `sporemidden_live`, `sporemidden_live_coop`, `enemy_framework_mixed_party`, `enemy_framework_definition_contract`, `boss_roster`, `enemy_depth`, `four_players_coop`, `monster_rewards` |
| manifestations | `enemy_wiltshade.gd`, `mob_sim/abilities/manifestations.gd`, `enemy_framework_abilities.gd`, `enemy_framework_encounter.gd`, `enemy_framework_handler_port.gd`, `mob_sim/abilities/handler_port.gd`, `mob_sim/abilities/sim_handler_port.gd`, `mob_sim/data/abilities.json`, `mob_sim/definitions/ability_def.gd`, `mob_sim/definitions/definition_loader.gd`, `mob_sim/definitions/definition_tables.gd`, `mob_sim/mob_abilities.gd`, `mob_sim/mob_pool.gd`, `mob_sim/mob_rules.gd`, `mob_sim/mob_sim.gd`, `mob_sim/mob_species.gd`, `mob_sim/mob_sustained_support.gd`, `mob_sim/tests/mob_definition_checks.gd`, `mob_sim/tests/mob_handler_checks.gd`, `mob_sim/tests/mob_native_parity.gd`, `enemy_move_feedback.gd`, `enemy_support_fields.gd`, `enemy_catalog.gd`, `tests/support/wiltshade_case.gd`, `tests/support/wiltshade_world_case.gd`, `tests/support/cinder_wilt_preview_case.gd`, `tests/support/botanical_render.gd`, `tests/support/suspended_process.gd` | `dev02_lifecycle`, `botanical_elites`, `wiltshade_suspend`, `wiltshade_live`, `wiltshade_live_coop`, `enemy_framework_definition_contract` |
| lantern_bait | `enemy_lanternmaw.gd`, `enemy_framework_encounter.gd`, `enemy_framework_abilities.gd`, `encounter_roster.gd`, `mob_sim/mob_pool.gd`, `mob_sim/mob_rules.gd`, `mob_sim/tests/mob_handler_checks.gd`, `world_replication_source.gd`, `developer_arena/practice_encounter.gd`, `stage.gd`, `tests/support/lanternmaw_case.gd`, `tests/support/lanternmaw_world_case.gd`, `tests/support/botanical_render.gd`, `tests/support/suspended_process.gd` | `dev02_lifecycle`, `lanternmaw_suspend`, `plant_growth_models`, `lanternmaw_live`, `lanternmaw_live_coop`, `enemy_framework_definition_contract` |
| sonic_relay | `mob_sim/abilities/sonic_relay.gd`, `mob_sim/abilities/handler_port.gd`, `mob_sim/abilities/sim_handler_port.gd`, `mob_sim/data/abilities.json`, `mob_sim/data/species.json`, `mob_sim/definitions/ability_def.gd`, `mob_sim/definitions/definition_tables.gd`, `mob_sim/definitions/definition_loader.gd`, `mob_sim/mob_species.gd`, `mob_sim/mob_pool.gd`, `mob_sim/mob_rules.gd`, `mob_sim/mob_abilities.gd`, `mob_sim/tests/mob_definition_checks.gd`, `mob_sim/tests/mob_handler_checks.gd`, `mob_sim/tests/mob_native_parity.gd`, `enemy_framework_handler_port.gd`, `enemy_framework_abilities.gd`, `enemy_framework_encounter.gd`, `enemy_attack.gd`, `enemy_behaviors.gd`, `enemy_redesign_prototype_models.gd`, `developer_arena/practice_world.gd`, `developer_arena/practice_encounter.gd`, `tests/support/chorusreed_case.gd`, `tests/support/chorusreed_world_case.gd`, `tests/support/botanical_render.gd`, `tests/support/suspended_process.gd` | `dev02_lifecycle`, `chorusreed_suspend`, `chorusreed_live`, `chorusreed_live_coop`, `enemy_framework_definition_contract` |
| runner_path | `mob_sim/abilities/runner_path.gd`, `enemy_runner_paths.gd`, `mob_sim/data/abilities.json`, `mob_sim/definitions/ability_def.gd`, `mob_sim/definitions/definition_tables.gd`, `mob_sim/mob_abilities.gd`, `mob_sim/mob_pool.gd`, `mob_sim/tests/mob_handler_checks.gd`, `mob_sim/tests/mob_definition_checks.gd`, `mob_sim/tests/mob_native_parity.gd`, `enemy_framework_abilities.gd`, `enemy_framework_encounter.gd`, `enemy_framework_fields.gd`, `enemy_move_feedback.gd`, `tests/support/thornweft_case.gd`, `tests/support/thornweft_world_case.gd`, `tests/support/suspended_process.gd`, `tests/support/botanical_render.gd` | `dev02_lifecycle`, `thornweft_suspend`, `thornweft_presentation`, `thornweft_live`, `thornweft_live_coop`, `enemy_framework_definition_contract` |
| health_pressure | `mob_sim/abilities/health_pressure.gd`, `mob_sim/data/species.json`, `mob_sim/data/abilities.json`, `mob_sim/definitions/species_def.gd`, `mob_sim/definitions/definition_loader.gd`, `mob_sim/definitions/definition_tables.gd`, `mob_sim/mob_pool.gd`, `mob_sim/mob_rules.gd`, `mob_sim/mob_abilities.gd`, `mob_sim/mob_sim.gd`, `mob_sim/tests/mob_definition_checks.gd`, `mob_sim/tests/mob_handler_checks.gd`, `mob_sim/tests/mob_native_parity.gd`, `enemy_framework_bridge.gd`, `enemy_framework_encounter.gd`, `enemy_framework_abilities.gd`, `encounter_roster.gd`, `enemy_catalog.gd`, `boss_encounters.gd`, `enemy_attack.gd`, `enemy_redesign_prototype_models.gd`, `tests/support/cinderbole_world_case.gd`, `tests/support/cinder_wilt_preview_case.gd`, `tests/support/suspended_process.gd`, `tests/support/botanical_render.gd` | `dev02_lifecycle`, `botanical_elites`, `cinderbole_suspend`, `cinderbole_live`, `cinderbole_live_coop`, `enemy_framework_definition_contract` |
| certified_landing | `mob_sim/abilities/certified_landing.gd`, `mob_sim/data/abilities.json`, `mob_sim/data/species.json`, `mob_sim/definitions/ability_def.gd`, `mob_sim/definitions/species_def.gd`, `mob_sim/definitions/definition_loader.gd`, `mob_sim/definitions/definition_tables.gd`, `mob_sim/mob_abilities.gd`, `mob_sim/mob_rules.gd`, `mob_sim/mob_actions.gd`, `mob_sim/mob_fields.gd`, `mob_sim/mob_pool.gd`, `mob_sim/mob_locomotion.gd`, `mob_sim/mob_sim.gd`, `mob_sim/tests/mob_definition_checks.gd`, `mob_sim/tests/mob_handler_checks.gd`, `mob_sim/tests/mob_layer_checks.gd`, `mob_sim/tests/mob_field_checks.gd`, `enemy_framework_encounter.gd`, `enemy_framework_abilities.gd`, `enemy_framework_bridge.gd`, `enemy_catalog.gd`, `encounter_roster.gd`, `enemy_attack.gd`, `enemy_redesign_prototype_models.gd`, `tests/support/seamroot_world_case.gd`, `tests/support/seamroot_case.gd`, `tests/support/huskwhorl_world_case.gd`, `tests/support/huskwhorl_case.gd`, `tests/support/botanical_render.gd`, `tests/support/suspended_process.gd` | `dev02_lifecycle`, `seamroot_suspend`, `huskwhorl_suspend`, `seamroot_live`, `seamroot_live_coop`, `huskwhorl_live`, `huskwhorl_live_coop`, `enemy_framework_definition_contract` |
| phase_shell | `mob_sim/abilities/phase_shell.gd`, `mob_sim/data/species.json`, `mob_sim/definitions/species_def.gd`, `mob_sim/definitions/definition_loader.gd`, `mob_sim/definitions/definition_tables.gd`, `mob_sim/mob_abilities.gd`, `mob_sim/mob_pool.gd`, `mob_sim/mob_status.gd`, `mob_sim/mob_rules.gd`, `mob_sim/tests/mob_definition_checks.gd`, `mob_sim/tests/mob_handler_checks.gd`, `enemy_framework_encounter.gd`, `enemy_framework_abilities.gd`, `enemy_behaviors.gd`, `outgoing_hit_context.gd`, `outgoing_hits.gd`, `developer_arena/practice_world.gd`, `tests/support/coilpod_world_case.gd`, `tests/support/coilpod_case.gd`, `tests/support/cinder_wilt_preview_case.gd`, `tests/support/botanical_render.gd`, `tests/support/suspended_process.gd` | `dev02_lifecycle`, `botanical_elites`, `coilpod_suspend`, `coilpod_live`, `coilpod_live_coop`, `enemy_framework_definition_contract` |
| expanding_wave | `enemy_expanding_waves.gd`, `mob_sim/abilities/expanding_wave.gd`, `mob_sim/data/abilities.json`, `mob_sim/definitions/ability_def.gd`, `mob_sim/definitions/effect_def.gd`, `mob_sim/definitions/definition_enums.gd`, `mob_sim/mob_abilities.gd`, `mob_sim/tests/mob_definition_checks.gd`, `mob_sim/tests/mob_handler_checks.gd`, `enemy_framework_encounter.gd`, `enemy_framework_abilities.gd`, `enemy_framework_bridge.gd`, `enemy_attack.gd`, `boss_encounters.gd`, `combat_effects.gd`, `tests/support/rootwrought_world_case.gd`, `tests/support/rootwrought_sweep_case.gd`, `tests/support/botanical_render.gd`, `tests/support/suspended_process.gd` | `dev02_lifecycle`, `drowned_live`, `matriarch_live`, `bloom_live`, `orchard_live`, `rootwrought_suspend`, `rootwrought_live`, `rootwrought_live_coop`, `enemy_framework_definition_contract` |
| directional_cover | `mob_sim/abilities/directional_screen.gd`, `mob_sim/data/abilities.json`, `mob_sim/data/species.json`, `mob_sim/definitions/definition_enums.gd`, `mob_sim/definitions/species_def.gd`, `mob_sim/definitions/definition_loader.gd`, `mob_sim/definitions/definition_tables.gd`, `mob_sim/mob_abilities.gd`, `mob_sim/mob_pool.gd`, `mob_sim/mob_rules.gd`, `mob_sim/mob_sim.gd`, `mob_sim/mob_locomotion.gd`, `mob_sim/tests/mob_definition_checks.gd`, `mob_sim/tests/mob_handler_checks.gd`, `enemy_framework_encounter.gd`, `enemy_framework_abilities.gd`, `encounter_roster.gd`, `enemy_attack.gd`, `player_hit_conditions.gd`, `incoming_player_hit.gd`, `expedition_suspend_codec.gd`, `weapon_attack_world.gd`, `weapon_attack_queue.gd`, `core_combat.gd`, `core_lance.gd`, `wood_affinity.gd`, `threadbloom_targeting.gd`, `class_ability_targeting.gd`, `subclass_combat.gd`, `spirit_affinity.gd`, `card_active_actions.gd`, `combat_status.gd`, `combat_effects.gd`, `stage.gd`, `enemy_redesign_prototype_models.gd`, `tests/support/mantlefern_case.gd`, `tests/support/botanical_render.gd`, `tests/support/suspended_process.gd` | `mantlefern_suspend`, `mantlefern_live`, `mantlefern_live_coop` |
| enemy_redesign_models | `enemy_redesign_prototype_models.gd`, `enemy_redesign_prototype_models.gd.uid`, `assets/enemies/nightbloom.glb`, `enemy_catalog.gd`, `wilds_composition.gd`, `elite_enemy.gd`, `expedition_pressure.gd`, `enemy_scene_sources.gd`, `enemy_scene_sources.gd.uid` | `botanical_elites_coop`, `enemy_redesign_models`, `nightbloom_presentation`, `brambleknot_presentation`, `thornweft_presentation`, `wickerthorn_presentation`, `huskwhorl_presentation`, `cinderbole_presentation`, `experimental_terrain_coop` |
| brambleknot_motion | `tools/bake_brambleknot_canes.py`, `brambleknot_presentation.gd`, `brambleknot_presentation.gd.uid`, `developer_arena/brambleknot_exhibit.gd`, `developer_arena/brambleknot_exhibit.gd.uid`, `enemy_redesign_prototype_models.gd`, `stage.gd`, `enemy_motion_fields.gd`, `enemy_attack.gd`, `enemy_framework_abilities.gd`, `combat_effects.gd`, `network_contract.gd`, `developer_arena/enemy_presentation_lab.gd`, `tests/support/brambleknot_world_case.gd`, `tests/support/suspended_process.gd`, `tests/support/bramble_motion_render.gd`, `tests/support/enemy_presentation_case.gd` | `dev02_lifecycle`, `botanical_elites`, `botanical_elites_coop`, `brambleknot_suspend`, `enemy_redesign_models`, `nightbloom_presentation`, `brambleknot_live`, `brambleknot_presentation`, `brambleknot_live_coop`, `world_snapshot_codec`, `network_contract` |
| huskwhorl_presentation | `huskwhorl_presentation.gd`, `huskwhorl_presentation.gd.uid`, `assets/shaders/huskwhorl_seed.gdshader`, `assets/shaders/huskwhorl_seed.gdshader.uid`, `developer_arena/huskwhorl_exhibit.gd`, `developer_arena/huskwhorl_exhibit.gd.uid`, `enemy_redesign_prototype_models.gd`, `stage.gd`, `enemy_motion_fields.gd`, `enemy_attack.gd`, `enemy_framework_abilities.gd`, `enemy_move_feedback.gd`, `combat_effects.gd`, `network_contract.gd`, `developer_arena/enemy_presentation_lab.gd`, `tests/support/huskwhorl_case.gd`, `tests/support/huskwhorl_world_case.gd`, `tests/support/enemy_presentation_case.gd`, `tests/support/botanical_render.gd`, `tests/support/suspended_process.gd`, `tools/author_huskwhorl_motion.py` | `dev02_lifecycle`, `huskwhorl_suspend`, `enemy_redesign_models`, `huskwhorl_presentation`, `huskwhorl_live`, `huskwhorl_live_coop`, `network_contract` |
| thornweft_motion | `thornweft_presentation.gd`, `thornweft_presentation.gd.uid`, `thornweft_runner_visual.gd`, `thornweft_runner_visual.gd.uid`, `developer_arena/thornweft_exhibit.gd`, `developer_arena/thornweft_exhibit.gd.uid`, `developer_arena/enemy_presentation_lab.gd`, `enemy_redesign_prototype_models.gd`, `stage.gd`, `enemy_attack.gd`, `enemy_framework_abilities.gd`, `enemy_runner_paths.gd`, `boss_encounters.gd`, `combat_effects.gd`, `enemy_move_feedback.gd`, `tests/support/thornweft_case.gd`, `tests/support/botanical_render.gd`, `tests/support/enemy_presentation_case.gd`, `tools/author_thornweft_motion.py` | `dev02_lifecycle`, `thornweft_suspend`, `enemy_redesign_models`, `thornweft_presentation`, `thornweft_live`, `thornweft_live_coop`, `network_contract` |
| nightbloom_presentation | `nightbloom_presentation.gd`, `nightbloom_presentation.gd.uid`, `nightbloom_fx.gd`, `nightbloom_fx.gd.uid`, `nightbloom_view_hints.gd`, `nightbloom_view_hints.gd.uid`, `developer_arena/enemy_presentation_lab.gd`, `developer_arena/enemy_presentation_lab.gd.uid`, `developer_arena/enemy_style.gd`, `developer_arena/enemy_style.gd.uid`, `developer_arena/enemy_style_catalog.gd`, `developer_arena/enemy_style_catalog.gd.uid`, `developer_arena/nightbloom_exhibit.gd`, `developer_arena/nightbloom_exhibit.gd.uid`, `enemy_redesign_prototype_models.gd`, `stage.gd`, `enemy_attack.gd`, `enemy_framework_abilities.gd`, `boss_encounters.gd`, `combat_effects.gd`, `developer_arena/workbench.gd`, `tests/support/nightbloom_lob_case.gd`, `tests/support/enemy_presentation_case.gd` | `enemy_redesign_models`, `nightbloom_live`, `nightbloom_live_coop`, `nightbloom_presentation` |
| look_lab | `developer_arena/look_lab/look_lab.gd`, `developer_arena/look_lab/look_lab.gd.uid`, `developer_arena/look_lab/look_lab.tscn`, `developer_arena/look_lab/look_lab_cast.gd`, `developer_arena/look_lab/look_lab_cast.gd.uid`, `developer_arena/look_lab/look_lab_eyes.gd`, `developer_arena/look_lab/look_lab_eyes.gd.uid`, `developer_arena/look_lab/look_lab_presets.gd`, `developer_arena/look_lab/look_lab_presets.gd.uid`, `developer_arena/look_lab/look_lab_scenery.gd`, `developer_arena/look_lab/look_lab_scenery.gd.uid`, `developer_arena/look_lab/lighting_style.gd`, `developer_arena/look_lab/lighting_style.gd.uid`, `developer_arena/look_lab/shader_style.gd`, `developer_arena/look_lab/shader_style.gd.uid`, `developer_arena/look_lab/shader_settings.gd`, `developer_arena/look_lab/shader_settings.gd.uid`, `developer_arena/look_lab/look_style_catalog.gd`, `developer_arena/look_lab/look_style_catalog.gd.uid`, `tests/support/look_lab_render.gd` | `look_lab` |
| sustained_support | `enemy_support_fields.gd`, `mob_sim/abilities/sustained_support.gd`, `mob_sim/mob_sustained_support.gd`, `mob_sim/mob_party.gd`, `mob_sim/mob_executors.gd`, `mob_sim/mob_executors_reference.gd`, `mob_sim/mob_nav_world.gd`, `mob_sim/native/mob_exec.c`, `mob_sim/native/mob_exec.h`, `mob_sim/native/mob_nav_gdextension.c`, `mob_sim/tests/mob_sim_arena.gd`, `combat_status.gd`, `status_feedback.gd`, `enemy_formation.gd`, `elite_enemy.gd`, `encounter_roster.gd`, `scout_behavior.gd`, `tests/support/pollenveil_world_case.gd`, `tests/support/pollenveil_practice_case.gd` | `dev02_lifecycle`, `pollenveil_suspend`, `pollenveil_live`, `pollenveil_live_coop`, `enemy_framework_mixed_party`, `enemy_framework_definition_contract`, `enemy_support` |
| husk_presentation | `husk_presentation.gd`, `husk_presentation.gd.uid`, `developer_arena/husk_exhibit.gd`, `developer_arena/husk_exhibit.gd.uid`, `tools/author_husk.py`, `assets/shaders/husk.gdshader`, `assets/shaders/husk.gdshader.uid`, `enemy_redesign_prototype_models.gd`, `developer_arena/enemy_presentation_lab.gd`, `tests/support/enemy_presentation_case.gd`, `enemy_display_models.gd`, `tests/support/sporemidden_case.gd` | `dev02_lifecycle`, `botanical_elites`, `sporemidden_suspend`, `enemy_redesign_models`, `world_presentation`, `sporemidden_live`, `sporemidden_live_coop`, `enemy_framework_mixed_party`, `combat_readability` |
| cantor_presentation | `cantor_presentation.gd`, `cantor_presentation.gd.uid`, `developer_arena/cantor_exhibit.gd`, `developer_arena/cantor_exhibit.gd.uid`, `tools/author_cantor.py`, `assets/shaders/cantor.gdshader`, `assets/shaders/cantor.gdshader.uid`, `enemy_redesign_prototype_models.gd`, `developer_arena/enemy_presentation_lab.gd`, `tests/support/enemy_presentation_case.gd`, `enemy_display_models.gd`, `tests/support/chorusreed_case.gd` | `dev02_lifecycle`, `botanical_elites`, `chorusreed_suspend`, `enemy_redesign_models`, `world_presentation`, `chorusreed_live`, `chorusreed_live_coop`, `enemy_framework_mixed_party`, `combat_readability` |
| windfall_presentation | `windfall_presentation.gd`, `windfall_presentation.gd.uid`, `developer_arena/windfall_exhibit.gd`, `developer_arena/windfall_exhibit.gd.uid`, `tools/author_windfall.py`, `assets/shaders/windfall.gdshader`, `assets/shaders/windfall.gdshader.uid`, `enemy_redesign_prototype_models.gd`, `developer_arena/enemy_presentation_lab.gd`, `tests/support/enemy_presentation_case.gd`, `enemy_display_models.gd`, `tests/support/rootwrought_sweep_case.gd` | `dev02_lifecycle`, `botanical_elites`, `rootwrought_suspend`, `enemy_redesign_models`, `world_presentation`, `rootwrought_live`, `rootwrought_live_coop`, `enemy_framework_mixed_party`, `combat_readability` |
| wiltshade_presentation | `wiltshade_presentation.gd`, `wiltshade_presentation.gd.uid`, `developer_arena/wiltshade_exhibit.gd`, `developer_arena/wiltshade_exhibit.gd.uid`, `tools/author_wiltshade.py`, `assets/shaders/wiltshade.gdshader`, `assets/shaders/wiltshade.gdshader.uid`, `enemy_redesign_prototype_models.gd`, `developer_arena/enemy_presentation_lab.gd`, `tests/support/enemy_presentation_case.gd` | `dev02_lifecycle`, `botanical_elites`, `wiltshade_suspend`, `enemy_redesign_models`, `world_presentation`, `wiltshade_live`, `wiltshade_live_coop`, `enemy_framework_mixed_party` |
| hookthief_presentation | `hookthief_presentation.gd`, `hookthief_presentation.gd.uid`, `developer_arena/hookthief_exhibit.gd`, `developer_arena/hookthief_exhibit.gd.uid`, `tools/author_hookthief.py`, `assets/shaders/hookthief.gdshader`, `assets/shaders/hookthief.gdshader.uid`, `enemy_redesign_prototype_models.gd`, `developer_arena/enemy_presentation_lab.gd`, `tests/support/enemy_presentation_case.gd`, `developer_arena/look_lab/look_lab_cast.gd` | `dev02_lifecycle`, `botanical_elites`, `hookthief_suspend`, `enemy_redesign_models`, `world_presentation`, `look_lab`, `enemy_framework_mixed_party`, `hookthief_live` |
| gravegraft_presentation | `gravegraft_presentation.gd`, `gravegraft_presentation.gd.uid`, `developer_arena/gravegraft_exhibit.gd`, `developer_arena/gravegraft_exhibit.gd.uid`, `tools/author_gravegraft.py`, `assets/shaders/gravegraft.gdshader`, `assets/shaders/gravegraft.gdshader.uid`, `enemy_redesign_prototype_models.gd`, `developer_arena/enemy_presentation_lab.gd`, `tests/support/enemy_presentation_case.gd`, `tests/support/gravegraft_case.gd`, `enemy_move_feedback.gd` | `dev02_lifecycle`, `botanical_elites`, `gravegraft_suspend`, `enemy_redesign_models`, `world_presentation`, `gravegraft_live`, `gravegraft_live_coop` |
| lanternmaw_presentation | `lanternmaw_presentation.gd`, `lanternmaw_presentation.gd.uid`, `developer_arena/lanternmaw_exhibit.gd`, `developer_arena/lanternmaw_exhibit.gd.uid`, `tools/author_lanternmaw.py`, `assets/shaders/lanternmaw.gdshader`, `assets/shaders/lanternmaw.gdshader.uid`, `enemy_redesign_prototype_models.gd`, `developer_arena/enemy_presentation_lab.gd`, `tests/support/enemy_presentation_case.gd`, `tests/support/lanternmaw_case.gd` | `dev02_lifecycle`, `botanical_elites`, `lanternmaw_suspend`, `plant_growth_models`, `enemy_redesign_models`, `world_presentation`, `lanternmaw_live`, `lanternmaw_live_coop` |
| seamroot_presentation | `seamroot_presentation.gd`, `seamroot_presentation.gd.uid`, `developer_arena/seamroot_exhibit.gd`, `developer_arena/seamroot_exhibit.gd.uid`, `tools/author_seamroot.py`, `assets/shaders/seamroot.gdshader`, `assets/shaders/seamroot.gdshader.uid`, `enemy_redesign_prototype_models.gd`, `developer_arena/enemy_presentation_lab.gd`, `tests/support/enemy_presentation_case.gd`, `tests/support/seamroot_case.gd` | `dev02_lifecycle`, `botanical_elites`, `seamroot_suspend`, `enemy_redesign_models`, `world_presentation`, `seamroot_live`, `seamroot_live_coop` |
| coilpod_presentation | `coilpod_presentation.gd`, `coilpod_presentation.gd.uid`, `developer_arena/coilpod_exhibit.gd`, `developer_arena/coilpod_exhibit.gd.uid`, `tools/author_coilpod.py`, `assets/shaders/coilpod.gdshader`, `assets/shaders/coilpod.gdshader.uid`, `enemy_redesign_prototype_models.gd`, `developer_arena/enemy_presentation_lab.gd`, `tests/support/enemy_presentation_case.gd`, `tests/support/coilpod_case.gd` | `dev02_lifecycle`, `botanical_elites`, `coilpod_suspend`, `enemy_redesign_models`, `world_presentation`, `coilpod_live`, `coilpod_live_coop` |
| mantlefern_presentation | `mantlefern_presentation.gd`, `mantlefern_presentation.gd.uid`, `developer_arena/mantlefern_exhibit.gd`, `developer_arena/mantlefern_exhibit.gd.uid`, `tools/author_mantlefern.py`, `assets/shaders/mantlefern.gdshader`, `assets/shaders/mantlefern.gdshader.uid`, `enemy_redesign_prototype_models.gd`, `developer_arena/enemy_presentation_lab.gd`, `tests/support/enemy_presentation_case.gd` | `dev02_lifecycle`, `botanical_elites`, `mantlefern_suspend`, `enemy_redesign_models`, `world_presentation`, `mantlefern_live`, `mantlefern_live_coop` |
| pollenveil_presentation | `pollenveil_presentation.gd`, `pollenveil_presentation.gd.uid`, `developer_arena/pollenveil_exhibit.gd`, `developer_arena/pollenveil_exhibit.gd.uid`, `tools/author_pollenveil.py`, `assets/shaders/pollenveil.gdshader`, `assets/shaders/pollenveil.gdshader.uid`, `enemy_redesign_prototype_models.gd`, `developer_arena/enemy_presentation_lab.gd`, `tests/support/enemy_presentation_case.gd` | `dev02_lifecycle`, `botanical_elites`, `pollenveil_suspend`, `enemy_redesign_models`, `world_presentation`, `pollenveil_live`, `pollenveil_live_coop` |
| blightbell_presentation | `blightbell_presentation.gd`, `blightbell_presentation.gd.uid`, `blightbell_venom.gd`, `blightbell_venom.gd.uid`, `developer_arena/blightbell_exhibit.gd`, `developer_arena/blightbell_exhibit.gd.uid`, `tools/author_blightbell.py`, `assets/shaders/blightbell.gdshader`, `assets/shaders/blightbell.gdshader.uid`, `enemy_redesign_prototype_models.gd`, `developer_arena/enemy_presentation_lab.gd`, `tests/support/enemy_presentation_case.gd` | `dev02_lifecycle`, `enemy_framework_suspend`, `botanical_elites`, `enemy_redesign_models`, `world_presentation`, `enemy_framework_live`, `enemy_framework_live_coop` |
| mouldmass_presentation | `mouldmass_presentation.gd`, `mouldmass_presentation.gd.uid`, `assets/shaders/mouldmass.gdshader`, `assets/shaders/mouldmass.gdshader.uid`, `developer_arena/mouldmass_exhibit.gd`, `developer_arena/mouldmass_exhibit.gd.uid`, `tools/author_mouldmass.py`, `enemy_redesign_prototype_models.gd`, `developer_arena/enemy_presentation_lab.gd`, `tests/support/enemy_presentation_case.gd` | `dev02_lifecycle`, `mouldmass_suspend`, `enemy_redesign_models`, `mouldmass_live`, `mouldmass_live_coop` |
| committed_front_trail | `enemy_motion_fields.gd`, `mob_sim/abilities/committed_motion.gd`, `mob_sim/mob_release.gd`, `mob_sim/mob_abilities.gd`, `mob_sim/mob_pool.gd`, `mob_sim/mob_rules.gd`, `mob_sim/mob_sim.gd`, `mob_sim/mob_executors.gd`, `mob_sim/mob_executors_reference.gd`, `enemy_framework_encounter.gd`, `enemy_framework_bridge.gd`, `enemy_framework_abilities.gd`, `enemy_attack.gd`, `enemy_catalog.gd`, `encounter_roster.gd`, `stage.gd`, `combat_effects.gd`, `combat_status.gd`, `enemy_support_fields.gd`, `developer_arena/practice_encounter.gd`, `developer_arena/practice_world.gd`, `tests/support/mouldmass_world_case.gd`, `tests/support/mouldmass_practice_case.gd`, `tests/support/botanical_render.gd`, `tests/support/suspended_process.gd` | `mouldmass_suspend`, `mouldmass_live`, `mouldmass_live_coop` |
| stationary_opening | `enemy_perches.gd`, `enemy_framework_encounter.gd`, `enemy_framework_bridge.gd`, `enemy_framework_abilities.gd`, `mob_sim/data/abilities.json`, `mob_sim/data/species.json`, `mob_sim/definitions/species_def.gd`, `mob_sim/definitions/definition_loader.gd`, `mob_sim/definitions/definition_tables.gd`, `mob_sim/mob_abilities.gd`, `mob_sim/mob_locomotion.gd`, `mob_sim/mob_pool.gd`, `mob_sim/mob_rules.gd`, `mob_sim/tests/mob_handler_checks.gd`, `enemy_redesign_prototype_models.gd`, `enemy_attack.gd`, `stage.gd`, `combat_effects.gd`, `assets/shaders/wicker_perch_bark.gdshader`, `developer_arena/scenarios.gd`, `developer_arena/practice_encounter.gd`, `developer_arena/practice_world.gd`, `tests/support/wickerthorn_world_case.gd`, `tests/support/rootwrought_sweep_case.gd`, `tests/support/botanical_render.gd`, `tests/support/suspended_process.gd` | `wickerthorn_suspend`, `wickerthorn_presentation`, `wickerthorn_live`, `wickerthorn_live_coop` |
| enemy_native_backend | `mob_sim/native/build.ps1`, `mob_sim/native/mob_decide.c`, `mob_sim/native/mob_decide.h`, `mob_sim/native/mob_exec.c`, `mob_sim/native/mob_exec.h`, `mob_sim/native/mob_nav_gdextension.c`, `mob_sim/native/mob_nav_test.c`, `mob_sim/native/mob_nav.c`, `mob_sim/native/mob_nav.h`, `mob_sim/native/mob_obs.c`, `mob_sim/native/mob_obs.h`, `mob_sim/native/mob_policy.c`, `mob_sim/native/mob_policy.h`, `mob_sim/native/mob_sense.c`, `mob_sim/native/mob_sense.h`, `mob_sim/mob_nav.gdextension` | `dev02_lifecycle`, `enemy_framework_suspend`, `botanical_elites`, `botanical_elites_coop`, `nightbloom_suspend`, `brambleknot_suspend`, `pollenveil_suspend`, `mouldmass_suspend`, `wickerthorn_suspend`, `mantlefern_suspend`, `rootwrought_suspend`, `coilpod_suspend`, `seamroot_suspend`, `huskwhorl_suspend`, `cinderbole_suspend`, `thornweft_suspend`, `chorusreed_suspend`, `gravegraft_suspend`, `sporemidden_suspend`, `wiltshade_suspend`, `lanternmaw_suspend`, `hookthief_suspend`, `neural_arena_reconcile`, `enemy_framework_definition_contract` |
| wickerthorn_presentation | `wickerthorn_presentation.gd`, `wickerthorn_presentation.gd.uid`, `assets/shaders/wickerthorn_skin.gdshader`, `assets/shaders/wickerthorn_skin.gdshader.uid`, `enemy_redesign_prototype_models.gd`, `enemy_perches.gd`, `enemy_framework_abilities.gd`, `enemy_attack.gd`, `stage.gd`, `combat_effects.gd`, `enemy_move_feedback.gd`, `network_contract.gd`, `tests/support/wickerthorn_world_case.gd`, `tests/support/rootwrought_sweep_case.gd`, `tests/support/botanical_render.gd`, `tests/support/suspended_process.gd` | `dev02_lifecycle`, `wickerthorn_suspend`, `enemy_redesign_models`, `wickerthorn_presentation`, `wickerthorn_live`, `wickerthorn_live_coop` |
| cinderbole_presentation | `cinderbole_presentation.gd`, `cinderbole_presentation.gd.uid`, `cinderbole_embers.gd`, `cinderbole_embers.gd.uid`, `cinderbole_view_hints.gd`, `cinderbole_view_hints.gd.uid`, `developer_arena/cinderbole_exhibit.gd`, `developer_arena/cinderbole_exhibit.gd.uid`, `enemy_redesign_prototype_models.gd`, `stage.gd`, `enemy_framework_abilities.gd`, `enemy_attack.gd`, `enemy_move_feedback.gd`, `boss_encounters.gd`, `combat_effects.gd`, `network_contract.gd`, `developer_arena/enemy_presentation_lab.gd`, `tests/support/cinder_wilt_preview_case.gd`, `tests/support/cinderbole_world_case.gd`, `tests/support/suspended_process.gd`, `tests/support/botanical_render.gd`, `tests/support/enemy_presentation_case.gd`, `tools/author_cinderbole_motion.py` | `dev02_lifecycle`, `cinderbole_suspend`, `enemy_redesign_models`, `cinderbole_live`, `cinderbole_live_coop`, `cinderbole_presentation`, `network_contract` |
| developer_scenarios | `developer_arena/scenarios.gd`, `tools/render_benchmark.gd`, `tools/render_benchmark.py`, `developer_arena/scenarios.gd.uid`, `developer_arena/scenario_editor.gd`, `developer_arena/scenario_editor.gd.uid`, `tests/support/dev04_scenario_case.gd` | `dev02_lifecycle` |
| developer_live_tuning | `developer_arena/named_files.gd`, `developer_arena/named_files.gd.uid`, `developer_arena/tuning.gd`, `developer_arena/tuning.gd.uid`, `developer_arena/tuning_editor.gd`, `developer_arena/tuning_editor.gd.uid`, `developer_arena/contact_lab.gd`, `developer_arena/contact_lab.gd.uid`, `developer_arena/weapon_exhibit.gd`, `developer_arena/weapon_exhibit.gd.uid`, `developer_arena/garden_exhibit.gd`, `developer_arena/garden_exhibit.gd.uid`, `developer_arena/tuning_presets.gd`, `developer_arena/tuning_presets.gd.uid`, `tests/support/dev03_tuning_case.gd`, `stage.gd`, `combat_effects.gd` | `dev02_lifecycle`, `structure_heart_art`, `nightbloom_presentation` |
| developer_testing_arena | `developer_arena/session.gd`, `developer_arena/practice_world.gd`, `developer_arena/practice_encounter.gd`, `developer_arena/workbench.gd`, `developer_arena/build_editor.gd`, `developer_arena/build_plan.gd`, `developer_arena/session.gd.uid`, `developer_arena/practice_world.gd.uid`, `developer_arena/practice_encounter.gd.uid`, `developer_arena/workbench.gd.uid`, `developer_arena/build_editor.gd.uid`, `developer_arena/build_plan.gd.uid`, `tools/dev02_release_probe.py`, `tests/support/dev02_combat_case.gd`, `tests/support/dev02_build_case.gd`, `tests/support/dev02_release_boundary.gd`, `tests/support/rootwrought_sweep_case.gd`, `tests/support/nightbloom_lob_case.gd`, `tests/support/cinder_wilt_preview_case.gd`, `tests/support/lanternmaw_case.gd`, `tests/support/seamroot_case.gd`, `tests/support/coilpod_case.gd`, `tests/support/thornweft_case.gd`, `tests/support/chorusreed_case.gd`, `tests/support/huskwhorl_case.gd` | `dev02_lifecycle`, `orchard_arena`, `botanical_elites`, `nightbloom_presentation`, `brambleknot_presentation`, `thornweft_presentation`, `wickerthorn_presentation`, `huskwhorl_presentation`, `cinderbole_presentation` |
| living_archive | `living_archive.gd`, `living_archive.gd.uid`, `living_archive_view.gd`, `living_archive_view.gd.uid`, `assets/terrain_m02/experimental/experiment_garden.gd`, `altar_service.gd` | `wild_flora_party`, `wild_flora_harvest`, `legacy_departure_outcomes`, `expedition_results_rejoin`, `expedition_statistics`, `garden_construction_inventory`, `garden_layout_persistence`, `serializer_integrity`, `guarded_expedition_coop`, `guarded_garden_actions`, `persistence_destructive_slots`, `four_players_coop`, `garden_altar`, `garden_cultivation_structures`, `garden_cultivation_structures_coop`, `gate_garden_services`, `seed_progression`, `network_contract` |
| wild_flora | `returning_root.gd`, `returning_root.gd.uid`, `wild_flora.gd`, `wild_flora.gd.uid`, `wild_flora_generation.gd`, `wild_flora_generation.gd.uid`, `stage.gd` | `inventory_custody_coop`, `inventory_custody_party`, `dev02_lifecycle`, `lanternmaw_suspend`, `wild_flora_coop`, `wild_flora_party`, `wild_flora_generation`, `wild_flora_harvest`, `plant_growth_models`, `world_guidance`, `lanternmaw_live`, `lanternmaw_live_coop`, `gameplay_ui`, `experimental_terrain`, `expedition_forfeiture`, `expedition_forfeiture_coop`, `guarded_garden_actions`, `exploration_ui`, `heart_progression`, `disconnected_party_coop` |
| expedition_statistics | `expedition_statistics.gd`, `expedition_statistics.gd.uid`, `ui/gameplay/expedition_summary.gd`, `ui/gameplay/expedition_summary.gd.uid` | `inventory_custody_coop`, `inventory_custody_party`, `dev02_lifecycle`, `drowned_live`, `drowned_suspend`, `matriarch_live`, `matriarch_suspend`, `bloom_live`, `bloom_suspend`, `orchard_live`, `orchard_suspend`, `gravegraft_suspend`, `legacy_departure_rejoin`, `legacy_departure_outcomes`, `expedition_results_rejoin`, `expedition_statistics`, `ce02_fire`, `shared_affinity_status`, `gravegraft_live`, `gravegraft_live_coop`, `wiltshade_live`, `experimental_terrain_coop`, `expedition_forfeiture_coop`, `guarded_expedition`, `four_players_coop`, `garden_returns`, `garden_returns_coop` |
| actor_collision | `assets/terrain_m02/terrain_actor_motion.gd`, `assets/terrain_m02/terrain_actor_motion.gd.uid`, `assets/terrain_m02/terrain_prop_geometry.gd`, `assets/terrain_m02/terrain_prop_geometry.gd.uid`, `assets/terrain_m02/experimental/experiment_garden.gd` | `terrain_actor_collision`, `heart_build_reservation`, `garden_living_infrastructure`, `garden_construction_inventory`, `garden_layout_persistence`, `garden_layout_transactions`, `ce04_void`, `ce04_spirit`, `modern_terrain_cutover`, `cr02_mode_coop`, `cr02_definitions_mismatch`, `experimental_terrain_coop`, `experimental_terrain`, `garden_construction`, `garden_expansion`, `wilds_boundary`, `wilds_play_floor`, `terrain_botanical_art`, `guarded_gameplay_transactions`, `boss_lairs`, `four_players_coop`, `garden_spring`, `heart_growth_visual`, `projectile_terrain`, `network_movement_coop`, `network_contract`, `network_contract_coop` |
| garden_development | `ui/gameplay/garden_frontier_map.gd`, `ui/gameplay/garden_frontier_map.gd.uid`, `ui/gameplay/salvage_card.gd`, `ui/gameplay/salvage_card.gd.uid`, `garden_development_state.gd`, `garden_development_state.gd.uid`, `garden_structure_inventory.gd`, `garden_structure_inventory.gd.uid`, `garden_structure_catalog.gd`, `garden_structure_catalog.gd.uid`, `assets/terrain_m02/garden_placement_overlay.gd`, `assets/terrain_m02/garden_placement_overlay.gd.uid`, `garden_irrigation.gd`, `garden_irrigation.gd.uid`, `garden_infrastructure_view.gd`, `garden_infrastructure_view.gd.uid`, `assets/terrain_m02/garden_ambient.gd`, `assets/terrain_m02/garden_ambient.gd.uid`, `assets/shaders/garden_fissure.gdshader`, `assets/shaders/garden_fissure.gdshader.uid`, `assets/shaders/garden_flower.gdshader`, `assets/shaders/garden_flower.gdshader.uid`, `assets/shaders/garden_motes.gdshader`, `assets/shaders/garden_motes.gdshader.uid`, `assets/terrain_m02/garden_motes.svg`, `assets/terrain_m02/garden_motes.svg.import`, `assets/terrain_m02/experimental/experiment_garden.gd`, `stage.gd`, `assets/terrain_m02/garden_offerings.gd`, `assets/terrain_m02/garden_offerings.gd.uid` | `dev02_lifecycle`, `wild_flora_coop`, `wild_flora_party`, `terrain_actor_collision`, `heart_build_reservation`, `plant_growth_models`, `garden_living_infrastructure`, `structure_heart_art`, `garden_construction_inventory`, `garden_layout_persistence`, `garden_layout_transactions`, `shared_affinity_party`, `modern_terrain_cutover`, `garden_cinematic_view`, `garden_feature_ui`, `experimental_terrain_coop`, `experimental_terrain`, `garden_offerings_preview`, `garden_knowledge_preview`, `garden_construction`, `garden_expansion`, `candidate_release_solo`, `candidate_release_party`, `serializer_integrity`, `guarded_garden_actions`, `guarded_garden_actions_coop`, `guarded_gameplay_transactions`, `four_players_coop`, `garden_cleanup`, `garden_cleanup_coop`, `garden_cultivation_structures`, `garden_cultivation_structures_coop`, `garden_crop_care`, `garden_crop_care_coop`, `garden_growth`, `garden_growth_coop`, `garden_interactions`, `garden_presentation`, `garden_returns`, `garden_returns_coop`, `garden_spring`, `garden_spring_coop`, `gate_garden_services`, `heart_awakening`, `heart_awakening_coop`, `heart_foundation` |
| garden_heart_view | `tools/art/prepare_heart_stages.py`, `tools/art/prepare_heart_roots.py`, `tools/art/capture_heart_review.gd`, `assets/terrain_m02/terrain_heart_preview.gd`, `assets/terrain_m02/terrain_heart_preview.gd.uid`, `assets/terrain_m02/experimental/experiment_garden.gd`, `stage.gd` | `terrain_actor_collision`, `heart_build_reservation`, `structure_heart_art`, `modern_terrain_cutover`, `garden_cinematic_view`, `experimental_terrain_coop`, `experimental_terrain`, `garden_construction`, `garden_expansion`, `wilds_massing`, `wilds_biomes`, `terrain_continuity`, `four_players_coop`, `garden_growth`, `garden_growth_coop`, `heart_awakening`, `heart_awakening_coop`, `heart_growth_visual`, `heart_progression` |
| garden_canopy | `garden_canopy.gd`, `garden_canopy.gd.uid`, `garden_canopy_catalog.gd`, `garden_canopy_catalog.gd.uid`, `garden_boundary.gd`, `garden_boundary.gd.uid`, `assets/terrain_m02/experimental/experiment_garden.gd` | `garden_canopy`, `modern_terrain_cutover`, `experimental_terrain_coop`, `experimental_terrain`, `garden_construction`, `garden_expansion`, `four_players_coop` |
| combat_effects | `combat_effect_timeline.gd`, `combat_effect_timeline.gd.uid`, `native_effects_world.gd`, `native_effects_world.gd.uid` | `ce04_void`, `ce04_void_coop`, `ce04_void_party`, `ce04_spirit`, `ce04_spirit_coop`, `ce04_spirit_party`, `ce04_storm`, `ce04_storm_coop`, `ce04_storm_party`, `ce03_vital`, `ce03_vital_coop`, `ce03_vital_party`, `ce03_wood`, `ce03_wood_coop`, `ce03_wood_party`, `ce03_water`, `ce03_water_coop`, `ce03_water_party`, `part_synergy_cards`, `combat_effects`, `cr05_native_grafts`, `combat_readability` |
| actor_presentation | `actor_presentation_world.gd`, `actor_presentation_world.gd.uid`, `spectator_view.gd`, `spectator_view.gd.uid`, `inventory_drop_visuals.gd`, `inventory_drop_visuals.gd.uid`, `stage.gd` | `actor_presentation`, `hookthief_live` |
| garden_view_ports | `garden_presentation_world.gd`, `assets/terrain_m02/experimental/experiment_garden.gd` | `garden_view_ports_coop`, `garden_view_ports` |
| world_presentation | `world_presentation.gd`, `world_frame_presentation.gd`, `world_frame_presentation.gd.uid`, `tools/render_network_case.gd`, `assets/terrain_m02/experimental/experiment_garden.gd`, `stage.gd`, `combat_effects.gd` | `dev02_lifecycle`, `drowned_basin`, `boss_health_hud`, `drowned_coop`, `drowned_party`, `matriarch_model`, `bloom_model`, `orchard_model`, `orchard_arena`, `wilds_bestiary`, `plant_growth_models`, `world_presentation`, `mantlefern_live`, `mantlefern_live_coop`, `rootwrought_live`, `rootwrought_live_coop`, `coilpod_live`, `coilpod_live_coop`, `seamroot_live`, `seamroot_live_coop`, `huskwhorl_live`, `huskwhorl_live_coop`, `cinderbole_live`, `cinderbole_live_coop`, `thornweft_live`, `thornweft_live_coop`, `chorusreed_live`, `chorusreed_live_coop`, `gravegraft_live`, `gravegraft_live_coop`, `sporemidden_live`, `sporemidden_live_coop`, `wiltshade_live`, `wiltshade_live_coop`, `lanternmaw_live`, `lanternmaw_live_coop`, `shrines_hits` |
| garden_hud | `ui/gameplay/garden_hud.gd`, `ui/gameplay/garden_hud.gd.uid` | `gameplay_ui`, `cultivation_growth`, `garden_crop_care_coop`, `menu_controls`, `player_hud` |
| world_guidance | `ui/gameplay/world_guidance.gd`, `ui/gameplay/proximity_cue.gd`, `ui/gameplay/proximity_cue.gd.uid` | `world_guidance`, `gameplay_ui`, `gate_garden_services`, `loot_revival_coop`, `party_ready_coop` |
| guest_replication | `guest_replication.gd`, `guest_replication_world.gd`, `stage.gd` | `drowned_coop`, `drowned_party`, `matriarch_coop`, `matriarch_party`, `bloom_coop`, `bloom_party`, `orchard_coop`, `orchard_party`, `wild_flora_coop`, `wild_flora_party`, `staff_attacks`, `staff_attacks_coop`, `maul_attacks_coop`, `threadbloom_coop`, `guest_replication`, `enemy_framework_live_coop`, `nightbloom_live_coop`, `brambleknot_live_coop`, `pollenveil_live_coop`, `mouldmass_live_coop`, `wickerthorn_live_coop`, `mantlefern_live_coop`, `rootwrought_live_coop`, `coilpod_live_coop`, `seamroot_live_coop`, `huskwhorl_live_coop`, `cinderbole_live_coop`, `thornweft_live_coop`, `chorusreed_live_coop`, `gravegraft_live_coop`, `sporemidden_live_coop`, `wiltshade_live_coop`, `lanternmaw_live_coop`, `enemy_framework_mixed_party`, `network_presentation`, `disconnected_party_coop` |
| combat_builds | `resolved_combat_build.gd` | `ce02_thorn`, `card_eligibility`, `warden_ranger_weapon_cards`, `weaver_reaper_oracle_weapon_cards`, `part_synergy_cards`, `card_followups`, `affinity_scaling`, `resolved_combat_build` |
| weapon_attacks | `weapon_attack_queue.gd`, `weapon_attack_world.gd`, `threadbloom_targeting.gd`, `threadbloom_targeting.gd.uid`, `weapon_contact.gd`, `combat_effects.gd`, `stage.gd` | `staff_attacks`, `staff_attacks_coop`, `living_bulwark`, `maul_attacks`, `maul_attacks_coop`, `reviewed_weapon_attacks`, `seed_focus_attacks`, `vine_bow_attacks`, `briar_disc_attacks`, `graft_talon_attacks`, `scythe_echo_attacks`, `grave_grasp_attacks`, `bloom_bell_attacks`, `omen_lantern_attacks`, `chorus_lyre_attacks`, `threadbloom`, `threadbloom_coop`, `spear_attacks`, `warden_ranger_weapon_cards`, `weaver_reaper_oracle_weapon_cards`, `part_synergy_cards`, `weapon_attack_queue`, `mantlefern_live`, `mantlefern_live_coop`, `enemy_framework_player_attacks` |
| arena_combat_bridge | `neural_arena/arena_world.gd`, `neural_arena/arena_mob_bridge.gd`, `neural_arena/arena_abilities.gd`, `neural_arena/arena_handler_port.gd`, `neural_arena/arena_fields.gd`, `enemy_framework_bridge.gd`, `enemy_framework_abilities.gd`, `enemy_framework_handler_port.gd`, `enemy_framework_fields.gd`, `mob_sim/mob_rules.gd`, `mob_sim/mob_pool.gd`, `mob_sim/mob_species.gd`, `mob_sim/mob_abilities.gd`, `mob_sim/mob_sim.gd`, `mob_sim/mob_locomotion.gd`, `mob_sim/abilities/committed_motion.gd`, `mob_sim/definitions/ability_def.gd`, `mob_sim/definitions/species_def.gd`, `mob_sim/definitions/definition_loader.gd`, `mob_sim/definitions/definition_tables.gd`, `mob_sim/native/build.ps1`, `mob_sim/native/mob_decide.c`, `mob_sim/native/mob_decide.h`, `mob_sim/native/mob_exec.c`, `mob_sim/native/mob_exec.h`, `mob_sim/native/mob_nav_gdextension.c`, `mob_sim/native/mob_nav_test.c`, `mob_sim/native/mob_nav.c`, `mob_sim/native/mob_nav.h`, `mob_sim/native/mob_obs.c`, `mob_sim/native/mob_obs.h`, `mob_sim/native/mob_policy.c`, `mob_sim/native/mob_policy.h`, `mob_sim/native/mob_sense.c`, `mob_sim/native/mob_sense.h`, `mob_sim/mob_nav.gdextension` | `outgoing_hits`, `neural_arena_reconcile`, `neural_arena_reconcile_coop`, `enemy_framework_live`, `enemy_framework_live_coop`, `nightbloom_live`, `nightbloom_live_coop`, `brambleknot_live`, `brambleknot_live_coop`, `pollenveil_live`, `pollenveil_live_coop`, `mouldmass_live`, `mouldmass_live_coop`, `wickerthorn_live`, `wickerthorn_live_coop`, `enemy_framework_mixed_party`, `enemy_framework_player_attacks`, `enemy_framework_definition_contract`, `hookthief_live` |
| neural_arena | `neural_arena/arena_abilities.gd`, `neural_arena/arena_characters.gd`, `neural_arena/arena_config.gd`, `neural_arena/arena_darkness_view.gd`, `neural_arena/arena_entry.gd`, `neural_arena/arena_fields.gd`, `neural_arena/arena_handler_port.gd`, `neural_arena/arena_headless.gd`, `neural_arena/arena_hud.gd`, `neural_arena/arena_light.gd`, `neural_arena/arena_mouse.gd`, `neural_arena/arena_player_bot.gd`, `neural_arena/arena_presentation.gd`, `neural_arena/arena_world.gd`, `neural_arena/arena_mob_bridge.gd`, `neural_arena/tests/arena_checks.gd`, `neural_arena/tests/arena_net_peer.gd` | `outgoing_hits`, `neural_arena_reconcile`, `neural_arena_reconcile_coop` |
| mob_simulation | `mob_sim/abilities/ability_handler.gd`, `mob_sim/abilities/aim_adjust.gd`, `mob_sim/abilities/anchored_rite.gd`, `mob_sim/abilities/brood_hatch.gd`, `mob_sim/abilities/canopy_shift.gd`, `mob_sim/abilities/choir_pulse.gd`, `mob_sim/abilities/corpse_tether.gd`, `mob_sim/abilities/cover_first.gd`, `mob_sim/abilities/handler_geometry.gd`, `mob_sim/abilities/handler_port.gd`, `mob_sim/abilities/handler_registry.gd`, `mob_sim/abilities/host_behaviour.gd`, `mob_sim/abilities/learned_approach.gd`, `mob_sim/abilities/shepherd_command.gd`, `mob_sim/abilities/side_approach.gd`, `mob_sim/abilities/sim_handler_port.gd`, `mob_sim/data/abilities.json`, `mob_sim/data/modifiers.json`, `mob_sim/data/species.json`, `mob_sim/definitions/ability_def.gd`, `mob_sim/definitions/definition_enums.gd`, `mob_sim/definitions/definition_loader.gd`, `mob_sim/definitions/definition_reader.gd`, `mob_sim/definitions/definition_set.gd`, `mob_sim/definitions/definition_tables.gd`, `mob_sim/definitions/effect_def.gd`, `mob_sim/definitions/modifier_def.gd`, `mob_sim/definitions/shape_def.gd`, `mob_sim/definitions/species_def.gd`, `mob_sim/definitions/trait_set.gd`, `mob_sim/mob_abilities.gd`, `mob_sim/mob_actions.gd`, `mob_sim/mob_brain.gd`, `mob_sim/mob_clock.gd`, `mob_sim/mob_command.gd`, `mob_sim/mob_contract.gd`, `mob_sim/mob_contract.json`, `mob_sim/mob_decision_batch.gd`, `mob_sim/mob_events.gd`, `mob_sim/mob_executors.gd`, `mob_sim/mob_executors_reference.gd`, `mob_sim/mob_fields.gd`, `mob_sim/mob_locomotion.gd`, `mob_sim/mob_nav.gdextension`, `mob_sim/mob_nav_world.gd`, `mob_sim/mob_party.gd`, `mob_sim/mob_perception.gd`, `mob_sim/mob_pool.gd`, `mob_sim/mob_release.gd`, `mob_sim/mob_rules.gd`, `mob_sim/mob_scripted_brain.gd`, `mob_sim/mob_scripted_brain_reference.gd`, `mob_sim/mob_sim.gd`, `mob_sim/mob_species.gd`, `mob_sim/mob_status.gd`, `mob_sim/native/mob_decide.c`, `mob_sim/native/mob_decide.h`, `mob_sim/native/mob_exec.c`, `mob_sim/native/mob_exec.h`, `mob_sim/native/mob_nav.c`, `mob_sim/native/mob_nav.h`, `mob_sim/native/mob_nav_gdextension.c`, `mob_sim/native/mob_nav_test.c`, `mob_sim/native/mob_obs.c`, `mob_sim/native/mob_obs.h`, `mob_sim/native/mob_policy.c`, `mob_sim/native/mob_policy.h`, `mob_sim/native/mob_sense.c`, `mob_sim/native/mob_sense.h`, `mob_sim/perf/budgets.json`, `mob_sim/perf/system_timers.gd` | `outgoing_hits`, `neural_arena_reconcile`, `enemy_framework_definition_contract` |
| mob_neural_brain | `ai/choice_test.gd`, `ai/coordination_probe.gd`, `ai/defend_probe.gd`, `ai/evaluate_policies.gd`, `ai/evaluation_env.gd`, `ai/game_pace.gd`, `ai/game_temperature_brain.gd`, `ai/mob_history.gd`, `ai/mob_native_runtime.gd`, `ai/mob_neural_brain.gd`, `ai/mob_observation_builder.gd`, `ai/mob_policy_reference.gd`, `ai/mob_rewards.gd`, `ai/mob_schema.gd`, `ai/rollout_recorder.gd`, `ai/schema.json`, `ai/squad_tactics_brain.gd`, `ai/stall_trace.gd`, `ai/stand_in_party.gd`, `ai/training_brain.gd`, `ai/training_env.gd`, `ai/training_worker.gd`, `ai/tests/training_checks.gd` | `outgoing_hits`, `neural_arena_reconcile`, `neural_arena_reconcile_coop` |
| enemy_framework_live | `enemy_framework_encounter.gd`, `enemy_framework_bridge.gd`, `enemy_framework_abilities.gd`, `enemy_framework_handler_port.gd`, `assets/enemies/catalog.json`, `mob_sim/data/abilities.json`, `mob_sim/data/species.json`, `mob_sim/tests/mob_definition_checks.gd`, `mob_sim/tests/mob_handler_checks.gd`, `mob_sim/tests/mob_native_parity.gd`, `mob_sim/tests/mob_sim_contracts.gd`, `mob_sim/mob_rules.gd`, `mob_sim/mob_pool.gd`, `mob_sim/mob_species.gd`, `mob_sim/mob_abilities.gd`, `mob_sim/mob_sim.gd`, `mob_sim/mob_locomotion.gd`, `mob_sim/abilities/committed_motion.gd`, `mob_sim/definitions/ability_def.gd`, `mob_sim/definitions/species_def.gd`, `mob_sim/definitions/definition_loader.gd`, `mob_sim/definitions/definition_tables.gd`, `tests/support/nightbloom_world_case.gd`, `tests/support/brambleknot_world_case.gd`, `tests/support/botanical_render.gd`, `expedition_continuation.gd`, `expedition_pressure.gd`, `encounter_roster.gd`, `scout_behavior.gd`, `enemy_behaviors.gd`, `thief_escape.gd`, `enemy_redesign_prototype_models.gd`, `stage.gd`, `developer_arena/practice_encounter.gd`, `developer_arena/practice_world.gd`, `tests/support/botanical_elite_practice_case.gd` | `enemy_framework_suspend`, `botanical_elites`, `botanical_elites_coop`, `botanical_elites_party`, `nightbloom_suspend`, `brambleknot_suspend`, `pollenveil_suspend`, `mouldmass_suspend`, `wickerthorn_suspend`, `mantlefern_suspend`, `rootwrought_suspend`, `coilpod_suspend`, `seamroot_suspend`, `huskwhorl_suspend`, `cinderbole_suspend`, `thornweft_suspend`, `chorusreed_suspend`, `gravegraft_suspend`, `sporemidden_suspend`, `wiltshade_suspend`, `lanternmaw_suspend`, `hookthief_suspend`, `enemy_framework_live`, `enemy_framework_live_coop`, `nightbloom_live`, `nightbloom_live_coop`, `nightbloom_presentation`, `brambleknot_live`, `brambleknot_live_coop`, `pollenveil_live`, `pollenveil_live_coop`, `mouldmass_live`, `mouldmass_live_coop`, `wickerthorn_live`, `wickerthorn_live_coop`, `mantlefern_live`, `mantlefern_live_coop`, `rootwrought_live`, `rootwrought_live_coop`, `coilpod_live`, `coilpod_live_coop`, `seamroot_live`, `seamroot_live_coop`, `huskwhorl_live`, `huskwhorl_live_coop`, `cinderbole_live`, `cinderbole_live_coop`, `thornweft_live`, `thornweft_live_coop`, `chorusreed_live`, `chorusreed_live_coop`, `gravegraft_live`, `gravegraft_live_coop`, `sporemidden_live`, `sporemidden_live_coop`, `wiltshade_live`, `wiltshade_live_coop`, `lanternmaw_live`, `lanternmaw_live_coop`, `enemy_framework_mixed_party`, `enemy_framework_player_attacks`, `enemy_framework_definition_contract`, `hookthief_live` |
| progression_ui | `progression_panel.gd`, `progression_panel.gd.uid`, `ui/gameplay/player_build_projection.gd`, `ui/gameplay/player_build_projection.gd.uid` | `progression_ui`, `player_build_ui`, `modern_gameplay_cutover`, `ec01_affinity_cards_party`, `ec01_affinity_cards`, `ct05_oracle`, `ct05_oracle_coop`, `ct01_warden`, `ct02_weaver`, `ct03_ranger`, `ct04_reaper`, `cr02_mode_coop`, `cr02_definitions_mismatch`, `guarded_garden_actions`, `guarded_garden_actions_coop`, `guarded_gameplay_transactions`, `crafting_availability_coop`, `garden_cleanup_coop`, `garden_returns`, `garden_returns_coop`, `gate_crafting_rules`, `gate_garden_services`, `heart_progression`, `network_research_coop`, `seed_coop`, `seed_progression`, `heart_foundation`, `tree_portraits` |
| player_build_ui | `inventory_panel.gd`, `inventory_panel.gd.uid`, `inventory_slot.gd`, `inventory_slot.gd.uid`, `loadout_panel.gd`, `loadout_panel.gd.uid`, `ui/gameplay/wilds_gate_art.gd`, `ui/gameplay/wilds_gate_art.gd.uid`, `assets/ui/wilds_gate_silhouettes.png`, `assets/ui/wilds_gate_silhouettes.png.import`, `run_summary_panel.gd`, `run_summary_panel.gd.uid`, `ui/gameplay/player_build_projection.gd`, `ui/gameplay/player_build_projection.gd.uid` | `ce02_fire`, `ce02_fire_coop`, `ce02_fire_party`, `card_eligibility`, `warden_ranger_weapon_cards`, `affinity_scaling`, `resolved_combat_build`, `player_build_ui`, `ec01_affinity_cards_party`, `ec01_affinity_cards`, `ct05_oracle`, `ct05_oracle_coop`, `cr05_native_grafts`, `cr02_mode_coop`, `cr02_definitions_mismatch`, `guarded_expedition`, `guarded_expedition_coop`, `guarded_garden_actions`, `guarded_gameplay_transactions`, `crafting_availability_coop`, `gate_crafting_rules`, `gate_garden_services`, `inventory_grid`, `inventory_party`, `menu_coop`, `party_ready_coop`, `player_hud`, `run_flow`, `combat_balance_preview`, `weapon_balance_preview`, `expedition_sustain` |
| garden_feature_ui | `affinity_grafting_panel.gd`, `affinity_grafting_panel.gd.uid`, `garden_altar_panel.gd`, `garden_altar_panel.gd.uid`, `planting_panel.gd`, `planting_panel.gd.uid`, `altar_input_slot.gd`, `altar_input_slot.gd.uid` | `garden_feature_ui`, `cr05_native_grafts`, `cr05_native_grafts_coop`, `cr05_native_grafts_party`, `guarded_gameplay_transactions`, `garden_cleanup`, `menu_coop`, `seed_inventory` |
| local_gameplay_input | `local_gameplay_input.gd`, `local_gameplay_input.gd.uid` | `inventory_custody`, `dev02_lifecycle`, `rejoin_card_coop`, `wilds_bestiary`, `ce02_fire`, `neural_arena_reconcile`, `neural_arena_reconcile_coop`, `gameplay_ui`, `ability_aim`, `garden_crop_care_coop`, `garden_returns`, `garden_returns_coop`, `inventory_grid`, `menu_coop` |
| field_guide | `ui/gameplay/field_guide.gd`, `ui/gameplay/field_guide.gd.uid` | `gameplay_ui` |
| gameplay_ui | `ui/gameplay/expedition_exit_sheet.gd`, `ui/gameplay/expedition_exit_sheet.gd.uid`, `ui/gameplay/expedition_return_card.gd`, `ui/gameplay/expedition_return_card.gd.uid`, `ui/gameplay/gameplay_ui.gd`, `ui/gameplay/gameplay_ui.gd.uid`, `ui/gameplay/gameplay_ui.tscn`, `ui/gameplay/rooted_frame.gd`, `ui/gameplay/rooted_frame.gd.uid`, `inventory_drop_surface.gd`, `inventory_drop_surface.gd.uid`, `assets/terrain_m02/experimental/experiment_garden.gd` | `boss_health_hud`, `wild_flora_coop`, `wilds_bestiary`, `character_customization`, `character_customization_coop`, `part_synergy_cards`, `garden_view_ports_coop`, `garden_view_ports`, `world_guidance`, `progression_ui`, `player_build_ui`, `garden_cinematic_view`, `garden_feature_ui`, `gameplay_ui`, `ec01_affinity_cards_party`, `ec01_affinity_cards`, `guarded_expedition`, `ability_aim`, `inventory_grid`, `menu_controls`, `menu_coop`, `network_movement_coop`, `network_settings`, `party_hud_gates`, `party_hud_gates_coop`, `disconnected_party_coop`, `party_ready_coop`, `player_hud`, `run_flow`, `seed_inventory`, `start_menu`, `ui_copy` |
| player_hit_conditions | `player_hit_conditions.gd`, `player_hit_conditions.gd.uid` | `mantlefern_suspend`, `ce04_spirit`, `ce04_spirit_coop`, `ce04_spirit_party`, `shared_affinity_status`, `mantlefern_live`, `mantlefern_live_coop`, `player_hit_conditions`, `ec01_affinity_cards_party`, `ec01_affinity_cards`, `ct05_oracle`, `ct05_oracle_coop`, `ct01_warden`, `ct01_warden_coop`, `ct02_weaver`, `ct03_ranger`, `ct04_reaper`, `cr04c_spirit`, `cr04c_spirit_coop`, `cr04b_wood`, `cr04a_water`, `cr04a_water_coop`, `guarded_expedition`, `loot_revival`, `loot_revival_coop`, `network_presentation`, `status_feedback`, `status_feedback_coop`, `regular_enemy_responses`, `regular_enemy_responses_coop`, `combat_vitals_baseline`, `combat_balance_preview`, `expedition_sustain` |
| player_protection | `player_protection.gd`, `player_protection.gd.uid` | `shared_affinity_status`, `native_class_actions`, `player_protection`, `ec01_affinity_cards_party`, `ec01_affinity_cards`, `ct05_oracle`, `ct05_oracle_coop`, `ct05_oracle_party`, `ct01_warden`, `ct01_warden_coop`, `ct02_weaver`, `ct02_weaver_coop`, `ct03_ranger`, `ct03_ranger_coop`, `ct04_reaper`, `ct04_reaper_coop`, `cr03_frost`, `cr03_frost_coop`, `cr02_combat_contracts`, `guarded_expedition`, `four_players_coop`, `status_feedback_coop`, `combat_vitals_baseline`, `combat_balance_preview` |
| player_weapon_actions | `player_weapon_actions.gd`, `player_weapon_actions.gd.uid`, `stage.gd` | `staff_attacks`, `staff_attacks_coop`, `living_bulwark`, `maul_attacks`, `maul_attacks_coop`, `reviewed_weapon_attacks`, `seed_focus_attacks`, `vine_bow_attacks`, `briar_disc_attacks`, `graft_talon_attacks`, `scythe_echo_attacks`, `grave_grasp_attacks`, `bloom_bell_attacks`, `omen_lantern_attacks`, `chorus_lyre_attacks`, `threadbloom`, `threadbloom_coop`, `spear_attacks`, `actor_presentation`, `weapon_attack_queue`, `enemy_framework_player_attacks`, `player_weapon_actions` |
| persistence_cutover | `persistence_root.gd`, `persistence_root.gd.uid`, `assets/content/save_cutover.json`, `tools/save_cutover.py`, `tools/tests/test_save_cutover.py` | `persistence_cutover` |
| encounter_roster | `encounter_roster.gd`, `encounter_roster.gd.uid`, `scout_behavior.gd`, `scout_behavior.gd.uid` | `drowned_live`, `matriarch_live`, `bloom_live`, `orchard_live`, `enemy_framework_suspend`, `botanical_elites`, `botanical_elites_coop`, `botanical_elites_party`, `nightbloom_suspend`, `brambleknot_suspend`, `pollenveil_suspend`, `mouldmass_suspend`, `wickerthorn_suspend`, `mantlefern_suspend`, `rootwrought_suspend`, `coilpod_suspend`, `seamroot_suspend`, `huskwhorl_suspend`, `cinderbole_suspend`, `thornweft_suspend`, `chorusreed_suspend`, `gravegraft_suspend`, `sporemidden_suspend`, `wiltshade_suspend`, `lanternmaw_suspend`, `hookthief_suspend`, `outgoing_hits`, `enemy_framework_live`, `enemy_framework_live_coop`, `nightbloom_live`, `nightbloom_live_coop`, `brambleknot_live`, `brambleknot_live_coop`, `pollenveil_live`, `pollenveil_live_coop`, `mouldmass_live`, `mouldmass_live_coop`, `wickerthorn_live`, `wickerthorn_live_coop`, `mantlefern_live`, `mantlefern_live_coop`, `rootwrought_live`, `rootwrought_live_coop`, `coilpod_live`, `coilpod_live_coop`, `seamroot_live`, `seamroot_live_coop`, `huskwhorl_live`, `huskwhorl_live_coop`, `cinderbole_live`, `cinderbole_live_coop`, `thornweft_live`, `thornweft_live_coop`, `chorusreed_live`, `chorusreed_live_coop`, `gravegraft_live`, `gravegraft_live_coop`, `sporemidden_live`, `sporemidden_live_coop`, `wiltshade_live`, `wiltshade_live_coop`, `lanternmaw_live`, `lanternmaw_live_coop`, `enemy_framework_mixed_party`, `enemy_framework_player_attacks`, `hookthief_live`, `encounter_roster`, `ec01_affinity_cards_party`, `cr05_native_grafts`, `world_snapshot_codec`, `experimental_terrain_coop`, `expedition_forfeiture`, `expedition_forfeiture_coop`, `guarded_expedition`, `guarded_expedition_coop`, `boss_coop`, `boss_lairs`, `boss_phase_fights`, `boss_roster`, `combat_animation`, `enemy_support`, `expedition_pressure`, `expedition_pressure_coop`, `four_players_coop`, `monster_rewards`, `projectile_terrain`, `support_rite_responses`, `regular_enemy_responses`, `regular_enemy_responses_coop`, `thief_escape`, `thief_escape_coop`, `combat_vitals_baseline` |
| expedition_grafts | `expedition_grafts.gd`, `expedition_grafts.gd.uid`, `affinity_grafting_panel.gd`, `affinity_grafting_panel.gd.uid` | `expedition_suspend`, `card_eligibility`, `affinity_scaling`, `world_replication`, `resolved_combat_build`, `player_build_ui`, `garden_feature_ui`, `modern_gameplay_cutover`, `ec01_affinity_cards_party`, `ec01_affinity_cards`, `ct02_weaver`, `ct04_reaper`, `cr05_native_grafts`, `cr05_native_grafts_coop`, `cr05_native_grafts_party`, `world_snapshot_codec`, `inventory_grid`, `menu_coop`, `shrines_hits`, `expedition_participation` |
| departure_settlement | `departure_settlement.gd`, `departure_settlement.gd.uid` | `inventory_custody_coop`, `inventory_custody_party`, `drowned_suspend`, `matriarch_suspend`, `bloom_suspend`, `orchard_suspend`, `expedition_suspend`, `enemy_framework_suspend`, `nightbloom_suspend`, `brambleknot_suspend`, `pollenveil_suspend`, `mouldmass_suspend`, `wickerthorn_suspend`, `mantlefern_suspend`, `rootwrought_suspend`, `coilpod_suspend`, `seamroot_suspend`, `huskwhorl_suspend`, `cinderbole_suspend`, `thornweft_suspend`, `chorusreed_suspend`, `gravegraft_suspend`, `sporemidden_suspend`, `wiltshade_suspend`, `lanternmaw_suspend`, `hookthief_suspend`, `wild_flora_coop`, `wild_flora_party`, `legacy_departure_rejoin`, `legacy_departure_outcomes`, `expedition_results_rejoin`, `experimental_terrain_coop`, `candidate_release_party`, `expedition_forfeiture`, `expedition_forfeiture_coop`, `guarded_expedition`, `guarded_expedition_coop`, `checkpoint_extraction`, `four_players_coop`, `monster_rewards`, `party_ready_coop` |
| player_lifecycle | `player_lifecycle.gd`, `player_lifecycle.gd.uid`, `assets/terrain_m02/experimental/experiment_garden.gd`, `weapon_contact.gd` | `wild_flora_harvest`, `ce02_thorn`, `shared_affinity_party`, `affinity_scaling`, `combat_effects`, `actor_presentation`, `weapon_attack_queue`, `outgoing_hits`, `native_class_actions`, `ct05_oracle`, `cr05_native_grafts`, `world_snapshot_codec`, `cr02_combat_contracts`, `expedition_forfeiture`, `expedition_forfeiture_coop`, `guarded_expedition`, `guarded_expedition_coop`, `loot_revival`, `loot_revival_coop`, `network_movement_coop`, `network_action_identity` |
| player_vitals | `player_vitals.gd`, `player_vitals.gd.uid` | `card_followups`, `affinity_scaling`, `actor_presentation`, `world_replication`, `ec01_affinity_cards`, `cr05_native_grafts`, `world_snapshot_codec`, `cr04a_vital`, `expedition_forfeiture`, `expedition_forfeiture_coop`, `guarded_expedition`, `guarded_expedition_coop`, `loot_revival`, `loot_revival_coop`, `party_hud_gates_coop`, `player_hud`, `combat_vitals_baseline`, `expedition_sustain` |
| player_cooldowns | `player_cooldowns.gd`, `player_cooldowns.gd.uid` | `ce04_spirit`, `ce04_spirit_coop`, `ce04_spirit_party`, `resolved_combat_build`, `native_class_actions`, `ec01_affinity_cards_party`, `ec01_affinity_cards`, `ct05_oracle`, `ct01_warden`, `ct02_weaver`, `ct03_ranger`, `ct04_reaper`, `world_snapshot_codec`, `cr02_combat_contracts`, `experimental_terrain`, `expedition_forfeiture`, `expedition_forfeiture_coop`, `guarded_expedition`, `guarded_expedition_coop`, `ability_aim`, `classes_weapons`, `network_warden_coop`, `player_hud` |
| expedition_wallet | `expedition_wallet.gd`, `expedition_wallet.gd.uid` | `card_eligibility`, `ec01_affinity_cards_party`, `ec01_affinity_cards`, `cr05_native_grafts`, `world_snapshot_codec`, `cr02_mode_coop`, `experimental_terrain`, `expedition_forfeiture`, `expedition_forfeiture_coop`, `guarded_expedition`, `guarded_expedition_coop`, `guarded_garden_actions`, `monster_rewards`, `run_flow` |
| affinity_cards | `affinity_cards.gd`, `affinity_cards.gd.uid`, `affinity_card_ledger.gd`, `affinity_card_ledger.gd.uid`, `affinity_card_catalog.gd`, `affinity_card_catalog.gd.uid`, `card_requirements.gd`, `card_requirements.gd.uid`, `card_eligibility.gd`, `card_eligibility.gd.uid`, `card_active_actions.gd`, `card_active_actions.gd.uid`, `warden_ranger_cards.gd`, `warden_ranger_cards.gd.uid`, `weaver_reaper_oracle_cards.gd`, `weaver_reaper_oracle_cards.gd.uid`, `part_synergy_cards.gd`, `part_synergy_cards.gd.uid`, `tests/support/checkpoint_card_acquisition.gd` | `dev02_lifecycle`, `maul_attacks_coop`, `ce04_void`, `ce04_void_coop`, `ce04_void_party`, `ce04_spirit`, `ce04_spirit_coop`, `ce04_spirit_party`, `ce04_storm`, `ce04_storm_coop`, `ce04_storm_party`, `ce03_vital`, `ce03_vital_coop`, `ce03_vital_party`, `ce03_wood`, `ce03_wood_coop`, `ce03_wood_party`, `ce03_water`, `ce03_water_coop`, `ce03_water_party`, `ce02_fire`, `ce02_fire_coop`, `ce02_fire_party`, `ce02_frost`, `ce02_frost_coop`, `ce02_frost_party`, `ce02_thorn_coop`, `ce02_thorn_party`, `ce02_thorn`, `card_eligibility`, `warden_ranger_weapon_cards`, `weaver_reaper_oracle_weapon_cards`, `part_synergy_cards`, `card_followups`, `affinity_scaling`, `world_replication`, `resolved_combat_build`, `player_build_ui`, `gameplay_ui`, `modern_gameplay_cutover`, `ec01_affinity_cards_party`, `ec01_affinity_cards`, `cr05_native_grafts`, `cr02_mode_coop` |
| oracle_progression | `oracle_connected_tree.gd`, `oracle_connected_tree.gd.uid`, `oracle_combat.gd`, `oracle_combat.gd.uid`, `oracle_omens.gd`, `oracle_omens.gd.uid`, `leader_behavior.gd`, `leader_behavior.gd.uid`, `scout_behavior.gd`, `scout_behavior.gd.uid`, `combat_status.gd`, `combat_status.gd.uid`, `combat_effects.gd` | `bloom_bell_attacks`, `omen_lantern_attacks`, `chorus_lyre_attacks`, `ct05_oracle`, `ct05_oracle_coop`, `ct05_oracle_party` |
| void_affinity | `void_affinity.gd`, `void_affinity.gd.uid` | `ce04_void`, `ce04_void_coop`, `ce04_void_party`, `part_synergy_cards`, `cr04c_void`, `cr04c_void_coop`, `cr04c_mixed_party` |
| spirit_affinity | `spirit_replicas.gd`, `spirit_replicas.gd.uid`, `spirit_affinity.gd`, `spirit_affinity.gd.uid`, `leader_behavior.gd`, `leader_behavior.gd.uid`, `scout_behavior.gd`, `scout_behavior.gd.uid` | `ce04_spirit`, `ce04_spirit_coop`, `ce04_spirit_party`, `ce03_water_coop`, `ce03_water_party`, `part_synergy_cards`, `card_followups`, `cr04c_mixed_party`, `cr04c_spirit`, `cr04c_spirit_coop` |
| storm_affinity | `basic_attack_timing.gd`, `basic_attack_timing.gd.uid`, `storm_affinity.gd`, `storm_affinity.gd.uid` | `ce04_storm`, `ce04_storm_coop`, `ce04_storm_party`, `part_synergy_cards`, `cr04c_mixed_party`, `cr04c_storm`, `cr04c_storm_coop` |
| world_snapshot | `world_snapshot.gd`, `world_snapshot.gd.uid`, `leader_behavior.gd`, `leader_behavior.gd.uid`, `scout_behavior.gd`, `scout_behavior.gd.uid`, `world_replication.gd`, `world_replication_source.gd`, `assets/terrain_m02/experimental/experiment_garden.gd`, `stage.gd` | `drowned_coop`, `drowned_party`, `matriarch_coop`, `matriarch_party`, `bloom_coop`, `bloom_party`, `orchard_coop`, `orchard_party`, `botanical_elites`, `botanical_elites_coop`, `botanical_elites_party`, `wild_flora_coop`, `wild_flora_party`, `staff_attacks`, `staff_attacks_coop`, `living_bulwark`, `maul_attacks`, `maul_attacks_coop`, `reviewed_weapon_attacks`, `seed_focus_attacks`, `vine_bow_attacks`, `briar_disc_attacks`, `threadbloom`, `threadbloom_coop`, `character_customization`, `character_customization_coop`, `ce04_void`, `ce04_void_coop`, `ce04_void_party`, `ce04_spirit`, `ce04_spirit_coop`, `ce04_spirit_party`, `ce04_storm`, `ce04_storm_coop`, `ce04_storm_party`, `ce03_vital`, `ce03_vital_coop`, `ce03_vital_party`, `ce03_wood`, `ce03_wood_coop`, `ce03_wood_party`, `ce03_water`, `ce03_water_coop`, `ce03_water_party`, `ce02_fire`, `ce02_fire_coop`, `ce02_fire_party`, `ce02_frost`, `ce02_frost_coop`, `ce02_frost_party`, `ce02_thorn_coop`, `ce02_thorn_party`, `shared_affinity_party`, `garden_view_ports_coop`, `guest_replication`, `world_replication`, `neural_arena_reconcile_coop`, `enemy_framework_live`, `enemy_framework_live_coop`, `nightbloom_live`, `nightbloom_live_coop`, `brambleknot_live`, `brambleknot_live_coop`, `pollenveil_live`, `pollenveil_live_coop`, `mouldmass_live`, `mouldmass_live_coop`, `wickerthorn_live`, `wickerthorn_live_coop`, `mantlefern_live_coop`, `rootwrought_live_coop`, `coilpod_live_coop`, `seamroot_live_coop`, `huskwhorl_live_coop`, `cinderbole_live_coop`, `thornweft_live_coop`, `chorusreed_live_coop`, `gravegraft_live_coop`, `sporemidden_live_coop`, `wiltshade_live_coop`, `lanternmaw_live_coop`, `enemy_framework_mixed_party`, `hookthief_live`, `encounter_roster`, `ec01_affinity_cards_party`, `ct05_oracle_coop`, `ct05_oracle_party`, `ct01_warden_coop`, `ct02_weaver_coop`, `ct02_weaver_party`, `ct03_ranger_coop`, `ct03_ranger_party`, `ct04_reaper_coop`, `ct04_reaper_party`, `cr05_native_grafts_coop`, `cr05_native_grafts_party`, `cr04c_void_coop`, `cr04c_mixed_party`, `cr04c_spirit_coop`, `cr04c_storm_coop`, `world_snapshot_codec`, `cr04b_wood_coop`, `cr04b_mixed_party`, `cr04b_thorn_coop`, `cr04a_mixed_party`, `cr02_definitions_mismatch`, `experimental_terrain_coop`, `candidate_release_party`, `expedition_forfeiture_coop`, `guarded_expedition_coop`, `diagnostics_coop`, `four_players_coop`, `garden_returns_coop`, `menu_coop`, `network_movement_coop`, `network_presentation`, `status_feedback_coop`, `weapon_actions_coop`, `network_contract`, `network_contract_coop` |
| wood_affinity | `wood_affinity.gd`, `wood_affinity.gd.uid` | `ce03_wood`, `ce03_wood_coop`, `ce03_wood_party`, `part_synergy_cards`, `card_followups`, `shared_affinity_party`, `affinity_scaling`, `mantlefern_live`, `cr04b_wood`, `cr04b_wood_coop`, `cr04b_mixed_party` |
| thorn_affinity | `thorn_affinity.gd`, `thorn_affinity.gd.uid`, `leader_behavior.gd`, `leader_behavior.gd.uid`, `weapon_contact.gd` | `ce02_thorn_coop`, `ce02_thorn_party`, `ce02_thorn`, `part_synergy_cards`, `card_followups`, `shared_affinity_party`, `affinity_scaling`, `shared_affinity_status`, `cr04b_wood`, `cr04b_mixed_party`, `cr04b_thorn`, `cr04b_thorn_coop` |
| vital_affinity | `vital_combat.gd`, `vital_combat.gd.uid` | `ce03_vital`, `ce03_vital_coop`, `ce03_vital_party`, `part_synergy_cards`, `shared_affinity_party`, `affinity_scaling`, `cr04a_vital`, `cr04a_vital_coop`, `cr04a_mixed_party` |
| water_affinity | `water_combat.gd`, `water_combat.gd.uid`, `water_tidal_return.gd`, `water_tidal_return.gd.uid`, `leader_behavior.gd`, `leader_behavior.gd.uid` | `ce03_water`, `ce03_water_coop`, `ce03_water_party`, `part_synergy_cards`, `shared_affinity_party`, `affinity_scaling`, `shared_affinity_status`, `cr04a_vital`, `cr04a_mixed_party`, `cr04a_water`, `cr04a_water_coop` |
| fire_affinity | `affinity_time.gd`, `affinity_time.gd.uid`, `fire_combat.gd`, `fire_combat.gd.uid` | `ce02_fire`, `ce02_fire_coop`, `ce02_fire_party`, `part_synergy_cards`, `card_followups`, `shared_affinity_party`, `affinity_scaling`, `shared_affinity_status`, `cr04a_vital`, `cr04a_mixed_party`, `cr04a_water`, `cr04a_fire`, `cr04a_fire_coop` |
| frost_affinity | `frost_balance.gd`, `frost_balance.gd.uid`, `frost_combat.gd`, `frost_combat.gd.uid`, `ward_responses.gd`, `ward_responses.gd.uid`, `leader_behavior.gd`, `leader_behavior.gd.uid`, `scout_behavior.gd`, `scout_behavior.gd.uid`, `weapon_contact.gd` | `ce02_frost`, `ce02_frost_coop`, `ce02_frost_party`, `part_synergy_cards`, `card_followups`, `shared_affinity_party`, `affinity_scaling`, `shared_affinity_status`, `cr04a_vital`, `cr04a_vital_coop`, `cr04a_mixed_party`, `cr04a_water`, `cr04a_water_coop`, `cr04a_fire_coop`, `cr03_frost`, `cr03_frost_coop`, `cr03_frost_party` |
| combat_affinity_contracts | `affinity_build.gd`, `affinity_build.gd.uid`, `catalyst_adapters.gd`, `catalyst_adapters.gd.uid`, `combat_action_events.gd`, `combat_action_events.gd.uid`, `affinity_status_source.gd`, `affinity_status_source.gd.uid`, `enemy_affinity_effects.gd`, `enemy_affinity_effects.gd.uid`, `combat_ruleset.gd`, `combat_ruleset.gd.uid`, `native_grafts.gd`, `native_grafts.gd.uid`, `leader_behavior.gd`, `leader_behavior.gd.uid`, `scout_behavior.gd`, `scout_behavior.gd.uid`, `enemy_attack_hits.gd`, `enemy_attack_hits.gd.uid`, `weapon_contact.gd` | `living_bulwark`, `grave_grasp_attacks`, `threadbloom`, `ce04_void`, `ce04_void_coop`, `ce04_void_party`, `ce04_spirit`, `ce04_spirit_coop`, `ce04_spirit_party`, `ce04_storm`, `ce04_storm_coop`, `ce04_storm_party`, `ce03_vital`, `ce03_vital_coop`, `ce03_vital_party`, `ce03_wood`, `ce03_wood_coop`, `ce03_wood_party`, `ce03_water`, `ce03_water_coop`, `ce03_water_party`, `ce02_fire`, `ce02_fire_coop`, `ce02_fire_party`, `ce02_frost`, `ce02_frost_coop`, `ce02_frost_party`, `ce02_thorn_coop`, `ce02_thorn_party`, `ce02_thorn`, `card_eligibility`, `warden_ranger_weapon_cards`, `weaver_reaper_oracle_weapon_cards`, `part_synergy_cards`, `card_followups`, `shared_affinity_party`, `affinity_scaling`, `shared_affinity_status`, `weapon_attack_queue`, `outgoing_hits`, `native_class_actions`, `modern_gameplay_cutover`, `ec01_affinity_cards_party`, `ec01_affinity_cards`, `ct05_oracle`, `ct05_oracle_coop`, `ct05_oracle_party`, `ct01_warden`, `ct01_warden_coop`, `ct02_weaver`, `ct02_weaver_coop`, `ct02_weaver_party`, `ct03_ranger`, `ct03_ranger_coop`, `ct03_ranger_party`, `ct04_reaper`, `ct04_reaper_coop`, `ct04_reaper_party`, `cr05_native_grafts`, `cr05_native_grafts_coop`, `cr05_native_grafts_party`, `cr04c_void`, `cr04c_void_coop`, `cr04c_mixed_party`, `cr04c_spirit`, `cr04c_spirit_coop`, `cr04c_storm`, `cr04c_storm_coop`, `cr04b_wood`, `cr04b_wood_coop`, `cr04b_mixed_party`, `cr04b_thorn`, `cr04b_thorn_coop`, `cr04a_vital`, `cr04a_vital_coop`, `cr04a_mixed_party`, `cr04a_water`, `cr04a_water_coop`, `cr04a_fire`, `cr04a_fire_coop`, `cr03_frost`, `cr03_frost_coop`, `cr03_frost_party`, `cr02_combat_contracts`, `cr02_mode_coop`, `cr02_definitions_mismatch` |
| plant_affinities | `plant_affinities.gd`, `plant_affinities.gd.uid` | `card_eligibility`, `shared_affinity_status`, `cr04a_fire`, `cr03_frost`, `cr02_combat_contracts`, `plant_affinities` |
| hex_terrain | `tools/art/wilds_surface_texture.py`, `scout_behavior.gd`, `scout_behavior.gd.uid`, `enemy_attack_hits.gd`, `enemy_attack_hits.gd.uid`, `assets/terrain_m02/wilds_boss_layout.gd`, `assets/terrain_m02/wilds_boss_layout.gd.uid`, `stage.gd`, `assets/terrain_m02/experimental/experiment_garden.gd`, `assets/terrain_m02/garden_offerings.gd`, `assets/terrain_m02/garden_offerings.gd.uid` | `wild_flora_generation`, `staff_attacks`, `staff_attacks_coop`, `living_bulwark`, `maul_attacks`, `seed_focus_attacks`, `vine_bow_attacks`, `briar_disc_attacks`, `graft_talon_attacks`, `scythe_echo_attacks`, `grave_grasp_attacks`, `bloom_bell_attacks`, `omen_lantern_attacks`, `chorus_lyre_attacks`, `threadbloom`, `spear_attacks`, `terrain_actor_collision`, `heart_build_reservation`, `structure_heart_art`, `weapon_attack_queue`, `modern_terrain_cutover`, `ec01_affinity_cards_party`, `ct05_oracle_coop`, `ct05_oracle_party`, `ct03_ranger_coop`, `ct03_ranger_party`, `ct04_reaper_coop`, `ct04_reaper_party`, `cr04b_wood_coop`, `cr04b_mixed_party`, `cr04b_thorn_coop`, `cr04a_vital_coop`, `cr04a_mixed_party`, `cr04a_water_coop`, `cr04a_fire_coop`, `cr03_frost_coop`, `cr03_frost_party`, `cr02_mode_coop`, `experimental_terrain_coop`, `experimental_terrain`, `garden_offerings_preview`, `garden_knowledge_preview`, `garden_construction`, `garden_expansion`, `wilds_combat_preview`, `wilds_route_variation`, `wilds_boundary`, `wilds_play_floor`, `wilds_massing`, `wilds_biomes`, `terrain_continuity`, `terrain_botanical_art`, `terrain_enclosure`, `terrain_features`, `hex_terrain`, `boss_roster`, `projectile_terrain`, `terrain_generation`, `terrain_generation_coop` |
| persistence_operations | `guest_profile_projection.gd`, `guest_profile_projection.gd.uid`, `guarded_title_session.gd`, `guarded_title_session.gd.uid`, `legacy_save_import.gd`, `legacy_save_import.gd.uid`, `persistence_operations.gd`, `persistence_operations.gd.uid`, `persistence_writer_integration.gd`, `persistence_writer_integration.gd.uid`, `assets/terrain_m02/experimental/experiment_garden.gd`, `stage.gd`, `altar_service.gd` | `inventory_custody`, `inventory_custody_coop`, `inventory_custody_party`, `dev02_lifecycle`, `drowned_suspend`, `matriarch_suspend`, `bloom_suspend`, `orchard_suspend`, `expedition_suspend`, `enemy_framework_suspend`, `nightbloom_suspend`, `brambleknot_suspend`, `pollenveil_suspend`, `mouldmass_suspend`, `wickerthorn_suspend`, `mantlefern_suspend`, `rootwrought_suspend`, `coilpod_suspend`, `seamroot_suspend`, `huskwhorl_suspend`, `cinderbole_suspend`, `thornweft_suspend`, `chorusreed_suspend`, `gravegraft_suspend`, `sporemidden_suspend`, `wiltshade_suspend`, `lanternmaw_suspend`, `hookthief_suspend`, `wild_flora_harvest`, `rejoin_card_coop`, `legacy_departure_rejoin`, `legacy_departure_outcomes`, `expedition_results_rejoin`, `character_customization_coop`, `heart_build_reservation`, `garden_living_infrastructure`, `garden_construction_inventory`, `garden_layout_persistence`, `garden_layout_transactions`, `neural_arena_reconcile`, `neural_arena_reconcile_coop`, `garden_feature_ui`, `persistence_cutover`, `experimental_terrain`, `older_save_assignment`, `legacy_import_recovery`, `legacy_mutation_containment`, `candidate_release_solo`, `candidate_release_party`, `production_persistence`, `guest_projection_coop`, `serializer_integrity`, `guarded_lifecycle`, `guarded_lifecycle_coop`, `expedition_forfeiture`, `expedition_forfeiture_coop`, `guarded_expedition`, `guarded_expedition_coop`, `guarded_garden_actions`, `guarded_garden_actions_coop`, `guarded_gameplay_transactions`, `guarded_title_session`, `persistence_destructive_slots`, `persistence_slot_roster`, `persistence_group_one`, `save_recovery_card`, `persistence_restart_recovery`, `persistence_durable_evidence`, `persistence_outcomes`, `persistence_operations`, `heart_awakening`, `network_contract_coop` |
| health_pool_hud | `health_pool.gdshader`, `health_pool.gdshader.uid`, `ui/gameplay/floor_map_chart.gd`, `ui/gameplay/floor_map_chart.gd.uid` | `exploration_ui`, `four_players_coop`, `party_hud_gates`, `player_hud`, `combat_balance_saves`, `combat_balance_preview` |
| persistence_save_access | `persistence_save_inspection.gd`, `persistence_save_inspection.gd.uid` | `inventory_custody`, `older_save_assignment`, `legacy_import_recovery`, `production_persistence`, `serializer_integrity`, `guarded_lifecycle`, `guarded_lifecycle_coop`, `guarded_title_session`, `persistence_destructive_slots`, `save_recovery_card`, `persistence_operations`, `persistence_save_access` |
| persistence_recovery_plan | `persistence_recovery_plan.gd`, `persistence_recovery_plan.gd.uid`, `persistence_save_backup.gd`, `persistence_save_backup.gd.uid`, `persistence_evidence.gd`, `persistence_evidence.gd.uid` | `garden_layout_transactions`, `legacy_import_recovery`, `legacy_mutation_containment`, `production_persistence`, `serializer_integrity`, `guarded_lifecycle`, `guarded_lifecycle_coop`, `expedition_forfeiture`, `expedition_forfeiture_coop`, `guarded_expedition`, `guarded_expedition_coop`, `guarded_garden_actions`, `guarded_gameplay_transactions`, `guarded_title_session`, `persistence_destructive_slots`, `persistence_slot_roster`, `persistence_group_one`, `save_recovery_card`, `persistence_restart_recovery`, `persistence_durable_evidence`, `persistence_outcomes`, `persistence_operations`, `persistence_save_access`, `persistence_recovery_plan` |
| persistence_authorization | `legacy_persistence.gd`, `legacy_persistence.gd.uid`, `persistence_authorization.gd`, `persistence_authorization.gd.uid`, `persistence_save_layout.gd`, `persistence_save_layout.gd.uid`, `assets/native/persistence_lock/persistence_lock.gdextension`, `assets/native/persistence_lock/persistence_lock.gdextension.uid`, `assets/native/persistence_lock/b0_native_lock.dll` | `garden_layout_transactions`, `legacy_import_recovery`, `legacy_mutation_containment`, `candidate_release_solo`, `candidate_release_party`, `production_persistence`, `serializer_integrity`, `guarded_lifecycle`, `guarded_lifecycle_coop`, `expedition_forfeiture`, `expedition_forfeiture_coop`, `guarded_expedition`, `guarded_expedition_coop`, `guarded_garden_actions`, `guarded_gameplay_transactions`, `guarded_title_session`, `persistence_destructive_slots`, `persistence_slot_roster`, `persistence_group_one`, `save_recovery_card`, `persistence_restart_recovery`, `persistence_durable_evidence`, `persistence_outcomes`, `persistence_operations`, `persistence_save_access`, `persistence_recovery_plan`, `persistence_authorization` |
| foundation | `save_batch.gd`, `game_transaction.gd`, `progress.gd`, `character_profile.gd`, `content_ids.gd`, `network_compatibility.gd`, `network_settings.gd`, `content_validator.gd`, `project.godot`, `world.tscn`, `main_menu.tscn`, `export_presets.cfg`, `save_slots.gd` | `All registered suites (implicit shared contract)` |
| seeds | `seed_catalog.gd`, `ancient_seed.gd`, `ancient_seed.gd.uid`, `altar_recipes.gd`, `altar_service.gd`, `planting_panel.gd`, `garden_altar_panel.gd`, `altar_input_slot.gd` | `inventory_custody`, `inventory_custody_coop`, `inventory_custody_party`, `wild_flora_coop`, `wild_flora_party`, `wild_flora_generation`, `wild_flora_harvest`, `plant_growth_models`, `garden_cultivation`, `garden_view_ports_coop`, `progression_ui`, `garden_feature_ui`, `plant_affinities`, `guarded_garden_actions`, `boss_coop`, `boss_roster`, `classes_weapons`, `crafting_availability_coop`, `cultivation_growth`, `foundations`, `garden_altar`, `garden_cleanup`, `garden_cleanup_coop`, `garden_crop_care`, `garden_crop_care_coop`, `garden_returns`, `garden_returns_coop`, `garden_spring`, `garden_spring_coop`, `gardening`, `gate_garden_services`, `heart_progression`, `inventory_grid`, `inventory_party`, `network_research_coop`, `seed_coop`, `seed_inventory`, `seed_progression`, `seed_template`, `species_depth`, `heart_foundation`, `tree_portraits`, `developer_garden` |
| plant_growth_models | `plant_growth_models.gd`, `plant_growth_models.gd.uid`, `assets/garden/plant_growth.glb`, `assets/garden/plant_growth.glb.import`, `tools/art/plant_growth/build.py`, `tools/art/plant_growth/botany.py`, `tools/art/plant_growth/species.py`, `tools/render_seed_portraits.gd`, `tools/render_seed_portraits.gd.uid` | `wild_flora_coop`, `plant_growth_models`, `garden_living_infrastructure`, `lanternmaw_live`, `garden_crop_care_coop`, `seed_progression`, `seed_template`, `species_depth` |
| items | `item_catalog.gd`, `inventory_model.gd`, `inventory_panel.gd`, `inventory_slot.gd`, `inventory_drop_surface.gd`, `altar_service.gd` | `inventory_custody`, `inventory_custody_coop`, `inventory_custody_party`, `expedition_suspend`, `wild_flora_coop`, `wild_flora_party`, `wild_flora_harvest`, `expedition_statistics`, `garden_cultivation`, `actor_presentation`, `garden_view_ports_coop`, `garden_view_ports`, `world_replication`, `sporemidden_live`, `sporemidden_live_coop`, `player_build_ui`, `garden_feature_ui`, `ec01_affinity_cards`, `cr05_native_grafts`, `cr05_native_grafts_coop`, `cr05_native_grafts_party`, `plant_affinities`, `candidate_release_solo`, `guarded_garden_actions`, `checkpoint_extraction`, `classes_weapons`, `crafting_availability_coop`, `cultivation_growth`, `diagnostics`, `enemy_depth`, `foundations`, `four_players_coop`, `garden_altar`, `garden_cleanup`, `garden_cleanup_coop`, `garden_cultivation_structures`, `garden_crop_care`, `garden_crop_care_coop`, `garden_interactions`, `garden_returns`, `garden_returns_coop`, `garden_spring`, `garden_spring_coop`, `gate_crafting_rules`, `inventory_grid`, `inventory_party`, `loot_revival`, `loot_revival_coop`, `monster_rewards`, `party_ready_coop`, `player_hud`, `seed_coop`, `seed_inventory`, `seed_template`, `species_depth`, `developer_garden` |
| inventory_custody | `inventory_custody.gd`, `inventory_custody.gd.uid`, `inventory_custody_world.gd`, `inventory_custody_world.gd.uid`, `altar_service.gd` | `inventory_custody`, `inventory_custody_coop`, `inventory_custody_party`, `dev02_lifecycle`, `garden_view_ports`, `garden_feature_ui`, `older_save_assignment`, `candidate_release_party`, `guest_projection_coop`, `serializer_integrity`, `guarded_lifecycle`, `expedition_forfeiture`, `guarded_expedition`, `guarded_garden_actions`, `persistence_destructive_slots`, `foundations`, `garden_returns`, `garden_returns_coop`, `gardening`, `gate_garden_services`, `inventory_grid` |
| weapons | `weapon_parts.gd`, `weapon_system.gd`, `weapon_frames.gd`, `loadout_materials.gd`, `loadout_panel.gd`, `weapon_contact.gd` | `staff_attacks`, `staff_attacks_coop`, `living_bulwark`, `maul_attacks`, `maul_attacks_coop`, `reviewed_weapon_attacks`, `seed_focus_attacks`, `vine_bow_attacks`, `briar_disc_attacks`, `graft_talon_attacks`, `scythe_echo_attacks`, `grave_grasp_attacks`, `bloom_bell_attacks`, `omen_lantern_attacks`, `chorus_lyre_attacks`, `threadbloom`, `threadbloom_coop`, `spear_attacks`, `weapon_presentation`, `ce04_void`, `ce04_void_coop`, `ce04_void_party`, `ce04_spirit`, `ce04_spirit_coop`, `ce04_spirit_party`, `ce04_storm`, `ce04_storm_coop`, `ce04_storm_party`, `warden_ranger_weapon_cards`, `weaver_reaper_oracle_weapon_cards`, `shared_affinity_status`, `resolved_combat_build`, `weapon_attack_queue`, `outgoing_hits`, `player_build_ui`, `player_weapon_actions`, `ec01_affinity_cards`, `cr05_native_grafts`, `cr05_native_grafts_coop`, `cr05_native_grafts_party`, `cr04b_wood`, `cr04b_thorn`, `cr04a_vital`, `cr04a_vital_coop`, `cr04a_mixed_party`, `cr04a_water`, `cr04a_water_coop`, `cr04a_fire`, `cr04a_fire_coop`, `cr03_frost`, `cr03_frost_coop`, `cr03_frost_party`, `cr02_combat_contracts`, `cr02_mode_coop`, `plant_affinities`, `guarded_garden_actions`, `guarded_garden_actions_coop`, `boss_roster`, `character_locomotion`, `character_overhaul`, `character_rig`, `classes_weapons`, `combat_animation`, `crafting_availability_coop`, `enemy_depth`, `foundations`, `four_players_coop`, `garden_altar`, `garden_interactions`, `garden_spring`, `garden_spring_coop`, `gate_crafting_rules`, `gate_garden_services`, `inventory_grid`, `inventory_party`, `menu_coop`, `mouse_combat`, `mouse_combat_coop`, `network_presentation`, `network_warden_coop`, `party_ready`, `party_ready_coop`, `run_flow`, `seed_coop`, `seed_template`, `shrines_hits`, `species_depth`, `status_feedback`, `weapon_actions`, `weapon_actions_coop`, `developer_garden` |
| classes | `class_experience.gd`, `class_experience.gd.uid`, `class_catalog.gd`, `skill_catalog.gd`, `combat_traits.gd`, `enemy_attack_hits.gd`, `enemy_attack_hits.gd.uid`, `native_class_actions.gd`, `class_caster.gd`, `weapon_contact.gd` | `wild_flora_coop`, `ce04_spirit`, `ce04_spirit_coop`, `ce04_spirit_party`, `card_eligibility`, `shared_affinity_status`, `combat_effects`, `world_replication`, `resolved_combat_build`, `weapon_attack_queue`, `outgoing_hits`, `native_class_actions`, `progression_ui`, `player_build_ui`, `modern_gameplay_cutover`, `ec01_affinity_cards_party`, `ec01_affinity_cards`, `ct05_oracle`, `ct05_oracle_coop`, `ct05_oracle_party`, `ct01_warden`, `ct01_warden_coop`, `ct02_weaver`, `ct02_weaver_coop`, `ct02_weaver_party`, `ct03_ranger`, `ct03_ranger_coop`, `ct03_ranger_party`, `ct04_reaper`, `ct04_reaper_coop`, `ct04_reaper_party`, `cr05_native_grafts`, `cr05_native_grafts_coop`, `cr05_native_grafts_party`, `cr04b_wood`, `cr04b_thorn`, `cr04a_vital`, `cr04a_water`, `cr04a_fire`, `cr03_frost`, `cr02_combat_contracts`, `guarded_garden_actions`, `guarded_garden_actions_coop`, `classes_weapons`, `combat_readability`, `enemy_depth`, `foundations`, `four_players_coop`, `inventory_party`, `monster_rewards`, `mouse_combat`, `projectile_terrain`, `mouse_combat_coop`, `network_warden_coop`, `player_hud`, `run_flow`, `seed_template`, `species_depth`, `status_feedback`, `status_feedback_coop`, `weapon_actions` |
| combat | `mouse_combat.gd`, `attack_geometry.gd`, `weapon_motion.gd`, `enemy_hurtbox.gd`, `enemy_hurtbox.gd.uid`, `weapon_contact.gd`, `weapon_contact.gd.uid`, `combat_status.gd`, `combat_status.gd.uid`, `enemy_attack_hits.gd`, `enemy_attack_hits.gd.uid`, `combat_clock.gd`, `combat_clock.gd.uid`, `outgoing_hits.gd`, `outgoing_hit_context.gd` | `drowned_live`, `matriarch_live`, `bloom_live`, `orchard_arena`, `orchard_live`, `coilpod_suspend`, `expedition_statistics`, `staff_attacks`, `staff_attacks_coop`, `living_bulwark`, `maul_attacks`, `maul_attacks_coop`, `reviewed_weapon_attacks`, `seed_focus_attacks`, `vine_bow_attacks`, `briar_disc_attacks`, `graft_talon_attacks`, `scythe_echo_attacks`, `grave_grasp_attacks`, `bloom_bell_attacks`, `omen_lantern_attacks`, `chorus_lyre_attacks`, `threadbloom`, `threadbloom_coop`, `spear_attacks`, `ce04_void`, `ce04_void_coop`, `ce04_void_party`, `ce04_spirit`, `ce04_spirit_coop`, `ce04_spirit_party`, `ce04_storm`, `ce04_storm_coop`, `ce04_storm_party`, `ce03_vital`, `ce03_vital_coop`, `ce03_vital_party`, `ce03_wood`, `ce03_wood_coop`, `ce03_wood_party`, `ce03_water`, `ce03_water_coop`, `ce03_water_party`, `ce02_fire`, `ce02_fire_coop`, `ce02_fire_party`, `ce02_frost`, `ce02_frost_coop`, `ce02_frost_party`, `ce02_thorn`, `part_synergy_cards`, `shared_affinity_status`, `weapon_attack_queue`, `outgoing_hits`, `coilpod_live`, `coilpod_live_coop`, `gravegraft_live`, `enemy_framework_player_attacks`, `native_class_actions`, `player_hit_conditions`, `player_protection`, `player_weapon_actions`, `encounter_roster`, `ec01_affinity_cards_party`, `ec01_affinity_cards`, `ct05_oracle`, `ct05_oracle_coop`, `ct05_oracle_party`, `ct01_warden`, `ct01_warden_coop`, `ct02_weaver`, `ct02_weaver_coop`, `ct02_weaver_party`, `ct03_ranger`, `ct03_ranger_coop`, `ct03_ranger_party`, `ct04_reaper`, `ct04_reaper_coop`, `ct04_reaper_party`, `cr05_native_grafts`, `cr04c_void`, `cr04c_spirit`, `cr04c_storm`, `cr04b_wood`, `cr04b_thorn`, `cr04a_vital`, `cr04a_water`, `candidate_release_solo`, `expedition_forfeiture`, `expedition_forfeiture_coop`, `guarded_expedition`, `guarded_expedition_coop`, `boss_coop`, `boss_lairs`, `boss_phase_fights`, `boss_roster`, `classes_weapons`, `combat_animation`, `combat_balance`, `combat_readability`, `combat_readability_coop`, `diagnostics`, `diagnostics_coop`, `enemy_depth`, `enemy_support`, `four_players_coop`, `gate_elites`, `gate_elites_coop`, `health_points`, `menu_coop`, `monster_behaviors`, `mouse_combat`, `projectile_terrain`, `mouse_combat_coop`, `network_presentation`, `network_warden_coop`, `player_hud`, `shrines_hits`, `status_feedback`, `status_feedback_coop`, `supplied_network_smoke`, `support_deaths`, `support_rite_responses`, `support_rite_responses_coop`, `terrain_generation_coop`, `weapon_actions`, `weapon_actions_coop`, `regular_enemy_responses`, `regular_enemy_responses_coop`, `thief_escape`, `thief_escape_coop` |
| enemies | `enemy_catalog.gd`, `enemy_behaviors.gd`, `boss_encounters.gd`, `combat_director.gd`, `wilds_learning.gd`, `game_balance.gd`, `elite_enemy.gd`, `elite_enemy.gd.uid`, `leader_behavior.gd`, `leader_behavior.gd.uid`, `scout_behavior.gd`, `scout_behavior.gd.uid`, `enemy_formation.gd`, `enemy_formation.gd.uid` | `wilds_bestiary`, `outgoing_hits`, `enemy_framework_live`, `enemy_framework_live_coop`, `nightbloom_live`, `nightbloom_live_coop`, `brambleknot_live`, `brambleknot_live_coop`, `pollenveil_live`, `pollenveil_live_coop`, `mouldmass_live`, `mouldmass_live_coop`, `wickerthorn_live`, `wickerthorn_live_coop`, `mantlefern_live`, `mantlefern_live_coop`, `rootwrought_live`, `rootwrought_live_coop`, `coilpod_live`, `coilpod_live_coop`, `seamroot_live`, `seamroot_live_coop`, `huskwhorl_live`, `huskwhorl_live_coop`, `cinderbole_live`, `cinderbole_live_coop`, `thornweft_live`, `thornweft_live_coop`, `chorusreed_live`, `chorusreed_live_coop`, `gravegraft_live`, `gravegraft_live_coop`, `sporemidden_live`, `sporemidden_live_coop`, `wiltshade_live`, `wiltshade_live_coop`, `lanternmaw_live`, `lanternmaw_live_coop`, `enemy_framework_mixed_party`, `enemy_framework_player_attacks`, `enemy_framework_definition_contract`, `hookthief_live`, `encounter_roster`, `cr05_native_grafts`, `boss_coop`, `boss_lairs`, `boss_phase_fights`, `boss_roster`, `combat_animation`, `combat_balance`, `combat_readability`, `combat_readability_coop`, `enemy_depth`, `enemy_roster`, `enemy_support`, `expedition_pressure`, `expedition_pressure_coop`, `gate_elites`, `gate_elites_coop`, `inventory_grid`, `monster_behaviors`, `monster_rewards`, `shrines_hits`, `status_feedback`, `support_deaths`, `terrain_generation`, `enemy_balance_preview` |
| terrain | `battlefield.gd`, `encounter_config.gd`, `exploration.gd`, `tests/support/terrain_case.gd`, `assets/terrain_m02/experimental/experiment_garden.gd`, `stage.gd` | `drowned_basin`, `drowned_live`, `matriarch_model`, `matriarch_live`, `bloom_live`, `orchard_arena`, `orchard_live`, `wild_flora_generation`, `world_presentation`, `enemy_framework_live`, `enemy_framework_live_coop`, `nightbloom_live`, `nightbloom_live_coop`, `brambleknot_live`, `brambleknot_live_coop`, `pollenveil_live`, `pollenveil_live_coop`, `mouldmass_live`, `mouldmass_live_coop`, `wickerthorn_live`, `wickerthorn_live_coop`, `mantlefern_live`, `rootwrought_live`, `coilpod_live`, `seamroot_live`, `huskwhorl_live`, `cinderbole_live`, `thornweft_live`, `chorusreed_live`, `gravegraft_live`, `sporemidden_live`, `wiltshade_live`, `lanternmaw_live`, `enemy_framework_mixed_party`, `enemy_framework_player_attacks`, `hookthief_live`, `modern_terrain_cutover`, `ct03_ranger`, `ct04_reaper`, `experimental_terrain_coop`, `experimental_terrain`, `boss_coop`, `boss_lairs`, `boss_phase_fights`, `boss_roster`, `expedition_pressure`, `exploration_maps`, `exploration_ui`, `garden_presentation`, `gate_elites`, `loot_revival`, `loot_revival_coop`, `menu_controls`, `mouse_combat`, `projectile_terrain`, `mouse_combat_coop`, `natural_world`, `network_movement_coop`, `network_presentation`, `path_junctions`, `shrines_hits`, `support_rite_responses`, `terrain_generation`, `terrain_generation_coop`, `weapon_actions`, `wilds_skill_tactics`, `regular_enemy_responses`, `thief_escape`, `thief_escape_coop` |
| garden | `heart_visuals.gd`, `tests/support/garden_case.gd`, `assets/terrain_m02/experimental/experiment_garden.gd`, `stage.gd`, `altar_service.gd` | `inventory_custody`, `inventory_custody_coop`, `inventory_custody_party`, `heart_build_reservation`, `garden_living_infrastructure`, `garden_construction_inventory`, `garden_layout_persistence`, `garden_layout_transactions`, `garden_view_ports_coop`, `world_guidance`, `modern_terrain_cutover`, `cr04a_vital_coop`, `cr04a_water_coop`, `cr04a_fire_coop`, `cr03_frost_coop`, `cr02_mode_coop`, `experimental_terrain_coop`, `candidate_release_solo`, `candidate_release_party`, `guest_projection_coop`, `garden_cleanup`, `garden_cleanup_coop`, `garden_interactions`, `garden_presentation`, `gardening`, `gate_garden_services`, `heart_progression`, `network_research_coop`, `seed_inventory`, `heart_foundation` |
| knowledge | `heart_catalog.gd`, `heart_progress.gd`, `assets/terrain_m02/experimental/experiment_garden.gd`, `stage.gd` | `wild_flora_coop`, `wild_flora_party`, `legacy_departure_outcomes`, `garden_living_infrastructure`, `garden_construction_inventory`, `garden_layout_persistence`, `garden_view_ports_coop`, `progression_ui`, `guarded_expedition_coop`, `guarded_garden_actions`, `guarded_gameplay_transactions`, `checkpoint_extraction`, `cultivation_growth`, `foundations`, `four_players_coop`, `garden_altar`, `garden_cleanup`, `garden_cleanup_coop`, `garden_cultivation_structures`, `garden_cultivation_structures_coop`, `garden_growth`, `garden_growth_coop`, `garden_spring`, `garden_spring_coop`, `gardening`, `gate_garden_services`, `heart_awakening`, `heart_awakening_coop`, `heart_growth_visual`, `heart_progression`, `network_research_coop`, `party_ready_coop`, `seed_coop`, `seed_progression`, `seed_template`, `species_depth`, `heart_foundation`, `tree_portraits`, `developer_garden` |
| progression | `progression_panel.gd`, `progression_tree.gd` | `garden_cleanup`, `garden_cleanup_coop`, `heart_progression`, `seed_progression`, `tree_portraits` |
| expeditions | `party_travel.gd`, `campaign.gd`, `expedition_transitions.gd`, `expedition_transitions.gd.uid` | `inventory_custody_coop`, `inventory_custody_party`, `wild_flora_coop`, `wild_flora_party`, `wild_flora_harvest`, `modern_gameplay_cutover`, `ec01_affinity_cards_party`, `ec01_affinity_cards`, `experimental_terrain_coop`, `candidate_release_solo`, `candidate_release_party`, `guest_projection_coop`, `expedition_forfeiture`, `expedition_forfeiture_coop`, `guarded_expedition`, `guarded_expedition_coop`, `guarded_garden_actions`, `boss_coop`, `boss_roster`, `checkpoint_extraction`, `combat_balance`, `crafting_availability_coop`, `diagnostics_coop`, `enemy_depth`, `expedition_pressure`, `expedition_pressure_coop`, `expedition_track`, `expedition_track_coop`, `foundations`, `four_players_coop`, `garden_cleanup`, `garden_cleanup_coop`, `garden_growth`, `garden_growth_coop`, `garden_returns`, `garden_returns_coop`, `gate_crafting_rules`, `heart_awakening`, `heart_progression`, `loot_revival`, `loot_revival_coop`, `party_hud_gates`, `party_hud_gates_coop`, `party_ready`, `party_ready_coop`, `run_flow`, `shrines_hits`, `species_depth`, `supplied_network_smoke`, `terrain_generation`, `terrain_generation_coop`, `regular_enemy_responses`, `thief_escape`, `thief_escape_coop`, `soundscape`, `event_audio`, `expedition_participation` |
| loot | `monster_rewards.gd`, `stage.gd` | `drowned_live`, `drowned_coop`, `drowned_party`, `drowned_suspend`, `matriarch_live`, `matriarch_coop`, `matriarch_party`, `matriarch_suspend`, `bloom_live`, `bloom_coop`, `bloom_party`, `bloom_suspend`, `orchard_live`, `orchard_coop`, `orchard_party`, `orchard_suspend`, `expedition_suspend`, `gravegraft_suspend`, `hookthief_suspend`, `legacy_departure_outcomes`, `expedition_statistics`, `outgoing_hits`, `rootwrought_live`, `coilpod_live`, `seamroot_live`, `huskwhorl_live`, `cinderbole_live`, `thornweft_live`, `chorusreed_live`, `gravegraft_live`, `gravegraft_live_coop`, `sporemidden_live`, `sporemidden_live_coop`, `wiltshade_live`, `lanternmaw_live`, `enemy_framework_player_attacks`, `hookthief_live`, `cr05_native_grafts`, `cr05_native_grafts_coop`, `cr05_native_grafts_party`, `cr03_frost_coop`, `cr03_frost_party`, `experimental_terrain_coop`, `experimental_terrain`, `candidate_release_party`, `expedition_forfeiture`, `expedition_forfeiture_coop`, `guarded_expedition`, `guarded_expedition_coop`, `guarded_garden_actions`, `guarded_gameplay_transactions`, `boss_coop`, `boss_phase_fights`, `boss_roster`, `checkpoint_extraction`, `combat_balance`, `enemy_depth`, `enemy_roster`, `enemy_support`, `expedition_pressure`, `four_players_coop`, `gate_elites`, `inventory_grid`, `loot_revival`, `loot_revival_coop`, `monster_rewards`, `seed_inventory`, `seed_template`, `support_deaths` |
| life | `expedition_life.gd`, `combat_status.gd`, `combat_status.gd.uid`, `weapon_contact.gd` | `boss_health_hud`, `expedition_statistics`, `actor_presentation`, `world_guidance`, `guest_replication`, `world_replication`, `resolved_combat_build`, `native_class_actions`, `player_hit_conditions`, `ec01_affinity_cards`, `ct05_oracle`, `ct05_oracle_coop`, `ct05_oracle_party`, `ct01_warden`, `ct01_warden_coop`, `ct02_weaver`, `ct02_weaver_coop`, `ct02_weaver_party`, `ct03_ranger`, `ct03_ranger_coop`, `ct03_ranger_party`, `ct04_reaper`, `ct04_reaper_coop`, `ct04_reaper_party`, `cr05_native_grafts`, `cr04b_wood`, `cr04b_wood_coop`, `cr04b_mixed_party`, `expedition_forfeiture`, `expedition_forfeiture_coop`, `guarded_expedition`, `guarded_expedition_coop`, `checkpoint_extraction`, `combat_balance`, `combat_readability`, `combat_readability_coop`, `diagnostics_coop`, `expedition_pressure`, `expedition_pressure_coop`, `four_players_coop`, `health_points`, `loot_revival`, `loot_revival_coop`, `mouse_combat`, `mouse_combat_coop`, `network_movement_coop`, `network_presentation`, `network_warden_coop`, `party_hud_gates`, `party_hud_gates_coop`, `party_ready`, `party_ready_coop`, `player_hud`, `run_flow`, `status_feedback`, `status_feedback_coop`, `supplied_network_smoke`, `expedition_sustain` |
| characters | `character_slots.gd`, `character_creator.gd`, `character_appearance.gd`, `traveller_avatar.gd`, `assets/characters/field_skill_poses_male.res`, `assets/characters/field_skill_poses_female.res` | `inventory_custody`, `inventory_custody_coop`, `inventory_custody_party`, `rejoin_card_coop`, `weapon_presentation`, `wilds_bestiary`, `character_customization`, `character_customization_coop`, `garden_view_ports_coop`, `older_save_assignment`, `legacy_import_recovery`, `legacy_mutation_containment`, `candidate_release_solo`, `candidate_release_party`, `production_persistence`, `guest_projection_coop`, `serializer_integrity`, `guarded_lifecycle`, `guarded_lifecycle_coop`, `expedition_forfeiture`, `expedition_forfeiture_coop`, `guarded_expedition`, `guarded_expedition_coop`, `guarded_garden_actions`, `guarded_garden_actions_coop`, `guarded_gameplay_transactions`, `guarded_title_session`, `persistence_destructive_slots`, `persistence_slot_roster`, `character_locomotion`, `character_overhaul`, `character_rig`, `character_roster`, `delete_saves`, `direct_ip_coop`, `four_players_coop`, `garden_crop_care`, `garden_crop_care_coop`, `garden_presentation`, `menu_controls`, `menu_coop`, `network_presentation`, `network_research_coop`, `network_settings`, `party_hud_gates`, `start_menu`, `supplied_network_smoke`, `weapon_actions`, `weapon_actions_coop`, `combat_balance_saves` |
| menus | `network_panel.gd` | `inventory_custody`, `rejoin_card_coop`, `older_save_assignment`, `legacy_import_recovery`, `legacy_mutation_containment`, `candidate_release_solo`, `candidate_release_party`, `production_persistence`, `guarded_lifecycle`, `guarded_lifecycle_coop`, `guarded_title_session`, `persistence_destructive_slots`, `persistence_slot_roster`, `character_rig`, `character_roster`, `delete_saves`, `direct_ip_coop`, `four_players_coop`, `gate_garden_services`, `menu_controls`, `menu_coop`, `network_settings`, `start_menu`, `developer_garden`, `combat_balance_saves` |
| settings | `visual_preferences.gd`, `visual_preferences.gd.uid`, `preference_file.gd`, `preference_file.gd.uid`, `app_settings.gd`, `settings_panel.gd`, `stage.gd` | `inventory_custody`, `ce02_fire`, `gameplay_ui`, `serializer_integrity`, `guarded_lifecycle`, `guarded_lifecycle_coop`, `diagnostics`, `exploration_ui`, `garden_crop_care_coop`, `garden_growth`, `garden_growth_coop`, `heart_awakening`, `menu_controls`, `mouse_combat`, `mouse_combat_coop`, `network_warden_coop`, `player_hud`, `start_menu`, `soundscape` |
| presentation | `traveller_avatar.gd`, `root_ui.gd`, `stage.gd`, `combat_effects.gd`, `contact_particles.gd`, `contact_particles.gd.uid`, `affinity_glyphs.gd`, `affinity_glyphs.gd.uid`, `astral_visuals.gd`, `astral_visuals.gd.uid`, `build_payoff_visuals.gd`, `build_payoff_visuals.gd.uid`, `assets/shaders/build_payoff.gdshader`, `assets/shaders/build_payoff.gdshader.uid`, `class_release_visuals.gd`, `class_release_visuals.gd.uid`, `assets/shaders/class_release.gdshader`, `assets/shaders/class_release.gdshader.uid`, `assets/shaders/astral_currents.gdshader`, `assets/shaders/astral_currents.gdshader.uid`, `assets/shaders/spectral_skin.gdshader`, `assets/shaders/spectral_skin.gdshader.uid`, `shelter_visuals.gd`, `shelter_visuals.gd.uid`, `assets/shaders/shelter_affinities.gdshader`, `assets/shaders/shelter_affinities.gdshader.uid`, `assets/shaders/affinity_growth.gdshader`, `assets/shaders/affinity_growth.gdshader.uid`, `assets/shaders/affinity_masks.svg`, `assets/shaders/affinity_masks.svg.import`, `graft_talon_visuals.gd`, `graft_talon_visuals.gd.uid`, `assets/shaders/talon_claw.gdshader`, `assets/shaders/talon_claw.gdshader.uid`, `assets/shaders/talon_sweep.gdshader`, `assets/shaders/talon_sweep.gdshader.uid`, `briar_disc_visuals.gd`, `briar_disc_visuals.gd.uid`, `weapon_area_visuals.gd`, `weapon_area_visuals.gd.uid`, `threadbloom_visuals.gd`, `threadbloom_visuals.gd.uid`, `living_bulwark_visuals.gd`, `living_bulwark_visuals.gd.uid`, `assets/shaders/bulwark_roots.gdshader`, `assets/shaders/bulwark_roots.gdshader.uid`, `weapon_delivery_visuals.gd`, `weapon_delivery_visuals.gd.uid`, `weapon_motion_trail.gd`, `weapon_motion_trail.gd.uid`, `assets/shaders/weapon_edge.gdshader`, `assets/shaders/weapon_edge.gdshader.uid`, `assets/shaders/contact_fragments.gdshader`, `assets/shaders/contact_fragments.gdshader.uid`, `enemy_death_effects.gd`, `boss_lair_visuals.gd`, `weapon_visuals.gd`, `game_metrics.gd`, `network_movement.gd`, `network_movement.gd.uid`, `combat_feedback.gd`, `combat_feedback.gd.uid`, `assets/characters/weapon_actions.json`, `status_feedback.gd`, `status_feedback.gd.uid` | `drowned_basin`, `matriarch_model`, `bloom_model`, `orchard_model`, `orchard_arena`, `botanical_elites`, `botanical_elites_coop`, `botanical_elites_party`, `staff_attacks`, `staff_attacks_coop`, `living_bulwark`, `maul_attacks`, `maul_attacks_coop`, `reviewed_weapon_attacks`, `seed_focus_attacks`, `vine_bow_attacks`, `briar_disc_attacks`, `graft_talon_attacks`, `scythe_echo_attacks`, `grave_grasp_attacks`, `bloom_bell_attacks`, `omen_lantern_attacks`, `chorus_lyre_attacks`, `threadbloom`, `threadbloom_coop`, `spear_attacks`, `weapon_presentation`, `actor_presentation`, `world_presentation`, `world_guidance`, `guest_replication`, `world_replication`, `nightbloom_presentation`, `brambleknot_presentation`, `thornweft_presentation`, `look_lab`, `pollenveil_live`, `mouldmass_live`, `wickerthorn_presentation`, `wickerthorn_live`, `huskwhorl_presentation`, `cinderbole_presentation`, `garden_cinematic_view`, `gameplay_ui`, `world_snapshot_codec`, `boss_lairs`, `boss_phase_fights`, `character_locomotion`, `character_overhaul`, `character_rig`, `combat_animation`, `combat_readability`, `combat_readability_coop`, `enemy_roster`, `enemy_support`, `expedition_pressure`, `expedition_pressure_coop`, `expedition_track`, `expedition_track_coop`, `exploration_ui`, `garden_presentation`, `gate_elites`, `gate_elites_coop`, `health_points`, `inventory_party`, `loot_revival`, `natural_world`, `network_movement_coop`, `network_presentation`, `party_hud_gates`, `party_hud_gates_coop`, `player_hud`, `status_feedback`, `status_feedback_coop`, `supplied_network_smoke`, `support_deaths`, `support_rite_responses_coop`, `terrain_generation`, `terrain_generation_coop`, `tree_portraits`, `weapon_actions`, `weapon_actions_coop`, `wilds_skill_tactics_coop`, `regular_enemy_responses_coop`, `thief_escape_coop` |
| diagnostics | `diagnostic_journal.gd`, `diagnostic_watch.gd`, `diagnostics_boot.gd`, `playtest_storage.gd`, `diagnostics_panel.gd` | `serializer_integrity`, `guarded_lifecycle`, `guarded_lifecycle_coop`, `diagnostics`, `diagnostics_coop`, `four_players_coop`, `network_movement_coop` |
| party_ui | `party_hud.gd`, `party_hud.gd.uid`, `ui/gameplay/extraction_vote_card.gd`, `ui/gameplay/extraction_vote_card.gd.uid`, `ui/gameplay/ready_roster.gd`, `ui/gameplay/ready_roster.gd.uid` | `inventory_custody_coop`, `inventory_custody_party`, `world_guidance`, `guest_replication`, `gameplay_ui`, `four_players_coop`, `loot_revival_coop`, `network_presentation`, `party_hud_gates`, `party_hud_gates_coop`, `disconnected_party_coop`, `party_ready_coop`, `player_hud` |
| gate_access | `gate_interaction.gd`, `gate_interaction.gd.uid` | `checkpoint_extraction`, `crafting_availability_coop`, `four_players_coop`, `gate_crafting_rules`, `gate_garden_services`, `heart_awakening`, `heart_awakening_coop`, `party_hud_gates`, `party_hud_gates_coop`, `party_ready`, `party_ready_coop`, `run_flow`, `shrines_hits` |
| garden_interactions | `garden_interaction_catalog.gd`, `garden_interaction_catalog.gd.uid`, `garden_interaction_view.gd`, `garden_interaction_view.gd.uid`, `garden_commands_world.gd`, `garden_commands_world.gd.uid` | `garden_commands`, `garden_view_ports_coop`, `garden_view_ports`, `garden_cleanup`, `garden_cultivation_structures`, `garden_cultivation_structures_coop`, `garden_crop_care`, `garden_crop_care_coop`, `garden_growth`, `garden_growth_coop`, `garden_interactions`, `garden_presentation`, `garden_returns`, `garden_returns_coop`, `garden_spring`, `garden_spring_coop`, `gardening`, `gate_garden_services`, `menu_controls` |
| garden_costs | `garden_inventory_gateway.gd`, `garden_inventory_gateway.gd.uid` | `garden_offerings_preview`, `crafting_availability_coop`, `foundations`, `garden_altar`, `garden_interactions`, `inventory_party` |
| garden_zones | `garden_layout.gd`, `garden_layout.gd.uid`, `garden_water.gd`, `garden_water.gd.uid` | `garden_layout_persistence`, `garden_cultivation_structures`, `garden_cultivation_structures_coop`, `garden_growth`, `garden_growth_coop`, `garden_interactions`, `garden_presentation`, `garden_spring`, `garden_spring_coop`, `gardening`, `gate_garden_services`, `heart_progression`, `menu_controls`, `soundscape` |
| garden_life | `garden_ambience.gd`, `garden_ambience.gd.uid`, `garden_scenery.gd`, `garden_scenery.gd.uid`, `stage.gd` | `garden_view_ports_coop`, `garden_view_ports`, `garden_growth`, `garden_interactions`, `garden_presentation`, `garden_returns`, `garden_returns_coop`, `garden_spring`, `garden_spring_coop`, `gardening`, `gate_garden_services`, `heart_growth_visual`, `heart_progression`, `menu_controls` |
| garden_cinematics | `garden_growth_catalog.gd`, `garden_growth_catalog.gd.uid`, `garden_growth_state.gd`, `garden_growth_state.gd.uid`, `garden_growth_service.gd`, `garden_growth_service.gd.uid`, `garden_growth_view.gd`, `garden_growth_view.gd.uid`, `assets/terrain_m02/experimental/experiment_garden.gd`, `stage.gd` | `garden_layout_persistence`, `garden_view_ports_coop`, `garden_view_ports`, `garden_cinematic_view`, `experimental_terrain_coop`, `guarded_lifecycle`, `guarded_lifecycle_coop`, `guarded_gameplay_transactions`, `delete_saves`, `garden_growth`, `garden_growth_coop`, `garden_interactions`, `garden_presentation`, `garden_returns`, `garden_returns_coop`, `garden_spring`, `garden_spring_coop`, `gate_garden_services`, `heart_awakening`, `heart_awakening_coop`, `heart_growth_visual`, `heart_progression`, `menu_controls`, `menu_coop`, `network_research_coop`, `party_ready`, `party_ready_coop`, `run_flow`, `start_menu`, `heart_foundation`, `developer_garden`, `event_audio` |
| garden_care | `garden_crop_catalog.gd`, `garden_crop_catalog.gd.uid`, `garden_crop_state.gd`, `garden_crop_state.gd.uid`, `garden_cultivation.gd`, `garden_cultivation.gd.uid`, `garden_cultivation_world.gd`, `garden_cultivation_world.gd.uid`, `garden_crop_view.gd`, `garden_crop_view.gd.uid`, `garden_commands_world.gd`, `garden_commands_world.gd.uid`, `assets/terrain_m02/experimental/experiment_garden.gd`, `stage.gd`, `altar_service.gd` | `plant_growth_models`, `garden_cultivation`, `garden_view_ports_coop`, `garden_view_ports`, `experimental_terrain`, `guarded_garden_actions`, `guarded_garden_actions_coop`, `guarded_gameplay_transactions`, `cultivation_growth`, `foundations`, `garden_cultivation_structures`, `garden_cultivation_structures_coop`, `garden_crop_care`, `garden_crop_care_coop`, `garden_growth`, `garden_growth_coop`, `garden_interactions`, `garden_spring`, `garden_spring_coop`, `gardening`, `network_research_coop`, `seed_inventory`, `seed_progression`, `species_depth` |
| cultivation_growth | `cultivation_growth.gd`, `cultivation_growth.gd.uid`, `assets/terrain_m02/experimental/experiment_garden.gd` | `plant_growth_models`, `garden_living_infrastructure`, `structure_heart_art`, `garden_construction_inventory`, `garden_layout_persistence`, `garden_cultivation`, `checkpoint_extraction`, `cultivation_growth`, `direct_ip_coop`, `foundations`, `garden_cultivation_structures`, `garden_cultivation_structures_coop`, `garden_crop_care`, `garden_crop_care_coop`, `garden_growth`, `garden_growth_coop`, `garden_interactions`, `garden_spring`, `garden_spring_coop`, `gardening`, `network_research_coop`, `network_settings`, `network_warden_coop`, `run_flow`, `seed_inventory`, `seed_progression`, `seed_template`, `species_depth`, `supplied_network_smoke` |
| avatar_motion_view | `traveller_avatar.gd`, `character_appearance.gd`, `assets/characters/field_skill_poses_male.res`, `assets/characters/field_skill_poses_female.res`, `avatar_motion_view.gd`, `avatar_motion_view.gd.uid`, `field_traveller.gd`, `field_traveller.gd.uid`, `plant_polearms.gd`, `plant_polearms.gd.uid`, `traveller_locomotion.gd`, `traveller_locomotion.gd.uid`, `plant_weapon_models.gd`, `plant_weapon_models.gd.uid`, `weapon_pose_catalog.gd`, `weapon_pose_catalog.gd.uid`, `traveller_weapon_animation.gd`, `traveller_weapon_animation.gd.uid`, `tools/build_weapon_combat_library.py`, `assets/characters/weapon_combat.glb`, `assets/characters/weapon_combat.glb.import`, `assets/characters/weapon_combat_sources.json`, `spear_animation.gd`, `spear_animation.gd.uid`, `assets/characters/spear_thrust.glb`, `assets/characters/spear_thrust.glb.import`, `assets/characters/spear_sweep.glb`, `assets/characters/spear_sweep.glb.import`, `assets/characters/spear_motion.json`, `maul_animation.gd`, `maul_animation.gd.uid`, `tools/export_reviewed_maul.py`, `assets/characters/maul_motion.json`, `assets/characters/maul_overhead.glb`, `assets/characters/maul_overhead.glb.import`, `assets/characters/maul_sweep.glb`, `assets/characters/maul_sweep.glb.import`, `assets/characters/maul_recover_overhead.glb`, `assets/characters/maul_recover_overhead.glb.import`, `assets/characters/maul_recover_sweep.glb`, `assets/characters/maul_recover_sweep.glb.import`, `assets/characters/maul_ready.glb`, `assets/characters/maul_ready.glb.import`, `assets/characters/maul_sweep_ready.glb`, `assets/characters/maul_sweep_ready.glb.import`, `rootblade_animation.gd`, `rootblade_animation.gd.uid`, `assets/characters/rootblade_motion.json`, `assets/characters/rootblade_forehand.glb`, `assets/characters/rootblade_forehand.glb.import`, `assets/characters/rootblade_backhand.glb`, `assets/characters/rootblade_backhand.glb.import`, `assets/characters/rootblade_recover_left.glb`, `assets/characters/rootblade_recover_left.glb.import`, `assets/characters/rootblade_recover_right.glb`, `assets/characters/rootblade_recover_right.glb.import`, `assets/characters/rootblade_ready.glb`, `assets/characters/rootblade_ready.glb.import`, `staff_animation.gd`, `staff_animation.gd.uid`, `tools/export_reviewed_staff.py`, `assets/characters/staff_motion.json`, `assets/characters/staff_forward.glb`, `assets/characters/staff_forward.glb.import`, `assets/characters/staff_side.glb`, `assets/characters/staff_side.glb.import`, `assets/characters/staff_recover_forward.glb`, `assets/characters/staff_recover_forward.glb.import`, `assets/characters/staff_recover_side.glb`, `assets/characters/staff_recover_side.glb.import`, `assets/characters/staff_ready.glb`, `assets/characters/staff_ready.glb.import`, `wand_animation.gd`, `wand_animation.gd.uid`, `tools/export_reviewed_wand.py`, `assets/characters/wand_motion.json`, `assets/characters/wand_forward.glb`, `assets/characters/wand_forward.glb.import`, `assets/characters/wand_sweep.glb`, `assets/characters/wand_sweep.glb.import`, `assets/characters/wand_recover_forward.glb`, `assets/characters/wand_recover_forward.glb.import`, `assets/characters/wand_recover_sweep.glb`, `assets/characters/wand_recover_sweep.glb.import`, `assets/characters/wand_ready.glb`, `assets/characters/wand_ready.glb.import`, `assets/characters/seed_focus_casts.glb`, `assets/characters/seed_focus_casts.glb.import`, `assets/characters/seed_focus_motion.json`, `seed_focus_animation.gd`, `seed_focus_animation.gd.uid`, `tools/export_reviewed_seed_focus.py`, `reviewed_weapon_attacks.gd`, `reviewed_weapon_attacks.gd.uid`, `assets/characters/ranger_and_knife_attacks.glb`, `assets/characters/ranger_and_knife_attacks.glb.import`, `assets/characters/ranger_and_knife_grips.json`, `tools/export_reviewed_weapon_attacks.py`, `tools/export_root_lash.py`, `assets/characters/root_lash_attacks.glb`, `assets/characters/root_lash_attacks.glb.import`, `assets/characters/root_lash_grips.json`, `assets/characters/scythe_attacks.glb`, `assets/characters/scythe_attacks.glb.import`, `assets/characters/scythe_grips.json`, `tools/export_scythe.py`, `tools/reviewed_rig_export.py`, `tools/export_oracle_attacks.py`, `assets/characters/bell_attacks.glb`, `assets/characters/bell_attacks.glb.import`, `assets/characters/bell_grips.json`, `assets/characters/censer_attacks.glb`, `assets/characters/censer_attacks.glb.import`, `assets/characters/censer_grips.json`, `assets/characters/fan_attacks.glb`, `assets/characters/fan_attacks.glb.import`, `assets/characters/fan_grips.json`, `stage.gd`, `combat_effects.gd` | `staff_attacks`, `staff_attacks_coop`, `living_bulwark`, `maul_attacks`, `maul_attacks_coop`, `reviewed_weapon_attacks`, `seed_focus_attacks`, `vine_bow_attacks`, `briar_disc_attacks`, `graft_talon_attacks`, `scythe_echo_attacks`, `grave_grasp_attacks`, `bloom_bell_attacks`, `omen_lantern_attacks`, `chorus_lyre_attacks`, `threadbloom`, `threadbloom_coop`, `spear_attacks`, `weapon_presentation`, `character_customization`, `character_customization_coop`, `actor_presentation`, `character_locomotion`, `character_overhaul`, `character_rig`, `combat_animation`, `combat_readability`, `combat_readability_coop`, `four_players_coop`, `garden_presentation`, `network_movement_coop`, `network_presentation`, `network_research_coop`, `supplied_network_smoke`, `weapon_actions`, `weapon_actions_coop` |
| garden_returns | `garden_return_state.gd`, `garden_return_state.gd.uid`, `garden_return_service.gd`, `garden_return_service.gd.uid`, `garden_commands_world.gd`, `garden_commands_world.gd.uid`, `altar_service.gd` | `legacy_departure_outcomes`, `staff_attacks_coop`, `maul_attacks_coop`, `threadbloom_coop`, `garden_commands`, `garden_view_ports_coop`, `garden_view_ports`, `expedition_forfeiture`, `expedition_forfeiture_coop`, `guarded_expedition`, `guarded_expedition_coop`, `guarded_garden_actions`, `guarded_garden_actions_coop`, `checkpoint_extraction`, `direct_ip_coop`, `four_players_coop`, `garden_altar`, `garden_cleanup`, `garden_cleanup_coop`, `garden_growth`, `garden_growth_coop`, `garden_interactions`, `garden_returns`, `garden_returns_coop`, `garden_spring`, `garden_spring_coop`, `heart_growth_visual`, `inventory_grid`, `inventory_party`, `loot_revival`, `network_warden_coop`, `party_ready`, `party_ready_coop`, `run_flow`, `thief_escape_coop` |
| garden_cultivation_structures | `garden_irrigation.gd`, `garden_structure_catalog.gd`, `garden_commands_world.gd`, `garden_commands_world.gd.uid`, `assets/terrain_m02/experimental/experiment_garden.gd`, `altar_service.gd` | `garden_view_ports_coop`, `garden_view_ports`, `garden_cultivation_structures`, `garden_cultivation_structures_coop`, `garden_crop_care`, `garden_crop_care_coop`, `garden_growth`, `garden_growth_coop`, `garden_presentation`, `garden_spring`, `heart_progression`, `heart_foundation` |
| expedition_pressure | `expedition_pressure.gd`, `expedition_pressure.gd.uid`, `combat_effects.gd` | `expedition_pressure`, `expedition_pressure_coop`, `enemy_balance_preview` |
| expedition_ui | `expedition_track.gd`, `expedition_track.gd.uid` | `expedition_track`, `expedition_track_coop` |
| heart_growth_visual | `heart_growth_visuals.gd`, `heart_growth_visuals.gd.uid`, `stage.gd` | `garden_cinematic_view`, `garden_cleanup`, `garden_cleanup_coop`, `garden_growth`, `garden_growth_coop`, `garden_presentation`, `garden_returns`, `garden_returns_coop`, `heart_growth_visual`, `heart_progression` |
| garden_stations | `garden_care_panel.gd`, `assets/terrain_m02/experimental/experiment_garden.gd`, `assets/terrain_m02/garden_offerings.gd`, `assets/terrain_m02/garden_offerings.gd.uid` | `structure_heart_art`, `garden_view_ports_coop`, `garden_view_ports`, `garden_offerings_preview`, `guarded_garden_actions`, `cultivation_growth`, `direct_ip_coop`, `four_players_coop`, `garden_cleanup`, `garden_cleanup_coop`, `garden_crop_care_coop`, `garden_spring`, `garden_spring_coop`, `gate_garden_services`, `heart_progression`, `network_settings` |
| menu_layout | `main_menu.gd`, `ui/menus/save_recovery_card.gd`, `ui/menus/save_recovery_card.gd.uid`, `ui/menus/older_save_review.gd`, `ui/menus/older_save_review.gd.uid`, `ui/menus/save_ledger.gd`, `ui/menus/save_ledger.gd.uid`, `settings_panel.gd`, `character_creator.gd`, `network_panel.gd`, `root_ui.gd`, `ui/gameplay/wilds_hud_skills.gd`, `ui/gameplay/wilds_hud_skills.gd.uid`, `assets/ui/wilds_hud_skill_rim.png`, `assets/ui/wilds_hud_skill_rim.png.import`, `inventory_drop_surface.gd`, `ui/gameplay/gameplay_ui.gd`, `ui/gameplay/gameplay_ui.tscn`, `menu_button_roots.gd`, `menu_button_roots.gd.uid` | `menu_root_render`, `guarded_title_session`, `save_recovery_card`, `character_rig`, `character_roster`, `delete_saves`, `direct_ip_coop`, `four_players_coop`, `gate_garden_services`, `menu_controls`, `menu_coop`, `network_settings`, `start_menu`, `developer_garden` |
| ui_copy | `altar_service.gd` | `ec01_affinity_cards_party`, `ec01_affinity_cards`, `classes_weapons`, `cultivation_growth`, `direct_ip_coop`, `four_players_coop`, `garden_altar`, `garden_cultivation_structures`, `garden_cultivation_structures_coop`, `garden_crop_care`, `garden_crop_care_coop`, `gate_garden_services`, `heart_progression`, `inventory_grid`, `inventory_party`, `menu_controls`, `seed_progression`, `species_depth`, `start_menu`, `status_feedback`, `tree_portraits`, `ui_copy` |
| enemy_attack_plan | `enemy_attack.gd`, `enemy_attack.gd.uid`, `enemy_variants.gd`, `enemy_variants.gd.uid`, `enemy_support.gd`, `enemy_support.gd.uid`, `scout_behavior.gd`, `scout_behavior.gd.uid`, `enemy_formation.gd`, `enemy_formation.gd.uid`, `stage.gd`, `combat_effects.gd` | `botanical_elites`, `botanical_elites_coop`, `botanical_elites_party`, `enemy_framework_live`, `enemy_framework_live_coop`, `nightbloom_live`, `nightbloom_live_coop`, `nightbloom_presentation`, `brambleknot_live`, `brambleknot_live_coop`, `pollenveil_live`, `pollenveil_live_coop`, `mouldmass_live`, `mouldmass_live_coop`, `wickerthorn_live`, `wickerthorn_live_coop`, `mantlefern_live`, `rootwrought_live`, `coilpod_live`, `seamroot_live`, `huskwhorl_live`, `cinderbole_live`, `thornweft_live`, `chorusreed_live`, `gravegraft_live`, `sporemidden_live`, `wiltshade_live`, `wiltshade_live_coop`, `lanternmaw_live`, `enemy_framework_mixed_party`, `enemy_framework_player_attacks`, `enemy_framework_definition_contract`, `hookthief_live`, `boss_coop`, `boss_roster`, `combat_animation`, `combat_balance`, `combat_readability`, `combat_readability_coop`, `enemy_depth`, `enemy_roster`, `enemy_support`, `enemy_variants`, `expedition_pressure`, `expedition_pressure_coop`, `gate_elites`, `gate_elites_coop`, `monster_behaviors`, `monster_rewards`, `projectile_terrain`, `network_presentation`, `status_feedback`, `status_feedback_coop`, `support_deaths`, `support_rite_responses`, `support_rite_responses_coop`, `wilds_skill_tactics`, `wilds_skill_tactics_coop`, `regular_enemy_responses`, `regular_enemy_responses_coop` |
| encounter_composition | `wilds_composition.gd`, `wilds_composition.gd.uid`, `enemy_formation.gd`, `enemy_formation.gd.uid` | `botanical_elites`, `wickerthorn_live`, `boss_coop`, `boss_roster`, `combat_balance`, `enemy_roster`, `expedition_pressure`, `expedition_pressure_coop`, `four_players_coop`, `gate_elites`, `gate_elites_coop`, `supplied_network_smoke`, `support_deaths`, `terrain_generation`, `terrain_generation_coop` |
| boss_lair_fights | `boss_lair_fights.gd`, `boss_lair_fights.gd.uid`, `boss_lair_routes.gd`, `boss_lair_routes.gd.uid`, `orchard_moves.gd`, `orchard_moves.gd.uid`, `stage.gd`, `combat_effects.gd` | `drowned_live`, `drowned_coop`, `drowned_party`, `drowned_suspend`, `bloom_live`, `orchard_arena`, `orchard_live`, `orchard_coop`, `orchard_party`, `orchard_suspend`, `modern_terrain_cutover`, `boss_coop`, `boss_lairs`, `boss_phase_fights`, `boss_roster`, `combat_readability`, `enemy_balance_preview` |
| boss_phase_fights | `boss_phase_fights.gd`, `boss_phase_fights.gd.uid`, `boss_phase_visuals.gd`, `boss_phase_visuals.gd.uid`, `boss_nest_layout.gd`, `boss_nest_layout.gd.uid`, `stage.gd`, `combat_effects.gd` | `matriarch_live`, `matriarch_coop`, `matriarch_party`, `matriarch_suspend`, `boss_pressure`, `bloom_live`, `bloom_coop`, `bloom_party`, `bloom_suspend`, `orchard_live`, `modern_terrain_cutover`, `boss_coop`, `boss_lairs`, `boss_phase_fights`, `boss_roster`, `combat_readability`, `terrain_generation`, `terrain_generation_coop`, `enemy_balance_preview` |
| core_combat | `core_skill_rules.gd`, `core_combat.gd`, `ui/gameplay/wilds_hud_skills.gd`, `core_thorn_visual.gd`, `core_skill_rules.gd.uid`, `core_combat.gd.uid`, `core_thorn_visual.gd.uid`, `core_lance.gd`, `core_lance.gd.uid`, `assets/ui/core_skills/thorn_line.png`, `assets/ui/core_skills/seed_lance.png`, `assets/ui/core_skills/lantern_burst.png`, `assets/ui/core_skills/whisper_mark.png`, `assets/ui/core_skills/constellation.png`, `assets/ui/core_skills/constellation.png.import`, `assets/ui/core_skills/lantern_burst.png.import`, `assets/ui/core_skills/seed_lance.png.import`, `assets/ui/core_skills/thorn_line.png.import`, `assets/ui/core_skills/whisper_mark.png.import`, `core_footprint.gd`, `core_footprint.gd.uid`, `core_skill_visuals.gd`, `core_skill_visuals.gd.uid`, `combat_effects.gd` | `threadbloom`, `ce04_void`, `ce04_void_coop`, `ce04_void_party`, `ce04_spirit`, `ce04_spirit_coop`, `ce04_spirit_party`, `ce04_storm`, `ce04_storm_coop`, `ce04_storm_party`, `ce03_vital`, `ce03_vital_coop`, `ce03_vital_party`, `ce03_wood`, `ce03_wood_coop`, `ce03_wood_party`, `ce03_water`, `ce03_water_coop`, `ce03_water_party`, `part_synergy_cards`, `shared_affinity_party`, `affinity_scaling`, `shared_affinity_status`, `combat_effects`, `resolved_combat_build`, `mantlefern_live`, `cr04c_void`, `cr04c_void_coop`, `cr04c_mixed_party`, `cr04c_spirit`, `cr04c_spirit_coop`, `cr04c_storm`, `cr04c_storm_coop`, `cr04b_wood`, `cr04b_wood_coop`, `cr04b_mixed_party`, `cr04b_thorn`, `cr04b_thorn_coop`, `cr04a_vital`, `cr04a_water`, `cr04a_fire`, `cr03_frost`, `ability_aim`, `classes_weapons`, `combat_readability`, `combat_readability_coop`, `crafting_availability_coop`, `diagnostics_coop`, `four_players_coop`, `gate_crafting_rules`, `inventory_grid`, `inventory_party`, `loot_revival`, `loot_revival_coop`, `menu_controls`, `mouse_combat`, `projectile_terrain`, `mouse_combat_coop`, `network_settings`, `network_warden_coop`, `party_ready`, `party_ready_coop`, `player_hud`, `run_flow`, `species_depth`, `status_feedback`, `status_feedback_coop`, `weapon_actions`, `weapon_actions_coop`, `wilds_skill_tactics`, `wilds_skill_tactics_coop` |
| ability_aim | `ability_aim.gd`, `ability_aim.gd.uid`, `class_ability_targeting.gd`, `class_ability_targeting.gd.uid`, `ui/gameplay/wilds_hud_skills.gd`, `combat_effects.gd` | `resolved_combat_build`, `native_class_actions`, `ct05_oracle`, `ct05_oracle_coop`, `ct05_oracle_party`, `ct03_ranger`, `ct04_reaper`, `ability_aim`, `classes_weapons`, `combat_readability`, `combat_readability_coop`, `menu_controls`, `mouse_combat`, `projectile_terrain`, `mouse_combat_coop`, `network_warden_coop`, `player_hud`, `network_action_identity` |
| thorn_adaptation | `scout_behavior.gd`, `scout_behavior.gd.uid` | `ability_aim`, `combat_balance`, `combat_readability`, `combat_readability_coop`, `diagnostics_coop`, `enemy_variants`, `gate_elites`, `gate_elites_coop`, `terrain_generation`, `terrain_generation_coop` |
| wilds_skill_tactics | `wilds_skill_tactics.gd`, `wilds_skill_tactics.gd.uid`, `enemy_skill_responses.gd`, `enemy_skill_responses.gd.uid`, `scout_behavior.gd`, `scout_behavior.gd.uid`, `enemy_formation.gd`, `enemy_formation.gd.uid` | `ability_aim`, `boss_coop`, `boss_phase_fights`, `combat_balance`, `combat_readability`, `combat_readability_coop`, `diagnostics_coop`, `enemy_depth`, `enemy_support`, `enemy_variants`, `gate_elites`, `gate_elites_coop`, `status_feedback`, `status_feedback_coop`, `support_rite_responses`, `support_rite_responses_coop`, `terrain_generation`, `terrain_generation_coop`, `wilds_skill_tactics`, `wilds_skill_tactics_coop`, `regular_enemy_responses`, `regular_enemy_responses_coop` |
| enemy_move_feedback | `enemy_move_feedback.gd`, `enemy_move_feedback.gd.uid`, `scout_behavior.gd`, `scout_behavior.gd.uid`, `stage.gd`, `combat_effects.gd` | `brambleknot_live`, `wickerthorn_live`, `boss_phase_fights`, `combat_readability`, `combat_readability_coop`, `enemy_support`, `status_feedback`, `status_feedback_coop`, `support_rite_responses`, `support_rite_responses_coop`, `wilds_skill_tactics`, `regular_enemy_responses`, `regular_enemy_responses_coop` |
| warden_progression | `field_traveller.gd`, `assets/characters/field_skill_poses_male.res`, `assets/characters/field_skill_poses_female.res`, `connected_class_tree.gd`, `connected_class_tree.gd.uid`, `warden_connected_tree.gd`, `warden_connected_tree.gd.uid`, `warden_tree.gd`, `warden_tree.gd.uid`, `warden_combat.gd`, `warden_combat.gd.uid`, `subclass_catalog.gd`, `subclass_catalog.gd.uid`, `subclass_combat.gd`, `subclass_combat.gd.uid`, `subclass_visuals.gd`, `subclass_visuals.gd.uid`, `enemy_attack_hits.gd`, `enemy_attack_hits.gd.uid`, `combat_effects.gd` | `ct01_warden`, `ct01_warden_coop`, `ct02_weaver`, `ct02_weaver_coop`, `ct02_weaver_party`, `ct03_ranger`, `ct03_ranger_coop`, `ct03_ranger_party`, `ct04_reaper`, `ct04_reaper_coop`, `ct04_reaper_party`, `ability_aim`, `character_roster`, `classes_weapons`, `foundations`, `four_players_coop`, `menu_coop`, `network_warden_coop`, `player_hud`, `seed_template`, `status_feedback`, `status_feedback_coop` |
| weaver_progression | `weaver_connected_tree.gd`, `weaver_connected_tree.gd.uid`, `weaver_combat.gd`, `weaver_combat.gd.uid` | `ct02_weaver`, `ct02_weaver_coop`, `ct02_weaver_party`, `ct03_ranger_party`, `ct04_reaper_party` |
| ranger_progression | `ranger_connected_tree.gd`, `ranger_connected_tree.gd.uid`, `ranger_combat.gd`, `ranger_combat.gd.uid`, `weapon_contact.gd`, `combat_effects.gd` | `vine_bow_attacks`, `briar_disc_attacks`, `ct03_ranger`, `ct03_ranger_coop`, `ct03_ranger_party`, `ct04_reaper` |
| reaper_progression | `reaper_connected_tree.gd`, `reaper_connected_tree.gd.uid`, `reaper_combat.gd`, `reaper_combat.gd.uid`, `weapon_contact.gd`, `combat_effects.gd` | `graft_talon_attacks`, `scythe_echo_attacks`, `grave_grasp_attacks`, `ct04_reaper`, `ct04_reaper_coop`, `ct04_reaper_party` |
| connection_flow | `ui/menus/rejoin_card.gd`, `ui/menus/rejoin_card.gd.uid`, `title_coop_setup.gd`, `title_coop_setup.gd.uid`, `network_panel.gd`, `ui/gameplay/crossing_card.gd`, `ui/gameplay/crossing_card.gd.uid` | `inventory_custody_coop`, `inventory_custody_party`, `rejoin_card_coop`, `character_customization_coop`, `ce02_thorn`, `shared_affinity_party`, `garden_view_ports_coop`, `guest_replication`, `world_replication`, `neural_arena_reconcile_coop`, `modern_terrain_cutover`, `gameplay_ui`, `ec01_affinity_cards_party`, `ct05_oracle_coop`, `ct05_oracle_party`, `ct01_warden_coop`, `ct02_weaver_coop`, `ct02_weaver_party`, `ct03_ranger_coop`, `ct03_ranger_party`, `ct04_reaper_coop`, `ct04_reaper_party`, `cr05_native_grafts_coop`, `cr05_native_grafts_party`, `cr04c_void_coop`, `cr04c_mixed_party`, `cr04c_spirit_coop`, `cr04c_storm_coop`, `world_snapshot_codec`, `cr04b_wood_coop`, `cr04b_mixed_party`, `cr04b_thorn_coop`, `cr04a_vital_coop`, `cr04a_mixed_party`, `cr04a_water_coop`, `cr04a_fire_coop`, `cr03_frost_coop`, `cr03_frost_party`, `cr02_mode_coop`, `cr02_definitions_mismatch`, `experimental_terrain_coop`, `candidate_release_party`, `production_persistence`, `guest_projection_coop`, `guarded_lifecycle`, `guarded_lifecycle_coop`, `expedition_forfeiture`, `expedition_forfeiture_coop`, `guarded_expedition`, `guarded_expedition_coop`, `guarded_garden_actions_coop`, `guarded_gameplay_transactions`, `guarded_title_session`, `direct_ip_coop`, `four_players_coop`, `garden_returns_coop`, `menu_coop`, `network_movement_coop`, `network_settings`, `disconnected_party_coop`, `start_menu`, `supplied_network_smoke`, `network_session`, `network_contract`, `network_contract_coop` |
| developer_garden | `developer_mode.gd`, `developer_mode.gd.uid`, `developer_settings.gd`, `developer_settings.gd.uid` | `dev02_lifecycle`, `legacy_import_recovery`, `production_persistence`, `guarded_title_session`, `direct_ip_coop`, `garden_growth`, `heart_growth_visual`, `heart_progression`, `menu_controls`, `menu_coop`, `start_menu`, `heart_foundation`, `developer_garden` |
| thief_escape | `thief_escape.gd`, `thief_escape.gd.uid`, `thief_escape_view.gd`, `thief_escape_view.gd.uid`, `ui/gameplay/floor_map_chart.gd`, `tests/support/hookthief_cutoff_case.gd` | `hookthief_suspend`, `hookthief_live`, `enemy_depth`, `enemy_support`, `exploration_ui`, `gate_elites`, `gate_elites_coop`, `monster_rewards`, `party_hud_gates`, `regular_enemy_responses`, `regular_enemy_responses_coop`, `thief_escape`, `thief_escape_coop`, `event_audio` |
| soundscape | `soundscape.gd`, `soundscape.gd.uid`, `title_music.gd`, `title_music.gd.uid` | `world_presentation`, `four_players_coop`, `garden_growth`, `menu_controls`, `start_menu`, `soundscape`, `event_audio` |
| event_audio | `event_audio.gd`, `event_audio.gd.uid`, `combat_audio.gd`, `combat_audio.gd.uid`, `leader_behavior.gd`, `leader_behavior.gd.uid`, `scout_behavior.gd`, `scout_behavior.gd.uid`, `combat_effects.gd` | `world_presentation`, `expedition_forfeiture`, `expedition_forfeiture_coop`, `guarded_expedition`, `guarded_expedition_coop`, `guarded_garden_actions`, `guarded_garden_actions_coop`, `boss_lairs`, `boss_phase_fights`, `combat_readability_coop`, `cultivation_growth`, `direct_ip_coop`, `enemy_support`, `garden_crop_care`, `garden_crop_care_coop`, `garden_growth`, `menu_controls`, `party_hud_gates`, `party_hud_gates_coop`, `supplied_network_smoke`, `thief_escape`, `thief_escape_coop`, `event_audio` |
| ranged_release | `stage.gd`, `combat_effects.gd`, `weapon_contact.gd` | `vine_bow_attacks`, `briar_disc_attacks`, `chorus_lyre_attacks`, `weapon_presentation`, `weapon_attack_queue`, `enemy_framework_player_attacks`, `combat_animation`, `combat_readability`, `combat_readability_coop`, `mouse_combat`, `mouse_combat_coop`, `network_presentation`, `supplied_network_smoke`, `weapon_actions`, `weapon_actions_coop` |
| class_tree_access | `class_tree_access.gd`, `class_tree_access.gd.uid` | `ct05_oracle`, `ct05_oracle_coop`, `ct05_oracle_party`, `ct01_warden`, `ct01_warden_coop`, `ct02_weaver`, `ct02_weaver_coop`, `ct02_weaver_party`, `ct03_ranger`, `ct03_ranger_coop`, `ct03_ranger_party`, `ct04_reaper`, `ct04_reaper_coop`, `ct04_reaper_party`, `guarded_garden_actions`, `classes_weapons`, `garden_cleanup`, `gate_crafting_rules`, `gate_garden_services` |
| class_skill_icons | `class_skill_icons.gd`, `class_skill_icons.gd.uid`, `ui/gameplay/wilds_hud_skills.gd`, `assets/ui/class_skills.png`, `assets/ui/class_skills.png.import`, `assets/ui/class_skill_icons.json` | `player_hud` |
| expedition_summary | `run_summary_panel.gd`, `run_summary_panel.gd.uid` | `expedition_statistics`, `player_build_ui`, `ec01_affinity_cards_party`, `ec01_affinity_cards`, `menu_controls`, `menu_coop`, `player_hud`, `expedition_sustain` |
| glasscap_feints | `glasscap_feint.gd`, `glasscap_feint.gd.uid`, `glasscap_visuals.gd`, `glasscap_visuals.gd.uid`, `scout_behavior.gd`, `scout_behavior.gd.uid`, `stage.gd`, `combat_effects.gd` | `enemy_variants`, `gate_elites`, `regular_enemy_responses_coop` |
| combat_vitals | `combat_vitals.gd`, `combat_vitals.gd.uid` | `boss_coop`, `boss_lairs`, `boss_phase_fights`, `checkpoint_extraction`, `combat_balance`, `combat_readability_coop`, `diagnostics_coop`, `four_players_coop`, `health_points`, `loot_revival`, `loot_revival_coop`, `network_presentation`, `party_hud_gates_coop`, `supplied_network_smoke`, `support_rite_responses`, `wilds_skill_tactics`, `combat_vitals_baseline`, `combat_balance_saves`, `expedition_sustain` |
| combat_balance_preview | `combat_balance_preview.gd`, `combat_balance_preview.gd.uid`, `party_hud.gd`, `health_orb.gd`, `health_orb.gd.uid`, `stage.gd` | `boss_coop`, `boss_lairs`, `combat_readability_coop`, `diagnostics_coop`, `direct_ip_coop`, `four_players_coop`, `health_points`, `loot_revival_coop`, `network_settings`, `party_hud_gates_coop`, `player_hud`, `start_menu`, `supplied_network_smoke`, `weapon_actions_coop`, `combat_vitals_baseline`, `combat_balance_saves`, `combat_balance_preview`, `enemy_balance_preview` |
| weapon_balance |  | `classes_weapons`, `crafting_availability_coop`, `inventory_grid`, `inventory_party`, `mouse_combat_coop`, `seed_template`, `status_feedback`, `status_feedback_coop`, `weapon_actions`, `weapon_actions_coop`, `combat_balance_preview`, `weapon_balance_preview` |
| class_balance | `class_skill_balance.gd`, `class_skill_balance.gd.uid` | `native_class_actions`, `player_protection`, `classes_weapons`, `combat_readability`, `combat_readability_coop`, `network_warden_coop`, `player_hud`, `status_feedback`, `status_feedback_coop`, `combat_balance_preview`, `weapon_balance_preview`, `expedition_sustain` |
| core_balance |  | `menu_controls`, `menu_coop`, `player_hud`, `status_feedback`, `status_feedback_coop`, `combat_balance_preview`, `weapon_balance_preview`, `expedition_sustain` |
| healing_rolls |  | `checkpoint_extraction`, `diagnostics_coop`, `enemy_support`, `loot_revival`, `loot_revival_coop`, `menu_controls`, `menu_coop`, `party_hud_gates`, `party_hud_gates_coop`, `party_ready_coop`, `player_hud`, `run_flow`, `support_rite_responses`, `support_rite_responses_coop`, `combat_balance_preview`, `weapon_balance_preview`, `expedition_sustain` |
| enemy_balance | `enemy_balance.gd`, `enemy_balance.gd.uid`, `assets/enemies/preview_scaling.json`, `leader_behavior.gd`, `leader_behavior.gd.uid`, `scout_behavior.gd`, `scout_behavior.gd.uid`, `enemy_attack_hits.gd`, `enemy_attack_hits.gd.uid` | `botanical_elites`, `botanical_elites_coop`, `botanical_elites_party`, `boss_coop`, `boss_lairs`, `boss_phase_fights`, `boss_roster`, `combat_balance`, `combat_readability`, `combat_readability_coop`, `enemy_depth`, `enemy_roster`, `enemy_support`, `enemy_variants`, `expedition_pressure`, `expedition_pressure_coop`, `four_players_coop`, `gate_elites`, `gate_elites_coop`, `support_rite_responses`, `support_rite_responses_coop`, `regular_enemy_responses`, `regular_enemy_responses_coop`, `combat_balance_preview`, `weapon_balance_preview`, `enemy_balance_preview`, `expedition_sustain` |
| expedition_sustain | `expedition_sustain.gd`, `expedition_sustain.gd.uid`, `combat_effects.gd` | `expedition_forfeiture`, `expedition_forfeiture_coop`, `guarded_expedition`, `guarded_expedition_coop`, `checkpoint_extraction`, `combat_readability`, `combat_readability_coop`, `diagnostics_coop`, `four_players_coop`, `loot_revival`, `loot_revival_coop`, `menu_controls`, `menu_coop`, `network_movement_coop`, `network_presentation`, `party_hud_gates`, `party_hud_gates_coop`, `party_ready_coop`, `player_hud`, `combat_balance_preview`, `weapon_balance_preview`, `expedition_sustain` |
| spectator_layout |  | `loot_revival`, `loot_revival_coop`, `party_hud_gates`, `party_hud_gates_coop`, `expedition_sustain` |
| enemy_tactics | `enemy_tactics.gd`, `enemy_tactics.gd.uid`, `leader_behavior.gd`, `leader_behavior.gd.uid`, `scout_behavior.gd`, `scout_behavior.gd.uid`, `enemy_formation.gd`, `enemy_formation.gd.uid` | `botanical_elites`, `botanical_elites_coop`, `shared_affinity_status`, `encounter_roster`, `ct05_oracle`, `world_snapshot_codec`, `cr04a_water`, `cr03_frost`, `experimental_terrain_coop`, `expedition_forfeiture`, `expedition_forfeiture_coop`, `guarded_expedition`, `guarded_expedition_coop`, `boss_coop`, `boss_lairs`, `boss_phase_fights`, `boss_roster`, `combat_animation`, `enemy_roster`, `enemy_support`, `expedition_pressure`, `four_players_coop`, `gate_elites`, `gate_elites_coop`, `monster_rewards`, `projectile_terrain`, `support_rite_responses`, `wilds_skill_tactics`, `regular_enemy_responses`, `regular_enemy_responses_coop`, `thief_escape`, `combat_vitals_baseline` |
| enemy_attack_execution | `enemy_attack.gd`, `enemy_attack.gd.uid`, `enemy_attack_hits.gd`, `enemy_attack_hits.gd.uid`, `scout_behavior.gd`, `scout_behavior.gd.uid`, `combat_status.gd`, `combat_status.gd.uid` | `drowned_live`, `matriarch_live`, `boss_pressure`, `bloom_live`, `orchard_live`, `botanical_elites`, `botanical_elites_coop`, `botanical_elites_party`, `ec01_affinity_cards`, `cr05_native_grafts`, `world_snapshot_codec`, `cr04b_wood`, `experimental_terrain_coop`, `expedition_forfeiture`, `expedition_forfeiture_coop`, `guarded_expedition`, `guarded_expedition_coop`, `boss_coop`, `boss_lairs`, `boss_phase_fights`, `boss_roster`, `combat_animation`, `enemy_support`, `four_players_coop`, `gate_elites`, `gate_elites_coop`, `health_points`, `monster_rewards`, `projectile_terrain`, `network_research_coop`, `support_rite_responses`, `regular_enemy_responses`, `regular_enemy_responses_coop`, `combat_vitals_baseline` |
| incoming_player_hit | `incoming_player_hit.gd`, `incoming_player_hit.gd.uid` | `dev02_lifecycle`, `brambleknot_suspend`, `rootwrought_suspend`, `seamroot_suspend`, `huskwhorl_suspend`, `cinderbole_suspend`, `thornweft_suspend`, `chorusreed_suspend`, `sporemidden_suspend`, `wiltshade_suspend`, `lanternmaw_suspend`, `expedition_statistics`, `ce04_spirit`, `ce04_spirit_coop`, `ce04_spirit_party`, `shared_affinity_party`, `shared_affinity_status`, `brambleknot_live`, `pollenveil_live`, `mouldmass_live`, `wickerthorn_live`, `mantlefern_live`, `rootwrought_live`, `rootwrought_live_coop`, `seamroot_live`, `seamroot_live_coop`, `huskwhorl_live`, `huskwhorl_live_coop`, `cinderbole_live`, `cinderbole_live_coop`, `thornweft_live`, `thornweft_live_coop`, `chorusreed_live`, `chorusreed_live_coop`, `sporemidden_live`, `sporemidden_live_coop`, `wiltshade_live`, `wiltshade_live_coop`, `lanternmaw_live`, `lanternmaw_live_coop`, `ec01_affinity_cards`, `ct05_oracle`, `ct01_warden`, `ct04_reaper`, `cr05_native_grafts`, `world_snapshot_codec`, `cr04b_wood`, `cr04a_vital`, `cr04a_water`, `cr04a_fire`, `experimental_terrain_coop`, `expedition_forfeiture`, `expedition_forfeiture_coop`, `guarded_expedition`, `guarded_expedition_coop`, `boss_coop`, `boss_phase_fights`, `combat_animation`, `combat_readability_coop`, `four_players_coop`, `gate_elites`, `gate_elites_coop`, `health_points`, `loot_revival`, `loot_revival_coop`, `projectile_terrain`, `support_rite_responses`, `regular_enemy_responses`, `regular_enemy_responses_coop`, `combat_vitals_baseline` |
| expedition_continuation | `expedition_continuation.gd`, `expedition_continuation.gd.uid`, `expedition_suspend_codec.gd`, `expedition_suspend_codec.gd.uid`, `tests/support/suspended_process.gd`, `tests/support/suspended_process.gd.uid` | `inventory_custody_coop`, `inventory_custody_party`, `dev02_lifecycle`, `drowned_coop`, `drowned_party`, `drowned_suspend`, `matriarch_coop`, `matriarch_party`, `matriarch_suspend`, `bloom_coop`, `bloom_party`, `bloom_suspend`, `orchard_coop`, `orchard_party`, `orchard_suspend`, `expedition_suspend`, `enemy_framework_suspend`, `nightbloom_suspend`, `brambleknot_suspend`, `pollenveil_suspend`, `mouldmass_suspend`, `wickerthorn_suspend`, `mantlefern_suspend`, `rootwrought_suspend`, `coilpod_suspend`, `seamroot_suspend`, `huskwhorl_suspend`, `cinderbole_suspend`, `thornweft_suspend`, `chorusreed_suspend`, `gravegraft_suspend`, `sporemidden_suspend`, `wiltshade_suspend`, `lanternmaw_suspend`, `hookthief_suspend`, `wild_flora_coop`, `wild_flora_party`, `staff_attacks_coop`, `living_bulwark`, `maul_attacks_coop`, `briar_disc_attacks`, `graft_talon_attacks`, `scythe_echo_attacks`, `bloom_bell_attacks`, `omen_lantern_attacks`, `chorus_lyre_attacks`, `threadbloom`, `threadbloom_coop`, `neural_arena_reconcile_coop`, `candidate_release_party`, `guarded_lifecycle`, `expedition_forfeiture`, `persistence_save_access`, `disconnected_party_coop`, `thief_escape_coop` |
| expedition_participation | `expedition_participation.gd`, `expedition_participation.gd.uid` | `boss_health_hud`, `drowned_suspend`, `matriarch_suspend`, `bloom_suspend`, `orchard_suspend`, `expedition_suspend`, `enemy_framework_suspend`, `nightbloom_suspend`, `brambleknot_suspend`, `pollenveil_suspend`, `mouldmass_suspend`, `wickerthorn_suspend`, `mantlefern_suspend`, `rootwrought_suspend`, `coilpod_suspend`, `seamroot_suspend`, `huskwhorl_suspend`, `cinderbole_suspend`, `thornweft_suspend`, `chorusreed_suspend`, `gravegraft_suspend`, `sporemidden_suspend`, `wiltshade_suspend`, `lanternmaw_suspend`, `hookthief_suspend`, `wild_flora_coop`, `wild_flora_party`, `wild_flora_harvest`, `legacy_departure_rejoin`, `legacy_departure_outcomes`, `expedition_results_rejoin`, `expedition_statistics`, `ce02_thorn_coop`, `ce02_thorn_party`, `shared_affinity_party`, `actor_presentation`, `ec01_affinity_cards_party`, `ec01_affinity_cards`, `cr05_native_grafts`, `world_snapshot_codec`, `experimental_terrain_coop`, `guarded_lifecycle`, `guarded_lifecycle_coop`, `expedition_forfeiture`, `expedition_forfeiture_coop`, `guarded_expedition`, `guarded_expedition_coop`, `expedition_track`, `expedition_track_coop`, `four_players_coop`, `loot_revival`, `loot_revival_coop`, `menu_coop`, `monster_rewards`, `party_ready`, `party_ready_coop`, `shrines_hits`, `expedition_participation`, `network_action_identity` |
| network_session | `network_session.gd`, `network_session.gd.uid`, `session_world.gd`, `session_world.gd.uid`, `network_contract.gd`, `network_contract.gd.uid`, `network_action_identity.gd`, `network_action_identity.gd.uid` | `inventory_custody_coop`, `inventory_custody_party`, `dev02_lifecycle`, `drowned_coop`, `drowned_party`, `matriarch_coop`, `matriarch_party`, `bloom_coop`, `bloom_party`, `orchard_coop`, `orchard_party`, `expedition_suspend`, `botanical_elites_coop`, `botanical_elites_party`, `wild_flora_coop`, `wild_flora_party`, `rejoin_card_coop`, `legacy_departure_rejoin`, `expedition_results_rejoin`, `staff_attacks`, `staff_attacks_coop`, `maul_attacks_coop`, `vine_bow_attacks`, `briar_disc_attacks`, `threadbloom_coop`, `character_customization`, `character_customization_coop`, `ce04_void`, `ce04_void_coop`, `ce04_void_party`, `ce04_spirit`, `ce04_spirit_coop`, `ce04_spirit_party`, `ce04_storm`, `ce04_storm_coop`, `ce04_storm_party`, `ce03_vital`, `ce03_vital_coop`, `ce03_vital_party`, `ce03_wood`, `ce03_wood_coop`, `ce03_wood_party`, `ce03_water`, `ce03_water_coop`, `ce03_water_party`, `ce02_fire`, `ce02_fire_coop`, `ce02_fire_party`, `ce02_frost`, `ce02_frost_coop`, `ce02_frost_party`, `ce02_thorn_coop`, `ce02_thorn_party`, `guest_replication`, `world_replication`, `neural_arena_reconcile_coop`, `brambleknot_live_coop`, `pollenveil_live_coop`, `mouldmass_live_coop`, `wickerthorn_live_coop`, `mantlefern_live_coop`, `rootwrought_live_coop`, `coilpod_live_coop`, `seamroot_live_coop`, `huskwhorl_live_coop`, `cinderbole_live_coop`, `thornweft_live_coop`, `chorusreed_live_coop`, `gravegraft_live_coop`, `sporemidden_live_coop`, `wiltshade_live_coop`, `lanternmaw_live_coop`, `enemy_framework_mixed_party`, `modern_gameplay_cutover`, `ec01_affinity_cards_party`, `ec01_affinity_cards`, `world_snapshot_codec`, `cr02_mode_coop`, `cr02_definitions_mismatch`, `experimental_terrain_coop`, `guarded_lifecycle`, `guarded_lifecycle_coop`, `expedition_forfeiture`, `expedition_forfeiture_coop`, `guarded_expedition`, `guarded_expedition_coop`, `ability_aim`, `four_players_coop`, `heart_awakening_coop`, `menu_coop`, `network_presentation`, `network_settings`, `expedition_participation`, `network_session`, `network_contract`, `network_action_identity`, `network_contract_coop` |

## Existing game dispatcher functions

`game.gd` is currently shared by most mechanics. Body-only edits use the function ownership below. Shared declarations broaden affected coverage; Full runs require an explicit major-release request. Unmapped inputs must be classified before validation. This is a conservative bridge until the dispatcher is separated into smaller services.

| Function | Systems |
|---|---|
| `_act` | foundation, garden, gate_access, hex_terrain, loot, persistence_operations, terrain |
| `_affinity_checkpoint_command` | expeditions, affinity_cards |
| `_apply_loadout_action` | classes, characters, weapons, items |
| `_apply_pending_kill_rewards` | loot, bounded_brood, items |
| `_apply_run_kill_reward` | loot, bounded_brood, items |
| `_capture_pending_departure` | departure_settlement, expedition_statistics, inventory_custody, garden_returns |
| `_continuable` | expedition_continuation |
| `_cycle_slot` | weapons, items |
| `_defers_kill_profiles` | loot |
| `_donate_part` | items, garden |
| `_drop_inventory_stack` | loot, items |
| `_exit_tree` | foundation, solo_menu_pause |
| `_experimental_spawn_reachable` | hex_terrain, terrain |
| `_finish_combat` | wild_flora, loot, enemies, expeditions, classes |
| `_finish_title_return` | menus, connection_flow, persistence_operations, persistence_authorization, persistence_recovery_plan, persistence_save_access, characters, developer_garden, expeditions, garden |
| `_garden_action` | foundation, affinity_cards |
| `_garden_invite_status` | network_session, menus, connection_flow, expedition_continuation |
| `_handle_ui_request` | gameplay_ui, garden_feature_ui, seeds, expedition_grafts, affinity_cards, network_session, party_ui, life |
| `_init` | foundation |
| `_input` | foundation |
| `_kill_reward_identity` | loot |
| `_notification` | foundation |
| `_observe_framework_contact` | enemy_framework_live, arena_combat_bridge, enemy_attack_execution |
| `_offer_monster` | garden_stations, items, knowledge |
| `_physics_process` | foundation, solo_menu_pause |
| `_pickup_inventory_drop` | loot, items |
| `_plan_essence_debit` | expedition_wallet |
| `_process` | boss_health_hud, lantern_bait, wild_flora, foundation, affinity_cards, class_balance, combat_builds, world_guidance, world_presentation, garden_view_ports, actor_presentation, solo_menu_pause |
| `_publish_kill_reward_notices` | loot |
| `_purchase_expedition_graft` | expedition_grafts |
| `_queue_monster_reward` | loot, bounded_brood, items |
| `_ready` | foundation, world_presentation, actor_presentation |
| `_reclaim_seed` | garden_stations, seeds, items |
| `_recover_pouch` | life |
| `_refuse_unowned_world` | persistence_operations, persistence_authorization, persistence_recovery_plan, persistence_save_access, menus, characters, developer_garden, connection_flow |
| `_report_guest_projection` | persistence_operations, connection_flow, characters, expeditions, garden |
| `_resolve_departure_settlement` | departure_settlement |
| `_select_class` | classes, characters, weapons |
| `_stop_guarded_session` | menus, persistence_operations |
| `_sync_solo_menu_pause` | solo_menu_pause |
| `_unhandled_input` | foundation |
| `_unhandled_key_input` | foundation, affinity_cards, garden_view_ports |
| `act` | foundation |
| `action_feedback` | persistence_operations |
| `activate_checkpoint` | expeditions, gate_access |
| `actor_profile_scope` | persistence_operations, characters |
| `add_player` | foundation |
| `affinity_checkpoint_action` | expeditions, affinity_cards |
| `apply_cultivation_change` | garden_development, garden_cultivation_structures, cultivation_growth, persistence_operations |
| `apply_world_snapshot` | world_snapshot, presentation, life, guest_replication |
| `at_garden_altar` | seeds |
| `at_garden_station` | knowledge, garden_stations |
| `at_graft_altar` | seeds |
| `at_heart` | knowledge |
| `at_weapon_gate` | foundation |
| `attack_animation_snapshot` | player_weapon_actions, presentation, ranged_release, warden_progression, weapon_attacks, ranger_progression, world_snapshot |
| `attack_hints_snapshot` | manifestations, boss_lair_fights, combat_affinity_contracts, core_combat, enemy_attack_execution, enemy_attack_plan, enemy_framework_live, developer_testing_arena, expedition_pressure, glasscap_feints, presentation, thorn_affinity, warden_progression, world_snapshot, sustained_support, committed_front_trail |
| `attract_loot` | loot |
| `available_parts` | weapons |
| `award_combat_progress` | loot |
| `bound_position` | terrain |
| `campaign_snapshot` | boss_health_hud, foundation, sustained_support, committed_front_trail, bloom_encounter, matriarch_encounter, drowned_encounter, expedition_grafts, world_snapshot |
| `can_see_item_drop` | loot |
| `can_use_returning_root` | wild_flora, items |
| `can_vault` | terrain |
| `checkpoint_all_ready` | expeditions |
| `checkpoint_card_data` | expeditions, affinity_cards |
| `clear_floor_effects` | expeditions, expedition_continuation |
| `clear_spawn` | terrain |
| `close_flow_for` | expeditions, connection_flow |
| `close_planting_picker` | seeds |
| `close_run_flow_panel` | expeditions |
| `closest_enemy` | enemies, directional_cover |
| `combat_build` | weapons, classes, expeditions, combat, combat_builds, expedition_continuation |
| `combat_events_snapshot` | presentation |
| `combat_pose` | presentation |
| `configure_gameplay_ui` | gameplay_ui, wilds_bestiary, menu_layout, settings, menus, classes, garden_interactions, garden_view_ports, actor_presentation |
| `configure_keys` | settings |
| `connection_accepted` | foundation |
| `connection_rejected` | foundation |
| `current_mutations` | enemies |
| `cycle_slot` | weapons |
| `death_events_snapshot` | corpse_reanimation, presentation |
| `dodge_player` | combat, affinity_cards, player_cooldowns, combat_builds |
| `donate_part` | seeds |
| `drop_inventory_stack` | loot |
| `emit_combat_event` | presentation |
| `emit_weapon_attack` | presentation |
| `encounter_cleared` | expeditions, encounter_roster |
| `encounter_health` | combat_balance_preview, enemy_balance, expeditions |
| `enemy_contact_point` | combat |
| `enemy_health` | encounter_roster, combat, world_snapshot |
| `enemy_name` | enemies |
| `enemy_position` | enemies |
| `expedition_stat_identity` | expedition_statistics |
| `extraction_checkpoint_open` | expeditions |
| `finish_combat` | loot, enemies, expeditions, classes |
| `flush_kill_rewards` | loot |
| `garden_action` | characters, ability_aim, core_combat, cultivation_growth, foundation, persistence_operations |
| `garden_snapshot` | foundation |
| `graft_altar_open` | seeds, expedition_grafts, expedition_participation, world_presentation |
| `graft_feedback` | weapons |
| `graft_menu_data` | weapons |
| `grant_run_essence` | expedition_wallet, loot |
| `guarded_growth_tick` | persistence_operations |
| `guest_combat_events` | presentation, guest_replication |
| `guest_projection_status` | expedition_continuation, inventory_custody, persistence_operations, connection_flow, characters, expeditions, garden |
| `handle_altar_action` | seeds |
| `handle_inventory_action` | items, weapons, seeds, loot |
| `handle_loadout_action` | weapons, classes, items |
| `harvest_wild_flora` | wild_flora, lantern_bait |
| `heart_awakened` | knowledge, garden_development, network_session, expeditions |
| `heart_state` | knowledge |
| `inventory_drop_list` | loot |
| `inventory_floor_snapshot` | items |
| `inventory_snapshot` | items |
| `inventory_ui_data` | items, inventory_custody |
| `is_practice_world` | developer_testing_arena |
| `lantern_lures_view` | lantern_bait, wild_flora, world_snapshot, guest_replication |
| `living_scout_count` | enemies, encounter_roster |
| `loadout_ui_data` | player_build_ui, gameplay_ui, classes, weapons, items, affinity_cards, expedition_grafts, life |
| `local_player_id` | menus |
| `make_scout` | combat_balance_preview, encounter_roster, enemies, enemy_attack_plan, enemy_balance |
| `mark_checkpoint_ready` | expeditions, affinity_cards |
| `milestone_message` | expeditions |
| `monster_cargo_limit` | knowledge |
| `monster_loot_tags` | loot, bounded_brood, items |
| `move_player` | terrain, sustained_support, committed_front_trail |
| `nearby_plot` | foundation |
| `nearest_inventory_drop` | loot |
| `nearest_visible_inventory_drop` | loot |
| `nearest_wild_player` | foundation |
| `next_monster_part` | foundation, garden_stations, knowledge |
| `next_part` | seeds |
| `offer_monster` | seeds, garden_stations, knowledge, items |
| `open_checkpoint_cards` | expeditions, combat_affinity_contracts, ui_copy, affinity_cards |
| `open_deposit_menu` | wild_flora, items |
| `open_garden_altar` | seeds |
| `open_gate_preparation` | expeditions |
| `open_graft_menu` | weapons |
| `open_heart_tree` | knowledge |
| `open_planting_picker` | seeds |
| `party_travel_state` | expeditions |
| `persist_loadout` | weapons |
| `pickup_inventory_drop` | loot |
| `player_snapshot` | foundation, affinity_cards, world_snapshot |
| `prepare_guarded_exit` | inventory_custody, persistence_operations, menus, expeditions |
| `prepare_resumed_enemy_framework` | boss_health_hud, drowned_encounter, matriarch_encounter, bloom_encounter, sonic_relay, runner_path, expanding_wave, enemy_framework_live, expedition_continuation, encounter_roster, persistence_operations |
| `present_checkpoint_cards` | expeditions |
| `progression_ui_data` | progression_ui, gameplay_ui, classes, knowledge, seeds, garden, items |
| `publish_character` | foundation |
| `publish_combat_event` | combat, connection_flow |
| `publish_expedition_results` | expedition_statistics |
| `receive_archive` | living_archive, network_session |
| `receive_character` | foundation, inventory_custody |
| `receive_combat_event` | foundation, guest_replication |
| `receive_details` | foundation, guest_replication |
| `receive_expedition_result` | expedition_statistics, network_session |
| `receive_message` | foundation |
| `receive_state` | foundation, encounter_roster |
| `receive_vitals` | foundation, guest_replication |
| `reclaim_seed` | seeds, garden_stations |
| `reclamation_cost` | seeds |
| `reclamation_species` | seeds |
| `record_character` | persistence_operations |
| `record_enemy_death` | drowned_encounter, matriarch_encounter, bloom_encounter, corpse_reanimation, manifestations, enemies, loot, encounter_roster, sustained_support, committed_front_trail, bounded_brood, items |
| `record_settlement_metric` | diagnostics, expeditions |
| `recover_departure_cleanup` | persistence_operations, departure_settlement, loot |
| `recover_pouch` | life |
| `refresh_feedback` | persistence_operations, presentation, garden_development |
| `register_character` | foundation |
| `release_slot` | foundation |
| `renew_legacy_slot` | persistence_operations, developer_testing_arena |
| `request_abandon_run` | expeditions |
| `request_action` | foundation |
| `request_dodge` | foundation |
| `request_garden_action` | foundation, inventory_custody |
| `request_host_session` | gameplay_ui, network_session, menus, connection_flow |
| `request_ip_join` | menus |
| `request_main_menu` | menus |
| `request_wild_flora` | wild_flora, lantern_bait |
| `reset_encounter` | drowned_encounter, matriarch_encounter, bloom_encounter, expeditions, encounter_composition, encounter_roster, lantern_bait, hex_terrain, terrain, expedition_continuation |
| `restore_class_loadout` | weapons |
| `restore_expedition_runtime` | wild_flora, expeditions, persistence_operations |
| `resume_checkpoint_if_ready` | expeditions |
| `return_to_main_menu` | foundation, inventory_custody |
| `revive_player` | life, persistence_operations |
| `roll_kill_trophy` | loot, bounded_brood, items |
| `roll_monster_item` | loot |
| `run_altar_save` | persistence_operations |
| `run_guarded_action` | persistence_operations |
| `run_heart_save` | persistence_operations |
| `run_summary_ui_data` | player_build_ui, gameplay_ui, classes, weapons, items, affinity_cards, expedition_grafts, life, expedition_continuation |
| `run_wallet` | expeditions, affinity_cards, expedition_wallet |
| `save_action_profile` | characters, persistence_operations |
| `save_and_quit` | expedition_continuation |
| `save_guest_projection` | inventory_custody, characters, persistence_operations, connection_flow |
| `save_local_character` | foundation |
| `save_progress` | foundation |
| `save_session_garden` | persistence_operations |
| `scout_snapshot` | enemies, encounter_roster |
| `seed_reserve` | seeds, inventory_custody |
| `select_attack_target` | combat |
| `select_class` | classes, weapons, characters |
| `selected_donation` | seeds |
| `selected_offering` | seeds, garden_stations, knowledge |
| `selected_seed` | seeds |
| `send_action` | wild_flora, lantern_bait, foundation |
| `send_altar_action` | seeds |
| `send_committed_profile` | characters, connection_flow |
| `send_expedition_result` | expedition_statistics, network_session |
| `send_expedition_state` | connection_flow, expeditions, life, world_snapshot |
| `send_garden_action` | foundation |
| `send_inventory_action` | items |
| `send_travel_ready` | expeditions |
| `send_wild_flora_harvest` | wild_flora, lantern_bait |
| `settle_expedition_rewards` | loot, persistence_operations, garden_returns, expedition_statistics, inventory_custody |
| `shared_parts_snapshot` | weapons |
| `show_garden_altar` | seeds |
| `show_gate_preparation` | expeditions |
| `show_graft_menu` | weapons |
| `show_heart_tree` | knowledge |
| `show_planting_picker` | seeds |
| `skill_area_targets` | classes |
| `skill_line_targets` | classes |
| `snapshot_expedition_runtime` | wild_flora, expeditions, persistence_operations |
| `start_encounter` | wild_flora, lantern_bait, expeditions, expedition_grafts, expedition_participation |
| `stored_counts` | weapons |
| `submit_charge_edge` | weapon_attacks, player_weapon_actions, combat, network_session, world_snapshot |
| `submit_combat` | foundation |
| `submit_motion` | foundation |
| `submit_movement` | foundation |
| `tell` | presentation |
| `tell_profile_action` | persistence_operations, connection_flow, characters, expeditions, garden |
| `tick_enemies` | boss_health_hud, enemies, enemy_tactics, enemy_attack_execution, enemy_framework_live |
| `update_combat_tracking` | enemies |
| `update_garden_altar` | seeds |
| `update_pressure` | enemies |
| `upgrade_checkpoint_open` | expeditions |
| `use_heart_research` | knowledge |
| `wallet_for` | expedition_wallet |
| `weapon_effect_color` | presentation |
| `weapon_stats` | weapons, classes, expeditions, combat, combat_builds |
| `wild_entry` | expeditions |
| `wild_flora_view` | wild_flora |
| `world_direction` | terrain |

## Scoped integration wiring

The untouched dispatcher/file remainder keeps its original coverage. These exact fragments and their source locations have the following additional consumers.

| Location | Region | Systems |
|---|---|---|
| `game.gd::_pickup_inventory_drop` | collection_feedback | collection_feedback, inventory_custody, items |
| `game.gd::receive_message` | collection_feedback | collection_feedback |
| `game.gd::tell` | collection_feedback | collection_feedback |
| `game.gd::harvest_wild_flora` | collection_feedback | collection_feedback, inventory_custody, items |
| `game.gd::_act` | collection_feedback | collection_feedback, inventory_custody, items |
| `game.gd::_act` | crop_card_harvest | garden_care, garden_interactions |
| `game.gd::attack_hints_snapshot` | cinder_pose_hints | cinderbole_presentation, world_snapshot, guest_replication, world_presentation |
| `game.gd::attack_hints_snapshot` | nightbloom_aim_hints | nightbloom_presentation, world_snapshot, guest_replication, world_presentation |
| `game.gd::attack_hints_snapshot` | botanical_mantle_hints | directional_cover, world_snapshot, guest_replication, world_presentation |
| `game.gd::attack_hints_snapshot` | botanical_wicker_hints | stationary_opening, world_snapshot, guest_replication, world_presentation |
| `game.gd::campaign_snapshot` | boss_reveal_comment | boss_health_hud |
| `game.gd::campaign_snapshot` | boss_reveal_flag | boss_health_hud, world_snapshot, guest_replication |
| `game.gd::campaign_snapshot` | botanical_pollen | sustained_support, enemy_framework_live, world_snapshot, guest_replication, world_presentation |
| `game.gd::tick_enemies` | boss_reveal_observe | boss_health_hud |
| `game.gd::prepare_resumed_enemy_framework` | boss_reveal_saved | boss_health_hud, expedition_continuation |
| `game.gd::_queue_monster_reward` | ar08_lifecycle_1 | player_lifecycle |
| `game.gd::_purchase_expedition_graft` | ar07_vitals_1 | player_vitals |
| `game.gd::show_graft_menu` | ga01a_1 | expedition_grafts |
| `game.gd::_select_class` | ar07_vitals_1 | player_vitals |
| `game.gd::save_guest_projection` | ct01_whole_xp_0 | classes, connection_flow, characters, persistence_operations |
| `game.gd::receive_character` | ct01_whole_xp_0 | classes, connection_flow, characters, persistence_operations |
| `game.gd::_apply_loadout_action` | ct02_0 | weaver_progression, warden_progression, combat_affinity_contracts |
| `game.gd::dodge_player` | botanical_mantle_root | directional_cover, player_hit_conditions, player_cooldowns |
| `game.gd::dodge_player` | foot_scuff | presentation |
| `game.gd::move_player` | ct03_ranger_1 | terrain, ranger_progression, sustained_support |
| `game.gd::move_player` | cr04c_spirit_0 | spirit_affinity, combat_affinity_contracts, world_snapshot |
| `game.gd::move_player` | cr04c_spirit_1 | spirit_affinity, combat_affinity_contracts, world_snapshot |
| `game.gd::_garden_action` | extraction_vote_reply | knowledge, departure_settlement, expedition_participation, party_ui |
| `game.gd::_garden_action` | ar08_lifecycle_1 | player_lifecycle |
| `game.gd::_process` | boss_reveal_binding | boss_health_hud, guest_replication |
| `game.gd::_process` | guarded_session_heartbeat | persistence_operations, menus, connection_flow |
| `game.gd::_process` | guarded_legacy_heartbeat | persistence_operations, menus, connection_flow |
| `game.gd::at_weapon_gate` | ar08_lifecycle_1 | player_lifecycle |
| `game.gd::at_weapon_gate` | experimental_terrain_1 | hex_terrain, terrain, garden, persistence_operations |
| `game.gd::at_weapon_gate` | gate_range | gate_access |
| `game.gd::resume_checkpoint_if_ready` | gate_range | gate_access |
| `game.gd::_affinity_checkpoint_command` | ar07_vitals_1 | player_vitals |
| `game.gd::_affinity_checkpoint_command` | ar03_wallet_reroll_debit | expedition_wallet, affinity_cards |
| `game.gd::run_guarded_action` | ar04_departure_result | departure_settlement |
| `game.gd::settle_expedition_rewards` | archive_departure | living_archive, departure_settlement, expedition_statistics, inventory_custody, garden_returns |
| `game.gd::settle_expedition_rewards` | ar05_reward_lifecycle | loot |
| `game.gd::settle_expedition_rewards` | ar04_departure_staging | departure_settlement |
| `game.gd::prepare_guarded_exit` | ar05_reward_lifecycle | loot |
| `game.gd::prepare_guarded_exit` | ar04_departure_exit | departure_settlement |
| `game.gd::add_player` | ar03_wallet_initialization | expedition_wallet |
| `game.gd::add_player` | preview_starting_capacity | combat_balance_preview |
| `game.gd::_physics_process` | orchard_cage_movement | orchard_encounter, terrain, actor_collision, expedition_continuation, guest_replication, world_snapshot |
| `game.gd::_physics_process` | build_camera_input | garden_development, gameplay_ui |
| `game.gd::_physics_process` | ar05_reward_lifecycle | loot |
| `game.gd::_physics_process` | ct02_0 | weaver_progression, warden_progression, combat_affinity_contracts |
| `game.gd::_physics_process` | cr04c_spirit_0 | spirit_affinity, combat_affinity_contracts, world_snapshot |
| `game.gd::_physics_process` | wood_affinity_1 | wood_affinity, combat_affinity_contracts |
| `game.gd::_physics_process` | thorn_tick | thorn_affinity, combat_affinity_contracts |
| `game.gd::_physics_process` | growth_balance | cultivation_growth |
| `game.gd::update_pressure` | reinforcement_service | expedition_pressure |
| `game.gd::at_garden_station` | starting_archive | garden_stations, knowledge |
| `game.gd::at_garden_station` | ar08_lifecycle_1 | player_lifecycle |
| `game.gd::at_garden_station` | experimental_terrain_1 | hex_terrain, terrain, garden, persistence_operations |
| `game.gd::at_garden_station` | station_access | garden_stations |
| `game.gd::reclaim_seed` | guarded_garden_actions | persistence_operations, seeds, garden_stations |
| `game.gd::reclaim_seed` | guarded_gameplay_writer | persistence_operations |
| `game.gd::reclaim_seed` | station_access | garden_stations |
| `game.gd::select_class` | guarded_garden_actions | persistence_operations, classes, weapons, characters, ui_copy, garden_cinematics, garden_heart_view |
| `game.gd::select_class` | guarded_gameplay_writer | persistence_operations |
| `game.gd::select_class` | ui_copy | ui_copy |
| `game.gd::handle_loadout_action` | guarded_garden_actions | persistence_operations, weapons, classes, items, class_tree_access, warden_progression, ui_copy, garden_cinematics, garden_heart_view |
| `game.gd::handle_loadout_action` | guarded_gameplay_writer | persistence_operations |
| `game.gd::handle_loadout_action` | class_tree_stations | class_tree_access |
| `game.gd::handle_loadout_action` | display_learned_warden_node | warden_progression |
| `game.gd::handle_loadout_action` | ui_copy | ui_copy |
| `game.gd::current_mutations` | enemy_attack_plan | enemy_attack_plan |
| `game.gd::reset_encounter` | botanical_wicker_perch | stationary_opening, encounter_composition, terrain |
| `game.gd::reset_encounter` | ar05_reward_lifecycle | loot |
| `game.gd::reset_encounter` | experimental_certified_leader | hex_terrain, terrain |
| `game.gd::reset_encounter` | experimental_floor_diagnostic | hex_terrain, terrain |
| `game.gd::reset_encounter` | experimental_terrain_3 | hex_terrain, terrain, garden, persistence_operations |
| `game.gd::reset_encounter` | cb06_2 | enemy_balance |
| `game.gd::send_garden_action` | cleanup_feedback | persistence_operations |
| `game.gd::send_garden_action` | class_aim_log | ability_aim |
| `game.gd::send_garden_action` | core_cast_log | core_combat |
| `game.gd::_finish_combat` | preview_ranged_threshold | combat_balance_preview |
| `game.gd::_finish_combat` | vitals_ranged_observation | combat_vitals |
| `game.gd::_finish_combat` | vitals_ranged_threshold | combat_vitals |
| `game.gd::emit_combat_event` | strike_point | presentation |
| `game.gd::emit_combat_event` | rupture_damage_cue | presentation |
| `game.gd::emit_combat_event` | ct01_0 | warden_progression, classes, combat_affinity_contracts, expedition_continuation |
| `game.gd::emit_combat_event` | guarded_expedition | persistence_operations, presentation, expedition_sustain, core_combat, warden_progression |
| `game.gd::emit_combat_event` | cb07_2 | expedition_sustain |
| `game.gd::emit_combat_event` | core_shape_payload | core_combat |
| `game.gd::emit_combat_event` | subclass_release_label | warden_progression |
| `game.gd::emit_combat_event` | authored_core_label | core_combat |
| `game.gd::request_ip_join` | experimental_coop_1 | hex_terrain, terrain, connection_flow, garden |
| `game.gd::request_ip_join` | experimental_terrain_1 | hex_terrain, terrain, garden, persistence_operations |
| `game.gd::request_ip_join` | in_world_join_endpoint | connection_flow |
| `game.gd::_ready` | experimental_terrain_1 | hex_terrain, terrain, garden, persistence_operations |
| `game.gd::_ready` | shared_menu_button_roots | menu_layout |
| `game.gd::_ready` | event_audio_node | event_audio |
| `game.gd::_ready` | soundscape_lifetime | soundscape |
| `game.gd::_ready` | developer_game_settings | developer_garden |
| `game.gd::restore_class_loadout` | ar07_vitals_1 | player_vitals |
| `game.gd::_init` | preview_guest_storage | combat_balance_preview |
| `session_world.gd` | coop_connection_phase | connection_flow |
| `ui/gameplay/gameplay_ui.tscn` | field_guide_resource | field_guide, gameplay_ui |
| `ui/gameplay/gameplay_ui.tscn` | field_guide_panel | field_guide, gameplay_ui |
| `ui/gameplay/gameplay_ui.tscn` | crossing_card_resource | connection_flow |
| `ui/gameplay/gameplay_ui.tscn` | crossing_card_panel | connection_flow |
| `ui/gameplay/gameplay_ui.tscn` | ready_roster_resource | party_ui, gameplay_ui |
| `ui/gameplay/gameplay_ui.tscn` | ready_roster_panel | party_ui, gameplay_ui |
| `ui/gameplay/gameplay_ui.gd` | field_guide_bindings | field_guide, gameplay_ui |
| `ui/gameplay/gameplay_ui.gd` | field_guide_open | field_guide, gameplay_ui |
| `ui/gameplay/gameplay_ui.gd` | field_guide_keyboard_focus | field_guide, gameplay_ui |
| `ui/gameplay/gameplay_ui.gd` | coop_connection_fields | connection_flow |
| `ui/gameplay/gameplay_ui.gd` | coop_connection_mount | connection_flow |
| `ui/gameplay/gameplay_ui.gd` | coop_connection_progress | connection_flow |
| `character_slots.gd` | title_play_summary | title_play |
| `persistence_save_inspection.gd` | title_play_garden | title_play |
| `persistence_save_inspection.gd` | title_play_character | title_play |
| `save_slots.gd` | title_play_summary | title_play |
| `save_slots.gd` | title_play_new_world | title_play |
| `save_slots.gd` | title_play_legacy_new_world | title_play |
| `save_slots.gd` | title_play_new_world_guarded | title_play |
| `save_slots.gd` | title_play_initialize_guarded | title_play |
| `expedition_transitions.gd` | require_awakened_heart | gate_access |
| `assets/terrain_m02/experimental/experiment_garden.gd` | direct_construction_mode | garden_development, gameplay_ui |
| `assets/terrain_m02/experimental/experiment_garden.gd` | direct_construction_button | garden_development, gameplay_ui |
| `assets/terrain_m02/experimental/experiment_garden.gd` | opening_gate_state | gate_access, garden_cinematics, garden_heart_view |
| `assets/terrain_m02/experimental/experiment_garden.gd` | mount_gate_variants | gate_access, garden_cinematics, garden_heart_view |
| `assets/terrain_m02/experimental/experiment_garden.gd` | settled_gate_model | gate_access, garden_cinematics, garden_heart_view |
| `assets/terrain_m02/experimental/experiment_garden.gd` | separate_archive_visibility | gate_access, garden_cinematics, garden_heart_view |
| `assets/terrain_m02/experimental/experiment_garden.gd` | pending_gate_reveal | gate_access, garden_cinematics, garden_heart_view |
| `assets/terrain_m02/experimental/experiment_garden.gd` | reveal_gate_arrival | gate_access, garden_cinematics, garden_heart_view |
| `assets/terrain_m02/experimental/experiment_garden.gd` | settle_gate_reveal | gate_access, garden_cinematics, garden_heart_view |
| `garden_cultivation_world.gd` | collection_yield | collection_feedback |
| `project.godot` | expanded_canvas | menu_layout, gameplay_ui, presentation |
| `world_snapshot.gd` | boss_reveal_decode | boss_health_hud, world_snapshot, guest_replication, network_session |
| `network_contract.gd` | boss_reveal_capability | boss_health_hud, world_snapshot, connection_flow, network_session |
| `network_contract.gd` | garden_interaction_projection | garden_interactions, garden_view_ports, world_snapshot, connection_flow, network_session |
| `encounter_config.gd` | boss_reveal_word | boss_health_hud, world_snapshot |
| `enemy_tactics.gd` | boss_reveal_reset | boss_health_hud, enemy_tactics, expedition_continuation |
| `encounter_roster.gd` | botanical_grave_defeat_proof | corpse_reanimation, encounter_roster, loot, expedition_continuation |
| `encounter_roster.gd` | botanical_grave_slot | corpse_reanimation, encounter_roster, bounded_brood |
| `encounter_roster.gd` | botanical_grave_restore | corpse_reanimation, encounter_roster, loot, expedition_continuation, combat |
| `encounter_roster.gd` | botanical_grave_capture | corpse_reanimation, encounter_roster, expedition_continuation |
| `encounter_roster.gd` | botanical_grave_migrate | corpse_reanimation, encounter_roster, expedition_continuation |
| `encounter_roster.gd` | botanical_wilt_copy_code | manifestations, enemy_framework_live, world_snapshot, guest_replication |
| `encounter_roster.gd` | botanical_lantern_reveal | lantern_bait, encounter_roster, enemy_framework_live, combat, expedition_continuation |
| `encounter_roster.gd` | framework_channel_query | enemy_framework_live, developer_testing_arena, arena_combat_bridge, encounter_roster, expedition_statistics, enemy_move_feedback, world_presentation |
| `outgoing_hit_context.gd` | bloom_anchor_leader | bloom_encounter, combat, encounter_roster |
| `outgoing_hit_context.gd` | bloom_anchor_guardian | bloom_encounter, orchard_encounter, manifestations, combat, encounter_roster |
| `outgoing_hit_context.gd` | orchard_anchor_leader | orchard_encounter, combat, encounter_roster |
| `outgoing_hit_context.gd` | orchard_anchor_tendril | orchard_encounter, combat, encounter_roster, manifestations |
| `outgoing_hit_context.gd` | botanical_wilt_copy_contact | manifestations, encounter_roster, combat, enemy_framework_live |
| `outgoing_hit_context.gd` | botanical_shell_fact | phase_shell, combat, enemy_framework_live, encounter_roster, expedition_statistics |
| `outgoing_hit_context.gd` | framework_channel_fact | enemy_framework_live, developer_testing_arena, arena_combat_bridge, encounter_roster, expedition_statistics |
| `outgoing_hit_context.gd` | framework_channel_result | enemy_framework_live, developer_testing_arena, arena_combat_bridge, encounter_roster, expedition_statistics |
| `outgoing_hits.gd` | botanical_shell_damage | phase_shell, combat, enemy_framework_live, encounter_roster, expedition_statistics |
| `outgoing_hits.gd` | framework_channel_damage | enemy_framework_live, developer_testing_arena, arena_combat_bridge, encounter_roster, expedition_statistics |
| `enemy_redesign_prototype_models.gd` | rootwrought_contact | windfall_presentation, enemy_redesign_models, developer_testing_arena, enemy_framework_live |
| `enemy_redesign_prototype_models.gd` | rootwrought_slam_pose | windfall_presentation, enemy_redesign_models, developer_testing_arena, enemy_framework_live |
| `stage.gd` | boss_reveal_margin | boss_health_hud, world_presentation, drowned_encounter, matriarch_encounter, bloom_encounter, orchard_encounter |
| `stage.gd` | boss_reveal_screen | boss_health_hud, world_presentation, directional_cover, ability_aim |
| `stage.gd` | botanical_hookthief_pose | hookthief_presentation, thief_escape, enemy_redesign_models, world_presentation |
| `stage.gd` | botanical_grave_pose | gravegraft_presentation, corpse_reanimation, enemy_redesign_models, world_presentation |
| `stage.gd` | botanical_wilt_mode | wiltshade_presentation, manifestations, enemy_redesign_models, world_presentation |
| `stage.gd` | botanical_wilt_copy | wiltshade_presentation, manifestations, enemy_redesign_models, guest_replication, world_presentation |
| `stage.gd` | botanical_lantern_cache | lantern_bait, world_presentation |
| `stage.gd` | botanical_sporemidden_pose | husk_presentation, bounded_brood, world_presentation |
| `stage.gd` | botanical_chorus_mode | cantor_presentation, sonic_relay, enemy_redesign_models, world_presentation |
| `stage.gd` | botanical_lantern_pose | lanternmaw_presentation, lantern_bait, enemy_redesign_models, world_presentation, guest_replication |
| `stage.gd` | botanical_seamroot_pose | seamroot_presentation, certified_landing, enemy_redesign_models, world_presentation, guest_replication |
| `stage.gd` | botanical_coilpod_pose | coilpod_presentation, phase_shell, enemy_redesign_models, world_presentation, guest_replication |
| `stage.gd` | botanical_mantle_pose | mantlefern_presentation, directional_cover, enemy_redesign_models, world_presentation, guest_replication |
| `stage.gd` | botanical_cinder_pose | cinderbole_presentation, health_pressure, enemy_framework_live, enemy_redesign_models, world_presentation |
| `stage.gd` | botanical_cinder_cracks | health_pressure, enemy_framework_live, enemy_redesign_models, world_presentation, guest_replication |
| `stage.gd` | botanical_cinder_call | health_pressure, enemy_framework_live, enemy_redesign_models, world_presentation |
| `stage.gd` | botanical_husk_pose | certified_landing, enemy_framework_live, enemy_redesign_models, world_presentation |
| `stage.gd` | botanical_husk_model | certified_landing, enemy_framework_live, enemy_redesign_models, world_presentation, guest_replication |
| `stage.gd` | botanical_wicker_landing | stationary_opening, enemy_redesign_models, world_presentation |
| `stage.gd` | botanical_wicker_pose | wickerthorn_presentation, stationary_opening, enemy_redesign_models, world_presentation, guest_replication |
| `stage.gd` | botanical_mould_pose | committed_front_trail, enemy_framework_live, enemy_redesign_models, world_presentation |
| `stage.gd` | botanical_mould_model | committed_front_trail, enemy_framework_live, enemy_redesign_models, world_presentation, guest_replication |
| `stage.gd` | botanical_pollen_pose | pollenveil_presentation, sustained_support, enemy_framework_live, enemy_redesign_models, world_presentation |
| `stage.gd` | botanical_pollen_model | pollenveil_presentation, sustained_support, enemy_framework_live, enemy_redesign_models, world_presentation, guest_replication |
| `stage.gd` | botanical_bramble_roll | brambleknot_motion, developer_testing_arena, enemy_framework_live, enemy_redesign_models, world_presentation, guest_replication |
| `stage.gd` | botanical_rootwrought_tell | windfall_presentation, developer_testing_arena, enemy_framework_live, enemy_move_feedback, world_presentation |
| `stage.gd` | botanical_rootwrought_contact | windfall_presentation, developer_testing_arena, enemy_framework_live, enemy_move_feedback, world_presentation |
| `combat_effects.gd` | botanical_grave_local | corpse_reanimation, world_presentation, world_snapshot |
| `combat_effects.gd` | botanical_grave_geometry | gravegraft_presentation, corpse_reanimation, enemy_move_feedback, world_presentation, world_snapshot |
| `combat_effects.gd` | botanical_grave_color | gravegraft_presentation, corpse_reanimation, world_presentation, world_snapshot |
| `combat_effects.gd` | botanical_grave_visibility | corpse_reanimation, world_presentation, world_snapshot |
| `combat_effects.gd` | botanical_wilt_link_geometry | manifestations, enemy_move_feedback, world_presentation, world_snapshot |
| `combat_effects.gd` | botanical_wilt_link_countdown | manifestations, world_presentation, world_snapshot |
| `combat_effects.gd` | botanical_wilt_link_visibility | manifestations, world_presentation, world_snapshot |
| `combat_effects.gd` | botanical_runner_path_local | runner_path, world_presentation, world_snapshot |
| `combat_effects.gd` | botanical_runner_path_geometry | thornweft_motion, runner_path, enemy_move_feedback, world_presentation, world_snapshot |
| `combat_effects.gd` | botanical_runner_path_countdown | runner_path, world_presentation, world_snapshot |
| `combat_effects.gd` | botanical_runner_path_color | runner_path, world_presentation, world_snapshot |
| `combat_effects.gd` | botanical_runner_path_visibility | runner_path, world_presentation, world_snapshot |
| `combat_effects.gd` | botanical_rootwrought_wave_countdown | expanding_wave, world_presentation |
| `combat_effects.gd` | botanical_rootwrought_wave_geometry | expanding_wave, enemy_attack_plan, world_presentation |
| `combat_effects.gd` | botanical_rootwrought_wave_color | expanding_wave, world_presentation |
| `combat_effects.gd` | nightbloom_aim_only_skip | nightbloom_presentation, world_presentation |
| `combat_effects.gd` | bramble_pose_skip | brambleknot_motion, world_presentation |
| `combat_effects.gd` | botanical_mantle_pose_skip | directional_cover, world_presentation |
| `combat_effects.gd` | botanical_wicker_pose_skip | stationary_opening, world_presentation |
| `combat_effects.gd` | botanical_mould_wake | committed_front_trail, world_presentation |
| `combat_effects.gd` | botanical_mould_geometry | committed_front_trail, enemy_attack_plan, world_presentation |
| `combat_effects.gd` | botanical_mould_countdown | committed_front_trail, world_presentation |
| `combat_effects.gd` | botanical_mould_color | committed_front_trail, world_presentation |
| `combat_effects.gd` | botanical_mould_alpha | committed_front_trail, world_presentation |
| `combat_effects.gd` | botanical_pollen_perimeter | sustained_support, enemy_framework_live, enemy_attack_plan, world_presentation |
| `combat_effects.gd` | botanical_pollen_countdown | sustained_support, world_presentation |
| `combat_effects.gd` | botanical_pollen_color | sustained_support, world_presentation |
| `combat_effects.gd` | botanical_slam_warning | developer_testing_arena, enemy_framework_live, enemy_attack_plan, enemy_move_feedback, world_presentation |
| `combat_effects.gd` | botanical_slam_countdown | developer_testing_arena, enemy_framework_live, enemy_attack_plan, enemy_move_feedback, world_presentation |
| `garden_water.gd` | saved_garden_layout_1 | garden_development |
| `garden_water.gd` | saved_garden_layout_2 | garden_development |
| `assets/terrain_m02/terrain_natural.gdshader` | drowned_recessed_water_uniform | drowned_encounter, world_presentation |
| `assets/terrain_m02/terrain_natural.gdshader` | drowned_recessed_water_mask | drowned_encounter, world_presentation |
| `assets/terrain_m02/terrain_natural.gdshader` | wilds_habitat_336 | hex_terrain, title_play |
| `assets/terrain_m02/terrain_natural.gdshader` | wilds_surface_334 | hex_terrain |
| `assets/terrain_m02/terrain_natural.gdshader` | wilds_surface_322 | hex_terrain |
| `assets/terrain_m02/terrain_natural.gdshader` | saved_garden_layout_1 | garden_development |
| `assets/terrain_m02/terrain_natural.gdshader` | saved_garden_layout_2 | garden_development |
| `assets/terrain_m02/experimental/experiment_mode.gd` | saved_garden_layout_1 | garden_development, connection_flow |
| `assets/terrain_m02/garden_construction.gd` | hg02__access_9 | garden_development, knowledge |
| `assets/terrain_m02/garden_construction.gd` | hg02_placement_issue_2 | garden_development, knowledge |
| `assets/terrain_m02/garden_construction.gd` | saved_garden_layout_1 | garden_development |
| `assets/terrain_m02/garden_construction.gd` | saved_garden_layout_2 | garden_development |
| `assets/terrain_m02/garden_construction.gd` | saved_garden_layout_3 | garden_development |
| `assets/terrain_m02/garden_construction.gd` | saved_garden_layout_4 | garden_development |
| `assets/terrain_m02/garden_construction.gd` | forest_query_thickets | garden_canopy |
| `assets/terrain_m02/garden_forest_barrier.gd` | query_only_thickets | garden_canopy |
| `assets/terrain_m02/garden_forest_barrier.gd` | query_only_state | garden_canopy |
| `assets/terrain_m02/garden_forest_barrier.gd` | query_only_bind | garden_canopy |
| `assets/terrain_m02/garden_forest_barrier.gd` | query_only_assets | garden_canopy |
| `assets/terrain_m02/garden_forest_barrier.gd` | query_only_begin | garden_canopy |
| `assets/terrain_m02/garden_forest_barrier.gd` | query_only_update | garden_canopy |
| `assets/terrain_m02/garden_expansion.gd` | hg02_release_structure_landmarks_7 | garden_development, knowledge |
| `assets/terrain_m02/garden_expansion.gd` | saved_garden_layout_1 | garden_development |
| `assets/terrain_m02/garden_expansion.gd` | rounded_join_import | garden_canopy |
| `assets/terrain_m02/garden_expansion.gd` | rounded_join_proposal | garden_canopy |
| `affinity_cards.gd` | ar08_lifecycle_1 | player_lifecycle |
| `affinity_cards.gd` | ar08_lifecycle_2 | player_lifecycle |
| `class_tree_access.gd` | ar08_lifecycle_1 | player_lifecycle |
| `class_tree_access.gd` | ar08_lifecycle_2 | player_lifecycle |
| `fire_combat.gd` | ar08_lifecycle_1 | player_lifecycle |
| `native_grafts.gd` | ar08_lifecycle_1 | player_lifecycle |
| `native_grafts.gd` | ar08_lifecycle_2 | player_lifecycle |
| `native_grafts.gd` | ar08_lifecycle_3 | player_lifecycle |
| `oracle_omens.gd` | ar08_lifecycle_1 | player_lifecycle |
| `oracle_omens.gd` | ar08_lifecycle_2 | player_lifecycle |
| `oracle_omens.gd` | ar08_lifecycle_3 | player_lifecycle |
| `oracle_omens.gd` | ar08_lifecycle_4 | player_lifecycle |
| `thorn_affinity.gd` | ar08_lifecycle_1 | player_lifecycle |
| `void_affinity.gd` | ar08_lifecycle_1 | player_lifecycle |
| `combat_vitals.gd` | ar07_vitals_1 | player_vitals |
| `expedition_sustain.gd` | ar07_vitals_1 | player_vitals |
| `expedition_sustain.gd` | ar07_vitals_2 | player_vitals |
| `diagnostic_journal.gd` | ar08_lifecycle_1 | player_lifecycle, diagnostics |
| `diagnostic_journal.gd` | ar08_lifecycle_3 | player_lifecycle, diagnostics |
| `diagnostic_journal.gd` | ar07_vitals_1 | player_vitals, diagnostics |
| `diagnostic_journal.gd` | ar07_vitals_3 | player_vitals, diagnostics |
| `diagnostic_journal.gd` | ar06_cooldown_1 | player_cooldowns, diagnostics |
| `diagnostic_journal.gd` | ar06_cooldown_3 | player_cooldowns, diagnostics |
| `oracle_combat.gd` | ar08_lifecycle_1 | player_lifecycle |
| `oracle_combat.gd` | ar08_lifecycle_2 | player_lifecycle |
| `oracle_combat.gd` | ar08_lifecycle_3 | player_lifecycle |
| `oracle_combat.gd` | ar07_vitals_1 | player_vitals |
| `oracle_combat.gd` | ar07_vitals_2 | player_vitals |
| `oracle_combat.gd` | ar06_cooldown_1 | player_cooldowns |
| `oracle_combat.gd` | ar06_cooldown_2 | player_cooldowns |
| `ranger_combat.gd` | ar08_lifecycle_1 | player_lifecycle |
| `ranger_combat.gd` | ar08_lifecycle_2 | player_lifecycle |
| `ranger_combat.gd` | ar08_lifecycle_3 | player_lifecycle |
| `ranger_combat.gd` | ar08_lifecycle_4 | player_lifecycle |
| `ranger_combat.gd` | ar08_lifecycle_5 | player_lifecycle |
| `ranger_combat.gd` | ar07_vitals_1 | player_vitals |
| `ranger_combat.gd` | ar07_vitals_2 | player_vitals |
| `ranger_combat.gd` | ar06_cooldown_1 | player_cooldowns |
| `ranger_combat.gd` | ar06_cooldown_2 | player_cooldowns |
| `reaper_combat.gd` | ar08_lifecycle_1 | player_lifecycle |
| `reaper_combat.gd` | ar08_lifecycle_2 | player_lifecycle |
| `reaper_combat.gd` | ar08_lifecycle_3 | player_lifecycle |
| `reaper_combat.gd` | ar07_vitals_1 | player_vitals |
| `reaper_combat.gd` | ar07_vitals_2 | player_vitals |
| `reaper_combat.gd` | ar06_cooldown_1 | player_cooldowns |
| `reaper_combat.gd` | ar06_cooldown_2 | player_cooldowns |
| `reaper_combat.gd` | ar06_cooldown_3 | player_cooldowns |
| `reaper_combat.gd` | ar06_cooldown_4 | player_cooldowns |
| `weaver_combat.gd` | ar08_lifecycle_1 | player_lifecycle |
| `weaver_combat.gd` | ar08_lifecycle_2 | player_lifecycle |
| `weaver_combat.gd` | ar08_lifecycle_3 | player_lifecycle |
| `weaver_combat.gd` | ar06_cooldown_1 | player_cooldowns |
| `weaver_combat.gd` | ar06_cooldown_2 | player_cooldowns |
| `weaver_combat.gd` | ar06_cooldown_3 | player_cooldowns |
| `game_transaction.gd` | er01_legacy_capture | expedition_statistics |
| `game_transaction.gd` | receipt_owner | loot |
| `game_transaction.gd` | legacy_capture | loot |
| `game_transaction.gd` | legacy_rollback | loot |
| `game_transaction.gd` | legacy_commit | loot |
| `game_transaction.gd` | guarded_owner | loot |
| `game_transaction.gd` | guarded_capture | loot |
| `game_transaction.gd` | guarded_missing_outcome | loot |
| `game_transaction.gd` | guarded_uncertainty | loot |
| `game_transaction.gd` | guarded_commit | loot |
| `game_transaction.gd` | guarded_rollback | loot |
| `spirit_affinity.gd` | ar08_lifecycle_1 | player_lifecycle |
| `spirit_affinity.gd` | ar08_lifecycle_2 | player_lifecycle |
| `spirit_affinity.gd` | ar08_lifecycle_3 | player_lifecycle |
| `storm_affinity.gd` | ar08_lifecycle_1 | player_lifecycle |
| `storm_affinity.gd` | ar08_lifecycle_3 | player_lifecycle |
| `storm_affinity.gd` | ec01_1 | affinity_cards |
| `wood_affinity.gd` | ar08_lifecycle_1 | player_lifecycle |
| `wood_affinity.gd` | ar08_lifecycle_2 | player_lifecycle |
| `wood_affinity.gd` | ar08_lifecycle_3 | player_lifecycle |
| `wood_affinity.gd` | ar08_lifecycle_4 | player_lifecycle |
| `wood_affinity.gd` | ar08_lifecycle_5 | player_lifecycle |
| `vital_combat.gd` | ar07_vitals_1 | player_vitals |
| `vital_combat.gd` | ar07_vitals_2 | player_vitals |
| `vital_combat.gd` | ar07_vitals_3 | player_vitals |
| `vital_combat.gd` | ar07_vitals_4 | player_vitals |
| `vital_combat.gd` | ar07_vitals_5 | player_vitals |
| `combat_action_events.gd` | ar08_lifecycle_1 | player_lifecycle |
| `combat_action_events.gd` | ar08_lifecycle_2 | player_lifecycle |
| `combat_action_events.gd` | ar08_lifecycle_3 | player_lifecycle |
| `combat_action_events.gd` | ar08_lifecycle_4 | player_lifecycle |
| `combat_action_events.gd` | ar08_lifecycle_5 | player_lifecycle |
| `combat_ruleset.gd` | botanical_offspring_signature | bounded_brood, connection_flow, enemy_framework_live |
| `combat_ruleset.gd` | ga01a_2 | expedition_grafts, combat_affinity_contracts, connection_flow |
| `affinity_build.gd` | ec01_display_1 | combat_affinity_contracts, plant_affinities, ui_copy |
| `affinity_build.gd` | ec01_playtest_1 | combat_affinity_contracts, plant_affinities, ui_copy |
| `affinity_build.gd` | ct05_oracle_1 | oracle_progression, class_tree_access |
| `affinity_build.gd` | ct05_oracle_2 | oracle_progression, class_tree_access |
| `core_footprint.gd` | cr04b_thorn_1 | thorn_affinity, combat_affinity_contracts |
| `warden_tree.gd` | ct01_1 | warden_progression, classes, combat_affinity_contracts |
| `warden_combat.gd` | suspended_expedition_1 | expedition_continuation, player_protection |
| `warden_combat.gd` | suspended_expedition_2 | expedition_continuation, player_protection |
| `warden_combat.gd` | ar08_lifecycle_1 | player_lifecycle |
| `warden_combat.gd` | ar08_lifecycle_2 | player_lifecycle |
| `warden_combat.gd` | ar08_lifecycle_3 | player_lifecycle |
| `warden_combat.gd` | ar08_lifecycle_4 | player_lifecycle |
| `warden_combat.gd` | ar08_lifecycle_6 | player_lifecycle |
| `warden_combat.gd` | ar08_lifecycle_7 | player_lifecycle |
| `warden_combat.gd` | ar08_lifecycle_8 | player_lifecycle |
| `warden_combat.gd` | ar06_cooldown_1 | player_cooldowns |
| `warden_combat.gd` | ar06_cooldown_2 | player_cooldowns |
| `warden_combat.gd` | ar06_cooldown_3 | player_cooldowns |
| `warden_combat.gd` | ar06_cooldown_4 | player_cooldowns |
| `warden_combat.gd` | ct02_2 | weaver_progression, warden_progression, combat_affinity_contracts |
| `warden_combat.gd` | ct01_holdfast_1 | warden_progression, combat, life |
| `warden_combat.gd` | ct01_holdfast_2 | warden_progression, combat, life |
| `warden_combat.gd` | ct01_holdfast_3 | warden_progression, combat, life |
| `warden_combat.gd` | ct01_holdfast_4 | warden_progression, combat, life |
| `warden_combat.gd` | ct01_1 | warden_progression, classes, combat_affinity_contracts |
| `warden_combat.gd` | ct01_4 | warden_progression, classes, combat_affinity_contracts |
| `warden_combat.gd` | ct01_5 | warden_progression, classes, combat_affinity_contracts |
| `warden_combat.gd` | ct01_6 | warden_progression, classes, combat_affinity_contracts |
| `warden_combat.gd` | ct01_12 | warden_progression, classes, combat_affinity_contracts |
| `warden_combat.gd` | ct01_13 | warden_progression, classes, combat_affinity_contracts |
| `warden_combat.gd` | ct01_15 | warden_progression, classes, combat_affinity_contracts |
| `warden_combat.gd` | ct01_16 | warden_progression, classes, combat_affinity_contracts |
| `warden_combat.gd` | ct01_17 | warden_progression, classes, combat_affinity_contracts |
| `network_movement.gd` | matriarch_prediction_mask | matriarch_encounter, guest_replication, world_snapshot, terrain, presentation |
| `network_movement.gd` | ar08_lifecycle_1 | player_lifecycle, presentation |
| `network_movement.gd` | ar08_lifecycle_2 | player_lifecycle, presentation |
| `network_movement.gd` | experimental_coop_1 | hex_terrain, terrain, connection_flow, garden |
| `network_movement.gd` | experimental_coop_2 | hex_terrain, terrain, connection_flow, garden |
| `diagnostics_boot.gd` | experimental_coop_1 | hex_terrain, terrain, connection_flow, garden |
| `diagnostics_boot.gd` | experimental_coop_2 | hex_terrain, terrain, connection_flow, garden |
| `root_ui.gd` | settings_preview_hud_mount | garden_hud |
| `root_ui.gd` | settings_preview_hud_style | garden_hud, settings |
| `root_ui.gd` | satchel_geometry | collection_feedback |
| `root_ui.gd` | collection_anchor | collection_feedback |
| `root_ui.gd` | garden_hud_preloads | garden_hud |
| `root_ui.gd` | garden_hud_control | garden_hud |
| `root_ui.gd` | garden_hud_cleanup | garden_hud |
| `root_ui.gd` | garden_hud_mount | garden_hud |
| `root_ui.gd` | garden_hud_state | garden_hud |
| `root_ui.gd` | garden_hud_world_draw | garden_hud |
| `root_ui.gd` | garden_hud_remove_legacy_draw | garden_hud |
| `root_ui.gd` | boss_hud_field | boss_health_hud |
| `root_ui.gd` | boss_hud_child | boss_health_hud |
| `root_ui.gd` | boss_hud_state | boss_health_hud |
| `root_ui.gd` | unmounted_hud_cleanup | boss_health_hud, gameplay_ui, party_ui, expedition_ui, persistence_operations |
| `root_ui.gd` | wilds_skill_bar_update | gameplay_ui, ability_aim, core_combat, class_skill_icons, affinity_cards |
| `root_ui.gd` | health_pool_4 | health_pool_hud |
| `root_ui.gd` | cb02_root_ui_3_18 | combat_balance_preview |
| `root_ui.gd` | run_summary_shortcut_hint | expedition_summary |
| `root_ui.gd` | floor_view_field | expedition_ui |
| `root_ui.gd` | floor_view_child | expedition_ui |
| `root_ui.gd` | floor_view_state | expedition_ui |
| `root_ui.gd` | party_field | party_ui |
| `root_ui.gd` | party_child | party_ui |
| `root_ui.gd` | party_update | party_ui |
| `party_travel.gd` | ar08_lifecycle_1 | player_lifecycle |
| `party_travel.gd` | ar08_lifecycle_2 | player_lifecycle |
| `party_travel.gd` | ar08_lifecycle_3 | player_lifecycle |
| `party_travel.gd` | ct05_oracle_1 | oracle_progression, class_tree_access |
| `party_travel.gd` | experimental_terrain_1 | hex_terrain, terrain, garden, persistence_operations |
| `party_travel.gd` | guarded_expedition_1 | persistence_operations, expeditions, connection_flow |
| `party_travel.gd` | guarded_expedition_2 | persistence_operations, expeditions, connection_flow |
| `party_travel.gd` | guarded_expedition_3 | persistence_operations, expeditions, connection_flow |
| `party_travel.gd` | hold_range | gate_access |
| `party_travel.gd` | request_range | gate_access |
| `progress.gd` | title_play_fields | title_play |
| `progress.gd` | title_play_read_garden | title_play |
| `progress.gd` | title_play_serialize_save | title_play |
| `progress.gd` | heart_awake_fields_1 | knowledge, garden_development, persistence_operations |
| `progress.gd` | heart_awake_read_garden_4 | knowledge, garden_development, persistence_operations |
| `progress.gd` | heart_awake_read_garden_5 | knowledge, garden_development, persistence_operations |
| `progress.gd` | heart_awake_read_garden_6 | knowledge, garden_development, persistence_operations |
| `progress.gd` | heart_awake_read_garden_7 | knowledge, garden_development, persistence_operations |
| `progress.gd` | heart_awake_save_garden_guarded_8 | knowledge, garden_development, persistence_operations |
| `progress.gd` | heart_awake_serialize_save_9 | knowledge, garden_development, persistence_operations |
| `progress.gd` | heart_awake_serialize_save_10 | knowledge, garden_development, persistence_operations |
| `progress.gd` | suspended_expedition_1 | expedition_continuation |
| `progress.gd` | suspended_expedition_2 | expedition_continuation |
| `progress.gd` | suspended_expedition_3 | expedition_continuation |
| `progress.gd` | archive_retired_recipe | living_archive, seeds |
| `progress.gd` | archive_storage | living_archive |
| `progress.gd` | archive_read_garden | living_archive |
| `progress.gd` | archive_serialize_save | living_archive |
| `progress.gd` | hg06_economy_7 | knowledge, persistence_operations, items |
| `progress.gd` | hg06_economy_6 | knowledge, persistence_operations, items |
| `progress.gd` | hg06_economy_5 | knowledge, persistence_operations, items |
| `progress.gd` | hg06_economy_4 | knowledge, persistence_operations, items |
| `progress.gd` | hg06_economy_3 | knowledge, persistence_operations, items |
| `progress.gd` | hg06_economy_2 | knowledge, persistence_operations, items |
| `progress.gd` | hg06_economy_1 | knowledge, persistence_operations, items |
| `progress.gd` | hg06_economy_0 | knowledge, persistence_operations, items |
| `progress.gd` | hg04_historical_crop_draw_1 | cultivation_growth, garden_care, persistence_operations |
| `progress.gd` | hg04_historical_crop_draw_2 | cultivation_growth, garden_care, persistence_operations |
| `progress.gd` | hg04_historical_crop_draw_3 | cultivation_growth, garden_care, persistence_operations |
| `progress.gd` | hg04_advance_growth_14 | garden_development, cultivation_growth, knowledge, persistence_operations |
| `progress.gd` | hg04_advance_growth_13 | garden_development, cultivation_growth, knowledge, persistence_operations |
| `progress.gd` | hg04__serialize_save_12 | garden_development, cultivation_growth, knowledge, persistence_operations |
| `progress.gd` | hg04__serialize_save_11 | garden_development, cultivation_growth, knowledge, persistence_operations |
| `progress.gd` | hg04_confirm_migration_10 | garden_development, cultivation_growth, knowledge, persistence_operations |
| `progress.gd` | hg04_migration_backup_paths_9 | garden_development, cultivation_growth, knowledge, persistence_operations |
| `progress.gd` | hg04__read_garden_8 | garden_development, cultivation_growth, knowledge, persistence_operations |
| `progress.gd` | hg04__read_garden_7 | garden_development, cultivation_growth, knowledge, persistence_operations |
| `progress.gd` | hg04__read_garden_6 | garden_development, cultivation_growth, knowledge, persistence_operations |
| `progress.gd` | hg04__read_garden_5 | garden_development, cultivation_growth, knowledge, persistence_operations |
| `progress.gd` | hg04__read_garden_4 | garden_development, cultivation_growth, knowledge, persistence_operations |
| `progress.gd` | hg04__read_garden_3 | garden_development, cultivation_growth, knowledge, persistence_operations |
| `progress.gd` | hg04_definitions_2 | garden_development, cultivation_growth, knowledge, persistence_operations |
| `progress.gd` | hg04_definitions_1 | garden_development, cultivation_growth, knowledge, persistence_operations |
| `progress.gd` | hg03_advance_growth_6 | garden_development, cultivation_growth, garden, persistence_operations |
| `progress.gd` | hg03_sync_plot_flags_5 | garden_development, cultivation_growth, garden, persistence_operations |
| `progress.gd` | hg03__serialize_save_4 | garden_development, cultivation_growth, garden, persistence_operations |
| `progress.gd` | hg03__read_garden_2 | garden_development, cultivation_growth, garden, persistence_operations |
| `progress.gd` | hg03__read_garden_1 | garden_development, cultivation_growth, garden, persistence_operations |
| `progress.gd` | hg02__serialize_save_8 | garden_development, knowledge, persistence_operations |
| `progress.gd` | hg02__serialize_save_7 | garden_development, knowledge, persistence_operations |
| `progress.gd` | hg02__migration_backup_6 | garden_development, knowledge, persistence_operations |
| `progress.gd` | hg02__read_garden_4 | garden_development, knowledge, persistence_operations |
| `progress.gd` | hg02__read_garden_3 | garden_development, knowledge, persistence_operations |
| `progress.gd` | hg02__read_garden_2 | garden_development, knowledge, persistence_operations |
| `progress.gd` | retired_research_fields | knowledge, persistence_operations |
| `progress.gd` | retired_research_load | knowledge, persistence_operations |
| `progress.gd` | load_growth_history | knowledge, garden_cinematics, persistence_operations |
| `progress.gd` | retired_research_save | knowledge, persistence_operations |
| `progress.gd` | saved_garden_layout_1 | garden_development |
| `progress.gd` | saved_garden_layout_3 | garden_development, knowledge, persistence_operations |
| `progress.gd` | saved_garden_layout_4 | garden_development |
| `progress.gd` | saved_garden_layout_5 | garden_development |
| `progress.gd` | experimental_terrain_1 | hex_terrain, terrain, garden, persistence_operations |
| `progress.gd` | profile_origin_field | persistence_operations, connection_flow, characters, expeditions, garden |
| `progress.gd` | profile_origin_read | persistence_operations, connection_flow, characters, expeditions, garden |
| `progress.gd` | ordinary_save_lease | persistence_operations, connection_flow, characters, expeditions, garden |
| `progress.gd` | profile_origin_write | persistence_operations, connection_flow, characters, expeditions, garden |
| `progress.gd` | growth_backup_flag | cultivation_growth |
| `progress.gd` | advance_growth_growth_balance | cultivation_growth |
| `progress.gd` | advance_growth_crop_care | garden_care |
| `progress.gd` | interaction_state | garden_interactions, garden_cinematics, garden_returns |
| `progress.gd` | interaction_load | garden_interactions, garden_cinematics, garden_returns, inventory_custody |
| `altar_service.gd` | archive_combine | living_archive |
| `altar_service.gd` | archive_retired_success | living_archive |
| `altar_service.gd` | archive_combine_receipt | living_archive |
| `altar_service.gd` | hg04_definitions_1 | seeds, garden_cultivation_structures, garden, items |
| `altar_service.gd` | guarded_garden_actions_2 | persistence_operations, garden_care, seeds, items |
| `altar_service.gd` | guarded_gameplay_save_dispatch | persistence_operations |
| `altar_service.gd` | guarded_gameplay_writer_1 | persistence_operations |
| `altar_service.gd` | garden_offering_plan | garden_costs |
| `content_validator.gd` | botanical_offspring_validation | bounded_brood, enemies, enemy_framework_live, loot, items, expedition_grafts |
| `content_validator.gd` | botanical_offspring_balance | bounded_brood, enemy_balance |
| `content_validator.gd` | botanical_offspring_count | bounded_brood, enemies, world_snapshot |
| `content_validator.gd` | ct01_whole_xp_1 | classes, characters, loot, persistence_operations |
| `content_validator.gd` | plant_affinity_validation | plant_affinities |
| `content_validator.gd` | cb06_0 | enemy_balance |
| `content_validator.gd` | new_subclass_validation | warden_progression |
| `content_validator.gd` | validate_warden_skill_modes | warden_progression |
| `content_validator.gd` | validate_warden_parents | warden_progression |
| `content_validator.gd` | validate_warden_node_effects | warden_progression |
| `content_validator.gd` | garden_catalog | garden_interactions |
| `app_settings.gd` | garden_hud_options | garden_hud |
| `app_settings.gd` | garden_hud_default | garden_hud |
| `app_settings.gd` | garden_hud_normalize | garden_hud |
| `app_settings.gd` | default_fullscreen | settings, menu_layout |
| `app_settings.gd` | heart_awake_defaults_1 | settings, garden_heart_view |
| `app_settings.gd` | heart_awake_normalize_2 | settings, garden_heart_view |
| `app_settings.gd` | local_graphics_16 | settings |
| `app_settings.gd` | guarded_lifecycle_1 | persistence_operations, connection_flow, menus, settings |
| `app_settings.gd` | guarded_lifecycle_2 | persistence_operations, connection_flow, menus, settings |
| `app_settings.gd` | first_launch_volume | soundscape |
| `app_settings.gd` | run_summary_action | expedition_summary |
| `app_settings.gd` | run_summary_default | expedition_summary |
| `app_settings.gd` | run_summary_key_migration | expedition_summary |
| `app_settings.gd` | soundscape_buses | soundscape |
| `app_settings.gd` | soundscape_normalize | soundscape |
| `app_settings.gd` | soundscape_defaults | soundscape |
| `app_settings.gd` | developer_preference_load | developer_garden |
| `app_settings.gd` | developer_preference_default | developer_garden |
| `app_settings.gd` | defaults_growth | garden_cinematics |
| `app_settings.gd` | garden_motion_default | garden_life |
| `settings_panel.gd` | title_cancel_caption | title_play, menu_layout, settings |
| `settings_panel.gd` | settings_preview_footer | title_play, menu_layout, settings |
| `settings_panel.gd` | settings_preview_fields | settings, menu_layout, garden_hud |
| `settings_panel.gd` | settings_preview_window_mode | settings, menu_layout |
| `settings_panel.gd` | settings_preview_chrome | settings, menu_layout |
| `settings_panel.gd` | settings_preview_display | settings, menu_layout, garden_hud |
| `settings_panel.gd` | settings_preview_controls_fit | settings, menu_layout |
| `settings_panel.gd` | settings_preview_sidebar | settings, menu_layout |
| `settings_panel.gd` | settings_preview_dialog_size | settings, menu_layout |
| `settings_panel.gd` | settings_preview_draft_mode | settings, menu_layout |
| `settings_panel.gd` | settings_preview_hint | settings, menu_layout |
| `settings_panel.gd` | settings_preview_draft_shortcut | settings, garden_hud |
| `settings_panel.gd` | settings_preview_save_mode | settings, menu_layout |
| `settings_panel.gd` | garden_hud_dropdown | garden_hud |
| `settings_panel.gd` | garden_hud_create | garden_hud |
| `settings_panel.gd` | garden_hud_refresh | garden_hud |
| `settings_panel.gd` | garden_hud_save | garden_hud |
| `settings_panel.gd` | shared_dialog_theme | menu_layout |
| `settings_panel.gd` | settings_heading | menu_layout |
| `settings_panel.gd` | settings_tab_theme | menu_layout |
| `settings_panel.gd` | settings_footer_actions | menu_layout |
| `settings_panel.gd` | shared_dialog_bounds | menu_layout |
| `settings_panel.gd` | heart_awake_fields_1 | settings, garden_heart_view |
| `settings_panel.gd` | heart_awake_ready_2 | settings, garden_heart_view |
| `settings_panel.gd` | heart_awake_refresh_3 | settings, garden_heart_view |
| `settings_panel.gd` | heart_awake_save_4 | settings, garden_heart_view |
| `settings_panel.gd` | local_graphics_189 | settings |
| `settings_panel.gd` | local_graphics_60 | settings |
| `settings_panel.gd` | display_hint_field | menu_layout, menus |
| `settings_panel.gd` | display_hint_label | menu_layout, menus |
| `settings_panel.gd` | display_hint_refresh | menu_layout, menus |
| `settings_panel.gd` | settings_fit_viewport | menu_layout |
| `settings_panel.gd` | responsive_slider_width | menu_layout |
| `settings_panel.gd` | sound_effects_label | event_audio |
| `settings_panel.gd` | soundscape_slider_save | soundscape |
| `settings_panel.gd` | soundscape_slider_load | soundscape |
| `settings_panel.gd` | soundscape_sliders | soundscape |
| `settings_panel.gd` | soundscape_slider_refs | soundscape |
| `settings_panel.gd` | developer_panel_save | developer_garden |
| `settings_panel.gd` | developer_panel_refresh | developer_garden |
| `settings_panel.gd` | developer_panel_mount | developer_garden |
| `settings_panel.gd` | developer_context | developer_garden |
| `settings_panel.gd` | settings_button_roots | menu_layout |
| `settings_panel.gd` | save_growth | garden_cinematics |
| `settings_panel.gd` | refresh_growth | garden_cinematics |
| `settings_panel.gd` | garden_motion_save | garden_life |
| `settings_panel.gd` | garden_motion_refresh | garden_life |
| `seed_catalog.gd` | ui_copy_0 | ui_copy |
| `seed_catalog.gd` | tier_growth_values | cultivation_growth |
| `network_compatibility.gd` | heart_awake_begin_check_1 | network_session, knowledge |
| `network_compatibility.gd` | heart_awake_receive_compatibility_2 | network_session, knowledge |
| `network_compatibility.gd` | cr02_begin_check | combat_affinity_contracts |
| `network_compatibility.gd` | cr02_receive_compatibility | combat_affinity_contracts |
| `network_compatibility.gd` | experimental_coop_1 | hex_terrain, terrain, connection_flow, garden |
| `network_compatibility.gd` | experimental_coop_2 | hex_terrain, terrain, connection_flow, garden |
| `network_compatibility.gd` | experimental_coop_3 | hex_terrain, terrain, connection_flow, garden, network_session, world_snapshot, guest_replication |
| `network_compatibility.gd` | experimental_coop_4 | hex_terrain, terrain, connection_flow, garden |
| `network_compatibility.gd` | cb02_network_compatibility_2_8 | combat_balance_preview |
| `network_compatibility.gd` | cb02_network_compatibility_1_7 | combat_balance_preview |
| `network_compatibility.gd` | connection_flow_stage | connection_flow |
| `network_compatibility.gd` | terrain_send | terrain, expeditions |
| `network_compatibility.gd` | terrain_receive | terrain, expeditions |
| `network_compatibility.gd` | cultivation_auth_in | cultivation_growth |
| `network_compatibility.gd` | cultivation_auth_out | cultivation_growth |
| `inventory_model.gd` | guarded_gameplay_writer_1 | persistence_operations |
| `garden_growth_state.gd` | prepare_returns | garden_returns |
| `garden_layout.gd` | hg06_economy_0 | garden_stations, garden_development |
| `garden_layout.gd` | hg02_zone_beds_1 | garden_development, knowledge |
| `garden_layout.gd` | saved_garden_layout_1 | garden_development |
| `garden_layout.gd` | saved_garden_layout_2 | garden_development |
| `garden_layout.gd` | saved_garden_layout_3 | garden_development |
| `garden_layout.gd` | reserved_g07 | garden_zones, garden_cultivation_structures |
| `garden_growth_catalog.gd` | hg06_economy_0 | knowledge, garden_cinematics |
| `garden_growth_catalog.gd` | hg02_describe_1 | garden_development, knowledge |
| `garden_growth_catalog.gd` | heart_counts | heart_growth_visual |
| `garden_growth_service.gd` | heart_awake_register_receipt_1 | garden_cinematics, knowledge, network_session, persistence_operations |
| `garden_growth_service.gd` | heart_awake_acknowledge_3 | garden_cinematics, knowledge, network_session, persistence_operations |
| `garden_growth_service.gd` | guarded_lifecycle_1 | persistence_operations, connection_flow, menus, settings |
| `garden_growth_service.gd` | guarded_lifecycle_2 | persistence_operations, connection_flow, menus, settings |
| `garden_growth_service.gd` | cleanup_feedback_registration | persistence_operations |
| `garden_growth_service.gd` | cleanup_feedback_2 | persistence_operations |
| `garden_growth_service.gd` | cleanup_feedback_3 | persistence_operations |
| `garden_growth_service.gd` | guarded_gameplay_writer_1 | persistence_operations |
| `garden_growth_service.gd` | guarded_gameplay_writer_2 | persistence_operations |
| `garden_growth_service.gd` | guarded_gameplay_writer_3 | persistence_operations |
| `garden_growth_service.gd` | register_title_join | garden_cinematics, menus |
| `weapon_visuals.gd` | wr_lantern_model_1 | presentation, avatar_motion_view, weapons, oracle_progression, spirit_affinity |
| `weapon_visuals.gd` | wr_lantern_model_2 | presentation, avatar_motion_view, weapons, oracle_progression, spirit_affinity |
| `weapon_visuals.gd` | wr_lantern_model_3 | presentation, avatar_motion_view, weapons, oracle_progression, spirit_affinity |
| `weapon_visuals.gd` | wr_lantern_model_4 | presentation, avatar_motion_view, weapons, oracle_progression, spirit_affinity |
| `weapon_visuals.gd` | wr_lantern_model_5 | presentation, avatar_motion_view, weapons, oracle_progression, spirit_affinity |
| `weapon_visuals.gd` | wr_spectral_bow_material | presentation, avatar_motion_view, ranged_release, spirit_affinity |
| `weapon_visuals.gd` | wr_lyre_visual_1 | presentation, avatar_motion_view, ranged_release, weapons |
| `weapon_visuals.gd` | wr_lyre_visual_2 | presentation, avatar_motion_view, ranged_release, weapons |
| `weapon_visuals.gd` | wr_lyre_visual_3 | presentation, avatar_motion_view, ranged_release, weapons |
| `weapon_visuals.gd` | wr_lyre_visual_4 | presentation, avatar_motion_view, ranged_release, weapons |
| `weapon_visuals.gd` | wr_grave_visual_1 | weapons, presentation, avatar_motion_view |
| `weapon_visuals.gd` | wr_grave_visual_2 | weapons, presentation, avatar_motion_view |
| `weapon_visuals.gd` | wr_grave_visual_3 | weapons, presentation, avatar_motion_view |
| `weapon_visuals.gd` | wr_talon_build_side | weapons, presentation, avatar_motion_view |
| `weapon_visuals.gd` | wr_talon_attach_side | weapons, presentation, avatar_motion_view |
| `weapon_visuals.gd` | wr_talon_visual_attach | weapons, presentation, avatar_motion_view |
| `weapon_visuals.gd` | wr_talon_forearm_pose | weapons, presentation, avatar_motion_view |
| `weapon_visuals.gd` | wr_disc_away_visual | weapons, presentation, ranged_release, avatar_motion_view |
| `weapon_visuals.gd` | wr_arbalest_projectile | weapons, presentation, ranged_release, avatar_motion_view |
| `weapon_visuals.gd` | wr_arbalest_materials | weapons, presentation, ranged_release, avatar_motion_view |
| `weapon_visuals.gd` | wr_arbalest_nocked_model | weapons, presentation, ranged_release, avatar_motion_view |
| `weapon_visuals.gd` | wr_arbalest_markers | weapons, presentation, ranged_release, avatar_motion_view |
| `weapon_visuals.gd` | wr_bow_assets | weapons, presentation, ranged_release, avatar_motion_view |
| `weapon_visuals.gd` | wr_bow_ammunition | weapons, presentation, ranged_release, avatar_motion_view |
| `weapon_visuals.gd` | wr_bow_limb_markers | weapons, presentation, ranged_release, avatar_motion_view |
| `weapon_visuals.gd` | wr_reviewed_charge_projection | weapons, presentation, ranged_release, avatar_motion_view |
| `weapon_visuals.gd` | threadbloom_emission_marker | weapons, avatar_motion_view, presentation |
| `weapon_visuals.gd` | bulwark_forearm_mount | weapons, avatar_motion_view, presentation |
| `weapon_visuals.gd` | bulwark_model_scale | weapons, avatar_motion_view, presentation |
| `weapon_visuals.gd` | vfx05c_98 | presentation |
| `weapon_visuals.gd` | vfx05c_89 | presentation |
| `weapon_visuals.gd` | vfx05c_83 | presentation |
| `weapon_visuals.gd` | vfx05c_56 | presentation |
| `weapon_visuals.gd` | vfx05c_50 | presentation |
| `weapon_visuals.gd` | vfx05c_13 | presentation |
| `weapon_visuals.gd` | vfx05c_11 | presentation |
| `weapon_visuals.gd` | vfx04_weapon_mount | presentation |
| `weapon_visuals.gd` | botanical_weapon_dynamics | avatar_motion_view |
| `weapon_visuals.gd` | lash_segment_transform | avatar_motion_view |
| `weapon_visuals.gd` | botanical_weapon_anchors | avatar_motion_view |
| `weapon_visuals.gd` | botanical_weapon_build | avatar_motion_view |
| `weapon_visuals.gd` | botanical_weapon_catalog | avatar_motion_view |
| `weapon_visuals.gd` | nock_only_during_attack | avatar_motion_view |
| `weapon_visuals.gd` | plant_polearm_orientation | avatar_motion_view |
| `weapon_visuals.gd` | plant_polearm_seed | avatar_motion_view |
| `weapon_visuals.gd` | plant_polearm_models | avatar_motion_view |
| `weapon_visuals.gd` | plant_polearm_catalog | avatar_motion_view |
| `weapon_visuals.gd` | field_second_hand | avatar_motion_view |
| `weapon_visuals.gd` | field_weapon_anchors | avatar_motion_view |
| `weapon_visuals.gd` | vine_bow_limb_geometry | avatar_motion_view |
| `weapon_visuals.gd` | vine_bow_mesh | avatar_motion_view |
| `weapon_visuals.gd` | rootblade_mesh | avatar_motion_view |
| `weapon_visuals.gd` | field_weapon_imports | avatar_motion_view |
| `weapon_visuals.gd` | crafted_ready_transition | avatar_motion_view |
| `weapon_visuals.gd` | character_overhaul | characters, presentation, avatar_motion_view |
| `character_creator.gd` | portrait_framing | characters, menus, presentation |
| `exploration.gd` | experimental_seed_rewards_1 | hex_terrain, loot, terrain |
| `exploration.gd` | health_pool_3 | health_pool_hud |
| `exploration.gd` | health_pool_2 | health_pool_hud |
| `exploration.gd` | health_pool_1 | health_pool_hud |
| `exploration.gd` | sync_tunnel_models | thief_escape |
| `exploration.gd` | hide_tunnels_in_garden | thief_escape |
| `exploration.gd` | thief_chart_state | thief_escape |
| `exploration.gd` | terrain_extent | terrain |
| `exploration.gd` | fog_bounds | terrain |
| `exploration.gd` | fog_coordinates | terrain |
| `exploration.gd` | fog_extent_input | terrain |
| `exploration.gd` | chart_extent | terrain |
| `cultivation_growth.gd` | watering_compatibility | garden_stations |
| `class_catalog.gd` | wr_lyre_name | weapons, oracle_progression, presentation |
| `class_catalog.gd` | wr_omen_name | weapons, oracle_progression, presentation |
| `class_catalog.gd` | wr_grave_name | weapons, reaper_progression, presentation |
| `class_catalog.gd` | ec01_speed_modifier_text | ui_copy, classes, weapons |
| `class_catalog.gd` | ct05_oracle_1 | oracle_progression, class_tree_access |
| `class_catalog.gd` | ct05_oracle_2 | oracle_progression, class_tree_access |
| `class_catalog.gd` | ct04_reaper_1 | classes, reaper_progression |
| `class_catalog.gd` | ct04_reaper_2 | classes, reaper_progression |
| `class_catalog.gd` | ct03_ranger_1 | classes, ranger_progression |
| `class_catalog.gd` | ct03_ranger_2 | classes, ranger_progression |
| `class_catalog.gd` | ct02_1 | weaver_progression, warden_progression, combat_affinity_contracts |
| `class_catalog.gd` | cb04_0 | class_balance |
| `class_catalog.gd` | cb04_1 | class_balance |
| `class_catalog.gd` | weapon_roll_4_2 | weapon_balance |
| `class_catalog.gd` | weapon_roll_4_1 | weapon_balance |
| `class_catalog.gd` | weapon_roll_4_0 | weapon_balance |
| `class_catalog.gd` | weapon_roll_3_2 | weapon_balance |
| `class_catalog.gd` | weapon_roll_3_1 | weapon_balance |
| `class_catalog.gd` | weapon_roll_2_1 | weapon_balance |
| `class_catalog.gd` | weapon_roll_2_0 | weapon_balance |
| `class_catalog.gd` | weapon_roll_1_1 | weapon_balance |
| `class_catalog.gd` | weapon_roll_0_1 | weapon_balance |
| `class_catalog.gd` | ground_snare_description_0 | classes, ability_aim, ui_copy |
| `class_catalog.gd` | bramble_snare_radius | classes, ability_aim |
| `class_catalog.gd` | censer_attack_pattern | presentation, ranged_release, weapons |
| `class_catalog.gd` | warden_choice_routing | warden_progression |
| `class_catalog.gd` | warden_tree_access | warden_progression |
| `class_catalog.gd` | ui_copy_4 | ui_copy |
| `class_catalog.gd` | ui_copy_3 | ui_copy |
| `class_catalog.gd` | ui_copy_2 | ui_copy |
| `class_catalog.gd` | ui_copy_1 | ui_copy |
| `class_catalog.gd` | ui_copy_0 | ui_copy |
| `skill_catalog.gd` | ct04_reaper_2 | classes, reaper_progression |
| `skill_catalog.gd` | healing_roll_0 | healing_rolls |
| `skill_catalog.gd` | healing_roll_2 | healing_rolls |
| `skill_catalog.gd` | healing_roll_3 | healing_rolls |
| `skill_catalog.gd` | healing_roll_4 | healing_rolls |
| `skill_catalog.gd` | cb04_5 | class_balance |
| `elite_enemy.gd` | tc01_ranged_clearance_1 | enemies, enemy_attack_plan, hex_terrain |
| `elite_enemy.gd` | cr04c_spirit_1 | spirit_affinity, core_combat, combat_affinity_contracts |
| `elite_enemy.gd` | cr03_tick | frost_affinity |
| `elite_enemy.gd` | cb06_0 | enemy_balance |
| `elite_enemy.gd` | glasscap_elite_recovery | glasscap_feints |
| `elite_enemy.gd` | flee_before_targeting | thief_escape |
| `elite_enemy.gd` | gate_elite_learned_approach | wilds_skill_tactics |
| `elite_enemy.gd` | signatures_0 | enemy_attack_plan, encounter_composition |
| `elite_enemy.gd` | signatures_1 | enemy_attack_plan, encounter_composition |
| `elite_enemy.gd` | signatures_2 | enemy_attack_plan, encounter_composition |
| `elite_enemy.gd` | signatures_3 | enemy_attack_plan, encounter_composition |
| `elite_enemy.gd` | species_variants_2 | enemy_attack_plan |
| `elite_enemy.gd` | species_variants_1 | enemy_attack_plan |
| `elite_enemy.gd` | species_variants_0 | enemy_attack_plan |
| `elite_enemy.gd` | enemy_attack_plan_4 | enemy_attack_plan |
| `elite_enemy.gd` | enemy_attack_plan_2 | enemy_attack_plan |
| `elite_enemy.gd` | enemy_attack_plan_0 | enemy_attack_plan |
| `elite_enemy.gd` | signatures_resolve_repeat | enemy_attack_plan, encounter_composition |
| `enemy_behaviors.gd` | botanical_wilt_clear | manifestations, encounter_roster, enemy_framework_live |
| `enemy_behaviors.gd` | botanical_interrupt_sequence | phase_shell, enemy_framework_live, enemy_attack_execution, expedition_continuation |
| `enemy_behaviors.gd` | botanical_interrupt_chorus | sonic_relay, enemy_framework_live, enemy_attack_execution, expedition_continuation |
| `enemy_behaviors.gd` | ar11_execution_1 | enemy_attack_execution |
| `enemy_behaviors.gd` | ar11_execution_2 | enemy_attack_execution |
| `enemy_behaviors.gd` | ar11_execution_3 | enemy_attack_execution |
| `enemy_behaviors.gd` | ar11_execution_4 | enemy_attack_execution |
| `enemy_behaviors.gd` | ar11_execution_5 | enemy_attack_execution |
| `enemy_behaviors.gd` | ar11_execution_6 | enemy_attack_execution |
| `enemy_behaviors.gd` | ar11_execution_7 | enemy_attack_execution |
| `enemy_behaviors.gd` | ar11_execution_8 | enemy_attack_execution |
| `enemy_behaviors.gd` | ar11_execution_9 | enemy_attack_execution |
| `enemy_behaviors.gd` | ar11_execution_10 | enemy_attack_execution |
| `enemy_behaviors.gd` | ar11_execution_11 | enemy_attack_execution |
| `enemy_behaviors.gd` | ct05_oracle_1 | oracle_progression |
| `enemy_behaviors.gd` | tc01_ranged_clearance_1 | enemies, enemy_attack_plan, hex_terrain |
| `enemy_behaviors.gd` | cb06_0 | enemy_balance |
| `enemy_behaviors.gd` | cb06_1 | enemy_balance |
| `enemy_behaviors.gd` | glasscap_crossfire_release | glasscap_feints |
| `enemy_behaviors.gd` | glasscap_cast_formation | glasscap_feints |
| `enemy_behaviors.gd` | glasscap_recovery | glasscap_feints |
| `enemy_behaviors.gd` | glasscap_service | glasscap_feints |
| `enemy_behaviors.gd` | spore_release | event_audio |
| `enemy_behaviors.gd` | root_release | event_audio |
| `enemy_behaviors.gd` | web_release | event_audio |
| `enemy_behaviors.gd` | crossfire_release | event_audio |
| `enemy_behaviors.gd` | clear_thief_route | thief_escape |
| `enemy_behaviors.gd` | start_thief_route | thief_escape |
| `enemy_behaviors.gd` | thief_flee | thief_escape |
| `enemy_behaviors.gd` | thief_escape_service | thief_escape |
| `enemy_behaviors.gd` | resolved_trophy_grab | enemy_move_feedback |
| `enemy_behaviors.gd` | resolved_forked_roots | enemy_move_feedback |
| `enemy_behaviors.gd` | resolved_glass_crossfire | enemy_move_feedback |
| `enemy_behaviors.gd` | enemy_behavior_cues | enemy_move_feedback |
| `enemy_behaviors.gd` | thief_learned_grab_candidate | wilds_skill_tactics, enemy_framework_live |
| `enemy_behaviors.gd` | resolve_learned_canopy_and_glass | wilds_skill_tactics |
| `enemy_behaviors.gd` | dispatch_echo_toll | wilds_skill_tactics |
| `enemy_behaviors.gd` | allow_learned_spare_tether | wilds_skill_tactics |
| `enemy_behaviors.gd` | stagger_rite_evidence | wilds_skill_tactics |
| `enemy_behaviors.gd` | species_variants_1 | enemy_attack_plan |
| `enemy_behaviors.gd` | species_variants_0 | enemy_attack_plan |
| `enemy_behaviors.gd` | enemy_attack_plan_1 | enemy_attack_plan |
| `enemy_behaviors.gd` | enemy_attack_plan_0 | enemy_attack_plan |
| `wilds_learning.gd` | route_and_shelter_memory | wilds_skill_tactics |
| `wilds_learning.gd` | core_skill_tactics | wilds_skill_tactics |
| `wilds_learning.gd` | thorn_learning_key | thorn_adaptation |
| `wilds_learning.gd` | enemy_attack_plan_1 | enemy_attack_plan |
| `wilds_learning.gd` | enemy_attack_plan_0 | enemy_attack_plan |
| `combat_status.gd` | card_status_label | affinity_cards, combat_effects, presentation, world_snapshot |
| `combat_status.gd` | card_status_tint | affinity_cards, combat_effects, presentation, world_snapshot |
| `combat_status.gd` | card_affinity_clock_refresh | affinity_cards, combat_effects, presentation, world_snapshot |
| `combat_status.gd` | card_preparation_projection | affinity_cards, combat_effects, presentation, world_snapshot |
| `combat_status.gd` | matriarch_recovery_label | matriarch_encounter, world_presentation |
| `combat_status.gd` | matriarch_recovery_tint | matriarch_encounter, world_presentation |
| `combat_status.gd` | bloom_recovery_label | bloom_encounter, world_presentation |
| `combat_status.gd` | bloom_recovery_tint | bloom_encounter, world_presentation |
| `combat_status.gd` | botanical_mantle_root | directional_cover, player_hit_conditions, world_snapshot, world_presentation |
| `combat_status.gd` | botanical_mould_refresh | committed_front_trail, world_presentation, world_snapshot |
| `combat_status.gd` | botanical_mould_label | committed_front_trail, world_presentation |
| `combat_status.gd` | botanical_mould_tint | committed_front_trail, world_presentation |
| `combat_status.gd` | botanical_mould_player | committed_front_trail, world_presentation, world_snapshot |
| `combat_status.gd` | botanical_pollen_refresh | sustained_support, enemy_framework_live, world_presentation, world_snapshot |
| `combat_status.gd` | botanical_pollen_tint | sustained_support, world_presentation |
| `combat_status.gd` | botanical_pollen_sources | sustained_support, enemy_framework_live, world_snapshot |
| `combat_status.gd` | botanical_pollen_player | sustained_support, world_presentation, world_snapshot |
| `combat_status.gd` | botanical_pollen_enemy | sustained_support, world_presentation, world_snapshot |
| `combat_status.gd` | botanical_channel_label | enemy_framework_live, developer_testing_arena, enemy_move_feedback, world_presentation, world_snapshot |
| `combat_status.gd` | botanical_channel_refresh | enemy_framework_live, developer_testing_arena, enemy_move_feedback, world_presentation, world_snapshot |
| `combat_status.gd` | botanical_channel_tint | enemy_framework_live, developer_testing_arena, enemy_move_feedback, world_presentation, world_snapshot |
| `combat_status.gd` | botanical_channel_projection | enemy_framework_live, developer_testing_arena, enemy_move_feedback, world_presentation, world_snapshot |
| `combat_status.gd` | vfx06_162 | presentation |
| `combat_status.gd` | vfx05b_bark_capacity | presentation |
| `combat_status.gd` | ct05_oracle_1 | oracle_progression |
| `combat_status.gd` | ct05_oracle_2 | oracle_progression |
| `combat_status.gd` | ct05_oracle_3 | oracle_progression |
| `combat_status.gd` | ct04_reaper_1 | combat, reaper_progression |
| `combat_status.gd` | ct04_reaper_2 | combat, reaper_progression |
| `combat_status.gd` | ct03_ranger_2 | combat, ranger_progression |
| `combat_status.gd` | cr04c_void_1 | void_affinity, core_combat, combat_affinity_contracts |
| `combat_status.gd` | cr04c_spirit_2 | spirit_affinity, core_combat, combat_affinity_contracts |
| `combat_status.gd` | cr04c_storm_2 | storm_affinity, core_combat, combat_affinity_contracts |
| `combat_status.gd` | cr04a_affinity_4 | fire_affinity, water_affinity, vital_affinity, combat_affinity_contracts |
| `combat_status.gd` | cr04a_affinity_5 | fire_affinity, water_affinity, vital_affinity, combat_affinity_contracts |
| `combat_status.gd` | subclass_follow_status_lifetime | warden_progression |
| `combat_status.gd` | observe_route_denial | wilds_skill_tactics |
| `combat_status.gd` | expanded_core_link_label | core_combat |
| `combat_status.gd` | strike_mark_tint | core_combat |
| `combat_status.gd` | strike_mark_label | core_combat |
| `combat_status.gd` | core_root_primitive | core_combat |
| `boss_encounters.gd` | orchard_spin_balance | orchard_encounter, enemy_balance, enemy_attack_execution |
| `boss_encounters.gd` | drowned_owner | drowned_encounter, boss_lair_fights |
| `boss_encounters.gd` | drowned_admission | drowned_encounter, boss_lair_fights |
| `boss_encounters.gd` | drowned_tick | drowned_encounter, boss_lair_fights, enemy_attack_execution, oracle_progression |
| `boss_encounters.gd` | drowned_timeline | drowned_encounter, boss_lair_fights, expanding_wave, combat |
| `boss_encounters.gd` | drowned_warning_owner | drowned_encounter, boss_lair_fights, world_snapshot, world_presentation |
| `boss_encounters.gd` | drowned_hazard_warnings | drowned_encounter, world_snapshot, world_presentation |
| `boss_encounters.gd` | matriarch_owner | matriarch_encounter, boss_phase_fights |
| `boss_encounters.gd` | matriarch_admission | matriarch_encounter, boss_phase_fights, encounter_roster, expedition_continuation |
| `boss_encounters.gd` | matriarch_tick | matriarch_encounter, boss_phase_fights, enemy_attack_execution, oracle_progression |
| `boss_encounters.gd` | matriarch_timeline | matriarch_encounter, expanding_wave, enemy_attack_execution, expedition_continuation |
| `boss_encounters.gd` | matriarch_warning_owner | matriarch_encounter, boss_phase_fights, world_snapshot, world_presentation |
| `boss_encounters.gd` | matriarch_hazard_warnings | matriarch_encounter, world_snapshot, world_presentation |
| `boss_encounters.gd` | bloom_owner | bloom_encounter, boss_phase_fights |
| `boss_encounters.gd` | bloom_admission | bloom_encounter, boss_phase_fights, encounter_roster, expedition_continuation |
| `boss_encounters.gd` | bloom_tick | bloom_encounter, boss_phase_fights, enemy_attack_execution, oracle_progression |
| `boss_encounters.gd` | bloom_timeline | bloom_encounter, expanding_wave, enemy_attack_execution, expedition_continuation |
| `boss_encounters.gd` | bloom_warning_owner | bloom_encounter, boss_phase_fights, world_snapshot, world_presentation |
| `boss_encounters.gd` | bloom_hazard_warnings | bloom_encounter, world_snapshot, world_presentation |
| `boss_encounters.gd` | orchard_admission | orchard_encounter, boss_lair_fights, expedition_continuation, enemies |
| `boss_encounters.gd` | orchard_tick | orchard_encounter, boss_lair_fights, enemy_attack_execution |
| `boss_encounters.gd` | orchard_recovery | orchard_encounter, boss_lair_fights, oracle_progression |
| `boss_encounters.gd` | orchard_release | orchard_encounter, boss_lair_fights, boss_phase_fights, oracle_progression, enemy_attack_execution |
| `boss_encounters.gd` | orchard_hazard_timeline | orchard_encounter, expanding_wave, enemy_attack_execution, expedition_continuation |
| `boss_encounters.gd` | orchard_warning_owner | orchard_encounter, boss_lair_fights, boss_phase_fights, world_snapshot, world_presentation |
| `boss_encounters.gd` | orchard_hazard_warnings | orchard_encounter, expanding_wave, world_snapshot, world_presentation |
| `boss_encounters.gd` | botanical_runner_path_owner | runner_path, enemy_framework_live, expedition_continuation |
| `boss_encounters.gd` | botanical_runner_path_timeline | runner_path, enemy_framework_live, enemy_attack_execution, expedition_continuation |
| `boss_encounters.gd` | botanical_runner_path_hint | thornweft_motion, runner_path, world_presentation, world_snapshot |
| `boss_encounters.gd` | botanical_rootwrought_wave_owner | expanding_wave, enemy_framework_live, expedition_continuation |
| `boss_encounters.gd` | botanical_rootwrought_wave_timeline | expanding_wave, enemy_framework_live, enemy_attack_execution, expedition_continuation |
| `boss_encounters.gd` | botanical_rootwrought_wave_hint | expanding_wave, world_presentation, world_snapshot |
| `boss_encounters.gd` | botanical_runner_hint | enemy_move_feedback, enemy_framework_live, boss_lair_fights, boss_phase_fights |
| `boss_encounters.gd` | cinder_ember_hint | cinderbole_presentation, health_pressure, world_snapshot, world_presentation |
| `boss_encounters.gd` | botanical_hazard_port | enemy_framework_live, enemy_attack_execution, enemy_balance, boss_lair_fights, boss_phase_fights, enemies, encounter_roster |
| `boss_encounters.gd` | botanical_single_impact_expiry | enemy_framework_live, enemy_attack_execution, boss_lair_fights, boss_phase_fights, expedition_continuation |
| `boss_encounters.gd` | botanical_single_impact_claim | enemy_framework_live, enemy_attack_execution, enemy_move_feedback, boss_lair_fights, boss_phase_fights, expedition_continuation, world_snapshot |
| `boss_encounters.gd` | ar11_execution_1 | enemy_attack_execution |
| `boss_encounters.gd` | ar11_execution_2 | enemy_attack_execution |
| `boss_encounters.gd` | ar11_execution_3 | enemy_attack_execution |
| `boss_encounters.gd` | ar11_execution_4 | enemy_attack_execution |
| `boss_encounters.gd` | ar11_execution_5 | enemy_attack_execution |
| `boss_encounters.gd` | ar11_execution_6 | enemy_attack_execution |
| `boss_encounters.gd` | ar11_execution_7 | enemy_attack_execution |
| `boss_encounters.gd` | ar11_execution_8 | enemy_attack_execution |
| `boss_encounters.gd` | ct05_oracle_1 | oracle_progression |
| `boss_encounters.gd` | ct01_1 | warden_progression, classes, combat_affinity_contracts |
| `boss_encounters.gd` | cb06_0 | enemy_balance |
| `boss_encounters.gd` | cb06_1 | enemy_balance |
| `boss_encounters.gd` | cb06_2 | enemy_balance |
| `boss_encounters.gd` | cb06_3 | enemy_balance |
| `boss_encounters.gd` | cb02_boss_encounters_1_17 | combat_balance_preview |
| `boss_encounters.gd` | vitals_boss_phase | combat_vitals |
| `boss_encounters.gd` | orchard_active_fruit | boss_lair_fights |
| `boss_encounters.gd` | orchard_timing | boss_lair_fights |
| `boss_encounters.gd` | orchard_move_set | boss_lair_fights |
| `boss_encounters.gd` | blightbell_release_hint | blightbell_presentation, enemy_framework_live, world_presentation, world_snapshot, guest_replication |
| `boss_encounters.gd` | nightbloom_release_hint | nightbloom_presentation, enemy_move_feedback, world_snapshot, guest_replication |
| `boss_encounters.gd` | regular_hazard_identity | enemy_move_feedback |
| `boss_encounters.gd` | phase_boss_4 | boss_phase_fights |
| `boss_encounters.gd` | phase_boss_3 | boss_phase_fights |
| `boss_encounters.gd` | phase_boss_2 | boss_phase_fights |
| `boss_encounters.gd` | phase_boss_0 | boss_phase_fights |
| `boss_encounters.gd` | lair_fights_5 | boss_lair_fights |
| `boss_encounters.gd` | lair_fights_4 | boss_lair_fights |
| `boss_encounters.gd` | lair_fights_3 | boss_lair_fights |
| `boss_encounters.gd` | lair_fights_2 | boss_lair_fights |
| `boss_encounters.gd` | lair_fights_0 | boss_lair_fights |
| `boss_lair_visuals.gd` | orchard_spin_warning | orchard_encounter, world_presentation, presentation |
| `boss_lair_visuals.gd` | drowned_basin_setup | drowned_encounter, boss_lair_fights, terrain, world_presentation |
| `boss_lair_visuals.gd` | matriarch_nursery_setup | matriarch_encounter, boss_phase_fights, terrain, world_presentation |
| `boss_lair_visuals.gd` | bloom_garden_setup | bloom_encounter, boss_phase_fights, terrain, world_presentation |
| `boss_lair_visuals.gd` | orchard_environment_setup | orchard_encounter, boss_lair_fights, terrain, world_presentation |
| `boss_lair_visuals.gd` | orchard_cage_layout | orchard_encounter, boss_lair_fights, terrain, world_presentation |
| `boss_lair_visuals.gd` | orchard_fruit_warning | boss_lair_fights |
| `boss_lair_visuals.gd` | orchard_cage_warning | boss_lair_fights |
| `boss_lair_visuals.gd` | orchard_cage_pose | boss_lair_fights |
| `boss_lair_visuals.gd` | orchard_root_shapes | boss_lair_fights |
| `boss_lair_visuals.gd` | nursery_models | boss_phase_fights |
| `boss_lair_visuals.gd` | seeded_lair_visuals | boss_lair_fights |
| `assets/shaders/lair_water.gdshader` | lair_phase_water | boss_lair_fights |
| `enemy_attack.gd` | orchard_wall_hint_owner | orchard_encounter, enemy_attack_execution, world_snapshot |
| `enemy_attack.gd` | nightbloom_pose_skip | nightbloom_presentation, world_presentation |
| `enemy_attack.gd` | nightbloom_cue_projection | nightbloom_presentation, world_presentation, world_snapshot |
| `enemy_attack.gd` | mould_pose_projection | mouldmass_presentation, committed_front_trail, world_presentation, world_snapshot, guest_replication |
| `enemy_attack.gd` | blightbell_release_projection | blightbell_presentation, enemy_framework_live, world_presentation, world_snapshot, guest_replication |
| `enemy_attack.gd` | blightbell_charge_clock | blightbell_presentation, enemy_framework_live, world_presentation, world_snapshot, guest_replication |
| `enemy_attack.gd` | nightbloom_release_projection | nightbloom_presentation, world_presentation, world_snapshot |
| `enemy_attack.gd` | nightbloom_warning_clock | nightbloom_presentation, enemy_attack_plan, world_snapshot |
| `enemy_attack.gd` | bramble_warning_clock | brambleknot_motion, enemy_attack_plan, world_snapshot |
| `enemy_attack.gd` | cinder_warning_clock | cinderbole_presentation, enemy_attack_plan, world_snapshot |
| `enemy_attack.gd` | bramble_pose_projection | brambleknot_motion, world_presentation, world_snapshot, guest_replication |
| `enemy_attack.gd` | husk_motion_projection | huskwhorl_presentation, world_presentation, world_snapshot, guest_replication |
| `enemy_attack.gd` | thornweft_pose_projection | thornweft_motion, runner_path, world_presentation, world_snapshot, guest_replication |
| `enemy_attack.gd` | thornweft_released_pose_projection | thornweft_motion, runner_path, world_presentation, world_snapshot, guest_replication |
| `enemy_attack.gd` | wicker_motion_projection | wickerthorn_presentation, stationary_opening, world_presentation, world_snapshot, guest_replication |
| `enemy_attack.gd` | botanical_seamroot_sector | seamroot_presentation, certified_landing, enemy_redesign_models, world_presentation, guest_replication |
| `enemy_attack.gd` | botanical_coilpod_sector | coilpod_presentation, phase_shell, enemy_redesign_models, world_presentation, guest_replication |
| `enemy_attack.gd` | orchard_pose_projection | orchard_encounter, world_presentation, world_snapshot |
| `enemy_attack.gd` | botanical_grave_projection | corpse_reanimation, enemy_attack_plan, world_snapshot |
| `enemy_attack.gd` | botanical_wilt_link_warning | manifestations, enemy_attack_plan, world_snapshot |
| `enemy_attack.gd` | botanical_wilt_birth_pose | manifestations, enemy_attack_plan, world_snapshot |
| `enemy_attack.gd` | botanical_wilt_birth_warnings | manifestations, enemy_attack_plan, world_snapshot |
| `enemy_attack.gd` | botanical_wilt_link_projection | manifestations, enemy_attack_plan, world_snapshot |
| `enemy_attack.gd` | botanical_wilt_link_helper | manifestations, enemy_attack_plan, world_snapshot |
| `enemy_attack.gd` | botanical_runner_path_warning | thornweft_motion, runner_path, enemy_attack_plan, world_snapshot |
| `enemy_attack.gd` | botanical_sonic_relay_warning | sonic_relay, enemy_attack_plan, world_snapshot |
| `enemy_attack.gd` | botanical_sporemidden_warning | husk_presentation, bounded_brood, world_presentation |
| `enemy_attack.gd` | botanical_chorus_beat | cantor_presentation, sonic_relay, world_presentation |
| `enemy_attack.gd` | botanical_rootwrought_wave_warning | expanding_wave, enemy_attack_plan, world_snapshot |
| `enemy_attack.gd` | botanical_slam_pose | enemy_framework_live, developer_testing_arena, enemy_attack_plan, enemy_move_feedback, world_snapshot |
| `enemy_attack.gd` | ar11_execution_1 | enemy_attack_execution |
| `enemy_attack.gd` | ar11_execution_2 | enemy_attack_execution |
| `enemy_attack.gd` | ar11_execution_3 | enemy_attack_execution |
| `enemy_attack.gd` | ar11_execution_4 | enemy_attack_execution |
| `enemy_attack.gd` | ar11_execution_5 | enemy_attack_execution |
| `enemy_attack.gd` | ar11_execution_6 | enemy_attack_execution |
| `enemy_attack.gd` | ct05_oracle_1 | oracle_progression |
| `enemy_attack.gd` | committed_windup | event_audio |
| `enemy_attack.gd` | regular_route_warnings | wilds_skill_tactics |
| `enemy_attack.gd` | learned_charge_first_leg | wilds_skill_tactics |
| `enemy_attack.gd` | regular_response_lock | wilds_skill_tactics |
| `enemy_attack.gd` | skill_response_planner | wilds_skill_tactics |
| `enemy_attack.gd` | learned_rite_hint_tether | wilds_skill_tactics |
| `enemy_attack.gd` | learned_rite_hint_center | wilds_skill_tactics |
| `enemy_attack.gd` | lock_learned_skill_response | wilds_skill_tactics |
| `enemy_attack.gd` | memory_growth_pose | boss_phase_fights |
| `weapon_system.gd` | ec01_display_2 | weapons, ui_copy |
| `weapon_system.gd` | cb07_0 | expedition_sustain |
| `weapon_system.gd` | healing_roll_0 | healing_rolls |
| `weapon_system.gd` | healing_roll_1 | healing_rolls |
| `weapon_system.gd` | cb03_display_maximum_hp | weapon_balance |
| `weapon_system.gd` | cb03_display_effect_hp | weapon_balance |
| `weapon_system.gd` | cb03_balance_service | weapon_balance |
| `weapon_system.gd` | cb02_weapon_system_2_3 | combat_balance_preview |
| `network_settings.gd` | compact_snapshot_protocol | world_snapshot, connection_flow |
| `network_settings.gd` | guest_projection | persistence_operations, connection_flow, characters, expeditions, garden |
| `network_settings.gd` | guarded_lifecycle_1 | persistence_operations, connection_flow, menus, settings |
| `network_settings.gd` | cb07_0 | expedition_sustain, connection_flow |
| `network_settings.gd` | cb06_0 | enemy_balance, connection_flow |
| `network_settings.gd` | healing_roll_0 | healing_rolls, connection_flow |
| `network_settings.gd` | cb05_0 | core_balance, connection_flow |
| `network_settings.gd` | cb04_0 | class_balance, connection_flow |
| `network_settings.gd` | cb03_weapon_balance_protocol | weapon_balance, connection_flow |
| `network_settings.gd` | cb02_network_settings_1_9 | combat_balance_preview, connection_flow |
| `network_settings.gd` | orchard_warning_protocol | boss_lair_fights, connection_flow |
| `network_settings.gd` | glasscap_formation_protocol | glasscap_feints, connection_flow |
| `network_settings.gd` | combat_aim_protocol | connection_flow, core_combat |
| `network_settings.gd` | event_audio_protocol | event_audio |
| `network_settings.gd` | connection_flow_settings | connection_flow |
| `network_settings.gd` | positional_core_protocol | core_combat |
| `network_settings.gd` | expanded_core_protocol | core_combat |
| `network_settings.gd` | ability_aim_protocol | ability_aim |
| `network_settings.gd` | core_protocol | core_combat |
| `status_feedback.gd` | unresolved_aura_actor | affinity_cards, combat_effects, presentation, world_snapshot, enemy_move_feedback |
| `status_feedback.gd` | boss_recovery_states | orchard_encounter, drowned_encounter, matriarch_encounter, bloom_encounter, boss_lair_fights, boss_phase_fights, world_presentation |
| `status_feedback.gd` | boss_recovery_visibility | orchard_encounter, drowned_encounter, matriarch_encounter, bloom_encounter, boss_lair_fights, boss_phase_fights, world_presentation |
| `status_feedback.gd` | botanical_channel_icon | enemy_framework_live, developer_testing_arena, enemy_move_feedback, world_presentation, world_snapshot |
| `status_feedback.gd` | botanical_channel_caption | enemy_framework_live, developer_testing_arena, enemy_move_feedback, world_presentation, world_snapshot |
| `status_feedback.gd` | await_status_actor_snapshot | enemy_move_feedback |
| `status_feedback.gd` | strike_mark_shape | core_combat |
| `mouse_combat.gd` | held_input_cursor_serial | combat, weapon_attacks, player_weapon_actions, network_session, ranged_release, core_combat |
| `mouse_combat.gd` | held_input_release_serial | combat, weapon_attacks, player_weapon_actions, network_session, ranged_release |
| `mouse_combat.gd` | tc01_ranged_clearance_1 | combat, ranged_release, ability_aim, hex_terrain |
| `mouse_combat.gd` | tc01_ranged_clearance_2 | combat, ranged_release, ability_aim, hex_terrain |
| `mouse_combat.gd` | guarded_lifecycle_1 | persistence_operations, connection_flow, menus, settings |
| `mouse_combat.gd` | send_cursor_magnitude | ranged_release, core_combat |
| `mouse_combat.gd` | read_cursor_magnitude | ranged_release, core_combat |
| `mouse_combat.gd` | clear_release_aim | ranged_release |
| `mouse_combat.gd` | send_cursor_on_input_release | ranged_release |
| `mouse_combat.gd` | capture_local_cursor | ranged_release, core_combat |
| `mouse_combat.gd` | local_release_aim | ranged_release |
| `mouse_combat.gd` | shared_aim_projectile_path | ability_aim |
| `mouse_combat.gd` | core_cursor_distance | core_combat |
| `enemy_support.gd` | botanical_grave_legacy_corpse | corpse_reanimation, enemy_tactics, encounter_roster |
| `enemy_support.gd` | botanical_grave_legacy_brood | corpse_reanimation, bounded_brood, encounter_roster |
| `enemy_support.gd` | botanical_chorus_interrupt | enemy_framework_live, enemy_attack_execution, enemy_attack_plan, developer_testing_arena |
| `enemy_support.gd` | ar12_choir_hit | incoming_player_hit |
| `enemy_support.gd` | ar12_choir_life | incoming_player_hit |
| `enemy_support.gd` | ar11_execution_1 | enemy_attack_execution |
| `enemy_support.gd` | cb06_0 | enemy_balance |
| `enemy_support.gd` | cb06_1 | enemy_balance |
| `enemy_support.gd` | cb06_2 | enemy_balance |
| `enemy_support.gd` | cb06_3 | enemy_balance |
| `enemy_support.gd` | cb06_4 | enemy_balance |
| `enemy_support.gd` | cb06_5 | enemy_balance |
| `enemy_support.gd` | cb06_6 | enemy_balance |
| `enemy_support.gd` | healing_roll_0 | healing_rolls |
| `enemy_support.gd` | cb02_enemy_support_1_38 | combat_balance_preview |
| `enemy_support.gd` | choir_second_windup | event_audio |
| `enemy_support.gd` | choir_release | event_audio |
| `enemy_support.gd` | antiphon_release | event_audio |
| `enemy_support.gd` | relay_release | event_audio |
| `enemy_support.gd` | relay_audio_state | event_audio |
| `enemy_support.gd` | corpse_release | event_audio |
| `enemy_support.gd` | echo_toll_release | event_audio |
| `enemy_support.gd` | brood_release | event_audio |
| `enemy_support.gd` | brood_audio_state | event_audio |
| `enemy_support.gd` | thief_corpse_resolution_guard | thief_escape |
| `enemy_support.gd` | thief_leaves_no_corpse | thief_escape |
| `enemy_support.gd` | resolved_antiphon | enemy_move_feedback |
| `enemy_support.gd` | confirmed_corpse_healing | enemy_move_feedback |
| `enemy_support.gd` | resolved_echo_toll | enemy_move_feedback |
| `enemy_support.gd` | confirmed_hatch_blocked | enemy_move_feedback |
| `enemy_support.gd` | confirmed_shelter_loss | enemy_move_feedback |
| `enemy_support.gd` | support_feedback_access | enemy_move_feedback |
| `enemy_support.gd` | observe_shelter_break | wilds_skill_tactics |
| `enemy_support.gd` | choir_sector_helper | wilds_skill_tactics |
| `enemy_support.gd` | shared_choir_contact | wilds_skill_tactics |
| `enemy_support.gd` | antiphon_resolution | wilds_skill_tactics |
| `enemy_support.gd` | spare_tether_resolution | wilds_skill_tactics |
| `enemy_support.gd` | learned_haste_resolution | wilds_skill_tactics |
| `enemy_support.gd` | choir_antiphon_plan | wilds_skill_tactics |
| `enemy_support.gd` | pallbearer_spare_plan | wilds_skill_tactics |
| `enemy_support.gd` | bellcap_echo_plan | wilds_skill_tactics |
| `enemy_support.gd` | choose_spare_tether | wilds_skill_tactics |
| `enemy_support.gd` | tether_corpse_exclusion | wilds_skill_tactics |
| `enemy_support.gd` | learned_rite_anchors | wilds_skill_tactics |
| `enemy_support.gd` | antiphon_interrupt | wilds_skill_tactics |
| `enemy_support.gd` | relay_revalidation | wilds_skill_tactics |
| `enemy_support.gd` | scattered_hatch_release | wilds_skill_tactics |
| `enemy_support.gd` | mark_spawned_brood | wilds_skill_tactics |
| `enemy_support.gd` | broodmother_provenance | wilds_skill_tactics |
| `enemy_support.gd` | shepherd_learned_relay | wilds_skill_tactics |
| `enemy_support.gd` | broodmother_learned_scatter | wilds_skill_tactics |
| `enemy_support.gd` | scatter_sites | wilds_skill_tactics |
| `enemy_support.gd` | skill_tactics_dependency | wilds_skill_tactics |
| `wilds_skill_tactics.gd` | learned_volley_reference | wilds_skill_tactics |
| `wilds_skill_tactics.gd` | regular_evidence_and_logging | wilds_skill_tactics |
| `wilds_skill_tactics.gd` | regular_eligibility | wilds_skill_tactics |
| `wilds_skill_tactics.gd` | regular_cast_denial | wilds_skill_tactics |
| `wilds_skill_tactics.gd` | regular_response_profiles | wilds_skill_tactics |
| `enemy_skill_responses.gd` | ar11_execution_1 | enemy_attack_execution |
| `enemy_skill_responses.gd` | cb06_0 | enemy_balance |
| `enemy_skill_responses.gd` | canopy_release | event_audio |
| `enemy_skill_responses.gd` | resolved_canopy_circle | enemy_move_feedback |
| `combat_feedback.gd` | vfx06_59 | presentation |
| `combat_feedback.gd` | vfx04_label_lanes | presentation |
| `combat_feedback.gd` | vfx04_label_signature | presentation |
| `combat_feedback.gd` | cb07_0 | expedition_sustain |
| `combat_feedback.gd` | space_pull_from_slow | enemy_move_feedback |
| `combat_feedback.gd` | callout_height_override | enemy_move_feedback |
| `character_profile.gd` | ct01_whole_xp_1 | classes, characters, loot, persistence_operations |
| `character_profile.gd` | ct01_whole_xp_2 | classes, characters, loot, persistence_operations |
| `character_profile.gd` | ct01_whole_xp_3 | classes, characters, loot, persistence_operations |
| `character_profile.gd` | ct01_whole_xp_4 | classes, characters, loot, persistence_operations |
| `character_profile.gd` | ct01_whole_xp_5 | classes, characters, loot, persistence_operations |
| `character_profile.gd` | ct01_whole_xp_6 | classes, characters, loot, persistence_operations |
| `character_profile.gd` | ct01_whole_xp_7 | classes, characters, loot, persistence_operations |
| `character_profile.gd` | cr05_progression_1 | classes, life, combat_affinity_contracts |
| `character_profile.gd` | normalize_warden_tree_choices | warden_progression |
| `content_ids.gd` | ct01_whole_xp_1 | classes, characters, loot, persistence_operations |
| `content_ids.gd` | ct01_whole_xp_2 | classes, characters, loot, persistence_operations |
| `content_ids.gd` | ct01_whole_xp_3 | classes, characters, loot, persistence_operations |
| `content_ids.gd` | subclass_manifest | warden_progression |
| `content_ids.gd` | manifest_warden_nodes | warden_progression |
| `progression_tree.gd` | show_warden_subclass_labels | warden_progression |
| `progression_tree.gd` | show_unlearned_warden_routes | warden_progression |
| `class_ability_targeting.gd` | ar08_lifecycle_1 | player_lifecycle |
| `class_ability_targeting.gd` | botanical_mantle_target_sight | directional_cover, world_presentation, enemy_attack_plan |
| `class_ability_targeting.gd` | tc01_ranged_clearance_2 | ability_aim, combat, ranged_release, hex_terrain |
| `class_ability_targeting.gd` | tc01_ranged_clearance_3 | ability_aim, combat, ranged_release, hex_terrain |
| `class_ability_targeting.gd` | tc01_ranged_clearance_4 | ability_aim, combat, ranged_release, hex_terrain |
| `class_ability_targeting.gd` | subclass_footprint | warden_progression |
| `class_ability_targeting.gd` | subclass_plan | warden_progression |
| `ability_aim.gd` | ar06_cooldown_1 | player_cooldowns |
| `ability_aim.gd` | ar06_cooldown_2 | player_cooldowns |
| `ability_aim.gd` | vital_aim_2 | vital_affinity, combat_affinity_contracts, core_combat, ability_aim, combat |
| `ability_aim.gd` | vital_aim_3 | vital_affinity, combat_affinity_contracts, core_combat, ability_aim, combat |
| `ability_aim.gd` | vital_aim_4 | vital_affinity, combat_affinity_contracts, core_combat, ability_aim, combat |
| `ability_aim.gd` | core_curved_and_link_guides | core_combat |
| `ability_aim.gd` | subclass_aim_preview | warden_progression |
| `ability_aim.gd` | subclass_commit_aim | warden_progression |
| `main_menu.gd` | title_settings_back | title_play, menu_layout, settings |
| `main_menu.gd` | coop_setup_script | connection_flow, menu_layout, menus, characters |
| `main_menu.gd` | coop_setup_owner | connection_flow, menu_layout, menus, characters |
| `main_menu.gd` | coop_setup_fields | connection_flow, menu_layout, menus, characters |
| `main_menu.gd` | coop_setup_heading | connection_flow, menu_layout, menus, characters |
| `main_menu.gd` | coop_setup_mount | connection_flow, menu_layout, menus, characters |
| `main_menu.gd` | coop_setup_retry | connection_flow, menu_layout, menus, characters |
| `main_menu.gd` | coop_setup_traveler | connection_flow, menu_layout, menus, characters |
| `main_menu.gd` | coop_setup_launch | connection_flow, menu_layout, menus, characters |
| `main_menu.gd` | coop_setup_request | connection_flow, menu_layout, menus, characters |
| `main_menu.gd` | coop_setup_saved_port | connection_flow, menu_layout, menus, characters |
| `main_menu.gd` | coop_setup_guarded_refusal | connection_flow, menu_layout, menus, characters |
| `main_menu.gd` | coop_setup_guarded_launch | connection_flow, menu_layout, menus, characters |
| `main_menu.gd` | coop_setup_guarded_dismiss | connection_flow, menu_layout, menus, characters |
| `main_menu.gd` | play_layout_ready_2 | title_play |
| `main_menu.gd` | play_layout_ready_3 | title_play |
| `main_menu.gd` | play_layout_ready_4 | title_play |
| `main_menu.gd` | play_layout_ready_5 | title_play |
| `main_menu.gd` | play_layout_ready_6 | title_play |
| `main_menu.gd` | play_layout_build_garden_banner | title_play |
| `main_menu.gd` | play_layout_select_slot | title_play |
| `main_menu.gd` | title_play_fields | title_play |
| `main_menu.gd` | title_play_ready_3 | title_play |
| `main_menu.gd` | title_play_ready_4 | title_play |
| `main_menu.gd` | title_play_ready_5 | title_play |
| `main_menu.gd` | title_play_ready_6 | title_play |
| `main_menu.gd` | title_play_garden_name_input | title_play |
| `main_menu.gd` | title_play_select_slot | title_play |
| `main_menu.gd` | title_play_refresh_characters | title_play |
| `main_menu.gd` | title_play_refresh_characters_2 | title_play |
| `main_menu.gd` | title_play_new_game | title_play |
| `main_menu.gd` | title_play_create_and_launch | title_play |
| `main_menu.gd` | title_play_request_delete_save | title_play |
| `main_menu.gd` | title_play_confirm_delete_save | title_play |
| `main_menu.gd` | title_play_confirm_delete_save_2 | title_play |
| `main_menu.gd` | coop_primary_action | menu_layout |
| `main_menu.gd` | title_recovery_notice_wrap | menu_layout |
| `main_menu.gd` | title_recovery_wrap | menu_layout |
| `main_menu.gd` | garden_primary_action | menu_layout |
| `main_menu.gd` | suspended_expedition_1 | expedition_continuation |
| `main_menu.gd` | suspended_expedition_2 | expedition_continuation |
| `main_menu.gd` | suspended_expedition_3 | expedition_continuation |
| `main_menu.gd` | suspended_expedition_4 | expedition_continuation |
| `main_menu.gd` | suspended_expedition_5 | expedition_continuation |
| `main_menu.gd` | experimental_coop_1 | hex_terrain, terrain, connection_flow, garden |
| `main_menu.gd` | experimental_coop_2 | hex_terrain, terrain, connection_flow, garden |
| `main_menu.gd` | experimental_coop_3 | hex_terrain, terrain, connection_flow, garden |
| `main_menu.gd` | experimental_coop_5 | hex_terrain, terrain, connection_flow, garden |
| `main_menu.gd` | experimental_coop_7 | hex_terrain, terrain, connection_flow, garden |
| `main_menu.gd` | experimental_coop_9 | hex_terrain, terrain, connection_flow, garden |
| `main_menu.gd` | experimental_terrain_3 | hex_terrain, terrain, garden, persistence_operations |
| `main_menu.gd` | experimental_terrain_7 | hex_terrain, terrain, garden, persistence_operations |
| `main_menu.gd` | experimental_terrain_11 | hex_terrain, terrain, garden, persistence_operations |
| `main_menu.gd` | experimental_terrain_13 | hex_terrain, terrain, garden, persistence_operations |
| `main_menu.gd` | experimental_terrain_15 | hex_terrain, terrain, garden, persistence_operations |
| `main_menu.gd` | experimental_terrain_17 | hex_terrain, terrain, garden, persistence_operations |
| `main_menu.gd` | experimental_terrain_19 | hex_terrain, terrain, garden, persistence_operations |
| `main_menu.gd` | production_route_1 | persistence_operations, persistence_authorization, persistence_recovery_plan, persistence_save_access, menus, characters, developer_garden, connection_flow |
| `main_menu.gd` | production_route_2 | persistence_operations, persistence_authorization, persistence_recovery_plan, persistence_save_access, menus, characters, developer_garden, connection_flow, title_play |
| `main_menu.gd` | production_route_3 | persistence_operations, persistence_authorization, persistence_recovery_plan, persistence_save_access, menus, characters, developer_garden, connection_flow |
| `main_menu.gd` | production_route_4 | persistence_operations, persistence_authorization, persistence_recovery_plan, persistence_save_access, menus, characters, developer_garden, connection_flow |
| `main_menu.gd` | production_route_5 | persistence_operations, persistence_authorization, persistence_recovery_plan, persistence_save_access, menus, characters, developer_garden, connection_flow |
| `main_menu.gd` | production_route_6 | persistence_operations, persistence_authorization, persistence_recovery_plan, persistence_save_access, menus, characters, developer_garden, connection_flow |
| `main_menu.gd` | production_route_7 | persistence_operations, persistence_authorization, persistence_recovery_plan, persistence_save_access, menus, characters, developer_garden, connection_flow |
| `main_menu.gd` | production_route_8 | persistence_operations, persistence_authorization, persistence_recovery_plan, persistence_save_access, menus, characters, developer_garden, connection_flow |
| `main_menu.gd` | production_route_9 | persistence_operations, persistence_authorization, persistence_recovery_plan, persistence_save_access, menus, characters, developer_garden, connection_flow |
| `main_menu.gd` | production_route_10 | persistence_operations, persistence_authorization, persistence_recovery_plan, persistence_save_access, menus, characters, developer_garden, connection_flow |
| `main_menu.gd` | production_route_11 | persistence_operations, persistence_authorization, persistence_recovery_plan, persistence_save_access, menus, characters, developer_garden, connection_flow |
| `main_menu.gd` | production_route_12 | persistence_operations, persistence_authorization, persistence_recovery_plan, persistence_save_access, menus, characters, developer_garden, connection_flow |
| `main_menu.gd` | production_route_14 | persistence_operations, persistence_authorization, persistence_recovery_plan, persistence_save_access, menus, characters, developer_garden, connection_flow |
| `main_menu.gd` | production_route_15 | persistence_operations, persistence_authorization, persistence_recovery_plan, persistence_save_access, menus, characters, developer_garden, connection_flow |
| `main_menu.gd` | production_route_16 | persistence_operations, persistence_authorization, persistence_recovery_plan, persistence_save_access, menus, characters, developer_garden, connection_flow |
| `main_menu.gd` | guarded_lifecycle_1 | persistence_operations, connection_flow, menus, settings |
| `main_menu.gd` | guarded_lifecycle_2 | persistence_operations, connection_flow, menus, settings |
| `main_menu.gd` | guarded_lifecycle_3 | persistence_operations, connection_flow, menus, settings |
| `main_menu.gd` | cleanup_feedback_1 | persistence_operations |
| `main_menu.gd` | cb02_main_menu_1_16 | combat_balance_preview |
| `main_menu.gd` | title_music_depart | soundscape |
| `main_menu.gd` | title_music_enter | soundscape |
| `main_menu.gd` | character_roots | menu_layout |
| `main_menu.gd` | action_roots | menu_layout |
| `main_menu.gd` | slot_roots | menu_layout |
| `main_menu.gd` | developer_title_settings | developer_garden |
| `main_menu.gd` | close_join_before_launch | connection_flow |
| `main_menu.gd` | remember_connection_roles | connection_flow |
| `main_menu.gd` | launch_connection_feedback | connection_flow |
| `main_menu.gd` | launch_network_port | connection_flow |
| `main_menu.gd` | hosting_settings_button | connection_flow |
| `main_menu.gd` | coop_join_copy | connection_flow |
| `main_menu.gd` | separate_host_port | connection_flow |
| `main_menu.gd` | host_port_state | connection_flow |
| `thief_escape.gd` | committed_theft_cue | event_audio |
| `assets/shaders/garden_path.gdshader` | scan_soil | garden_life |
| `field_traveller.gd` | lift_seed_focus | avatar_motion_view, ranged_release |
| `combat_director.gd` | ar08_lifecycle_1 | player_lifecycle |
| `combat_director.gd` | ar08_lifecycle_2 | player_lifecycle |
| `combat_director.gd` | ar08_lifecycle_3 | player_lifecycle |
| `combat_director.gd` | ar08_lifecycle_4 | player_lifecycle |
| `combat_director.gd` | ar07_vitals_1 | player_vitals |
| `combat_director.gd` | ar07_vitals_2 | player_vitals |
| `combat_director.gd` | ar07_vitals_3 | player_vitals |
| `combat_director.gd` | ar07_vitals_4 | player_vitals |
| `combat_director.gd` | cb06_0 | enemy_balance |
| `combat_director.gd` | cb06_1 | enemy_balance |
| `combat_director.gd` | dream_lure_pursuit | core_combat |
| `boss_lair_fights.gd` | orchard_spin_disk | orchard_encounter, boss_lair_fights, enemy_attack_execution |
| `boss_lair_fights.gd` | ar11_execution_1 | enemy_attack_execution |
| `boss_lair_fights.gd` | ct05_oracle_1 | oracle_progression |
| `boss_lair_fights.gd` | cb06_0 | enemy_balance |
| `boss_lair_fights.gd` | cb06_1 | enemy_balance |
| `boss_lair_fights.gd` | orchard_resolve_cage | boss_lair_fights |
| `boss_lair_fights.gd` | lair_charge | event_audio |
| `boss_lair_fights.gd` | lair_release | event_audio |
| `boss_lair_fights.gd` | lair_windup | event_audio |
| `boss_phase_fights.gd` | ar11_execution_1 | enemy_attack_execution |
| `boss_phase_fights.gd` | ar11_execution_2 | enemy_attack_execution |
| `boss_phase_fights.gd` | ct05_oracle_1 | oracle_progression |
| `boss_phase_fights.gd` | ct05_oracle_2 | oracle_progression |
| `boss_phase_fights.gd` | cb06_0 | enemy_balance |
| `boss_phase_fights.gd` | cb06_1 | enemy_balance |
| `boss_phase_fights.gd` | boss_release | event_audio |
| `boss_phase_fights.gd` | boss_hatch_release | event_audio |
| `boss_phase_fights.gd` | boss_lane_release | event_audio |
| `boss_phase_fights.gd` | boss_release_state | event_audio |
| `boss_phase_fights.gd` | boss_windup | event_audio |
| `enemy_move_feedback.gd` | orchard_spin_receipt | orchard_encounter, enemy_move_feedback, world_presentation, world_snapshot |
| `enemy_move_feedback.gd` | botanical_boulder_center | enemy_framework_live, developer_testing_arena, enemy_move_feedback, world_snapshot, boss_lair_fights, boss_phase_fights |
| `enemy_move_feedback.gd` | botanical_pending_spore | enemy_framework_live, enemy_move_feedback, world_snapshot, boss_lair_fights, boss_phase_fights |
| `enemy_move_feedback.gd` | botanical_spore_impact | enemy_framework_live, enemy_move_feedback, world_snapshot, boss_lair_fights, boss_phase_fights |
| `enemy_move_feedback.gd` | orchard_locked_release | boss_lair_fights |
| `combat_audio.gd` | orchard_spin_audio | orchard_encounter, boss_lair_fights |
| `combat_audio.gd` | orchard_cage_cast_audio | boss_lair_fights |
| `subclass_combat.gd` | suspended_expedition_1 | expedition_continuation, player_protection |
| `subclass_combat.gd` | suspended_expedition_2 | expedition_continuation, player_protection |
| `subclass_combat.gd` | er01_ally_heal | expedition_statistics |
| `subclass_combat.gd` | ar08_lifecycle_1 | player_lifecycle |
| `subclass_combat.gd` | ar08_lifecycle_4 | player_lifecycle |
| `subclass_combat.gd` | ar08_lifecycle_5 | player_lifecycle |
| `subclass_combat.gd` | ar07_vitals_1 | player_vitals |
| `subclass_combat.gd` | ar07_vitals_2 | player_vitals |
| `subclass_combat.gd` | ar06_cooldown_1 | player_cooldowns |
| `subclass_combat.gd` | ar06_cooldown_2 | player_cooldowns |
| `subclass_combat.gd` | ct05_oracle_2 | oracle_progression |
| `subclass_combat.gd` | ct04_reaper_1 | warden_progression, reaper_progression |
| `subclass_combat.gd` | ct04_reaper_3 | warden_progression, reaper_progression |
| `subclass_combat.gd` | ct04_reaper_4 | warden_progression, reaper_progression |
| `subclass_combat.gd` | ct03_ranger_1 | warden_progression, ranger_progression |
| `subclass_combat.gd` | ct03_ranger_3 | warden_progression, ranger_progression |
| `subclass_combat.gd` | ct03_ranger_6 | warden_progression, ranger_progression |
| `subclass_combat.gd` | ct02_1 | weaver_progression, warden_progression, combat_affinity_contracts |
| `subclass_combat.gd` | ct02_2 | weaver_progression, warden_progression, combat_affinity_contracts |
| `subclass_combat.gd` | ct02_4 | weaver_progression, warden_progression, combat_affinity_contracts |
| `subclass_combat.gd` | ct02_7 | weaver_progression, warden_progression, combat_affinity_contracts |
| `subclass_combat.gd` | ct02_10 | weaver_progression, warden_progression, combat_affinity_contracts |
| `subclass_combat.gd` | ct02_11 | weaver_progression, warden_progression, combat_affinity_contracts |
| `subclass_combat.gd` | cr04c_spirit_1 | spirit_affinity, core_combat, combat_affinity_contracts |
| `subclass_combat.gd` | cr03_cast_skill | frost_affinity |
| `subclass_combat.gd` | cb07_0 | expedition_sustain |
| `subclass_combat.gd` | cb07_1 | expedition_sustain |
| `subclass_combat.gd` | cb07_2 | expedition_sustain |
| `subclass_combat.gd` | cb07_4 | expedition_sustain |
| `subclass_combat.gd` | healing_roll_0 | healing_rolls |
| `subclass_combat.gd` | healing_roll_1 | healing_rolls |
| `subclass_combat.gd` | healing_roll_2 | healing_rolls |
| `subclass_combat.gd` | healing_roll_3 | healing_rolls |
| `subclass_combat.gd` | healing_roll_4 | healing_rolls |
| `subclass_combat.gd` | cb04_ward_time_1 | class_balance |
| `subclass_combat.gd` | cb04_0 | class_balance |
| `subclass_combat.gd` | cb04_1 | class_balance |
| `subclass_combat.gd` | cb04_3 | class_balance |
| `subclass_combat.gd` | cb04_5 | class_balance |
| `subclass_combat.gd` | cb04_8 | class_balance |
| `subclass_combat.gd` | cb04_9 | class_balance |
| `subclass_combat.gd` | cb02_subclass_combat_2_3 | combat_balance_preview |
| `subclass_combat.gd` | cb02_subclass_combat_1_2 | combat_balance_preview |
| `subclass_combat.gd` | vitals_subclass_ally | combat_vitals |
| `subclass_combat.gd` | vitals_subclass_siphon | combat_vitals |
| `expedition_life.gd` | er01_falls | expedition_statistics |
| `expedition_life.gd` | er01_revivals | expedition_statistics |
| `expedition_life.gd` | ar08_lifecycle_1 | player_lifecycle |
| `expedition_life.gd` | ar08_lifecycle_2 | player_lifecycle |
| `expedition_life.gd` | ar08_lifecycle_3 | player_lifecycle |
| `expedition_life.gd` | ar08_lifecycle_4 | player_lifecycle |
| `expedition_life.gd` | ar08_lifecycle_5 | player_lifecycle |
| `expedition_life.gd` | ar08_lifecycle_6 | player_lifecycle |
| `expedition_life.gd` | ar07_vitals_1 | player_vitals |
| `expedition_life.gd` | ar07_vitals_2 | player_vitals |
| `expedition_life.gd` | ar07_vitals_3 | player_vitals |
| `expedition_life.gd` | ar07_vitals_4 | player_vitals |
| `expedition_life.gd` | ar07_vitals_5 | player_vitals |
| `expedition_life.gd` | ar07_vitals_6 | player_vitals |
| `expedition_life.gd` | ec01_1 | affinity_cards |
| `expedition_life.gd` | cr05_grafts_1 | combat_affinity_contracts, weapons, classes, life |
| `expedition_life.gd` | cr05_progression_1 | classes, life, combat_affinity_contracts |
| `expedition_life.gd` | cr04a_affinity_1 | fire_affinity, vital_affinity, combat_affinity_contracts |
| `expedition_life.gd` | cr04a_affinity_3 | fire_affinity, vital_affinity, combat_affinity_contracts |
| `expedition_life.gd` | guarded_expedition_1 | persistence_operations, life, combat |
| `expedition_life.gd` | guarded_expedition_2 | persistence_operations, life, combat |
| `expedition_life.gd` | guarded_expedition_4 | persistence_operations, life, combat |
| `expedition_life.gd` | guarded_expedition_5 | persistence_operations, life, combat |
| `expedition_life.gd` | guarded_expedition_6 | persistence_operations, life, combat |
| `expedition_life.gd` | guarded_expedition_7 | persistence_operations, life, combat |
| `expedition_life.gd` | guarded_expedition_8 | persistence_operations, life, combat |
| `expedition_life.gd` | cb07_0 | expedition_sustain |
| `expedition_life.gd` | cb03_resolved_maximum_health | weapon_balance |
| `expedition_life.gd` | cb02_expedition_life_5_7 | combat_balance_preview |
| `expedition_life.gd` | cb02_expedition_life_4_6 | combat_balance_preview |
| `expedition_life.gd` | cb02_expedition_life_2_4 | combat_balance_preview |
| `expedition_life.gd` | cb02_expedition_life_1_3 | combat_balance_preview |
| `expedition_life.gd` | vitals_revive_threshold | combat_vitals |
| `expedition_life.gd` | vitals_player_maximum | combat_vitals |
| `expedition_life.gd` | vitals_revive_constants | combat_vitals |
| `party_hud.gd` | ar08_lifecycle_1 | player_lifecycle, party_ui |
| `party_hud.gd` | ar07_vitals_1 | player_vitals, party_ui |
| `diagnostic_watch.gd` | ar08_lifecycle_1 | player_lifecycle, diagnostics |
| `diagnostic_watch.gd` | ar08_lifecycle_2 | player_lifecycle, diagnostics |
| `diagnostic_watch.gd` | ar07_vitals_1 | player_vitals, diagnostics |
| `diagnostic_watch.gd` | ar07_vitals_2 | player_vitals, diagnostics |
| `diagnostic_watch.gd` | preview_logged_health_scale | combat_balance_preview |
| `combat_balance_preview.gd` | ar07_vitals_1 | player_vitals |
| `combat_balance_preview.gd` | ar07_vitals_2 | player_vitals |
| `combat_balance_preview.gd` | ar07_vitals_3 | player_vitals |
| `combat_balance_preview.gd` | ar01_native_health | expedition_grafts, life |
| `combat_balance_preview.gd` | ec01_speed_rate_label | affinity_cards, expedition_summary, weapons |
| `combat_balance_preview.gd` | cb07_0 | expedition_sustain |
| `combat_balance_preview.gd` | cb06_0 | enemy_balance |
| `combat_balance_preview.gd` | healing_roll_1 | healing_rolls |
| `combat_balance_preview.gd` | healing_roll_3 | healing_rolls |
| `combat_balance_preview.gd` | healing_roll_4 | healing_rolls |
| `combat_balance_preview.gd` | healing_roll_5 | healing_rolls |
| `combat_balance_preview.gd` | healing_roll_6 | healing_rolls |
| `combat_balance_preview.gd` | healing_roll_7 | healing_rolls |
| `combat_balance_preview.gd` | cb03_capped_vitals | weapon_balance |
| `combat_balance_preview.gd` | cb03_followup_amount | weapon_balance |
| `combat_balance_preview.gd` | cb03_committed_roll | weapon_balance |
| `combat_balance_preview.gd` | cb03_authored_spread | weapon_balance |
| `combat_balance_preview.gd` | cb03_fractional_vitals | weapon_balance |
| `combat_balance_preview.gd` | cb03_component_hp_fields | weapon_balance |
| `subclass_catalog.gd` | ec01_playtest_5 | weaver_progression, classes, class_tree_access |
| `subclass_catalog.gd` | ct05_oracle_1 | oracle_progression |
| `subclass_catalog.gd` | ct04_reaper_1 | warden_progression, reaper_progression |
| `subclass_catalog.gd` | cb04_1 | class_balance |
| `subclass_catalog.gd` | cb04_2 | class_balance |
| `subclass_catalog.gd` | cb04_4 | class_balance |
| `subclass_catalog.gd` | cb04_5 | class_balance |
| `expedition_pressure.gd` | cb06_0 | enemy_balance |
| `expedition_pressure.gd` | cb06_1 | enemy_balance |
| `expedition_pressure.gd` | cb06_2 | enemy_balance |
| `expedition_pressure.gd` | cb06_3 | enemy_balance |
| `expedition_pressure.gd` | cb06_4 | enemy_balance |
| `expedition_pressure.gd` | cb06_5 | enemy_balance |
| `class_skill_balance.gd` | ec01_speed_class_cooldown_limit | class_balance, expedition_summary |
| `class_skill_balance.gd` | cb07_0 | expedition_sustain |
| `health_orb.gd` | cb07_0 | expedition_sustain |
| `health_orb.gd` | cb07_1 | expedition_sustain |
| `health_orb.gd` | cb07_2 | expedition_sustain |
| `health_orb.gd` | cb07_3 | expedition_sustain |
| `health_orb.gd` | cb07_4 | expedition_sustain |
| `assets/characters/weapon_actions.json` | fan_release_profile (fan) | ranged_release, ability_aim, avatar_motion_view, weapons, weapon_attacks, combat, presentation, oracle_progression, hex_terrain, expedition_continuation |
| `assets/characters/weapon_actions.json` | censer_release_profile (censer) | avatar_motion_view, ranged_release, ability_aim, core_combat, weapons, weapon_attacks, combat, presentation, oracle_progression, hex_terrain, expedition_continuation |
| `assets/characters/weapon_actions.json` | bell_wave_profile (bell) | avatar_motion_view, weapons, weapon_attacks, combat, presentation, oracle_progression, hex_terrain, expedition_continuation, core_combat |
| `assets/characters/weapon_actions.json` | orb_release_profile (orb) | ranged_release, avatar_motion_view, core_combat, weapons, weapon_attacks, combat, presentation, hex_terrain, expedition_continuation |
| `assets/enemies/catalog.json` | cb06_0 (nameless.preview_hp, preview_hit_hp) | enemy_balance |
| `assets/enemies/catalog.json` | cb06_1 (matriarch.preview_hp, preview_hit_hp) | enemy_balance |
| `assets/enemies/catalog.json` | cb06_2 (drowned.preview_hp, preview_hit_hp) | enemy_balance |
| `assets/enemies/catalog.json` | cb06_3 (orchard.preview_hp, preview_hit_hp) | enemy_balance |
| `assets/enemies/catalog.json` | cb06_4 (root_choir.preview_hp, preview_hit_hp) | enemy_balance |
| `assets/enemies/catalog.json` | cb06_5 (glasscap.preview_hp, preview_hit_hp) | enemy_balance |
| `assets/enemies/catalog.json` | cb06_6 (ashen_hart.preview_hp, preview_hit_hp) | enemy_balance |
| `assets/enemies/catalog.json` | cb06_7 (graft_thief.preview_hp, preview_hit_hp) | enemy_balance |
| `assets/enemies/catalog.json` | cb06_8 (pallbearer.preview_hp, preview_hit_hp) | enemy_balance |
| `assets/enemies/catalog.json` | cb06_9 (spore_widow.preview_hp, preview_hit_hp) | enemy_balance |
| `assets/enemies/catalog.json` | cb06_10 (seamroot.preview_hp, preview_hit_hp) | enemy_balance |
| `assets/enemies/catalog.json` | cb06_11 (lantern_lure.preview_hp, preview_hit_hp) | enemy_balance |
| `assets/enemies/catalog.json` | cb06_12 (hollowback.preview_hp, preview_hit_hp) | enemy_balance |
| `assets/enemies/catalog.json` | cb06_13 (root_shepherd.preview_hp, preview_hit_hp) | enemy_balance |
| `assets/enemies/catalog.json` | cb06_14 (broodmother.preview_hp, preview_hit_hp) | enemy_balance |
| `assets/enemies/catalog.json` | cb06_15 (wasp.preview_hp, preview_hit_hp) | enemy_balance |
| `assets/enemies/catalog.json` | cb06_16 (colossus.preview_hp, preview_hit_hp) | enemy_balance |
| `assets/enemies/catalog.json` | cb06_17 (orchid.preview_hp, preview_hit_hp) | enemy_balance |
| `assets/enemies/catalog.json` | cb06_18 (willow.preview_hp, preview_hit_hp) | enemy_balance, directional_cover |
| `assets/enemies/catalog.json` | cb06_19 (thornmaw.preview_hp, preview_hit_hp) | enemy_balance |
| `assets/enemies/catalog.json` | cb06_20 (bellcap.preview_hp, preview_hit_hp) | enemy_balance |
| `assets/enemies/catalog.json` | cb06_21 (gallhorn.preview_hp, preview_hit_hp) | enemy_balance |
| `assets/enemies/catalog.json` | cb06_22 (nightbloom.preview_hp, preview_hit_hp) | enemy_balance |
| `assets/enemies/catalog.json` | cb06_23 (rootbound.preview_hp, preview_hit_hp) | enemy_balance |
| `assets/enemies/catalog.json` | species_variants_1 (seamroot.description) | enemy_attack_plan, certified_landing, enemy_framework_live, gameplay_ui, enemies, living_archive, expedition_statistics |
| `assets/enemies/catalog.json` | species_variants_0 (orchid.description) | enemy_attack_plan |
| `assets/enemies/catalog.json` | enemy_attack_plan_0 (colossus.description) | enemy_attack_plan, expanding_wave, enemy_framework_live, gameplay_ui, enemies, living_archive, expedition_statistics |
| `assets/enemies/catalog.json` | choir_copy (root_choir.description) | enemy_attack_plan, sonic_relay, enemy_framework_live, enemy_redesign_models, gameplay_ui, enemies, living_archive, expedition_statistics |
| `assets/enemies/catalog.json` | botanical_bramble_identity (rootbound.name, description) | enemy_redesign_models, enemy_framework_live, enemy_attack_plan, developer_testing_arena, gameplay_ui, enemies, living_archive, expedition_statistics |
| `assets/enemies/catalog.json` | botanical_pollen_identity (bellcap.name, description) | sustained_support, enemy_redesign_models, enemy_framework_live, enemy_attack_plan, developer_testing_arena, gameplay_ui, enemies, living_archive, expedition_statistics |
| `assets/enemies/catalog.json` | botanical_mould_identity (gallhorn.name, description) | committed_front_trail, enemy_redesign_models, enemy_framework_live, enemy_attack_plan, developer_testing_arena, gameplay_ui, enemies, living_archive, expedition_statistics |
| `assets/enemies/catalog.json` | botanical_wicker_identity (thornmaw.name, description) | stationary_opening, enemy_redesign_models, enemy_framework_live, enemy_attack_plan, developer_testing_arena, gameplay_ui, enemies, living_archive, expedition_statistics |
| `assets/enemies/catalog.json` | botanical_mantle_identity (willow.name, description) | directional_cover, enemy_framework_live, enemy_redesign_models, gameplay_ui, enemies, living_archive, expedition_statistics |
| `assets/enemies/catalog.json` | botanical_rootwrought_identity (colossus.name) | expanding_wave, enemy_framework_live, enemy_redesign_models, gameplay_ui, enemies, living_archive, expedition_statistics |
| `assets/enemies/catalog.json` | botanical_coilpod_identity (hollowback.name, description) | phase_shell, enemy_framework_live, enemy_redesign_models, gameplay_ui, enemies, living_archive, expedition_statistics |
| `assets/enemies/catalog.json` | botanical_seamroot_identity (seamroot.name) | certified_landing, enemy_framework_live, enemy_redesign_models, gameplay_ui, enemies, living_archive, expedition_statistics |
| `assets/enemies/catalog.json` | botanical_husk_identity (wasp.name, description) | certified_landing, enemy_framework_live, enemy_redesign_models, gameplay_ui, enemies, living_archive, expedition_statistics |
| `assets/enemies/catalog.json` | botanical_cinder_identity (ashen_hart.name, description) | health_pressure, enemy_framework_live, enemy_redesign_models, gameplay_ui, enemies, living_archive, expedition_statistics |
| `assets/enemies/catalog.json` | botanical_thornweft_identity (spore_widow.name, description) | runner_path, enemy_framework_live, enemy_redesign_models, gameplay_ui, enemies, living_archive, expedition_statistics |
| `assets/enemies/catalog.json` | botanical_chorus_identity (root_choir.name) | sonic_relay, enemy_framework_live, enemy_redesign_models, gameplay_ui, enemies, living_archive, expedition_statistics |
| `assets/enemies/catalog.json` | botanical_grave_identity (pallbearer.name, description) | corpse_reanimation, enemy_framework_live, enemy_redesign_models, gameplay_ui, enemies, living_archive, expedition_statistics |
| `assets/enemies/catalog.json` | botanical_sporemidden_identity (broodmother.name, description) | bounded_brood, enemy_framework_live, enemy_redesign_models, gameplay_ui, enemies, living_archive, expedition_statistics |
| `assets/enemies/catalog.json` | botanical_wilt_identity (glasscap.name, description) | manifestations, enemy_framework_live, enemy_redesign_models, gameplay_ui, enemies, living_archive, expedition_statistics |
| `assets/enemies/catalog.json` | botanical_lantern_identity (lantern_lure.name, description) | lantern_bait, enemy_framework_live, enemy_redesign_models, gameplay_ui, enemies, living_archive, expedition_statistics |
| `assets/data/weapon_template.json` | cb03_template_roll_spread (roll_spread_hp) | weapon_balance |
| `enemy_display_models.gd` | prepare_floor (method body) | enemy_redesign_models, world_snapshot, hex_terrain |
| `expedition_statistics.gd` | resume_clock (method body) | expedition_statistics, solo_menu_pause, expedition_continuation |
| `expedition_statistics.gd` | set_solo_paused (method body) | expedition_statistics, solo_menu_pause |
| `ui/gameplay/gameplay_ui.gd` | accept_collection (method body) | gameplay_ui, collection_feedback, items, local_gameplay_input |
| `ui/gameplay/gameplay_ui.gd` | _focus_panel (method body) | gameplay_ui, menu_layout, player_build_ui, oracle_progression |
| `ui/gameplay/gameplay_ui.gd` | session_shortcut (method body) | solo_menu_pause, local_gameplay_input, menus, gameplay_ui, field_guide |
| `ui/gameplay/gameplay_ui.gd` | session_navigation_open (method body) | solo_menu_pause, gameplay_ui, menus |
| `vital_combat.gd` | has_vitality (method body) | vital_affinity, affinity_cards, combat_effects, presentation, world_snapshot |
| `vital_combat.gd` | harvest_enabled (method body) | vital_affinity, affinity_cards, combat_effects, presentation, world_snapshot |
| `combat_status.gd` | active_deadline (method body) | affinity_cards, combat_effects, presentation, world_snapshot |
| `combat_status.gd` | add_card_preparations (method body) | affinity_cards, combat_effects, presentation, world_snapshot |
| `status_feedback.gd` | aura_mesh (method body) | affinity_cards, combat_effects, presentation, world_snapshot, player_protection, player_hit_conditions, expedition_grafts |
| `status_feedback.gd` | create_aura (method body) | affinity_cards, combat_effects, presentation, world_snapshot, player_protection, player_hit_conditions, expedition_grafts |
| `status_feedback.gd` | follow_aura (method body) | affinity_cards, combat_effects, presentation, world_snapshot, player_protection, player_hit_conditions, expedition_grafts |
| `spirit_affinity.gd` | card_status_deadlines (method body) | spirit_affinity, affinity_cards, combat_effects, presentation, world_snapshot |
| `expedition_participation.gd` | graft_altar_open (method body) | expedition_participation, expedition_grafts, world_presentation, world_snapshot |
| `expedition_participation.gd` | roll_graft_altar (method body) | expedition_participation, expedition_grafts, expedition_continuation |
| `expedition_grafts.gd` | adaptation_for_item (method body) | expedition_grafts, items, player_build_ui |
| `enemy_catalog.gd` | trophy_source (method body) | enemies, loot, items, bounded_brood |
| `enemy_sporemidden.gd` | drops_sprout (method body) | bounded_brood, loot, encounter_roster, enemy_framework_live |
| `build_payoff_visuals.gd` | style (method body) | combat_effects, presentation, expedition_grafts, developer_live_tuning |
| `native_grafts.gd` | index_botanical_sources (method body) | expedition_grafts, weapons, combat_effects |
| `native_grafts.gd` | tune_strike (method body) | expedition_grafts, weapons, combat, encounter_roster |
| `native_grafts.gd` | botanical_contact (method body) | expedition_grafts, weapons, combat_effects, player_vitals, encounter_roster |
| `native_grafts.gd` | mend (method body) | expedition_grafts, player_vitals, combat_effects, expedition_participation |
| `native_grafts.gd` | coil_snare (method body) | expedition_grafts, weapons, player_protection, player_hit_conditions |
| `native_grafts.gd` | fern_ward (method body) | expedition_grafts, weapons, player_protection, player_hit_conditions |
| `affinity_card_catalog.gd` | flashover_damage (method body) | fire_affinity, affinity_cards, wilds_upgrade_ui, player_build_ui |
| `main_menu.gd` | _ready (method body) | connection_flow, garden, hex_terrain, menu_layout, persistence_operations, settings, terrain, title_play |
| `main_menu.gd` | show_page (method body) | title_play, menu_layout, connection_flow, characters, menus, hex_terrain, terrain, garden, persistence_operations |
| `main_menu.gd` | _input (method body) | title_play, menu_layout, connection_flow, menus, characters |
| `main_menu.gd` | _unhandled_key_input (method body) | title_play, menu_layout, connection_flow, menus, characters |
| `main_menu.gd` | _sync_title_settings (method body) | title_play, menu_layout, settings |
| `main_menu.gd` | _style_title_action (method body) | title_play, menu_layout |
| `main_menu.gd` | _refresh_title_motion (method body) | title_play, menu_layout, settings |
| `main_menu.gd` | _title_motion_enabled (method body) | title_play, menu_layout, settings, garden_life |
| `main_menu.gd` | select_slot (method body) | characters, connection_flow, developer_garden, menus, persistence_authorization, persistence_operations, persistence_recovery_plan, persistence_save_access, title_play |
| `main_menu.gd` | review_recovery (method body) | characters, connection_flow, developer_garden, menus, persistence_authorization, persistence_operations, persistence_recovery_plan, persistence_save_access |
| `main_menu.gd` | review_developer_recovery (method body) | characters, connection_flow, developer_garden, menus, persistence_authorization, persistence_operations, persistence_recovery_plan, persistence_save_access |
| `main_menu.gd` | review_recovery_paths (method body) | characters, connection_flow, developer_garden, menus, persistence_authorization, persistence_operations, persistence_recovery_plan, persistence_save_access |
| `main_menu.gd` | _recovery_save_label (method body) | characters, connection_flow, developer_garden, menus, persistence_authorization, persistence_operations, persistence_recovery_plan, persistence_save_access |
| `main_menu.gd` | _recovery_save_labels (method body) | characters, connection_flow, developer_garden, menus, persistence_authorization, persistence_operations, persistence_recovery_plan, persistence_save_access |
| `main_menu.gd` | select_recovery_owner (method body) | characters, connection_flow, developer_garden, menus, persistence_authorization, persistence_operations, persistence_recovery_plan, persistence_save_access |
| `main_menu.gd` | review_legacy_recovery (method body) | characters, connection_flow, developer_garden, menus, persistence_authorization, persistence_operations, persistence_recovery_plan, persistence_save_access |
| `main_menu.gd` | apply_recovery (method body) | characters, connection_flow, developer_garden, menus, persistence_authorization, persistence_operations, persistence_recovery_plan, persistence_save_access |
| `main_menu.gd` | review_legacy_import (method body) | characters, connection_flow, developer_garden, menus, persistence_authorization, persistence_operations, persistence_recovery_plan, persistence_save_access |
| `main_menu.gd` | import_legacy_saves (method body) | characters, connection_flow, developer_garden, menus, persistence_authorization, persistence_operations, persistence_recovery_plan, persistence_save_access |
| `main_menu.gd` | _older_save_review (method body) | characters, connection_flow, developer_garden, menus, persistence_authorization, persistence_operations, persistence_recovery_plan, persistence_save_access, title_play |
| `settings_panel.gd` | _ready (method body) | garden_cinematics, garden_life, menu_layout, settings |
| `settings_panel.gd` | build_display (method body) | garden_hud, menu_layout, settings |
| `settings_panel.gd` | add_page (method body) | menu_layout, settings |
| `settings_panel.gd` | adapt_layout (method body) | garden_hud, menu_layout, settings |
| `settings_panel.gd` | make_settings_theme (method body) | garden_hud, menu_layout, settings |
| `settings_panel.gd` | graphics_rows (method body) | garden_hud, menu_layout, settings |
| `settings_panel.gd` | edit_graphics (method body) | settings |
| `settings_panel.gd` | refresh_graphics (method body) | settings |
| `settings_panel.gd` | heading (method body) | garden_hud, menu_layout, settings |
| `settings_panel.gd` | sync_category (method body) | garden_hud, menu_layout, settings |
| `settings_panel.gd` | build_hud_preview (method body) | garden_hud, menu_layout, settings |
| `settings_panel.gd` | refresh_hud_preview (method body) | garden_hud, menu_layout, settings |
| `settings_panel.gd` | collapsible (method body) | garden_hud, menu_layout, settings |
| `party_hud.gd` | members (method body) | player_lifecycle, party_ui, player_vitals |
| `character_creator.gd` | build_portrait (method body) | characters, menu_layout, presentation |
| `character_creator.gd` | build_details (method body) | characters, menu_layout, title_play |
| `character_creator.gd` | build_appearance (method body) | characters, menu_layout |
| `character_creator.gd` | build_proportions (method body) | characters, menu_layout |
| `character_creator.gd` | select_class (method body) | characters, menu_layout, title_play |
| `character_creator.gd` | begin (method body) | characters, menu_layout, title_play |
| `garden_commands_world.gd` | handle (method body) | garden_interactions, garden_care, cultivation_growth, seeds, items, knowledge, garden, garden_feature_ui, gate_access, weapons, persistence_operations, garden_cinematics, garden_heart_view |
| `local_gameplay_input.gd` | _join_input (method body) | local_gameplay_input, connection_flow, network_session |
| `local_gameplay_input.gd` | input (method body) | local_gameplay_input, connection_flow, gameplay_ui, menu_layout, menus, developer_garden, developer_testing_arena, garden_development, ability_aim, player_build_ui, expedition_summary, core_combat, solo_menu_pause |
| `local_gameplay_input.gd` | unhandled_key_input (method body) | local_gameplay_input, ability_aim, affinity_cards, core_combat, gameplay_ui, wilds_upgrade_ui, developer_garden, developer_testing_arena, garden_development, garden_view_ports, garden_care, cultivation_growth, connection_flow, network_session, inventory_custody, items, garden_returns, solo_menu_pause |
| `local_gameplay_input.gd` | ui_request (method body) | local_gameplay_input, gameplay_ui, wilds_bestiary, garden_feature_ui, player_build_ui, progression_ui, menus, network_session, party_ui, life, neural_arena, persistence_operations, seeds, expedition_grafts, affinity_cards |
| `session_world.gd` | join_pending (method body) | connection_flow, network_session |
| `world_frame_presentation.gd` | present (method body) | party_ui, world_guidance, spectator_layout, world_presentation, actor_presentation, wilds_bestiary, garden_view_ports, garden_heart_view, gate_access, lantern_bait, wild_flora, guest_replication, event_audio, soundscape, health_pool_hud |
| `world_frame_presentation.gd` | _present_travel (method body) | party_ui, gameplay_ui, gate_access, classes |
| `world_frame_presentation.gd` | _context (method body) | spectator_layout, world_guidance, garden_view_ports, garden_care, garden_stations, gate_access, party_ui, life, wild_flora, lantern_bait, items |
| `world_frame_presentation.gd` | _present_hud (method body) | garden_hud, gameplay_ui, wild_flora, expedition_continuation, boss_health_hud, party_ui, player_lifecycle, player_vitals, player_cooldowns, class_balance, classes, combat_builds, combat_affinity_contracts, warden_progression, void_affinity, affinity_cards, world_snapshot, presentation |
| `world_presentation.gd` | warnings_for_floor (method body) | world_presentation, guest_replication, brambleknot_motion, huskwhorl_presentation, thornweft_motion, cinderbole_presentation, stationary_opening, directional_cover, glasscap_feints, core_combat |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _purchase_refusal (method body) | garden_development, knowledge, persistence_operations |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _add_purchase (method body) | garden_development, living_archive, persistence_operations, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _place_structure (method body) | garden_development, garden_cultivation_structures, actor_collision, persistence_operations, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _begin_construct_placement (method body) | garden_development, gameplay_ui, persistence_operations |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _start_placement (method body) | garden_development, gameplay_ui, garden_cultivation_structures |
| `assets/terrain_m02/experimental/experiment_garden.gd` | configure (method body) | actor_collision, cultivation_growth, garden, garden_canopy, garden_cinematics, garden_development, garden_heart_view, garden_stations, garden_view_ports, hex_terrain, knowledge, persistence_operations, terrain, world_presentation, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _restore_development (method body) | garden_canopy, garden_cinematics, garden_development, hex_terrain, knowledge, persistence_operations, terrain, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _building_name (method body) | gameplay_ui, garden_cultivation_structures, garden_development, knowledge, persistence_operations, terrain, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | display_bed_water (method body) | garden_care, garden_development |
| `assets/terrain_m02/experimental/experiment_garden.gd` | expand (method body) | cultivation_growth, garden, garden_canopy, garden_cinematics, garden_development, garden_heart_view, hex_terrain, knowledge, persistence_operations, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | expansion_route (method body) | garden_canopy, garden_cinematics, garden_development, garden_heart_view |
| `assets/terrain_m02/experimental/experiment_garden.gd` | connection_sites (method body) | actor_collision, cultivation_growth, garden, garden_cinematics, garden_development, garden_heart_view, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _refresh_connections (method body) | actor_collision, cultivation_growth, gameplay_ui, garden, garden_cinematics, garden_cultivation_structures, garden_development, garden_heart_view, hex_terrain, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _may_place (method body) | actor_collision, garden_cinematics, garden_development, garden_heart_view, knowledge, persistence_operations, player_lifecycle, terrain, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _project_inventory (method body) | actor_collision, cultivation_growth, gameplay_ui, garden, garden_cinematics, garden_cultivation_structures, garden_development, garden_heart_view, hex_terrain, knowledge, persistence_operations, terrain, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _refresh_guest_review (method body) | cultivation_growth, gameplay_ui, garden, garden_cultivation_structures, garden_development, knowledge, persistence_operations, terrain, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _initialize_controls (method body) | cultivation_growth, gameplay_ui, garden, garden_cultivation_structures, garden_development, knowledge, persistence_operations, terrain, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _place_selected (method body) | gameplay_ui, garden_cultivation_structures, garden_development, knowledge, persistence_operations, terrain, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _confirm_refund (method body) | gameplay_ui, garden_cultivation_structures, garden_development, knowledge, persistence_operations, terrain, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _show_inventory_info (method body) | cultivation_growth, gameplay_ui, garden, garden_cultivation_structures, garden_development, persistence_operations, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _stored_groups (method body) | gameplay_ui, garden_cultivation_structures, garden_development, persistence_operations, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _stored_ids (method body) | gameplay_ui, garden_cultivation_structures, garden_development, persistence_operations, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _refundable_ids (method body) | gameplay_ui, garden_cultivation_structures, garden_development, persistence_operations, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _stack_label (method body) | gameplay_ui, garden_cultivation_structures, garden_development, persistence_operations, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _selected_kind (method body) | gameplay_ui, garden_cultivation_structures, garden_development, persistence_operations, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _refresh_build_choices (method body) | cultivation_growth, gameplay_ui, garden, garden_cultivation_structures, garden_development, knowledge, persistence_operations, terrain, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | begin_placement (method body) | gameplay_ui, garden_cultivation_structures, garden_development, persistence_operations, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _placement_players (method body) | gameplay_ui, garden_cultivation_structures, garden_development, persistence_operations, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _confirm_placement (method body) | gameplay_ui, garden_cultivation_structures, garden_development, persistence_operations, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _return_to_build (method body) | gameplay_ui, garden_cultivation_structures, garden_development, persistence_operations, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | build_input (method body) | gameplay_ui, garden_cultivation_structures, garden_development, persistence_operations, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | placement_input (method body) | gameplay_ui, garden_cultivation_structures, garden_development, persistence_operations, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _show_ghost (method body) | cultivation_growth, gameplay_ui, garden_cultivation_structures, garden_development, persistence_operations, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _cancel_placement (method body) | gameplay_ui, garden_cultivation_structures, garden_development, knowledge, persistence_operations, terrain, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _placed_name (method body) | gameplay_ui, garden_cultivation_structures, garden_development, persistence_operations, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | contribute (method body) | garden_development, knowledge, living_archive, persistence_operations |
| `assets/terrain_m02/experimental/experiment_garden.gd` | construct (method body) | garden_development, knowledge, living_archive, persistence_operations, terrain, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | open_development (method body) | cultivation_growth, gameplay_ui, garden_cultivation_structures, garden_development, knowledge, persistence_operations, terrain, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _show_placed_info (method body) | cultivation_growth, gameplay_ui, garden, garden_cultivation_structures, garden_development, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _effect_text (method body) | cultivation_growth, gameplay_ui, garden_cultivation_structures, garden_development, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _coverage_info (method body) | cultivation_growth, gameplay_ui, garden_cultivation_structures, garden_development, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _show_cost (method body) | cultivation_growth, gameplay_ui, garden, garden_cultivation_structures, garden_development, knowledge, persistence_operations, terrain, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _structure_summary (method body) | cultivation_growth, gameplay_ui, garden_cultivation_structures, garden_development, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | configure_sanctuary (method body) | cultivation_growth, gameplay_ui, garden_cultivation_structures, garden_development, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | place (method body) | cultivation_growth, gameplay_ui, garden_cultivation_structures, garden_development, hex_terrain, knowledge, persistence_operations, terrain, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _commit_structure (method body) | cultivation_growth, gameplay_ui, garden, garden_cultivation_structures, garden_development, hex_terrain, knowledge, persistence_operations, terrain, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | sync_inventory (method body) | cultivation_growth, gameplay_ui, garden_cultivation_structures, garden_development, knowledge, persistence_operations, terrain, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _apply_layout (method body) | cultivation_growth, gameplay_ui, garden_canopy, garden_cinematics, garden_cultivation_structures, garden_development, hex_terrain, knowledge, persistence_operations, terrain, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | snapshot (method body) | cultivation_growth, gameplay_ui, garden_cultivation_structures, garden_development, hex_terrain, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _commit_development (method body) | cultivation_growth, garden, garden_development, knowledge, persistence_operations, terrain, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _irrigation (method body) | cultivation_growth, garden, garden_development, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _refresh_structure_views (method body) | cultivation_growth, garden, garden_development, hex_terrain, knowledge, persistence_operations, terrain, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _capture_development (method body) | garden_development, knowledge, persistence_operations, terrain, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _add_recipe_preview (method body) | garden_development, knowledge, persistence_operations, terrain, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _tab (method body) | garden_development, knowledge, persistence_operations, terrain, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _button (method body) | garden_development, knowledge, persistence_operations, terrain, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _affordable (method body) | garden_development, knowledge, persistence_operations, terrain, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _apply_payment (method body) | garden_development, knowledge, persistence_operations, terrain, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _price (method body) | garden_development, knowledge, persistence_operations, terrain, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | retire_structure (method body) | garden_development, knowledge, persistence_operations, terrain, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _placement_refusal (method body) | garden_development, knowledge, persistence_operations, terrain, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _build_refusal (method body) | garden_development, knowledge, persistence_operations, terrain, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _build_issue (method body) | garden_development, knowledge, persistence_operations, terrain, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | receive_snapshot (method body) | garden_development, hex_terrain, knowledge, persistence_operations, terrain, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _generate_habitat (method body) | garden_development, hex_terrain, knowledge, persistence_operations, terrain, world_snapshot |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _animate_expansion (method body) | garden_canopy, garden_cinematics, garden_development |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _refresh_revealed_props (method body) | garden_canopy, hex_terrain |
| `assets/terrain_m02/experimental/experiment_garden.gd` | _update_rim (method body) | garden_canopy, hex_terrain |
| `progress.gd` | _read_garden (method body) | garden_development, garden_returns, cultivation_growth, garden_care, garden_cinematics, garden_interactions, inventory_custody, persistence_operations, living_archive |
| `progress.gd` | _serialize_save (method body) | foundation, persistence_operations, cultivation_growth, garden_cinematics, garden_interactions, inventory_custody, living_archive |
| `altar_service.gd` | capture (method body) | living_archive, garden_returns, inventory_custody |
| `altar_service.gd` | restore (method body) | living_archive, garden_returns, inventory_custody |
| `altar_service.gd` | preview (method body) | seeds, garden_cultivation_structures, garden, items, ui_copy |
| `altar_service.gd` | combine (method body) | garden, garden_care, garden_cultivation_structures, items, persistence_operations, seeds |
| `altar_service.gd` | identify (method body) | ui_copy, seeds |
| `altar_service.gd` | identify_all (method body) | ui_copy, seeds |
| `garden_altar_panel.gd` | render (method body) | ui_copy, garden_feature_ui |
| `inventory_slot.gd` | setup (method body) | weapon_balance, items |
| `living_archive.gd` | fresh (method body) | living_archive |
| `living_archive.gd` | valid_id (method body) | living_archive |
| `living_archive.gd` | valid_totals (method body) | living_archive |
| `living_archive.gd` | valid_visits (method body) | living_archive |
| `living_archive.gd` | valid (method body) | living_archive |
| `living_archive.gd` | add (method body) | living_archive |
| `living_archive.gd` | join_totals (method body) | living_archive |
| `living_archive.gd` | activity (method body) | living_archive |
| `living_archive.gd` | harvest (method body) | living_archive |
| `living_archive.gd` | set_slice (method body) | living_archive |
| `living_archive.gd` | personal (method body) | living_archive |
| `living_archive.gd` | settle (method body) | living_archive |
| `living_archive.gd` | station (method body) | living_archive |
| `heart_catalog.gd` | garden_development (method body) | knowledge, garden_development |
| `heart_catalog.gd` | cultivation (method body) | knowledge, garden_cultivation_structures, garden_development |
| `heart_catalog.gd` | wilds_exploration (method body) | knowledge, wild_flora, garden_returns, garden_stations |
| `garden_return_service.gd` | extraction_reward (method body) | knowledge, departure_settlement, garden_returns |
| `garden_return_service.gd` | settle_extraction (method body) | knowledge, departure_settlement, garden_returns |
| `battlefield.gd` | root_random (method body) | wild_flora |
| `battlefield.gd` | generate_returning_root (method body) | wild_flora |
| `battlefield.gd` | generate_flora (method body) | wild_flora |
| `battlefield.gd` | _flora_position (method body) | wild_flora |
| `battlefield.gd` | _starter_flora_position (method body) | wild_flora |
| `battlefield.gd` | _flora_site_clear (method body) | wild_flora |
| `inventory_model.gd` | transfer (method body) | items, inventory_custody, garden_returns, expedition_participation |
| `inventory_model.gd` | pouch_room (method body) | items, inventory_custody, garden_returns |
| `inventory_model.gd` | quick_pouch_options (method body) | items, inventory_custody, garden_returns, local_gameplay_input |
| `inventory_model.gd` | pickup_hint (method body) | items, inventory_custody, collection_feedback, local_gameplay_input |
| `inventory_model.gd` | quick_pouch (method body) | items, inventory_custody, garden_returns, local_gameplay_input |
| `inventory_model.gd` | return_cargo (method body) | items, inventory_custody, expedition_statistics, garden_returns, expedition_continuation |
| `inventory_model.gd` | garden_or_party_has_seed (method body) | wild_flora |
| `inventory_model.gd` | _reserve_has_seed (method body) | wild_flora |
| `inventory_model.gd` | admit_wild_harvest (method body) | wild_flora |
| `inventory_model.gd` | carried_seed_count (method body) | wild_flora, items |
| `inventory_model.gd` | bank_recovered_stack (method body) | wild_flora, seeds, garden_returns, items |
| `stage.gd` | set_wilds_art (method body) | hex_terrain, developer_live_tuning |
| `stage.gd` | show_returning_root (method body) | wild_flora |
| `stage.gd` | show_wild_flora (method body) | plant_growth_models, wild_flora |
| `stage.gd` | build_crop (method body) | plant_growth_models |
| `stage.gd` | show_lantern_lures (method body) | lanternmaw_presentation, lantern_bait, world_presentation, guest_replication |
| `stage.gd` | make_lantern_lure (method body) | lanternmaw_presentation, plant_growth_models, lantern_bait, world_presentation |
| `stage.gd` | update_heart_progress (method body) | garden, garden_cinematics, garden_development, garden_heart_view, heart_growth_visual, hex_terrain, persistence_operations, terrain |
| `stage.gd` | update_plots (method body) | plant_growth_models, garden, garden_cinematics, garden_development, hex_terrain, persistence_operations, terrain |
| `stage.gd` | display_plot_water (method body) | garden_care, garden_development |
| `stage.gd` | focus (method body) | actor_presentation, garden, garden_cinematics, garden_development, hex_terrain, persistence_operations, presentation, settings, terrain |
| `stage.gd` | bed_position (method body) | garden_development, knowledge |
| `stage.gd` | altar_position (method body) | garden_development, knowledge |
| `stage.gd` | show_seed_cache (method body) | hex_terrain, loot, terrain |
| `stage.gd` | redraw_terrain (method body) | bloom_encounter, orchard_encounter, matriarch_encounter, hex_terrain, loot, presentation, terrain, world_presentation |
| `stage.gd` | draw_state (method body) | orchard_encounter, matriarch_encounter, bloom_encounter, actor_presentation, boss_lair_fights, boss_phase_fights, combat_balance_preview, enemy_attack_plan, enemy_move_feedback, garden, guest_replication, hex_terrain, loot, persistence_operations, presentation, terrain, world_presentation, world_snapshot, enemy_redesign_models |
| `stage.gd` | animate_enemy (method body) | nightbloom_presentation, matriarch_encounter, bloom_encounter, boss_lair_fights, boss_phase_fights, enemy_attack_plan, enemy_move_feedback, glasscap_feints, presentation |
| `stage.gd` | update_avatar (method body) | actor_presentation, avatar_motion_view, player_weapon_actions, presentation, ranged_release, weapon_attacks |
| `stage.gd` | build_garden_plot (method body) | garden_cinematics |
| `stage.gd` | garden_growth (method body) | garden_cinematics |
| `weapon_contact.gd` | melee (method body) | combat, combat_affinity_contracts, frost_affinity, player_lifecycle, ranged_release, ranger_progression, reaper_progression, thorn_affinity, weapon_attacks, weapons |
| `weapon_contact.gd` | tether_contact (method body) | combat, combat_affinity_contracts, frost_affinity, player_lifecycle, ranged_release, ranger_progression, reaper_progression, thorn_affinity, weapon_attacks, weapons |
| `weapon_contact.gd` | secondary (method body) | classes, combat, combat_affinity_contracts, life, player_lifecycle, ranged_release, weapon_attacks, weapons |
| `combat_effects.gd` | sync (method body) | expedition_grafts, nightbloom_presentation, avatar_motion_view, boss_phase_fights, core_combat, developer_live_tuning, enemy_move_feedback, event_audio, expedition_sustain, glasscap_feints, oracle_progression, presentation, ranger_progression, reaper_progression, warden_progression, weapon_attacks, world_presentation, combat_effects, brambleknot_motion, wickerthorn_presentation |
| `combat_effects.gd` | pose (method body) | nightbloom_presentation, ability_aim, core_combat, developer_live_tuning, enemy_move_feedback, oracle_progression, presentation, ranged_release, ranger_progression, reaper_progression, warden_progression, weapon_attacks, world_presentation |
| `combat_effects.gd` | mount_projectile_glyph (method body) | avatar_motion_view, developer_live_tuning, presentation, world_presentation |
| `combat_effects.gd` | draw_spore_lob_hint (method body) | nightbloom_presentation, enemy_move_feedback, world_presentation, world_snapshot |
| `combat_effects.gd` | draw_hint (method body) | orchard_encounter, drowned_encounter, matriarch_encounter, bloom_encounter, boss_lair_fights, boss_phase_fights, core_combat, developer_live_tuning, enemy_attack_plan, enemy_move_feedback, expedition_pressure, presentation, world_presentation |
| `combat_effects.gd` | step (method body) | developer_live_tuning, event_audio, presentation, world_presentation |
| `combat_effects.gd` | clear (method body) | developer_live_tuning, event_audio, presentation, world_presentation |
| `combat_effects.gd` | _process (method body) | developer_live_tuning, event_audio, presentation, world_presentation |
| `combat_effects.gd` | snare_roots (method body) | ability_aim, core_combat, presentation |

## Scoped visual assets

The base identity is the verified pre-scope asset hash, preserved for unrelated mechanics that incidentally import the world. The visual token, raw release fingerprint and broad smoke retain actual current bytes. Bone/morph/action/skin contracts are checked by the declared character/weapon suites. A contract change must broaden ownership.

| Asset | Visual consumers | Contract |
|---|---|---|
