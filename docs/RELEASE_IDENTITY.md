# Release identity and artifact provenance

Checked 2026-12-01 against local main at `a92f32680acfe0b34a729b2f7db9d736fadafb2e`. Source integration and package certification are different checkpoints. No archive, EXE, approval or save was modified in this audit.

**Latest identifiable playtest with matched binary and recorded automatic source/package evidence:** **0.1.0-playtest.10**, `de72a2da110391269e2938431ed3e1a92fb42ff2`, guarded, explicitly developer-enabled (isolated solo Workbench); it predates the arsenal, Heart and terrain integration. The manifest says `terrain_mode: legacy`; that metadata is a historical artifact, not the current single modern terrain implementation. It is a candidate, not an approved release. **Latest local approval:** playtest 5, tag `playtest/0.1.0-playtest.5`; the tag dereferences to its listed commit, and the manifest and ZIP SHA-256 match `approval.json`. Approval does not certify later builds.

## Actual numbered executable and checked-in manifest

- Highest numbered prototype EXE present in the project: `Mystical Garden v0.5.4.1.exe`, SHA-256 `6287da86bb6dd1b5e9ea550cfe054316fe6417863571e3d8d4b987d4f7b945e2`. Source commit, save mode and matching verification record **not established**; do not infer them from filename/timestamp. Installed vs staged EXE hashes differ (storage S00 audit). Do not replace or run against real data as part of this repair.
- Checked-in [build manifest](../assets/content/build_manifest.json): schema 2, `v0.5.3.1`, 2026-11-13T00:01:01.0240780Z, engine 4.7.2, 146 checks, source fingerprint `F26A401C9B0F0DE810296484AF52E14449F2B510F45E1E22E0EEA704C1A1E4CF`; introduced in `5460db321b5c08530dd8cf0af648332f9a00b68b`. No commit or matching artifact hash recorded. It is not the newer EXE identity, nor a live build assertion. Packaging writes its own manifest.
- All ten playtest commits exist and are ancestors of the audited main. No `playtest/*` tag other than 5 was found. Old archives and the protected pre-cleanup backup are distinct; do not scan or mutate that backup (see [retention policy](STALE_CODE_CLEANUP.md)).

## Archive inventory

Paths are relative to the development workspace (parent of the **primary main checkout**; locate it with `git worktree list --porcelain`, not the parent of an isolated worktree): `Releases/0.1.0-playtest.N/manifest.json`, `game/Mystical Garden.exe`, `Mystical-Garden-0.1.0-playtest.N-win64.zip`, `evidence/`. All use a version-specific save root and exact version/commit matching; no automatic import. The recorded EXE SHA-256 is shown even if the binary is unavailable. Actual present EXEs were hashed and compared. Source reports identify the recorded run and say passed, stable inputs and release ready; this verifies their recorded identities, not a rerun or current validity.

