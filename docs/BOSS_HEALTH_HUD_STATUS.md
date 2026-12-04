# Shared boss health — December 4, 2026

Owner-approved presentation checkpoint on `feature/boss-health-hud`, isolated from clean integrated local main `25521d8719d5f8d4e6fb32ccd6a803f5a40e2ea9`. Design: the **Boss health displays** and **Boss awakening cutscenes** sections of the owner's December 1 boss arena brief.

## Implemented

- The Orchard That Walks: jagged split heartwood, amber sap and root-tip ends.
- The Nameless Bloom: pointed petal layers, violet fill and radial vein accents.
- The Drowned Congregation: scalloped membrane cells, jade fill and slender surface currents.
- The Hollow Matriarch: pale hooked ribs, dark track and cold blue magic.

Four ordinary HUD projections of the one authoritative encounter leader, with a visible exact numeric HP/max and clipped fill. The name is sourced from the stable catalog. The floor tracker, party cards, chart, controls, camera and gameplay timing are unchanged. No new perks, rewards, assets, collision or damage.

[Boss discovery](../boss_discovery.gd) checks active, admitted living actors on the host against the normal visibility radius, the same modern boss body extension used by Stage and its existing active curtain occlusion. A surfaced Drowned lobe is the same leader; first discovery cannot be initiated by the submerged whirlpool, but an established reveal survives it. The accepted encounter flag remains latched through retreat, phase changes and parked rebind. It is cleared for a fresh encounter and omitted after defeat or exit. The same tactical memory participates in existing rollback and suspension; old saves lacking the optional boolean begin undiscovered. Solo practice Clear Effects preserves the same encounter flag; new practice rounds reset it.

The flag occupies campaign word 17; the `boss_health_discovery` capability negotiates the behavior without expanding the packet or adding an RPC. The existing authoritative leader current/max remains unchanged. A client awaiting a new details binding clears the stale HUD. Invalid reveal values or a revealed nonboss/dead boss are rejected. No guest request, persistence writer or neural ownership is added.

## Future awakening presentation

The host's first-sighting observation returns true once, journals `boss_first_sighting` and latches the encounter flag. `boss_health_hud.gd::INTRO_SLOTS` offers the four empty authored presentation slots. A locally observed hidden→revealed transition can emit `awakening_requested` when a slot is present; currently all four slots are empty, so the meter appears immediately and combat, camera and controls continue. An already-discovered first snapshot is restoration, not a new awakening. Future party-coordinated staged intros must consume the host's one-time edge with an explicit presentation handoff, never infer a new discovery from a restored flag. No animation or cutscene is authored in this milestone.

## Rendered review

Actual normal-title and Wilds gate entry with seeded normal boss generation on floor 10, at the ordinary gameplay camera. Controlled positioning and accepted damage are fixture setup, not a human playthrough. Godot 4.7.2 OpenGL Compatibility on RTX 5080; normal 1100×720 plus 760×497 and 1222×800 rendered outputs (the existing aspect/scale behavior). Each boss has initial hidden, full-health, low-health, and two resized low-health captures. Artist review: the refined ornaments are more visually distinct than the first pass, the numeric health and depleted edge remain visible, and the meter occupies the small gap below the floor tracker without obscuring the central player. No claims of low-end, multiplayer-rendered performance or controller/human acceptance.

Final local review directory: `C:/Users/sutte/Documents/Codex/BossHudReviewFinal/` (20 PNGs, `render.log`); prefix 20 Orchard, 21 Drowned, 22 Matriarch, 23 Bloom. The review driver is [boss_health_render.gd](../tests/support/boss_health_render.gd). Both earlier rendering iterations are retained separately in `BossHudReview01` and `BossHudReview02`.

| Capture | SHA-256 |
|---|---|
| `20-full.png` | `b0e15f5b8b554d2a5b260bf32ebfefae4725ebf2598463ffb65112ec13cc9ca7` |
| `20-low.png` | `36262bd593819507353b63a32b6bc4de88466a4938d4a39ae6a4ddb7513ccef1` |
| `21-full.png` | `5cac1c16e4bfaa4e21afa96934e1f9506737fea36d781d32c7035cb783441e07` |
| `21-low.png` | `f42923ba4af51da1764ab2bb1ae231512a2e73c40c939985db7a02fd530d072d` |
| `22-full.png` | `aac15f5e1f395a7a595cb1732fb3612ac7903e588c4a178eaf8f571d96c803bd` |
| `22-low.png` | `b12d594809c6e847edb7fb0dfa9d7cb6e1e906411d15837cd3d9b8106b6751f8` |
| `23-full.png` | `d863039858a22847c25f6969bfafdb76707207ec094892f9955b0e90807b1033` |
| `23-low.png` | `5176cfa2356d07ce5bb1d182822d63bd5198fa98a2e1dc544eeb53bd1592e8ab` |

