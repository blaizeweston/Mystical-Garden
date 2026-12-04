# The Nameless Bloom — playable prototype

2026-12-04 · `feature/nameless-bloom` based on clean integrated local main `b0669fc9a1cf6f83b0de9138fb1a4bc91621e390`. The commit containing this record is the Bloom source checkpoint. No main integration, release, migration or training changes are part of it.

The separate [Bloom arena pass](BLOOM_ARENA_STATUS.md) is the current visual environment reference; this earlier prototype record remains the combat and compatibility evidence.

## Ownership and compatibility

- Ordinary Wilds boss admission retains catalog kind 23 (`nameless`), existing selection, HP scaling, trophy and lineage seed reward. `root_garden_v1` and phases 3–5 distinguish the redesigned encounter from historical, unmarked suspended memory fights in phases 0–2. Those old records retain their previous supported attack and geometry behavior. The new fight stays anchored; it and its rooted guardians resist player displacement.
- `bloom_moves.gd` declares the fixed geometry; `bloom_fight.gd` schedules the actual phases, captured attacks and guardian lives. `bloom_hazards.gd` uses the encounter hazard list and existing per-life contact/rollback receipt owner. Only the authoritative incoming-hit resolver applies damage. Scene models and warning effects cannot apply outcomes. The save validator checks the authored phase, slot, deadline and geometry contracts; the existing guarded settlement and suspension owners remain responsible for durability.
- Guardians are separately targetable encounter-only roster bodies using the existing kind-1 Nightbloom identity with an explicit tag, never a new collectible plant or enemy kind. Confirmed defeats retain ordinary ER01 attribution, but guardians give no XP, trophy, seed or familiarity reward. Destroying an individual guardian cancels only its unresolved lane and repeat; independent regrowth admits a fresh life token, not an additional old-life payment. The final restoration refills every living guardian, and re-admits dead slots with enhanced health. Guardian defeat after that restores the enhanced version on the same independent timer.
- The host publishes validated existing hint/campaign snapshots, with the existing botanical kind disambiguating the presentation flag. Both peers must support the `nameless_root_garden` capability. The old snapshot size, ordinary multiplayer and progression/settlement owners are preserved; presentation respects current sight. The normal Developer Testing Arena can run the same fight. Clear Effects keeps phase and guardian state but drops obsolete pending effects; Reset Round rebuilds the opening. Ordinary placement after clearing the smaller boss arena now checks the actual Battlefield's geometry, rather than the cleared boss tactics identity.

## Initial tuning (provisional)

| Element | Initial value and behavior |
|---|---|
| Arena | 12.4 m circular floor; entry and onward gates at ±10.70 m; central body radius 2.15 m. Six fixed guardian anchors 8.0 m from the center, evenly spaced with 30° offset, each .83 m body radius. Roots and buds are nonblocking decoration. |
| Opening | Sequential annuli with bounds 0, 4.2, 7.0, 9.65, 12.4 m; each strikes 1.75 s after its predecessor's start, first near the stem; only the warned band contacts at that beat. Ring damage 92% of normal boss hit; contact display .26 s; 2.2 s recovery after the last band. Followed by three rotating single-lane casts. |
| Cone meeting | The linked central and guardian fronts grow toward their intersection for 1.8 s, then the full tapered diamond strikes once. Normal half-width 1.50 m at the midpoint, .23 m at both tips. No damage from merely passing through the warning. Each successive cast rotates its anchor; ordinary recovery .85 s, 1.5 s after the third beat. |
| Middle | At ≤65% boss HP, after current committed work; opposite lanes instead of one, rotating along the six anchors. Requires at least one middle cast before final. Rings remain part of the cycle. |
| Guardian regrowth | Max HP 6.5% of scaled boss maximum, minimum 22. Regrows after 9.5 s, with a visible bud during the final 1.8 s. A cut guardian removes its own pending spatial threat, not the other guardians' work. |
| Final | At ≤30% after middle, a 3.2 s network restoration warning, 1.45 s recovery; all guardians restored and enhanced (1.25× normal guardian HP). Three lanes 120° apart, alternating enhanced types by anchor/beat. Extended inward cone: meet at 34% of the center-to-anchor path, width 2.05 m. Delayed smaller repeat: width .88 m, 1.35 s warning beginning .45 s after first contact, impact 1.8 s after first, 48% of normal damage. |

The planner checks a reachable nominal walking endpoint for the scheduled first band and simultaneous cone union before committing. This does not promise escape with movement impairment or poor timing; later outward bands can be avoided by moving into the cleared inner region. The delayed hit is a narrower subset of a previously warned lane. Exact recovery, thresholds, distances and guardian strength remain prototype values, not approved human difficulty tuning.

## Camera evidence and art limitations

The new central flower, reusable guardian and organic garden links are project-authored procedural prototype geometry. They reuse the existing Orchard bark and terrain materials; there are no third-party assets or new imported source models. The guardian buds and final restoration pulse follow the authored actual anchors. Dynamic warning fronts, spent regions and danger outlines use the committed geometry and ordinary visibility bounds; green/teal restoration is not an extra danger region.

Two actual GL Compatibility/RTX 5080 normal gameplay-camera rendered sequences, 1100×720, are in the Codex Documents directory: `BloomFixture_20261204_103608` (first 29-frame sequence) and `BloomFixture_20261204_104107` (revised 29-frame sequence, log SHA-256 `9404f15e5d3befd38e91b3acdcac74e6d8d1493a4736727e0b47e2f082ae9c1e`). Both use ordinary title creation and real Garden gate/expedition entry, deterministically selected boss floor, actual accepted contacts and controlled movement. The revision lowers the flower silhouette, replaces overly bright white material and mechanical-looking root lines with purple/teal botanical layers and darker irregular bark.

