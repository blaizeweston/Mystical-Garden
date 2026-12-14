# Rendering performance and player visual preferences

## Reproducing the measurements

Use an imported editor/debug project and the Godot console executable. From the project directory run `python tools/render_benchmark.py --engine <executable> --cases probe,garden,combat,world --seconds 6`. The launcher creates a fresh marked profile and writes its location, engine log and JSON results. The driver refuses real storage and headless rendering. Select individual encounters with `--cases water,storm,spirit`, select `--size 1920x1080` or `2560x1440`, and use `--capture` for an explicit 8 Hz framebuffer readback, resize and JPEG write. `--cases isolate` measures CPU preparation and synchronized drawing separately. No driver cache is cleared.

All local results use the game camera, Godot 4.7.2 Compatibility/OpenGL, a GeForce RTX 5080 and Ryzen 7 9800X3D. The primary matrix uses 1100 × 720, VSync disabled. Each setup runs first at 120 FPS, repeats at 120, then runs uncapped. The process starts in the Developer Garden. “First” in the matrix means first use of that workload in that process. A separate launch is needed for a fresh process. Warm samples continue the same encounter. Each legal build uses three clustered targets, timed input requests and the existing practice lifecycle. Combat timing and target decisions can vary. The Grove, Mire and Hollow use depths 2, 10 and 16 and seeds 136, 137 and 129. The Grove is revisited in the same process.

Frame intervals include scheduling, simulation, interface, rendering and presentation waits. A frame above 50 ms is worth investigating even with a good p95. Each record includes sample size, median, p95, p99, p99.9 at 1,000+ frames, max and counts above 16.7/33.3/50/100 ms. Draws and primitives are the last periodic sample, effect counts are sampled peaks, and the engine's process monitor can still contain the preceding transition. Resource deltas are net counts. Neither a flat resource count nor a zero pipeline-counter delta proves that no allocations or driver work occurred. Timed scenario transitions include constructing the world and presenting it. The separately timed forced draw explicitly waits for the renderer.

## A. Diagnosis at VFX07B

The pre-optimization 1100 × 720 matrix exercised the starting Garden, developed Garden, 30 and 60 beds, ordinary strikes, Ember Wake, Avalanche ruptures, Monsoon, Conductor, combined Mirrorstep/Wraithcast, overlapping Void fields and a mixed build. The terrain trials used bridges where available, explored sight and real combat. The original layout hashes, observed effects and complete sample distributions accompany this report.