## Verification and remaining boundaries

The initial solo fixture parse failure (an inferred test-local float and unsupported PackedVector2Array helper) is retained in `boss-hud-solo-01`; the corrected fixture passed. The first coherent campaign `boss-hud-focused-01` (14 unit) and `boss-hud-coop-01` (six network suites) passed all 20. The final verification additionally tests explicit active-encounter departure, rejoin restoration, one-shot host discovery, and diagnostics.

The new fixture uses real ordinary boss admission, actor movement through the sight threshold, actual outgoing HP owner, fallen participant exclusion, retreat, defeat/fresh boss and exact clipped geometry at logical widths 640, 760, 850, 1100, 1920 with fractions down to 0.001. Drowned pair/party additionally test guest-first discovery while the host is beyond sight, all guests' accepted actual max and current HP, active departure, rebind, submergence, final body, rewards and fifth refusal. Guarded Drowned process restart exercises durable already-discovered restore. DEV02 lifecycle exercises the actual Bloom with attacks disabled, Clear Effects restoration and the retained isolation workflow. All data roots are self-verifying and disposable.

Exact final raw SHA-256 inputs: `boss_discovery.gd` `2af4d356f5c13d538e5b46319afbb645f17f1a953a5c9a5d9681ff56f5511a1e`; `boss_health_hud.gd` `cf16c2e31d8b42ca03f66d0d6acbe8ea7f37cff6d9e432399e5b34439152bb6d`; `game.gd` `39d3e7b6a92ac645c987231ca6daae6db0fe99139c20012d059eace6ac0b88a3`; `stage.gd` `48da2e8f32222053f9ae77658bfc5c79269f6691b8a6cbbc750e0f5ae98014c3`; `world_snapshot.gd` `813801c558ad566f8a22124460a0bbc21daf0e512f285a0359429e140f42372d`; `network_contract.gd` `28d416e9b387103b0d1753ee0a3093a4a158d10d85c7908d8955b808098d1356`; rendered fixture `626db1b1bf034feb488d21285e9340a9e4024c6f98095e34ef0a92447bdc5104`; final render log `18c49cbb935ba5660a9a46a9aa3f90ee6a1c8eb56b84a4d9cfdf365c08f691bd`. The unchanged native DLL SHA-256 is `cbf16757a3a447652e290f7f16b57ab407e6ce987136b0a35c98402ae8c22edb`. All 714 regenerated import entries were compared with the committed normalized Git blobs and matched; only their generated line endings were restored.

Final exact-source results: **27/27 strict passes** (19 unit, eight independent-process network). Raw evidence is in this worktree's `.godot/validation/runs/boss-hud-final-unit/<fixture>/` or `.godot/validation/runs/boss-hud-final-coop/<fixture>/`. The diagnostics fixture intentionally exercises an unwritable directory; its expected engine error is classified by the strict runner, not unexpected. All peers exited successfully and no failed final verdict was omitted.

Planner raw runtime fingerprint: `7dc559ec7f4b3ef7d6a84aac916177cc9278fdaba0a6a5aa8d4368b0cb8dae49`. The matching-data changes scope the exact reveal adapters, preserving the existing overlapping root-HUD fragments. Early preview requests incorrectly used hash-prefixed Game method names and included the manual renderer as an automated-suite input; the corrected preview scopes the actual runtime and verified fixture consumers, while the manually executed render driver remains documented in this system. A nested UI/practice scope attempt was removed because those scripts are literal resource inputs rather than root runtime-snapshot files. No runtime changes or expected-result changes were used to resolve planning. Three named tooling regressions (method scope signature, overlapping declaration and unmatched-scope refusal) passed.

Final scoped previews are unblocked, no warnings or uncertainty: Focused **234/397**, Connected **361/397** conservatively affected due to the central presentation and network contracts. The plans are `.godot/validation/boss-hud-final-focused-plan.json` (SHA-256 `19f9ea8e3ce224985f0dbb823f0ccfda1b0fd53bab5b0d2040f4fc49860f2784`) and `boss-hud-final-connected-plan.json` (`3b46a3534a9ccf95c864210b336164459e35d6dc158a6b8fb71ced0834cb0d86`). The generated mechanics map is current. This bounded implementation checkpoint executes the 27 directly relevant source suites above, not the entire conservative planner refresh or a release campaign. Broader source/package evidence remains required at the ordinary export gate.

