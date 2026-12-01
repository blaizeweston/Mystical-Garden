# Enemy redesign — direction and collaborator handoff

2026-12-01 · User-approved **artistic direction and development priority**, not an approved roster, combat balance or neural implementation. Assess the collaborator's current, unintegrated work before committing to a shell interface.

## Identity

The Wilds' enemies are awakened, corrupted natural flora, not animals infected by plants. Distinguish them through botanical anatomy: root bundles, climbing vines, opening or inverted flowers, seed pods, bark, spores, twisted growth and sap. Some organisms are hauntingly beautiful; others are unsettling. They should share the Garden's believable organic material language while expressing a darker, corrupted ecology. Avoid animal-derived body plans as the default, indiscriminate glued-on adaptation pieces and interchangeable glowing monsters.

Design movement and combat from the plant's actual structure. Rooted or mobile plants can coil, drag, unfold, stride on roots or propel themselves; petals and pods can expose the actual point of an attack. Make attacks legible through silhouette, anticipation, direction, motion and recovery at the normal camera distance. Vary scale and role across biomes. Do not equate every species with a player affinity or imply effects that the game does not implement.

Adaptiveness remains desirable: organisms can learn to change positioning, targets, timing and attack choices according to legal opportunities. Where a genuine authored growth variant or boss phase changes capabilities, communicate that with cohesive anatomy and readable cues. Retire the old universal visual add-on approach only after its functional dependencies (including training inputs and saved/suspended states) are reconciled. No blanket removal of live mechanics or difficulty changes yet.

## Verified committed starting point (not the collaborator's current branch)

At `00b2f9f18f371d10a3f38c1f5fc97fa6a595a90a`, the production [enemy catalog](../assets/enemies/catalog.json) contains 20 regular types and four bosses, with combat roles such as charge, swipe, volley, snare, support and summon. Several designs are already floral, while others use stag, hound, wasp, grazer and animal-like silhouettes. The current [catalog owner](../enemy_catalog.gd) generates and encodes mutation masks; [stage](../stage.gd) toggles authored adaptation meshes and [hurtbox owner](../enemy_hurtbox.gd) consumes growth/mutation state. The flags are not purely cosmetic: movement, radius, attacks and variants also consume them.

Current main runs `game.gd::tick_enemies` through `LeaderBehavior.tick` and `ScoutBehavior.tick`. Existing repository [mob migration notes](../mob_sim/MIGRATION.md), [brain interface](../mob_sim/mob_brain.gd), [decision contract](../mob_sim/mob_contract.json) and [Neural Arena bridge](../neural_arena/arena_mob_bridge.gd) show an older integration foundation: a scripted/neural brain decides from legal action masks; a simulation adapter compiles the catalog into attack slots and requests actual game actions. Bosses remain scripted in that recorded plan, and training folders are excluded from ordinary gameplay/export. **The collaborator's newer work has not been incorporated.** Do not treat this checked-in example as his current schema, completed training, or agreed production interface. Confirm whether the current version still uses these layers before reusing them.

## What we need from the collaborator

Request the latest branch/commit or a short handoff and, ideally, one working example of a scripted or neural-controlled enemy. No training assets or weights are needed for the first design discussion.

1. **Runtime ownership:** which components currently control targeting, decisions, navigation/movement, attack activation, interruptions, time and state? Where should the game's enemy shell connect?
2. **Observation and action contract:** exact schema versions, identity/slot meaning, supported action types and ability slots, target/position inputs, legal-action masking, required enemy attributes, reset/spawn/death semantics and decision frequency.
3. **Enemy content:** does the brain use species/role IDs, numbers of attacks, attack parameters, hit shapes, cooldowns, locomotion, status/phase flags or mutation masks? What changes require adjusting the schema, retraining or invalidating an existing model?
4. **Difficulty and cooperation:** how are intended difficulty, coordinated actions, perception and memory represented? Which behaviors should remain fixed authored rules versus choices of the brain? What support exists for regular enemies, elites and bosses, and for multiple human participants?
5. **Integration and testing:** how can the same enemy be driven by a simple scripted controller without model assets, and then by the actual network? Which current game data, native libraries or bridge entry points are expected? What compatibility and performance checks are needed, and what can we safely design in parallel?

The current collaborator-owned `ai/`, `mob_sim/`, `neural_arena/`, training/model assets, observations, reward settings and decision implementation are not in scope for independent changes. Coordinate version and API changes rather than assuming an old contract. Keep the Developer Testing Arena separate from the Neural Arena.

## Proposed shell boundary for discussion

Every enemy has an authored body, locomotion and a catalog of legal abilities with known geometry, animation phases, cooldowns and effects. A brain selects *intent* (movement goal or maneuver, valid target, ability, etc.). A common authoritative executor validates that intent and resolves movement, timing, collision, status, damage, rewards and statistics. Presentation follows accepted action/phase events. Both the provisional simple controller and the neural controller should enter at this decision boundary and use the same real actors and execution path. The model does not directly assign HP, damage, positions, loot or bypass cooldowns. Define exact messages, state, timing and fallback together with the collaborator.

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

These are possible shapes, not approved names or moves. Existing role diversity is a useful starting point; preserve stable published identifiers and legitimate trophy/Archive rewards until an explicit migration is agreed. Select a small representative initial roster before commissioning the full assets.

## Proposed implementation order, pending collaborator alignment

1. Confirm the current neural decision contract and inventory the production/catalog/visual/telegraph, attack and reward dependencies. Decide compatibility for old enemy IDs, mutation fields and suspended encounters.
2. Agree on botanical silhouettes, combat roles and the roster; create model/animation requirements and approve a small vertical slice before making final models.
3. Construct the agreed shell with a simple deterministic controller through the real combat/information boundaries; test just a few representative enemy roles, legal attack execution, navigation, telegraphs, kill/loot and cleanup with no neural dependency.
4. Have the collaborator demonstrate a neural controller driving the same shell and validate current model compatibility, then expand to regular enemies, biome mixtures, elites and boss encounters. Move old visual mutation forms and redundant adaptation policies out only when replacement coverage and compatibility are proven.
5. Assess current-game progression, build diversity and ordinary multiplayer using the redesigned enemies. Difficulty tuning follows evidence from both scripted and neural testing, not the historical roster's benchmarks.

No source, model, training or production roster edits authorized by this planning record. Next action is obtaining and reviewing the collaborator's latest contract and agreeing the first vertical slice.