* At 30 beds the first six seconds after the fixture constructed the orchard had 11 frames above 50 ms, maximum 82.52 ms. The next capped pass had none and p99 was 8.70 ms. The initial developed Garden had one 72.24 ms frame. Bulk setup and steady Garden play must be reviewed separately. At 60 beds the warm uncapped p99 was 4.61 ms.
* Of the eight arena trials the first capped maxima ranged from 21.90 to 42.94 ms. The warm uncapped p99 ranged from 5.83 to 8.41 ms. This matrix did not reproduce a recurring active-combat frame above 50 ms. It does not explain the historical stalls.
* Generating a floor took 101–426 ms on the CPU. The first explicit Grove draw and sync took 24.49 ms and the repeat took 1.71 ms. A new floor view rebuilt identical family vegetation meshes in 5.78–7.77 ms. An immediate second lookup in that view reused the mesh. Re-entering the Grove rebuilt it in 6.93 ms. This identifies redundant CPU work on floor transitions.
* Previous measurements remain relevant. VFX03 had individual Garden frames around 31 ms. VFX05A had 46.92 ms with three burning targets. Monsoon reached 263.17 ms and fresh follow-ups roughly 33 ms. An uncaptured first-use Storm frame reached 310.41 ms and its repeat 10.24 ms. A Spirit recording frame reached 495.22 ms with framebuffer readback. Earlier forced first terrain draws reached 166.12 ms on VFX06B and 198.15 or 600.46 ms on VFX07, versus roughly 1.5–1.8 ms on repeats. The renderer, CPU, OS and capture contributions to these isolated frames remain unattributed. See [combat observations](COMBAT_READABILITY.md), [terrain draws](TERRAIN_GENERATION.md) and [Garden measurements](ARCHITECTURE.md).
* Isolating the 318 × 285 feature-distance texture took 41.21 ms for Grove, 75.91 ms for Mire and 15.74 ms for Hollow. Component measurements and texture byte digests allow a candidate to be checked for identical pixels independently of total floor time.
* A first Spirit release apparition took 4.26 ms to construct, 2.38 ms to seek through nine animation frames, and 154.05 ms in an explicitly synchronized full-scene draw. Nine repeats took 1.46–1.95 ms to construct and 1.39–2.05 ms to draw. An explicit repeat of all five numerical grip calibrations cost 0.33–0.51 ms per body. The sample supports reuse of immutable setup data, but does not attribute a historical 495 ms recording frame to skeleton setup or prove shader compilation. A separate warmed viewport sample reported 0.82 ms rendering CPU and 0.72 ms GPU. These timings cannot apportion the earlier full-scene wait.
* Two fresh, otherwise matched 1100 × 720 Spirit processes reached 54.77 ms without capture and 55.26 ms with capture on the first capped pass. Warm uncapped p99 increased from 6.68 to 11.61 ms with capture. The 1920 × 1080 Spirit pass and the higher-resolution standalone pass had warm uncapped p99 of 8.40 and 6.35 ms respectively. Windows constrained the requested 2560 × 1440 window to a measured 2560 × 1415. The 1080p workload followed Monsoon and Conductor, so its first Spirit sample has a different rendering history.
* [Original measurements](rendering-evidence/vfx07b.jsonl) contain one header per fresh process followed by the complete sample records. Timing in milliseconds. Threshold counts in ascending order.

## B. Measured optimization

Three changes target identified work. The terrain distance rasterizer allocates one feature's bounding rectangle and restricts each edge to the scanline band that can contribute; its original distance encoding and intersection math are preserved. The renderer retains the immutable mesh entries for three production botanical families across floors. Instance transforms, sight, climate, shader overrides and generated layouts remain floor-local. Traveller bodies reuse numerical grip calibration for the two imported skeletons. Each actor gets a deep copy of the mutable animation data and owns its own skeleton, player and effects. No prewarming, pooled actors or new effect limits were introduced.

| 1100 × 720 workload | First capped p99, old → new | Warm capped p99, old → new | Warm uncapped p99, old → new |
| --- | ---: | ---: | ---: |
| 30 beds following construction | 77.80 → 104.96 | 8.70 → 8.56 | 4.06 → 3.34 |
| 60 beds | 8.56 → 8.67 | 8.68 → 8.60 | 4.61 → 3.63 |
| Sustained Fire | 9.48 → 9.33 | 9.50 → 9.30 | 6.64 → 5.22 |
| Conductor | 9.57 → 9.37 | 9.49 → 9.37 | 5.97 → 4.85 |
| Combined Spirit | 10.89 → 9.22 | 10.13 → 8.95 | 5.83 → 4.94 |
| Advanced mixed build | 10.26 → 9.61 | 10.10 → 9.91 | 8.41 → 5.55 |
| Mire combat | 9.46 → 9.30 | 9.36 → 9.22 | 8.24 → 5.27 |

These are paired configurations, not isolated causal estimates. Whole-game distributions also vary with scheduling, driver cache history and combat outcomes. The stronger causal evidence comes from the individual operations. Grove/Mire/Hollow texture builds went from 41.21/75.91/15.74 to 36.02/66.06/13.85 ms with the same pixel digest in every case. Repeat Grove floor preparation went from 173.18 to 142.55 ms, and the already built Grove mesh lookup took 1 µs. Warm median Spirit body construction fell from 1.50 to 0.89 ms. Both full matrices released each previous floor's atmosphere and previous practice world. All uncapped sample windows ended with **zero net change in resource count** on the candidate. Whole-process texture counters and screen geometry are in the sample records. The first synchronized Spirit draw was 154.05 ms originally and 31.04 ms in the candidate process; those numbers include driver waits and have no established causal attribution.