| Fixture (all passed) | Strict verdict SHA-256 |
|---|---|
| `bloom_live` | `759f6ff1b83027f2990838626d2805731eb177df37a20df6874fe4fcdf82bd01` |
| `boss_health_hud` | `fa0c903712b1a7fbbdf1f37149ab2f8271dc1c480e8230b130ce22ecfd6c2753` |
| `content_validation` | `99d4a6f644ed3eeaa9a5bb7f18fd8c3fb1063585e297a05b69669f5ae249ef2b` |
| `dev02_lifecycle` | `9264bbb2974b6f554351352f0bb95a71388647cb68ab5bd668c5071e7ed1c511` |
| `diagnostics` | `577096298bfbe3634747e28d4e12fac0ff2605b43eda743c2139a773f15cf797` |
| `drowned_live` | `36569bd89a35f59c2ae2cd4c9ebb5ab08f6bd520a52312fc6def6f1d54eb59c2` |
| `drowned_suspend` | `5097075c5b3b2abff6ad08d6736b230982f975d24db5772255dd3408f7878c1d` |
| `expedition_track` | `9a46dc73e70d008e1c76a4cfa4c088dff695c0cb81aa21364b66b8b08ef3538b` |
| `exploration_ui` | `11cdf409dc9a9bc3e147e7cb148c0db1004a85dc61d0fac025972967e500b2f4` |
| `guest_replication` | `2d455574fd7f02b2eb5f2ec75fe43024be37f63941c5781b735b1035288dddb3` |
| `mantlefern_live` | `7402221f09569ab5b4e4258eb1b543262d08e57a899914dd3c1a0414acd2b7cc` |
| `matriarch_live` | `e63b2e9d6d5a84642093571eeb9e66a0c7f7b4675b1972aec288649801f76ea1` |
| `network_contract` | `8df41751d8085fc615706161c79ea8e69654e91527c46f1cb888e2a1ae0e268c` |
| `orchard_live` | `3b2efcb483ddc785dbf19e15d542e849b1c957d06bb687b0267445b6c7c37bc6` |
| `party_hud_gates` | `732c1dbc0d022fb3cbd49ba5b69363ed665589ffa403659996df40e41fdd73cc` |
| `player_hud` | `55db7925d25df9cca173322e2737bb0d47bd49ae252ebf06a497161a1bf33a33` |
| `world_presentation` | `742cd026f4979dd7ab72d3172b405dadac3dfea22a4cfa13932e9e91e5b4dfe7` |
| `world_replication` | `daea2040fd8810aafe6c1788688525e484c4686a385596c1f82ccbec4e314855` |
| `world_snapshot_codec` | `cdbaf2a1ea719d607700ea945dd835efbc9291c39da118bce6f33aa8d3b617bc` |
| `bloom_coop` | `1022619c550d4df8ad8fb2625129865ad66ebd67181921beeff198434af70ab1` |
| `diagnostics_coop` | `1cc5f46ff594ef5d08870ef2383459d6512e3cd2ed5b83280b27d76c72c17508` |
| `drowned_coop` | `a287a104d1f96719a51f39ff3dbbf6bfe2e6abd4b8a54c01510efba44978e638` |
| `drowned_party` | `eca1ebd6606c2d18c2af8589841faf9292c6186ea287675f235824b6de9a42c4` |
| `mantlefern_live_coop` | `68a3a7bbd769d9ff3140f3e846182ed6fe0360000c85c5141974e1331b8e1172` |
| `matriarch_coop` | `84ac7b98d3b49d550c54ce003cf2bbdc9affe0a2116e28b0170841d1fd20bfb3` |
| `network_contract_coop` | `ca37d4d1b098d3e41a8780fd0f8c904972d3605c0fc8c47a128684f64746f563` |
| `orchard_coop` | `a0240bf058be27d94627c240035f475d9ffaf50f1098a3cc6c2c414684e2193e` |

The feature review did not perform main integration, packaging, release, save migration, broad historical Full run, separate-PC test, authored awakening scene, tuning change, or collaborator neural changes. The owner subsequently approved [local integration](CONTINUITY_EVIDENCE.md#boss-health-hud-local-integration--december-4-2026) of this exact checkpoint. Preserve recorded historical performance, terrain validation, renderer and guarded-lifecycle gaps.
