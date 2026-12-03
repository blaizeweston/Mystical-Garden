# Regular enemy integration — shared framework requests

2026-12-03 · Companion to the approved [regular-enemy implementation record](REGULAR_ENEMY_IMPLEMENTATION_STATUS.md). These are requests for a new reviewed shared framework revision or explicit approval to extend the shared executor; they are **not** claims that the current December 2 API already implements these mechanics.

## Baseline and boundary

Approved collaborator revision: `85e6b11ea8920d8948eca7ed744299a4f2e555ab`. Live-side mixed-party checkpoint: `16e6ff491ac7a84aa2af7dad369efd96d01558bf` on `feature/regular-enemy-redesign`; [implementation record](REGULAR_ENEMY_IMPLEMENTATION_STATUS.md) supplies subsequent exact checkpoints.

The isolated feature has one shared host adapter for ordinary marked enemies and the separate Neural Arena. Ordinary Wilds uses the scripted brain; host admission, canonical Battlefield queries, encounter membership/HP, incoming and outgoing hits, ER01, rewards and save/settlement owners remain authoritative. Blightbell's three delayed pools and Hookthief's rake and existing trophy custody are live. Root Shepherd's stable index and trophy are retained but it is excluded from new ordinary roster selection. Existing unmarked suspended actors retain legacy resolution. Do not replace the agreed adapter with a second training-only or host-only implementation of a new mechanic.

The approved version's native/reference parity suites pass, but the native terrain verification reproduces the same clearance/sight/reach discrepancies on the original accepted revision and its integrated copy. Normal ground movement therefore still passes through canonical Battlefield admission. Air paths and moving-hit shapes cannot be promoted solely on an approximate native navigation result.

## First-priority contracts

| Required capability | Concrete behavior to support | Acceptance cases |
|---|---|---|
| **Committed moving action / contact** | Brambleknot locks heading, rolls through the target, stops and brakes rather than retargeting. Mouldmass has a moving damage front and separate trailing slow. Use a timed, committed path with actual swept contact, canonical clearance and explicit stop/recovery. | Player sidesteps: no snap-turn or phantom hit. One eligible player life is hit once per pass; all intersecting players eligible. Obstacle stops motion without tunneling. Pause, rollback and resume preserve phase and already-hit identities. |
| **Independent sequenced wind-ups and impact** | Nightbloom's first single locked delayed lob and real flight hint now work in practice through the approved hazard primitive. The second independent aim/warning and intervening pause are still absent; the brief impact also needs shared one-shot late-entry parity (host samples at activation; native may admit a late entrant). A later action may be cancelled without invalidating already committed prior damage. | Move between casts; the second warning actually changes with the new aim, not the first release copied. No instant damage at throw. Interrupt before the next warning. Agree on exactly which participant lives qualify at arrival versus late entry, and verify the same rule on host and native. Save/resume mid-flight and between beats; no replay. |
| **Sustained escort-dependent field** | Pollenveil roots while a valid fighting ally is inside its field and unroots/follows when the last leaves. Movement haste, attack recovery haste and player slow are separate effects; the same escort requirement governs each strain. Effects are source-owned and cease on actual departure/death, not only on a fixed timer. | Ally enters/leaves at boundary; overlapping fields retain other valid sources. No wind-up reduction masquerading as recovery haste. Slowing strain never harms or affects an out-of-range player. Rebuild/resume reconstructs field ownership. |
| **Exclusive damage bands and expanding geometry** | Rootwrought's slam has heavy center impact and a weaker outward shockwave; one center recipient gets the heavy event once, not both bands. Huskwhorl's landing and subsequent clear-center ring are independent phases. | Center, outer annulus and outside samples, multiple eligible recipients. Telegraph communicates the outer committed area at true timing. Cold start, interruption and repeated delivery do not double-apply. |

Current evidence: detached native/definition probe verified Blightbell spots and a Rootwrought sector but showed repeated Nightbloom pulses reuse one aim and Pollenveil haste remains after escort departure. See the exact run IDs and probe hashes in the implementation record. These tests should remain as negative regression cases until the actual contract changes.

## Additional contracts for the remaining roster