Fresh 1100 × 720 Spirit first-use maxima fell from 54.77 to 44.20 ms without recording and from 55.26 to 40.76 ms with recording. Warm uncapped p99 was 5.37 ms without recording and 9.70 ms with it. These repeats leave the older extreme spikes open.

The extra `--cases garden --seconds 3 --stalls` trace reproduced 11 consecutive slow frames immediately after ten scripted frontier purchases. Each one spent 59–70 ms before renderer submission, then 1.10–1.29 ms in the draw signals. Zero tweens were running. The disposable game's journal recorded growth-scene acknowledgments 8–19 at elapsed times 31612, 31686, 31757, 31821, 31884, 31946, 32010, 32073, 32134, 32197, 32257 and 32322 ms. Their spacing tracks the frame intervals. With cinematics disabled the existing Garden view commits one pending acknowledgment at a time. This establishes a main-thread backlog in the bulk-construction fixture; the cost of storage versus other pre-draw work within each frame is unmeasured. Optimizing it would require attention to the acknowledgment/transaction owner. The subsequent warm Garden had no comparable burst. The primary candidate's longest frame was 126.26 ms following bulk construction.

The [candidate measurements](rendering-evidence/candidate.jsonl) were taken on the working candidate over checkpoint A. Focused weapon presentation, Spirit, terrain features, botanical art and terrain continuity fixtures passed, including comparison of calibrated actors with independent mutable playback state.

## C. Local graphics and comfort

Settings → Display offers the following live-scene values. Atmosphere and mist values multiply the art definition after any authorized developer override. High uses the original sun shadow mode and the authored shader values.

| Preset | Directional shadows | Airborne mote density | Mire mist |
| --- | --- | ---: | ---: |
| Low | Off | 0× (batch hidden) | 0.35× |
| Medium | Orthogonal shadow map | 0.55× | 0.70× |
| High | Original shadow splits | 1× | 1× |
| Ultra | Original shadow splits | 1.4× | 1.25× |
| Custom | User selection | 0–1.5× | 0–1.5× |

Comfort controls survive preset switches. Hit/rupture flashes scale from 0–100%. Contact fragments and spectral character opacity scale from 40–100%, with a 0.15 absolute floor on the spectral shader. Damage numbers and grouped routine captions can be switched off independently. Confirmed healing amounts, block cues, status owners, actual payoff shapes and authorized detailed captions stay available. Reduced Wilds motion stops airborne motes and scales foliage sway and water animation speed to 20%. Existing Garden motion controls remain separate.

The existing local settings file persists the selection. Values have no entries in Garden saves, character profiles, gameplay snapshots, developer exports or experimental presets. Workbench laboratory playback compares the underlying art with a fixed presentation seed. Live rendering uses the local quality level, shown in the Visuals panel. Live changes to ongoing spectral bodies are applied through their existing material owner.

For a rendered comparison run `python tools/render_benchmark.py --engine <executable> --cases quality --quality Custom`. Each level draws the same fixed charge warning in the Sable Mire and saves a full-size PNG. This is a geometry/readability test, with the warning held at a fixed time for comparison. All five had 558 vertices with the same geometry digest 3287918050 and floor digest 157210661. Use `--network` with `ce04_spirit_coop`, `ce03_water_coop`, `ce03_water_party`, `ce03_wood_coop`, `ce03_vital_coop`, `wild_flora_party` or `cr04c_mixed_party` to reproduce the ordinary multiplayer checks. They need an imported project, local loopback permission and the normal renderer. Each peer receives its own marked profile. Measurements from those windows include scene changes and World/Garden interface work.