Representative frames: `03-inner-ring-warning`, `04-inner-impact`, `05-walk-into-cleared-band`, `08-melee-recovery` (real accepted spear damage), `cone-00..06` (fronts advancing), `09-meeting-impact`, `10-two-opposite-cones`, `11-cut-guardian-opens-lane`, `12-bud-regrowing`, `13-guardian-restored`, `14-final-network-pulse`, `16-enhanced-guardian-return`, `17-final-three-lanes`, `18-extended-inward-front`, `20-delayed-repeat-tell`, `21-repeat-contact`, `22-confirmed-boss-defeat` (PNG). The revised sequence passed with no engine errors. At the ordinary camera the close melee route and cleared ring are visible; near the very center the petal silhouette can still partially obscure characters, and guardians outside sight remain hidden normally. These are controlled active-effect frames, not human playtest or performance measurements. Finished botanical art, animation polish and balance review remain separate work.

## Focused verification

All 17 suites in the final `bloom-final-<fixture>` campaign passed with zero reported engine errors. Evidence: `.godot/validation/runs/<run>/<fixture>/verdict.json` and peer logs; each fixture used disposable storage. Tested source is the code in this commit (documentation and normalized import index refresh followed the runs).

| Area | Exact fixture suffixes |
|---|---|
| Authored layout/model and live fight | `bloom_model`, `bloom_live` (all phases, real melee damage/contact, escape, cancel/regrow, final restoration, delayed repeat and cancellation, actual victory/reward) |
| Ordinary networking | `bloom_coop`, `bloom_party` (independent two- and four-player loopback, guardian contact/cancellation, guest rejoin, private rewards, fifth refusal) |
| Guarded suspension and recovery | `bloom_suspend` (failed lethal contact/rollback and retry once, failed suspension, save in middle, real process restart with captured lane, final restore/pending repeat and second restart, abandonment) |
| Developer and historical bosses | `dev02_lifecycle`, `boss_roster`, `boss_coop`, `boss_phase_fights`, `orchard_live` |
| Presentation, statistics and existing owners | `world_snapshot_codec`, `world_presentation`, `combat_readability`, `expedition_statistics`, `monster_rewards`, `content_validation`, `enemy_framework_live` |

Initial `bloom-initial-` solo, pair, party, suspend and representative old boss checks passed. The first `dev02_lifecycle` check failed its ordinary defeat fixture before reaching the Bloom-specific assertions: after clearing boss tactics, the previous small boss Battlefield still existed but the ordinary spawn validator selected non-boss geometry. The correction uses the actual terrain layout owner. The final unchanged assertion and new Bloom lifecycle assertions passed. Earlier evidence remains retained; no failed assertion was waived. The existing legacy roster/co-op fixtures explicitly select the historical unmarked memory route after checking modern admission rather than accidentally testing removed behavior as the redesigned encounter.

Official Focused preview: 255 selected of 385 registered, no blocked/uncertain selection. All 83 planner self-tests passed; generated map reconciles 13 affected historical scopes with no unmatched live owners. Plan SHA-256 `f4cfe4d329000c4fe9eab39d91f610f8447817b45bb8d801a8d56fddd5a34bce`. This focused acceptance does not claim every selected suite or the Full registry was executed. Existing native terrain, renderer, performance, separate-PC and package limitations in [continuity](CONTINUITY_QUEUE.md) are not resolved by this work.

Final source fingerprints (SHA-256):

| File | Hash |
|---|---|
| `bloom_moves.gd` | `5de6ff8da7d29526788dc43e557a19506d4337ba34e001ec3b65eee27aad86de` |
| `bloom_fight.gd` | `d9ac619300b85abc87dd32eed5ca0dd24f787fd2ebcb53bc86bbe1e6df933880` |
| `bloom_hazards.gd` | `ffdd43fd6e9523793796437a0688200ca0c00c206655b2868f8a0d2c58839fc9` |
| `bloom_model.gd` | `1fb3ecce2732a81bbf59673f3c1c50245e69c785372c7b9cc0d3df147a0cf657` |
| `bloom_arena_visuals.gd` | `39464d7631ee3a603387f9fc2f7ad98f9194aa651515507f9b00f975915a80c7` |
| `game.gd` | `80c443ff161fa6f000cdce21249a9bb0abac4ccbbd3ea0af56f61166363d3c62` |
| `assets/terrain_m02/wilds_boss_layout.gd` | `7828b8413a2763a8f296a568a9a86ce71494ccd9c3c5ea93054dd617347fb1c8` |
| `developer_arena/practice_encounter.gd` | `171ef7ff0be8477432f41ba228de221a21d28f1b2cdf397ea26c143c4f39c7d6` |
| `tests/bloom_live.gd` | `74c3c142bcd5ba055d20d5f6cd35f383fd5453875a304c8565abb02dc8b97fc6` |
| `tests/support/bloom_render.gd` | `08842aca3e8f24bc81f00f55ff7115cdd73cdc3bb19995ceb7b1c6ace9f5f8f0` |

## Next action

Review the prototype in the authorized solo Developer Garden → Testing Arena → Enemies → Boss → The Nameless Bloom, with ordinary controls enabled. Ordinary Wilds boss selection also uses the same fight. Review the opening walk-in, melee punish, guardian-based lane removal, restoration tell and alternating enhanced lanes. Owner approval and explicit local integration remain separate from this source checkpoint. No packaged, separate-PC or final art acceptance is implied.
