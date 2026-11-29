# Fifteen-weapon redesign — staged implementation

Design source: the November 29 weapon redesign handoff in `C:/Users/sutte/Documents/Codex/Asset Generation/Mystical_Garden_Weapon_Redesign_Handoff.md`. Baseline: `29ebddd9801a78dc7cb0d5580554a6efd56f5357`. This is the isolated Warden vertical slice, not the complete arsenal or a final balance acceptance.

All fifteen source GLBs are now received under `C:/Users/sutte/Documents/Codex/MysticalGarden_AssetReview/Incoming_Models`. The prepared files and prior visual fit evidence remain outside the production checkout. Only the following three Warden props are currently activated on this branch; original assets and stable equipment slots remain intact.

| Slot | Intended weapon | Source / preparation | Gameplay and acceptance status |
|---|---|---|---|
| 0_0 | Living Bulwark | Prepared and integrated | Maintained root-front prototype verified; in-game review pending |
| 0_1 | Briar Spear | Prepared and integrated | Thrust/sweep prototype verified; in-game review pending |
| 0_2 | Heartwood Maul | Prepared and integrated | Charge prototype verified; in-game review pending |
| 1_0 | Spore Staff | Prepared | Traveling cloud pending |
| 1_1 | Threadbloom | Prepared | Tether pending |
| 1_2 | Seed Focus | Prepared | Flight/germination pending |
| 2_0 | Vine Bow | Prepared (strand/arrow included) | Charge and release timing pending |
| 2_1 | Bark Arbalest | Prepared (strand/bolt included) | Piercing integration pending |
| 2_2 | Briar Disc | Prepared (2D flight counterpart included) | Returning projectile pending |
| 3_0 | Graft Talons | Prepared mirrored plates and spectral claws | Mark payoff pending |
| 3_1 | Harvest Scythe | Prepared | Delayed echo pending |
| 3_2 | Grave Grasp | Prepared hovering prop | Root path and pull pending |
| 4_0 | Bloom Bell | Source GLB received | Model fitting and expanding wave pending |
| 4_1 | Omen Lantern | Source GLB received | Model fitting and projected omen pending |
| 4_2 | Chorus Lyre | Source GLB received | Model fitting, strings and chain pending |

## First vertical slice

- Spear: 3.1 m thrust, 2.4 m sweep, existing 650 ms interval and mean 10 HP before modifiers. The host captures the variant-specific reach before release. Existing Form, native, and secondary triggers still use confirmed contacts.
- Maul: tap 16 mean HP and 2.1 m reach; full 800 ms hold 27 mean HP and 3.0 m reach. Partial charge scales linearly. Recovery starts on release (950 ms base); full charge adds 150 ms stagger using existing enemy resistance and interrupt rules. No automatic release at full charge and no additional defensive buff. The held pose and charge cue are presentation only.
- Direct spatial strikes contact all eligible intersecting bodies, with ordinary terrain/hurtbox checks and without an arbitrary victim cap. Existing finite projectile and chain policies remain intact; the older non-radial splash transport will be retired by its own weapon redesign.
- A reliable, identity-bound button edge is required to commit a charged action. Incomplete input is canceled (the preparation watchdog is 750 ms, distinct from the ordinary 250 ms repeat-input gate). The rollback savepoint includes preparation; suspension omits unsent holds but retains accepted releases. Older incompatible suspended fights are preserved with a matching-version recovery instruction.

## Review workflow

Open the isolated branch project in Godot, enable Developer Garden in Settings, enter the Testing Arena, select Warden and either weapon in Build, and spawn stationary or ordinary enemy groups. Use the normal attack input: repeated Spear strikes alternate their footprint; tap or hold/release the Maul. Test movement, charge cancellation, both bodies, and ordinary/refined Forms at the normal camera. No Neural Arena or real save is required.

The third Warden delivery, Living Bulwark, is now available in the same Build selector. Hold attack while moving and steering the front; release to stop. After the Warden collection is reviewed, proceed with Weaver, Ranger, Reaper and Oracle in the approved handoff order. Initial damage values remain provisional until representative live balance and artistic acceptance.

## Focused verification

The final source candidate passed 14 targeted suites (20 strict process verdicts): `maul_attacks`, `spear_attacks`, `weapon_attack_queue`, `player_weapon_actions`, `weapon_balance_preview`, `mouse_combat`, `projectile_terrain`, `network_contract`, `expedition_suspend`, `weapon_presentation`, `ct01_warden`, `maul_attacks_coop`, `weapon_actions_coop`, and `ce04_spirit_party`. All used the existing isolated fixture runner; the party case includes the overflow client. See `.godot/redesign-verification/wr-3fb4840a0b` and `.godot/redesign-verification/wr-party-1688c623` in this worktree for the raw logs and verdicts.

