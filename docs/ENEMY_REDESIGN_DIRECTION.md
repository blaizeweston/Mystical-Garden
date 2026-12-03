# Enemy redesign — direction and collaborator handoff

2026-12-01 · Original user-approved artistic direction and collaborator interface assessment. **December 3 follow-up:** the owner has since approved nineteen regular base kits and the exact December 2 collaborator integration revision. Follow the [active implementation checkpoint](REGULAR_ENEMY_IMPLEMENTATION_STATUS.md); the original conceptual sketches and open questions below remain historical design context, not a replacement for the approved handoff.

## Identity

The Wilds' enemies are awakened, corrupted natural flora, not animals infected by plants. Distinguish them through botanical anatomy: root bundles, climbing vines, opening or inverted flowers, seed pods, bark, spores, twisted growth and sap. Some organisms are hauntingly beautiful; others are unsettling. They should share the Garden's believable organic material language while expressing a darker, corrupted ecology. Avoid animal-derived body plans as the default, indiscriminate glued-on adaptation pieces and interchangeable glowing monsters.

Design movement and combat from the plant's actual structure. Rooted or mobile plants can coil, drag, unfold, stride on roots or propel themselves; petals and pods can expose the actual point of an attack. Make attacks legible through silhouette, anticipation, direction, motion and recovery at the normal camera distance. Vary scale and role across biomes. Do not equate every species with a player affinity or imply effects that the game does not implement.

Adaptiveness remains desirable: organisms can learn to change positioning, targets, timing and attack choices according to legal opportunities. Where a genuine authored growth variant or boss phase changes capabilities, communicate that with cohesive anatomy and readable cues. Retire the old universal visual add-on approach only after its functional dependencies (including training inputs and saved/suspended states) are reconciled. No blanket removal of live mechanics or difficulty changes yet.

## Verified committed starting point (not the collaborator's current branch)

At `00b2f9f18f371d10a3f38c1f5fc97fa6a595a90a`, the production [enemy catalog](../assets/enemies/catalog.json) contains 20 regular types and four bosses, with combat roles such as charge, swipe, volley, snare, support and summon. Several designs are already floral, while others use stag, hound, wasp, grazer and animal-like silhouettes. The current [catalog owner](../enemy_catalog.gd) generates and encodes mutation masks; [stage](../stage.gd) toggles authored adaptation meshes and [hurtbox owner](../enemy_hurtbox.gd) consumes growth/mutation state. The flags are not purely cosmetic: movement, radius, attacks and variants also consume them.

Current main runs `game.gd::tick_enemies` through `LeaderBehavior.tick` and `ScoutBehavior.tick`. Existing repository [mob migration notes](../mob_sim/MIGRATION.md), [brain interface](../mob_sim/mob_brain.gd), [decision contract](../mob_sim/mob_contract.json) and [Neural Arena bridge](../neural_arena/arena_mob_bridge.gd) show an older integration foundation: a scripted/neural brain decides from legal action masks; a simulation adapter compiles the catalog into attack slots and requests actual game actions. Bosses remain scripted in that recorded plan, and training folders are excluded from ordinary gameplay/export. **The collaborator's newer work has not been incorporated.** Do not treat this checked-in example as his current schema, completed training, or agreed production interface. Confirm whether the current version still uses these layers before reusing them.

## Collaborator interface received

Reference: `Enemy Brain Interface (Copy).md`, collaborator account of branch `Enemies-and-Neural-Net-Framework` as of 2026-12-01, SHA-256 `e8b4c8b2e12911e4c143dbc7407e41935d4002fdfd98084a5452b6128bf22b14`. Full handoff was read. It answers the initial architecture, data, difficulty and testing questions. The game should use the collaborator's existing replacement framework as the enemy shell, subject to integration review, **not build a third implementation**.