### Existing issues and coverage limits

* The first preference-restart probe reopened the unusually long Windows disposable path. It read the correct setting but reproduced the 14 known GL shader-cache initialization errors. The short-profile probe runs both processes against a newly marked OS-temporary profile. No machine or driver cache is removed.
* The focused planner still reports the two original saved Garden layout mismatches, scopes 3 and 15. Their historical expectations are preserved. Cooperative Developer Testing Arena remains deferred at its session-ownership boundary. The reliable workflow here uses ordinary multiplayer fixtures.
* The ordinary guest expedition-summary and checkpoint card-offer timeouts remain open. No network or settlement change is part of these checkpoints. The earlier Monsoon, Storm, recording and synchronous terrain draw outliers still lack a definitive cause. Separate-PC, internet, lower-end and non-OpenGL rendering require further testing.


### Visual comparison and functional verification

The charge outline, chevrons, target end, three enemy silhouettes, fog boundary and floor HUD are visible in both the [Low capture](rendering-evidence/mire-low.png) and the [High capture](rendering-evidence/mire-high.png). Low removes cast shadows; the trees cast shadows across the path on High. The tree at the far end partially overlaps the charge outline at both levels. The charge vertices and generated layout stayed identical through all five preset switches. This single scene establishes a reference for human review in other terrain and against other attack shapes.

The fresh Low and High Spirit trials included viewport timer sampling. On the last uncapped draw, Low used 549 calls and High 737. The sampled median viewport GPU times were 0.35 and 0.50 ms. Warm uncapped **whole-frame** p99 was 6.80 and 5.04 ms respectively. Low had a 94.93 ms first-pass frame versus 48.63 ms on High. Fewer draws did not translate to a consistent frame-time ranking on this machine. Low, High and Custom each survived a separate-process settings reload on a short marked Windows profile. [Quality measurements](rendering-evidence/quality.jsonl)

Focused checks passed for local settings validation, authorized developer tuning/preset isolation, projectile termination, confirmed damage and rollback, visible healing and block cues, ER01 applied outcomes, Archive aggregation and deduplication, cultivation, flora generation, terrain continuity, weapon presentation and independent Spirit actors. Ordinary headless terrain synchronization, mixed four-player combat, overflow refusal and the two-player expedition result/rejoin also passed.

A longer High trial exercised combined Spirit and mixed-affinity builds for three 30-second passes each. Its 29,669 frames contained zero above 50 ms. Spirit uncapped p50/p95/p99/p99.9/max were 3.68/4.32/4.96/9.67/29.70 ms. Mixed were 4.01/4.84/5.50/7.03/31.92 ms. Both had zero net resource growth on both warm passes. Re-entering Grove, Mire and Hollow reused the botanical meshes in 1–2 microseconds. First/repeated floor preparation took 148.81/144.96, 380.99/384.16 and 84.31/81.74 ms respectively. The Mire still has substantial transition work despite removing redundant mesh construction.

### Ordinary multiplayer on one computer

Each ordinary ENet client had its own marked save root and an 800 × 520 window capped at 60 FPS. The host used High and guests used Low, Medium and Ultra. The graphical test driver uses the fixtures' keyboard attacks and facing, and ignores the single shared desktop pointer. The actual action requests, combat admission, hit detection, snapshot transport, local rendering and settlement paths ran normally. The fifth connection tested overflow refusal.

