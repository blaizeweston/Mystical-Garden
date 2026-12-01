# Current development handoff

Updated 2026-12-01 · Read this after [AGENTS.md](../AGENTS.md); this is the current-facing entry point, not a substitute for the live code or the recorded acceptance evidence.

## Establish the actual baseline

Run `git branch --show-current`, `git rev-parse HEAD`, `git status --short`, and inspect staged and unstaged diffs separately. Run `git worktree list --porcelain` to identify the primary checkout with `branch refs/heads/main`; paths to external `Evidence/` and `Releases/` resolve relative to **that checkout's parent**, not an isolated worktree's parent. The implementation audit began at primary local main `a92f32680acfe0b34a729b2f7db9d736fadafb2e` (reviewed terrain integration), 343 tracked unstaged status entries, 106 content differences (104 import settings and two formatting edits). This is the primary-checkout audit, not the isolated repair worktree status. The validation and documentation checkpoints are descendants with no gameplay edits; use actual HEAD, not this historical audit reference. Keep pending user work separate, particularly importer settings. There are 315 registered suites. The original planner failure reproduces on the committed and modified source. See [evidence](CONTINUITY_EVIDENCE.md) for the repaired selection, test results and remaining faults.

**Build identity:** [release and artifact index](RELEASE_IDENTITY.md) records each archive, source and executable hash. Latest matched candidate is guarded, developer-enabled playtest 10 at `de72a2da110391269e2938431ed3e1a92fb42ff2`; latest verified local approval tag is playtest 5. Neither certifies current main. The installed numbered v0.5.4.1 EXE lacks a matching commit/provenance record and the checked-in v0.5.3.1 manifest is historical. Do not export, substitute a binary, activate migration or publish without the existing gates.

Latest focused source checkpoint: `bf5b22cf587bb1e34dfeb50ff951b79a776c02c5` (test-only Garden/flora corrections on continuity base `4d4cafc314ebd69dad7828900c2b03bfd44b91d6`). Primary audit still reports the same 343 pending paths, all byte-verified; the 104 substantive import changes await disposition. The runtime identity is unchanged. Exact test and visual review evidence is in the new follow-up records below.

## Where to start an implementation

| Change | Runtime owner and current contract | Required reading |
|---|---|---|
| Garden layout, bed and structure placement | `assets/terrain_m02/experimental/experiment_garden.gd`, `garden_development_state.gd`, `assets/terrain_m02/garden_construction.gd`, `garden_layout.gd`; host applies saved layout/transaction, presentation reads it | [Garden handoff](GARDEN_MILESTONES.md), [development boundaries](GARDEN_DEVELOPMENT_MAP.md), [terrain art](ARCHITECTURE.md#terrain-artwork-integration) |
| Research, root and Heart | `heart_progress.gd`, `heart_catalog.gd`, Garden view and root/canopy owners; preserve eight-stage thresholds, saved identities, historical benefits/refunds, immediate purchase | [Architecture](ARCHITECTURE.md), [Heart progression](SEED_PROGRESSION.md) |
| Inventory, seed and settlement | `inventory_model.gd`, `inventory_custody.gd`, `inventory_custody_world.gd`, profile/Garden transaction owners; one spendable copy, deduplicated receipts | [Inventory](INVENTORY.md), [INV01](ARCHITECTURE.md#portable-character-inventory-inv01), [AC-06](ARCHITECTURE.md#ac-06-deployment-boundary) |
| Combat and progression | `weapon_attack_queue.gd`, `weapon_contact.gd`, `outgoing_hits.gd`, `affinity_build.gd`, `affinity_card_ledger.gd`, `expedition_grafts.gd`; captured actions and actual applied receipts, stable loadout/class IDs | [Modern cutover](ARCHITECTURE.md#modern-gameplay-cutover), [weapon redesign](WEAPON_REDESIGN.md), [balance milestones](COMBAT_BALANCE_MILESTONES.md) |
| Network and departure | `network_session.gd`, `network_compatibility.gd`, `expedition_transitions.gd`, `expedition_continuation.gd`, `expedition_statistics.gd`; authenticated owner and report identities, deliberate suspension, parked guest rejoin, durable settlement | [Co-op](ONLINE_COOP.md), [suspension](ARCHITECTURE.md#expedition-suspension-and-guest-rejoin), [correction checklist](ARCHITECTURE_CORRECTION_CHECKLIST.md) |
| Developer and enemy interfaces | Solo authorized Developer Garden/Testing Arena, scenario and tuning owners; independent collaborator-owned `neural_arena/`, `mob_sim/`, `ai/`; no training imports or coupled sessions | [Developer architecture](ARCHITECTURE.md), [Neural Arena](NEURAL_ARENA.md) |

Integrated: HG06B/LA01, modern connected classes and grafts, DEV02–DEV04A/VFX02–08 (cooperative arena deferred), ST01, UI01/INV01, redesigned fifteen-weapon arsenal, eight-stage Heart and structures, Seed Pod/Returning Root models and reviewed Garden/Wilds terrain. Current source is not a release verdict. [Retired patterns and compatibility](CONTINUITY_QUEUE.md#retired-patterns-and-compatibility-records) protects behavior that must not return and historical records that must survive.

## Select validation before editing

Read [validation workflow](VALIDATION_WORKFLOW.md) and generated [mechanics map](MECHANICS_TEST_MAP.md); authority is `tools/test_map.json` and `tools/validation_scope_matches.json`. Example, a Garden configure body change:

```powershell
tools/validate_release.ps1 -Mode Focused -PlanOnly -ChangedFiles 'assets/terrain_m02/experimental/experiment_garden.gd::#configure'
tools/validate_release.ps1 -Mode Connected -PlanOnly -ChangedFiles 'assets/terrain_m02/experimental/experiment_garden.gd::#configure'
```

Include the bare file for a signature change; do not disguise a shared contract as a body edit. Check affected fixture IDs, fingerprint and actual dependencies; select other changed tokens when present. At the commit you intend to close, require strict run/peer identities, zero process exits, valid pass markers, no unexpected engine errors, exact stable inputs and log hashes. Keep failed attempts. Run affected unit plus relevant integration/co-op checks; an expanded stale cache is not authorization for Full. See [scope retirement ledger](VALIDATION_SCOPE_RECONCILIATION.md) and [evidence index](CONTINUITY_EVIDENCE.md). Raw logs remain in their existing storage; preserve the protected backup.

## Next objective and outstanding decisions

The current checkpoint closes the known Garden/flora fixture failures in [the acceptance follow-up](GARDEN_FLORA_ACCEPTANCE.md). They were obsolete yaw, awakening, coverage and connection-count expectations; all four affected source suites and the awakening control now pass. The [texture import review](TEXTURE_IMPORT_REVIEW.md) compares all 104 pending changes and verifies a proposed split of 101 compressed material textures and three lossless special textures. Main's pending files remain unchanged. The immediate next decision is approval of that split and its explicit detection locks; if approved, commit it separately and verify the actual import inputs. Then proceed with **CB-08 / G-08, W-08, C-07, A-06** live balance/readability/listening acceptance in approved sessions. A major-release Full and packaged campaign is separately gated; no current release is authorized. **Do not** implement XP banking at a revivable fall, Archive finale, unsupported neural observation producers or other product decisions without approval.

[Queue, decisions and acceptance conditions](CONTINUITY_QUEUE.md) preserves milestone IDs, open defects and the next action. After each checkpoint, update this entry point and its links with the actual new baseline, evidence, approved decisions, pending modifications and next objective. Record source, packaged, human desktop and separate-PC results independently.