| Kit | Missing shared capability / exact owner boundary |
|---|---|
| Wickerthorn | Valid biome tree perch identity and detached committed launch into an independent ground stab. A perch is a real encounter/terrain relationship, not visual-only hiding. The shared sector already powers the isolated Needle stab preview. |
| Mantlefern | Directional screen intersecting projectile trajectory and sight; an intercepted projectile is consumed once and deals its **full** accepted damage to the fern via the existing outgoing hit owner. Screen breaking/recovery is a committed state change. |
| Huskwhorl | Host-certified air travel above water/low cover, a melee-reachable landing, second independently warned shell ring with safe center. |
| Sporemidden | Bounded, independently authored Stalkling offspring; distinct behavior/body with encounter budget and summoned reward/defeat policies intact. Later Puffcap/Shelf-cap can follow, not reuse an unrelated ordinary ID. |
| Coilpod | Closed/open armor at damage admission (no retroactive HP rewrite), exposed recovery, independently aimed and warned successive lashes, no old transformation bonuses after interruption. |
| Lanternmaw | A physical disguised harvestable with one authoritative ambush claim, a separate off-center body hurtbox and appendage contact hazard; real displacement, separately warned close bite. Resolve against the existing flora claim/loot/pull owners. |
| Seamroot | A committed emergence route with actual valid exit impact, then a distinct lock for the root-bundle arc/lash and real unwind interval. |
| Thornweft | Extending front and settled hazardous runners share one committed traced geometry; retraction cleans it. No static whole-region instant strike substituted for extension. |
| Gravegraft | Reanimate one genuinely defeated eligible ally at reduced HP, self-health expenditure on accepted rite, interruptible tether. Existing defeated/reward identity remains spent, with no second trophy/XP, corpse or duplicate spawn receipt. |
| Cinderbole | Source-owned short-lived ember patches on actual movement steps; once-per-fixed-health-threshold, distinctly warned radial blast queued after any committed action rather than immediate surprise hit. |
| Wiltshade | Destructible non-reward-bearing copy identities, actual valid swap destinations and original identifying detail. Locked links cancel only when their required copy disappears; surviving links retain their true endpoints. |
| Chorusreed | Selected living ally extends the initial committed sonic path; later ricochet bends at the actual relay. Every beat can lock its own direction and show the full path before contact. |
| Hookthief follow-up | The current base preserves host-owned flee-first trophy custody. If the design requires an attack while still holding cargo and physically cut off, expose a legal attack intent without discarding the current route, drop identity, chase timing or recovery. |

## Compatibility and implementation acceptance

- Keep regular species catalog/reward IDs and existing four-slot policy identities stable. Expose only legal controller intentions; resolve actual committed geometry, movement and effects through the shared executor/host adapter. Do not infer real hits from visual geometry or implement a different training mechanic.
- A release or follow-up needs an explicit phase/commitment identity and captured values, not a live engine object in permanent storage. The real world retains the source encounter epoch/token, intended participant life, exact geometry, deadline, already-applied contact receipts (where required) and recovery in its existing roster/savepoint and effect owners. A verified rollback rebuilds temporary control state; a saved mismatch refuses resume rather than silently synthesizing a legacy attack.
- Introduce explicit schema/version compatibility only if needed. The existing observation/decision contract and trained models must not silently reinterpret a slot or receive fabricated state. Coordinate any changed legal mask, observation producer or native layout with the collaborator. No training assets/outputs are part of this milestone.
- Unknown, stale or incompatible intents are rejected. A player cannot be damaged twice because a second phase, retry, reconnect, or delayed event aliases an accepted earlier phase. Preserve the actual ordinary incoming-hit and outgoing-hit definitions, source attribution and shared ER01/Archive boundaries.
- Verify the actual ordinary host and simulation/reference shapes against matching scenarios; include precise hit, clean evade, interruption, saved commitment/rebuild, repeated cleanup and multiple participant cases. A model preview or synthetic training-only success does not certify an ordinary kit. Existing normal and training Arena behavior, real saves and protected history remain separate.

Start with the first three missing contracts so Brambleknot, Nightbloom and Pollenveil can join Blightbell's completed first representative slice. Other independently supported submoves may be available as explicitly labeled practice previews, without admitting incomplete kits into ordinary encounters or representing them as completed base kits.