Earlier attempts are retained. Two restricted-network pair attempts stopped at registration (`wr-0b032c85c7`). The next authorized pair campaign (`wr-9654a95d91`) exposed a real startup stall: the first accepted Maul preparation expired under the ordinary 250 ms input-age rule during an observed 463 ms host frame stall. The bounded charge watchdog was separated from ordinary repeat input and tested deterministically. Both later pair suites passed; no retry can independently release or award damage.

Rendered evidence at actual gameplay resolution (1100 × 720, GL Compatibility, RTX 5080) is under `.godot/wr-preview-0b76576a`. It includes both bodies, held Spear/Maul, actual direct contacts and full Maul charge. No frame-time or lower-end performance claim is made. The renderer emitted teardown-only resource warnings after the scripted preview completed; a matching preview on unchanged VDEV baseline `29ebddd` (`.godot/wr-preview-9ed07757` in that separate checkout) reproduced the same warning categories. This is an outstanding existing renderer/fixture teardown issue, not treated as fixed. Earlier preview attempts are retained as well.

The regenerated validation map classifies the new reliable input entry point. The former Maul roll-only scope is retired because its base damage has actually changed; the new value must affect all applicable consumers. The final focused planner preview (`.godot/redesign-final-plan.log`) still reports the four previously unmatched Garden layout source anchors (`canopy_apply_layout`, `hg02__apply_layout_6`, `saved_garden_layout_10`, `saved_garden_layout_9`), which also do not match the committed baseline. They are not refreshed or suppressed. The targeted independent fixtures above are evidence for this checkpoint, not full-suite or export certification.

## Phase B3 — Living Bulwark

- Replaces Rootblade within existing slot `0_0`; no new class tree or loadout ID. Native Warden protection and the previous Core delivery profile are unchanged.
- Provisional mean direct damage is 5 HP per 450 ms pulse (base roll 3–7 HP); ordinary resolved attack-speed and damage effects still apply. The first ready press emits a pulse immediately. The front is an annular sector extending 0.85–1.7 m ahead of the player, with a 1.407-radian span (approximately 2.2 m across the far edge). Reach modifiers scale both radii. Actual hurtbox intersection and terrain clearance determine eligibility; no victim cap on direct contacts.
- Each due pulse captures fresh aim, position, build and action identity through the ordinary weapon attack owner, and delivers one primary contact per eligible enemy. The primary pulse does not linger in the queue; no catch-up burst or damage after release. Normal confirmed contact rules and separate Spirit/affinity consequences still operate. Cast/dodge/life/zone and stale-input cancellation use the existing authoritative owners.
- The reliable press/release edges are keyed by action identity and serial. A matching heartbeat is required (250 ms maximum age) to maintain damaging contact. Rollback retains the hold record; suspension omits it. The previous Maul preparation tolerance is not used for a damaging channel.
- Rigid GLB (SHA-256 `772407705556683a7f3c3e9529efef8dec22aa8500f19ac890b8ae110926d32f`) attaches to the calibrated left lower arm on both bodies. The ordinary locomotion remains authoritative for the resting/moving pose. Godot presents the raised arm, small amber seed accent at the authored emission anchor, and bounded layered root/thorn clumps. The root front follows authoritative aim, reach and movement; its decorative clumps have no collision or independent damage, and hide on termination. The original Rootblade model and reviewed clips remain as archival assets, but its acquisition and attack fixture have been replaced.

Rendered comparison at 1100 × 720 using GL Compatibility on RTX 5080: `.godot/wr-preview-34bedb1e` contains ready, actual contact, movement/turn and released states for both bodies. The rendering is provisional: root readability and artistic motion need manual review; no new hardware-performance claim is made.

Focused B3 verification used disposable storage: 20 distinct passing suites (27 peer/unit verdicts across the final relevant checks). The initial campaign `.godot/redesign-verification/bulwark-units-86c3cd0a` exposed two obsolete presentation assertions (wrist-ready timing for a rigid forearm shield and an exact snapshot dictionary missing the held flags). These were replaced with explicit forearm-rest, mount and held-delivery round-trip checks. The repeat campaign `bulwark-final-c0a4ce11` passed both revised units, `mouse_combat_coop`, `weapon_actions_coop` (guest observed pulses 1, 2, 3 and cleared the front on release), `maul_attacks_coop` and `ce04_spirit_party` (four peers and overflow refusal). After visual refinement, `bulwark-visual-final-4834645d` passed the Bulwark unit, presentation and independent weapon pair. `bulwark-extra-dfad114f` additionally passed actual dodge cancellation, `classes_weapons` and `combat_balance`. Earlier rendering attempts retain the preview-only build-spec rejection and the first successful visual variant. The final render completed without in-run engine errors.

The obsolete Rootblade-only test and roll-only scope were retired because the active slot has changed; historical clips and assets were deliberately retained. Narrow fingerprint scopes preserve earlier cursor and grip normalization while covering the new serial and forearm integrations. The regenerated map and `.godot/bulwark-final-plan-reconciled.log` show only the same four pre-existing Garden layout anchor mismatches; no expected Garden result was changed. This is focused milestone evidence, not a broad release, separate-PC multiplayer or final graphical acceptance.