Read-only local Git inspection found the cached `origin/Enemies-and-Neural-Net-Framework` at `55962f3ddac5afd9191a52c25931b443c90891ab` (2026-11-26, not the exact December 1 snapshot). It contains `docs/ENEMY_FRAMEWORK_PLAN.md`, `mob_sim/data/species.json`, `abilities.json`, `modifiers.json`, schema v3 and the sixteen-behaviour contract. The inspected main `542216b440b10f5c7096046d09eb969fa2974b8e` has the older schema v1, fourteen behaviours and no new species/ability data files. At that comparison the merge base was `5fdd2941285e8e0f42599c651e53c8f789069f68`, main 128 commits ahead and cached branch 84 ahead. The branch changed 173 paths from the base; 18 overlap committed main work, including balance, player affinity/action effects, arena bridge and validation files. Neither fetched nor merged a new revision. This is evidence of a substantial integration boundary, not proof of conflict in every overlapping path.

The collaborator reports approximately 180 hours and 14 billion decisions of training and improved results against scripted AI in a 600-fight benchmark. The handoff describes roughly 400× real-time headless simulation with twenty mobs. These are reported results, not independently reproduced or evidence of the redesigned content's performance. He explicitly intends a fresh training run on the new enemies.

### Content and decision contract to preserve

| Element | Handoff contract (verify exact accepted branch before implementation) |
|---|---|
| Simulation | Fixed seeded 60 Hz, headless, packed state and native hot paths; no scene-node, physics or wall-clock dependence. One position writer. |
| Observation | Schema 3, 633 numeric features per mob; perceived or remembered players, capabilities, slot traits, hazards, allies and leader. The training critic is not a live input. |
| Intent | Seven heads: 16 behaviours, 5 enemy options, 8 ally options, 5 manoeuvres, 8 commitment choices, two 8-symbol messages. Rules enforce masks, cooldowns, affordability, target and status legality; executors implement intent. |
| Species | Canonical ID, base stats, model and loot in the original enemy catalog; kits and traits in the new data definitions, using `"catalog"` inheritance rather than copying numbers. |
| Ability slots | 0 basic, 1 signature, 2 counter, 3 special; empty slots are legal. The same slots are visible to a scripted or neural controller. Prefer stable schema and shared generic effects over bespoke handlers. |
| Ability definition | Target, delivery, sight, windup/recovery/cooldown, range, shape, effects, optional resource requirements, interruptibility, authored unlock and elite modifiers; validated then compiled to flat tables. |
| Difficulty | Existing floor/party stat scaling plus intelligence-controlled decision cadence (reported 100–500 ms) and sampling temperature; network selection and group coordination, not secret information or direct state edits. These training settings are not final live balance. |
| Elites and bosses | Elite uses the species kit with authored bonuses and leader flag. Bosses are not yet part of the framework; proposed fixed four-slot kit per phase, initially scripted, requires a separate approved design. |
| Events | Wind-ups, releases, hits, dodges, heals, deaths, statuses and intents need stable caster/recipient attribution; cosmetic presentation subscribes to actual events. Guard/haste/support credit gaps noted in handoff require explicit design/integration review. |

The proposed content should use capabilities the interface can observe and generic effects wherever possible. Do not introduce hidden history-driven counters just because the legacy roster used them; prefer always-available, floor- or elite-gated skills with observable legality, subject to tuning approval. Species-specific traits such as air navigation, mana/channeling, darkness, dodge and sensory differences are supported or intended in the collaborator's framework, but choosing them for live gameplay needs review of actual branch support and artistic/mechanical intent. Preserve connected movement grids and spawn clearance. Boss phase rules must never create untelegraphed or inescapable hazards.

### Remaining integration decisions

1. Obtain the exact collaborator-approved commit corresponding to the current handoff and a reconciled list of changes since the cached reference; agree integration ownership and order. Review the new framework and merge conflicts in isolation before committing against its API.
2. Confirm whether the new framework, initially running its own scripted brain, should be the sole eventual live enemy executor. Preserve existing authoritative player damage/movement, status, death/reward/Archive outcomes, equipment/affinities, settlement, terrain, snapshots and presentation through a reviewed world port. No duplicate hits/position updates, inference-owned HP or parallel permanent statistics. Validate part/loot IDs and continuation/suspension compatibility before retiring old code.
3. Agree stable catalog ID/slot/ability schema mapping (including mutation fields and old snapshots); avoid arbitrary ID reorder, new action dimensions or unreviewed training-data changes. Decide how many roster entries to retain/replace, and how old trophies and studies map. Confirm fresh training timing and any test model/version the collaborator wants to use. Do not train or adjust reward weights here.
4. Agree an initial legal scripted-brain baseline and a later switch to a compatible neural policy, with fallback for unavailable model/runtime, and actual ordinary multiplayer/rendered/headless acceptance. Preserve the distinct Developer Testing Arena and Neural Arena; no current live framework toggle is assumed approved.