* Two rendered participants completed Spirit, Wood, Vital and Water encounters. Clients rendered returning waves and healing, protection, and Spirit manifestations. The four-player mixed encounter completed native Storm, Spirit and Void combat, a shared Frost rupture, a full enemy snapshot and fifth-player refusal. Four-player Water also completed independent tides, card selection, floor changes and cleanup. A separate four-player flora run exercised fog, harvestable specimens, Returning Roots, construction, rejoin and resources secured with different local graphics settings.
* In the successful mixed run, p99 for frames ending with active effects was 28.55 ms on the host and 18.04–18.17 ms on guests. Individual such frames reached 301.90 ms on the host and 221.71–260.38 ms on guests. In the successful Water party, those p99s were 95.94 ms and 44.18–51.59 ms. A frame can contain synchronous fixture or lifecycle work while a previous visual still exists. This measurement cannot assign the entire interval to the GPU or to that effect.
* Across all phases the mixed host reached 891.90 ms. A four-player flora host recorded a 4.14 s interval in a fixture that performs bulk construction, save transactions, scene transitions and rejoin on the same computer. These figures are important for interpreting the fixture and carry no separate-machine latency claim.
* Early graphical attempts were sensitive to all four windows receiving the same physical pointer. One guest also missed the existing requirement for a current snapshot within 500 ms. The previously reported checkpoint-card offer failure recurred on an earlier Spirit pair and on a headless Water party. All original failures and retries remain in the [ordinary multiplayer evidence](rendering-evidence/multiplayer.jsonl). The final driver uses the ordinary keyboard-input fixtures without changing their assertions or deadlines.

A follow-up recorded the five worst frame intervals per process. In the four-player flora run the 4.41 s host interval ended with four participants and zero combat effects or warning shapes. In the mixed party, two host intervals of 928 and 739 ms ended with zero effects. A separate 440 ms host frame ended with seven active hurt/pulse effects and six warnings. These observations separate periods with and without active effects; they do not identify the cause of the 440 ms frame. On a Water repeat, the guest checkpoint card-offer timeout also exposed a fixture teardown error when two waiting guests inspected a freed world. The test now detects a closed world while retaining the original gate condition and timeout. The ordinary card service and its timeout remain under investigation separately.

The Water timeout reproduced again after the test teardown correction. The guests reported the missing card offer and gate completion normally, with no freed-object engine errors. Preserve both this failure and the earlier successful four-player Water run. A successful retry alone would not establish a fix for the card-offer timeout.

### Storm sight boundary

The endpoint at 8.5 m was visited before returning to the observer position. A chain from 6.3 to 8.5 m then crossed the 6.8 m sight boundary. Compare [Low before](rendering-evidence/storm-sight-low-before.png) and [Low corrected](rendering-evidence/storm-sight-low-corrected.png), or [High before](rendering-evidence/storm-sight-high-before.png) and [High corrected](rendering-evidence/storm-sight-high-corrected.png). The visible end of the clipped filament has no contact sparks.

Run the existing render benchmark with `--cases storm_sight --quality High`. It captures effect-on and background frames at both quality levels on seed 137 in the Sable Mire. It checks visible, outbound, inbound, through-going, hidden and branching segments against their frozen backgrounds, including the pixels around hidden endpoints.

## Expedition floor transitions

On the pinned Godot 4.7.2 Compatibility renderer (Windows, RTX 5080, 1100 × 720), compare against commit `3ed2796` with the same imported assets. The standard component probe remains `python tools/render_benchmark.py --engine <executable> --cases probe,isolate --seconds 3`. It renders standalone floors. Use the following sequence to reproduce the separate player-route measurement.

1. Give each process a disposable save root. For a warm run, copy only the renderer's existing shader cache into a fresh short-path profile. Leave the driver cache alone.
2. Load the real title scene, create a traveler, interact with the Heart and acknowledge its reveal. Learn the first starting-class node, approach the gate and open preparation. Let the Garden and gate render before starting the clock.
3. Set `world.map_rng.seed = 57219` and `world.rng.seed = 21957`. Depart through `garden_action(1, "depart")`. For the seven advances, stop autonomous physics, clear the existing encounter for measurement, move the actor to the onward gate, and use the ordinary gate action. At an upgrade checkpoint choose Skip. Guarded sessions require a separate confirmation to advance. Floors 1–8 must have seeds 336487275, 1007819518, 571879339, 1806843700, 2122820493, 1065297721, 962568013 and 2063598103.
4. Record elapsed time from the action to its return, through the first `world._process(0.016)`, then through `RenderingServer.force_draw(false)` and `force_sync()`. Let three rendered frames settle before taking screenshots on floors 1, 6 and 8. The synchronized interval includes driver waiting. This scripted wall time excludes fighting, player reactions and human input latency.