| N | Source commit | Save route | Declared EXE SHA-256 | Actual EXE | Packaged record | Approval |
|---|---|---|---|---|---|---|
| 1 | `c15b2591c5e623e6f176c099e0f860e543a467e0` | Legacy contained | `3a661fecf2f5bc042e881b906cfd9c886c71bf7ec212af5f97c2f1c92536e609` | EXE missing | Record matches | No approval found |
| 2 | `11bda22dea5bfb6f16bed5c52dc25dce05db4787` | Legacy contained | `5cbc7c5b5a4e76cc0aa2fd863c9944c0a5f22ed51954d1444b5c69a05f3457cc` | EXE missing | Record matches | No approval found |
| 3 | `c326c5f95654cf5b42d41efc93b91a4c8260488f` | Legacy contained | `a551da059246fc73e096e874396e2fbee9e4a08e8590b330b17d04608a1faec4` | EXE missing | Record matches | No approval found |
| 4 | `bcf7ef5456c00c921591505d10869ffcd524d8ca` | Legacy contained | `df0da136aeaf95eca62240a7943d7159809ec0c0e58dbc8563f2ae69176e951d` | Match | Record matches | No approval found |
| 5 | `27a2e78bfb6cf9bb6cee5674899bd2bf6e39b530` | Legacy contained | `6cf2146e9d7ac961abeacae7bb4d77b21dc94d6ba1046b645dbc7d800f8c62ab` | Match | Record matches | Approved tag |
| 6 | `40268cfc84b8663ab7b3cf218577d7536619046b` | Guarded | `7d65f8ed14890b11b1800bb9bb75894d2b3ff367bfb4bae0d106cbd26fd46981` | Match | Record matches | No approval found |
| 7 | `a4eed49680a99f8441312fc3870b54acfe7b2ccc` | Guarded | `e48fa4c5e8689c56b69c1ee39d163b5110e6fc8ccbaf984180aee6336571c6c2` | Match | Record matches | No approval found |
| 8 | `eb0c89f2e094cde3fdec4fa635b5cf62b06d443c` | Guarded | `32b0edf6cf28d5d1decc077d6d363eeae5ced47d86a302c4fdedb2febfdf8a26` | Match | Partial only | No approval found |
| 9 | `381dd0639a7036a03af75d9b33f6b0f0ea69b161` | Legacy contained | `42585e2a07a62be76b99cb1676afe64bf589a078239eb87bec803f8acb23724f` | Match | Record matches | No approval found |
| 10 | `de72a2da110391269e2938431ed3e1a92fb42ff2` | Guarded + developer | `18aad189575f43a8a1304892990cd945d0bcddbbf53112407a7b7f561bb51d09` | Match | Record matches | No approval found |

For playtest 8, `evidence/CERTIFICATION_PENDING.txt` records user-stopped certification: full 118-suite package campaign pending; bounded startup/catalog/roster/affinity and direct EXE startup/reopen/desktop/save-isolation checks reported passed. No exact tested-input manifest or package-verification JSON found in that archive. Playtests 1–3 retain manifests and evidence but their binaries/ZIPs were absent when inspected. No reconstruction attempted.

## Run identities, input manifests and archives

`evidence/connected-report.json`, `evidence/package-verification.json` (except 8), `evidence/TESTED_INPUTS.sha256` (except 8), and per-suite `evidence/validation-summary.json` where present are the durable index locations. `Evidence/Playtest/Runs/` retains raw archived attempts; the run IDs below locate results via the manifests. SHA-256 hashes below are full recorded/verified values; ZIP hashes are actual files hashed during this audit. Matching EXE hash in package-verification JSON confirmed for all available package records.

