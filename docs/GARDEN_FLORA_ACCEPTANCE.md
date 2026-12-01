# Garden and Wild Flora acceptance follow-up

2026-12-01 · Base `4d4cafc314ebd69dad7828900c2b03bfd44b91d6`, primary main. Retained pending user edits were kept out of the isolated fixture repair. No gameplay, economy, save, network, renderer or enemy implementation changed. See [continuity](CONTINUITY.md) and [earlier evidence](CONTINUITY_EVIDENCE.md).

## Causal classification

| Finding | Diagnostic evidence | Current fixture contract |
|---|---|---|
| Guest stable bed / host-save access | Diagnostic pair: `[true,true,true,false,-0.26179938779915,5,5]` = save denied, ID agrees, position agrees, old yaw expectation fails; actual rotation is −15°. | `experiment_garden.gd::place` resolves a requested 0.37 rad to the nearest 15° step. Assert actual host saved and presented angle and guest identity, position, snapped angle and denied host-save authorization separately. Not a save-ownership defect. |
| Four contributed parts consumed once | Diagnostic host: heart awakened=false, at Heart=false, place allowed=false, quote valid (4 parts / 4 K / 8 GE); first contribution rejected, unchanged balances (5 parts, 0 K, 0 GE). | New Gardens must awaken via the actual first interaction and committed acknowledgement. Exercise dormant refusal, perform that setup before guest registration, then compare accepted debit/reward and reject duplicate with identical durable save bytes. Not a contribution/settlement defect. |
| Waiting for tenth-bed coverage after preceding correction | Original second-stage host's saved bed (7,−1.5) and Bloom (4,−4) are 3.905 m apart; unextended Bloom coverage is 3 m. Host had purchased effectiveness, not coverage. Guest never received the impossible four-seed quote; some polling callbacks held the freed Game when host exited. | Buy the independent coverage research through the host's normal command, verify exact actual host quote (1.40× water, four seeds, not manually watered, manual water unavailable), and require that projection on guests. Poll by live world identity, fail explicitly with last received bed if transition intervenes. |
| Root-network count | Current `connection_sites()` includes Archive and Wilds gate landmark IDs −1/−2 in addition to placed structure records. | Demand exactly the actual sites, both landmarks and matching host/guest root-path digest. No decorative or physical layout change. |
| Solo fresh Thorn Bloom | Original guarded fixture tried to depart before awakening, and attempted focus learning at the dormant Heart. | Awaken through the real interaction, acknowledge the opening and learn eligible focus before entering with an otherwise fresh botanical inventory. Keep all existing solo collection, rollback, provenance, returning-root, abandonment and wipe assertions. |

These are out-of-date **fixture setup/expectations**, not evidence of a production gameplay defect. No timeout increases, fixture removals, reduced ownership checks, changed expected layout hashes or gameplay workarounds. The pair and party fixtures now reach the previously masked harvest, competing claim, independent deposit, stale action, suspension, rejoin and wipe paths; the party also must refuse its fifth connection.

## Source verification

Exact runtime input SHA-256 `c4996eebb81d1c8dd6f75452c01572d4675f9df78b4d0cf7e78f21b8286baf0e`, engine signature and per-fixture key details in the evidence directory below. Test inputs include the actual changed fixture/helper files; the recorded Git base is the dirty test worktree parent, not a false clean-commit claim. All runs use the existing strict executor with independent disposable profiles. Final changed-file Focused preview: one unit suite; Connected: four suites; neither blocked.

| Attempt | Suite | Exact run ID | Exits | Result |
|---|---|---|---|---|
| Diagnostic | experimental_terrain_coop | `49f0824db36b4c32869f087afcc28cc8` | 0,1 | Failed old yaw expectation; other subconditions true |
| Diagnostic | wild_flora_coop | `4666e46ac395421ca74fec086d0b69f9` | 1,1 | Dormant contribution refusal |
| Correction 1 | experimental_terrain_coop | `d1811cd3b64c4630a75b96d45c6b737b` | 0,0 | PASS |
| Correction 1 | wild_flora_coop | `f9f651b01e0f46b99a978f5f9cc89c03` | 1,0 | Failed impossible coverage wait; freed guest lambda errors also failed strict verifier |
| Correction 1 | wild_flora_party | `16786659817e422aaf407298e5deff50` | 1,0,0,0,1 | Same wait failure and guest errors; overflow could not complete |
| Correction 1 | heart_awakening | `93271d81b40449b7877d745759f85bea` | 0 | PASS |
| Correction 1 | wild_flora_harvest | `9ffd58ff122c49cb851c7370cb62ab8d` | 1 | Failed fresh entry with dormant setup |
| Correction 2 | wild_flora_harvest | `0abbe7e87de540b5b25fb64fb650a25c` | 0 | PASS |
| Correction 2 | wild_flora_coop | `1bd9abeaead04cfbbed60d5acfa4ccc7` | 0,0 | PASS |
| Correction 2 | wild_flora_party | `3f99a6705e524917b8fa8b27c3d5f0c4` | 0,0,0,0,0 | PASS |

Evidence (workspace parent of primary main): `Evidence/Validation/garden-flora-20261201/`, with group IDs `triage-20261201-111832-diagnosis`, `triage-20261201-112139-corrected-01`, `triage-20261201-112703-corrected-02`. The strict runner output includes input maps, keys, each peer exit, result, log and verdict hash; retain both failed and passing attempts. No cache seeded.

Final source verification after restoring the isolated import experiment: `final-keys.json` recomputes and matches all five passing suite keys (terrain, awakening, solo flora, pair flora, party flora), the unchanged runtime raw SHA-256 and all 38 referenced output hashes. The passing terrain/awakening inputs remained identical through the later flora-only edits. Four changed-file-selected suites plus one neighboring awakening control passed; this does not certify all 315 registered suites.

**Scope of acceptance:** local headless source verification only. No current package, human live-session or separate-PC claim. Historical renderer and performance findings, separate Garden layout mismatch audit, guarded migration and ordinary release acceptance remain open.