The current collaborator-owned `ai/`, `mob_sim/`, `neural_arena/`, training/model assets, observations, reward settings and decision implementation are not in scope for independent changes. Coordinate version and API changes rather than assuming an old contract. Keep the Developer Testing Arena separate from the Neural Arena.

## Shell boundary for discussion

Every enemy has an authored body, locomotion and a catalog of legal abilities with known geometry, animation phases, cooldowns and effects. The collaborator's brain selects *intent* (behaviour, target, manoeuvre, commitment, messages). Its existing rules and executors turn intent into legal actions and movement, with a live-game world port mediating authoritative combat outcomes. Presentation follows accepted action/phase events. Both the simple scripted controller and the neural controller should enter at that same boundary and use the same real actors and execution path. The model does not directly assign HP, damage, positions, loot or bypass cooldowns. Reuse the supplied framework rather than implement a new brain/executor. Confirm exact messages, state, timing and fallback as part of the integration review.

Host remains authoritative, clients present existing validated outcomes, and normal combat works with no model or training environment present. Avoid a second enemy catalog, second combat system, permanent experimental writer or model-specific visual rules.

Illustrative role sketches for concept review only:

| Botanical organism | Recognizable combat role |
|---|---|
| Knotted root walker | Frontline pressure; weight-shifting roots and sweeping growth. |
| Thin bramble spindle | Mobile flanker; coils before directional strikes. |
| Translucent bell-flower | Ranged caster; petals open before a focused discharge. |
| Hollow swollen seed pod | Artillery; swelling and splitting visibly precede its attacks. |
| Weeping vine crown | Area/position control; taut vines foreshadow the affected ground. |
| Luminous flowering colony | Support; recognizable rhythmic blooms communicate actual ally effects. |

These are possible shapes, not approved names or moves. Existing role diversity is a useful starting point; preserve stable published identifiers and legitimate trophy/Archive rewards until an explicit migration is agreed. Develop a roster design with biome/ecology, silhouette, locomotion, 4-slot kit, role, purpose, readable phase cues, trait choices and compatible reward/ID mapping for each plant. Begin with representative mobile melee, ranged/area, control and ally support examples before commissioning the full assets. Exact combat numbers and new support effects (e.g. mechanical ally guard) remain provisional decisions.

## Proposed implementation order, pending collaborator alignment

1. Draft the botanical roster and representative 4-slot kits against the received interface, while obtaining the exact collaborator integration baseline. Review production/catalog/visual/telegraph, attack, reward, save/suspension and multiplayer dependencies before changing source. Agree compatibility for existing enemy IDs, trophies, old mutations and suspended encounters.
2. Approve a small model/animation/ability vertical slice and reconcile the accepted collaborator framework in an isolated branch. Define model sockets, rig, geometry/footprint, wind-up/release/recovery, visibility, locomotion and event-based presentation requirements before asset production.
3. Drive these actual enemy definitions with the collaborator's scripted brain and common executors; verify deterministic headless behaviour, legal masks, movement, combat/status/reward ownership, real telegraphs, cleanup, branch compatibility and temporary testing. No final model weights or training assets required for this first real-game candidate.
4. Have the collaborator demonstrate a neural policy driving the same content; evaluate performance and agreement across simulation and live world. Expand regular enemies, biome mixtures and elites; design boss phases separately. Once the roster is stable, coordinate retraining. Retire old mutation visuals and redundant adaptation policies only when replacement coverage and compatibility are proven.
5. Assess current-game progression, combat/build diversity and ordinary multiplayer using redesigned enemies. Difficulty tuning follows evidence from both scripted and neural testing, not the historical roster's benchmarks.

No source, model, training or production roster edits authorized by this planning record. Next proposed deliverable: a roster/concept and combat-kit design review, with a representative vertical slice and integration plan for approval. Confirm the exact collaborator checkpoint before implementation.