| N | Connected source run | Packaged run | Tested-input manifest SHA-256 | ZIP SHA-256 |
|---|---|---|---|---|
| 1 | `20261113-180923-2015f4d7` | `dfa75cd2d7314153bfded9e225f0970b` | `1e0def18cd46c1ec8d3f85bba442cea44a7c0e78fae10cc45c169a6adc36e3f2` (matched) | Missing |
| 2 | `20261113-193234-4f5ae0aa` | `b847b46dc62946258d4374b601e7b291` | `f00804256359ee395c3b03b50fcbfadc49c316bf38acf3b278c029ce35ce224a` (matched) | Missing |
| 3 | `20261113-212433-dd64024a` | `c7c6b321c37d49a4959aea96c70bf403` | `aef4eb55a33a0d9912ccd0fd145cbee1cc2cec570cecad4b625411b82496cba3` (matched) | Missing |
| 4 | `20261113-214606-896d4092` | `1894ac4425e84b66805815a78ef2e956` | `ce2778a89ce29e2a9aa6cb39e59e78a1571a5542a632fa1e3a15b80b48024f73` (matched) | `886ba0208ad55c92bbfad6ff18e8f259b3b3f101775bf961df76427f9b00daa7` |
| 5 | `20261114-051430-1412a714` | `6a1c29920b9e4a2e8b37cdf54e24a000` | `e3e4adb6eddd52b021d71b85ece2df3aef7019ac1b37e609df91e12b5fcd1b97` (matched) | `7c2e1efe7d378099f9003a540305457d05f6afa674c97252163180f6e81fb28e` |
| 6 | `20261114-235203-9640135b` | `fa9cfe6c80a14d46a22da9cd4fece5b8` | `b38794701a9095898fc4cf044d88a9c1b12ef51e6aaac021870e5527721318f3` (matched) | `e451987cf0d6ad6b2d89066669d479511be2d28c68c6e233d8db7aeeb302baa4` |
| 7 | `20261116-223929-9df4b116` | `59654e57e2104f1ca8efdb69142e4ba1` | `36ac024c004f964af8489f44aa38351794cd941874d1dc3b10ef080e3a6ef04e` (matched) | `89cfdad20fcb61f7469c2f9005b40641cd45a5bcc108816ab60305bac9b85e1f` |
| 8 | `20261118-002449-fb1e9a72` | `3a7570a9745d4d70ae366475b886bb69` | `96bd795e3477438fa89ce1534825b883e2ca3e7699fce03982d7761cb4f508eb` (recorded; file missing) | `161ac4f143387a1ceada98f5216d44b4a3ace23c514b6ed3310f1662f5cbfb26` |
| 9 | `20261121-014919-0e8601c6` | `732c209bd1414b3eac93531b4c3c516d` | `3d5a825aea078dbe6d3c3c6cb891a99b16450854ef127605b0819f55edf115c2` (matched) | `873f805a450cf3131b4890f4a2068c1f90e532038e4325da936c057d1011a434` |
| 10 | `20261126-184001-edd76d06` | `394c4404f3534c7a9b6d38afbc0483c4` | `d636c4eed483c7d46bb4d537cb89344bd120ff647d3c1fb94c22c3ff67a556d2` (matched) | `15a7042f5bfc59782fc7f271f705305668517f9dcd4c17c7cea9db038e99fe9a` |

Playtest 5 also has `approval.json` with matching archive manifest SHA-256 `97df379ac2b0ab03aa0f1233992429c571405a22c8f48153a271131f7bf8b3c3` and approval UTC 2026-11-14T12:55:16.943953+00:00. Its approval record is not a separate-PC benchmark.

## Acceptance layers

| Checkpoint | Source | Packaged | Manual desktop | Separate PC/internet |
|---|---|---|---|---|
| Numbered v0.5.4.1 | Mapping missing | Mapping missing | Unknown for this hash | Unknown |
| Playtests 1–3 | Historical source records, exact run/input above | Matching historical package record; binary unavailable | No exact matching manual record established | No verified result located |
| Playtests 4, 6, 7, 9, 10 | Historical source records, exact run/input above | Matching package records and present binary | Pending manual acceptance in manifests; automatic retail probes are not human approval | No verified result located |
| Playtest 5 | Historical source record | Matching package evidence, EXE/ZIP and approval tag | Local approval recorded; exact desktop checklist not established in this audit | No verified result located |
| Playtest 8 | Historical source report; manifest file missing | Partial only | Bounded desktop/start/reopen/save-isolation recorded | No verified result located |
| Current terrain + validation repair | See [continuity evidence](CONTINUITY_EVIDENCE.md) | Not exported | Prior terrain review on source only; no current EXE | Not tested |
| Approved texture policy `17d8096` | Exact source import, 8/8 targeted fixtures, [evidence](TEXTURE_IMPORT_REVIEW.md) | Not exported | Actual rendered game fixture; graphical-editor reopen failure retained separately | Not tested |

Release remains gated by the [validation workflow](VALIDATION_WORKFLOW.md), [versioned playtest pipeline](PLAYTEST_RELEASE_PIPELINE.md) and explicit local approval; migration remains separately gated by [AC-06](ARCHITECTURE.md#ac-06-deployment-boundary). Before promotion, verify the exact candidate source, artifact, native lock, input evidence, manual desktop and separate-PC acceptance applicable to the release. Do not substitute a passing planner preview or old archive for those results.