For the three-way test below, all variants ran in the same project directory with the same imported resources and both Windows native extensions. The driver first required the native enemy simulation to load. Across all eight floors it compared the leader/scout display codes, leader position, epoch, cumulative spawn tokens and combat/map RNG states. Omitting the ignored local `mob_sim/bin/mob_nav.dll` can select legacy enemy presentation and invalidates a performance comparison.

| Warm profile, milliseconds | Committed baseline | Retain on demand | Retain and request marked models during terrain build |
| --- | ---: | ---: | ---: |
| First gate action | 455 | 242 | 241 |
| First scene and HUD update | 945 | 956 | 368 |
| First forced draw and sync | 488 | 41 | 38 |
| Floors 2–8 gate action, median | 249 | 187 | 188 |
| Floors 2–8 scene and HUD update, median | 615 | 150 | 169 |
| Floors 2–8 action through draw, min / median / max | 333 / 872 / 1427 | 279 / 521 / 775 | 284 / 387 / 626 |

With new per-process shader profiles, the baseline's floors 2–8 took 344 / 921 / 1410 ms and the final variant took 283 / 389 / 693 ms (min / median / max). The first synchronized draw alone took 2992 ms and 86 ms in this pair. Another fresh-profile run on the final renderer took 2947 ms for that draw. The driver cache persisted between processes. Existing first-draw stalls therefore remain possible even when floor CPU work improves. A separate fresh-render inspection measured 780 ms drawing the floor with its terrain groups hidden, 256 ms exposing the terrain material and 584 ms exposing foliage. These are synchronized intervals including driver waits.

A separate isolated, headless eight-floor trace used the guarded title handoff, actual save leases, checkpoint commits and native enemies. Floors 2–8 from action to first scene projection took 462 / 1187 / 1830 ms on the baseline and 406 / 505 / 744 ms on the final variant. On the final variant the outer transaction's preflight took 86–92 ms, gameplay state capture 0.6–0.7 ms, serializer staging 2.3–2.5 ms and finalization through lease release 104–110 ms. Field configuration within the action took 82–308 ms, roster placement 2–27 ms and the subsequent scene and HUD projection 116–267 ms. The graphical source-editor route uses local prototype saves; those timings measure a different writer. The headless trace has no rendered-frame sample.

The floor that drops the last instance of a botanical species used to release its imported body. Returning to the same species required another file read and mesh load. Six approved presentation owners now retain their PackedScene. The stage requests only the bodies marked in the incoming floor snapshot and overlaps outstanding reads with terrain construction. Each actor still owns its own nodes, animation and mutable materials.

The measured cost of rebuilding the temporary idle field was 95 ms on the baseline and under 0.01 ms on the final variant. On admission the temporary seed-zero roster keeps its epoch and spawn identities while querying the existing matching idle field. The first real floor receives independent geometry and pathing. An injected failed guarded departure restores the old field, roster, epoch and map RNG while permanently retiring attempted spawn IDs. On ten interleaved same-process comparisons, a whole-segment cover check removed a median 5, 14 and 6 ms of CPU field configuration on floors 2, 6 and 8. Feet still test every sample for shorelines, bridges and concave edges. Floor population also reuses the shore distances it already calculated.

Across thirteen maps, including Grove 136, Mire 137 and Hollow 129, layout and feature-atlas byte digests, entry, exit, spawn count and 2,025 paired occupancy and clear-line samples per map matched. Settled full-resolution captures on floors 1, 6 and 8 showed the same terrain and sight boundaries. The two-process terrain generation fixture separately checks reproduced geometry over real floor changes.
