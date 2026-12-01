# Current development handoff

Updated 2026-12-01 · Read this after [AGENTS.md](../AGENTS.md); this is the current-facing entry point, not a substitute for the live code or the recorded acceptance evidence. Follow the [current roadmap](ROADMAP.md) and [current design brief](../DESIGN_BRIEF.md). Old milestone IDs and checklists are [archived development history](MILESTONE_HISTORY.md), not a task queue.

## Establish the actual baseline

Run `git branch --show-current`, `git rev-parse HEAD`, `git status --short`, and inspect staged and unstaged diffs separately. Run `git worktree list --porcelain` to identify the primary checkout with `branch refs/heads/main`; paths to external `Evidence/` and `Releases/` resolve relative to **that checkout's parent**, not an isolated worktree's parent. The implementation audit began at primary local main `a92f32680acfe0b34a729b2f7db9d736fadafb2e` (reviewed terrain integration), 343 tracked unstaged status entries, 106 content differences (104 import settings and two formatting edits). This is the historical primary-checkout audit, not the isolated worktree or present status. Descendant validation, documentation and approved import checkpoints contain no gameplay edits; use actual HEAD and keep unrelated pending user work separate. There are 315 registered suites. The original planner failure reproduced at the audit on committed and modified source and has since been repaired. See [evidence](CONTINUITY_EVIDENCE.md) for selection, test results and remaining faults.

**Build identity:** [release and artifact index](RELEASE_IDENTITY.md) records each archive, source and executable hash. Latest matched candidate is guarded, developer-enabled playtest 10 at `de72a2da110391269e2938431ed3e1a92fb42ff2`; latest verified local approval tag is playtest 5. Neither certifies current main. The installed numbered v0.5.4.1 EXE lacks a matching commit/provenance record and the checked-in v0.5.3.1 manifest is historical. Do not export, substitute a binary, activate migration or publish without the existing gates.

Latest approved asset checkpoint: `17d8096f258108b19eafc2e473781a4fe4f6ccc7` (101 VRAM-compressed textures and three explicitly lossless, auto-recompression disabled). The preceding fixture-only Garden/flora correction is `bf5b22cf587bb1e34dfeb50ff951b79a776c02c5`. Main's 104 approved pending imports are committed; the other 239 paths remain byte-verified, with two substantive formatting-only changes. No authored source image or gameplay changed. See [final exact import verification](TEXTURE_IMPORT_REVIEW.md#approved-exact-input-acceptance--2026-12-01).

## Where to start an implementation

| Change | Runtime owner and current contract | Required reading |
|---|---|---|
| Garden layout, bed and structure placement | `assets/terrain_m02/experimental/experiment_garden.gd`, `garden_development_state.gd`, `assets/terrain_m02/garden_construction.gd`, `garden_layout.gd`; host applies saved layout/transaction, presentation reads it | [Current design](../DESIGN_BRIEF.md), [construction](ARCHITECTURE.md#garden-construction-hg02), [terrain art](ARCHITECTURE.md#terrain-artwork-integration) |
| Research, root and Heart | `heart_progress.gd`, `heart_catalog.gd`, Garden view and root/canopy owners; preserve eight-stage thresholds, saved identities, historical benefits/refunds, immediate purchase | [Architecture](ARCHITECTURE.md), [Heart progression](SEED_PROGRESSION.md) |
| Inventory, seed and settlement | `inventory_model.gd`, `inventory_custody.gd`, `inventory_custody_world.gd`, profile/Garden transaction owners; one spendable copy, deduplicated receipts | [Inventory](INVENTORY.md), [INV01](ARCHITECTURE.md#portable-character-inventory-inv01), [AC-06](ARCHITECTURE.md#ac-06-deployment-boundary) |
| Combat and progression | `weapon_attack_queue.gd`, `weapon_contact.gd`, `outgoing_hits.gd`, `affinity_build.gd`, `affinity_card_ledger.gd`, `expedition_grafts.gd`; captured actions and actual applied receipts, stable loadout/class IDs | [Modern cutover](ARCHITECTURE.md#modern-gameplay-cutover), [weapon redesign](WEAPON_REDESIGN.md), [balance milestones](COMBAT_BALANCE_MILESTONES.md) |
| Network and departure | `network_session.gd`, `network_compatibility.gd`, `expedition_transitions.gd`, `expedition_continuation.gd`, `expedition_statistics.gd`; authenticated owner and report identities, deliberate suspension, parked guest rejoin, durable settlement | [Co-op](ONLINE_COOP.md), [suspension](ARCHITECTURE.md#expedition-suspension-and-guest-rejoin), [current risks](CONTINUITY_QUEUE.md) |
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

The Garden/flora failures are closed at source in [the acceptance follow-up](GARDEN_FLORA_ACCEPTANCE.md). The approved [101/3 texture import policy](TEXTURE_IMPORT_REVIEW.md) is integrated and verified with eight passing targeted source suites and rendered readbacks. The user approved retiring stale development milestones and reassessing the current game. The [new roadmap](ROADMAP.md) recommends a current-game player journey and progression review before selecting another feature or tuning change. It is a proposal, not approval to change gameplay. All original numbered tracks, including CB-08 and AC-07/08, are removed from active development; useful modern rollback/rejoin coverage and human feedback remain routine QA and risk records. No specific new implementation milestone is approved. A major-release Full and packaged campaign remains separately gated. **Do not** implement XP banking at a revivable fall, Archive finale, unsupported neural observation producers or other product decisions without approval.

[Current risks and decisions](CONTINUITY_QUEUE.md) preserves open defects, evidence gaps and approval boundaries. [Milestone history](MILESTONE_HISTORY.md) explains the disposition of the old IDs without certifying incomplete acceptance. After each checkpoint, update this entry point and the roadmap with the actual new baseline, evidence, approved decisions, pending modifications and next objective. Record source, packaged, human desktop and separate-PC results independently.
