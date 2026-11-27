# Wilds combat readability and hit geometry

Attack phases now advance locally between 20 Hz movement snapshots instead of holding a pose until the next packet. Anticipation, contact and recovery have a smoother envelope; upper-body attacks blend over locomotion. Ability casts receive their own short pose, and ordinary strikes can take priority without changing attack speed or skill cooldowns.

Six reusable visual families distinguish guarding, restoration, control roots, movement, directed casts and area bursts. Events carry the resolved ability name. Legacy generic rings are suppressed for these event-driven casts. Hostile lanes use stronger contrast and a closing progress arc where the existing wind-up deadline is available. Projectiles stay bright during flight; non-piercing cursor shots explicitly end their visual on contact. Piercing/chain target counts retain their existing rules.

Confirmed contacts emit actual applied HP loss, with capped overkill and mitigation already accounted for. Outgoing damage uses warm ivory, incoming damage uses coral and a minus sign, and blocked hits have a separate gold BLOCK label. Short whole-model flashes accompany contact. Text has an outline and an elevated camera-facing position; fog-distance checks prevent revealing unseen contacts. There is no global hit-stop, camera shake or simulation slowdown.

All 24 enemy entries now have a reusable `hitbox` object with `shape: body_circle`, `radius` and `projectile_padding`. These are 2.5D body footprints, not triangle-accurate collisions on decorative tendrils or antlers. The shared enemy_hurtbox service applies the same leader/boss, juvenile and growth scale as the renderer. Melee contact selection and both projectile paths use it. Melee sectors, thrust lanes and area patterns intersect the whole footprint, including a visible flank beyond the center-angle cutoff. Each profile is checked against the actual EnemyCore mesh bounds; the Matriarch required a substantially larger footprint than its old 1.1 radius. Swept segment tests return the first body-edge contact and check terrain both before contact and between the edge and body center; a fast projectile cannot tunnel through a body or hit through cover. New species can copy this object, with a conservative fallback for older definitions.

Damage feedback is part of the existing reliable combat-event stream and the snapshot fallback. IDs deduplicate both delivery paths. Transactional events publish only after commit; failed saves restore damage and its pending events together. Detailed diagnostic tracing records presentation-event IDs, endpoints, target identity and applied amounts; normal logs avoid this per-hit traffic.

Cosmetic work is bounded: 80 effects, 40 text labels, short-lived flashes with original material overlays restored, a capped seen-event history, and cleanup on floor changes. Sound is stopped and released on scene transitions. Attack, damage, movement, save formats and the existing network RPC signatures remain authoritative and compatible; use the updated EXE on all co-op machines.

New tests cover every scaled species footprint, swept edge hits/misses, cover, frontmost contact, visual projectile termination, exact damage amounts, blocked hits, duplicate network delivery, fog, ability families, render-clock phase continuity, cleanup and save rollback. A real host/guest suite checks committed feedback and ability labels. `combat-readability-preview.png` is a posed rendering check rather than a gameplay capture.

## Contact prototypes and visual review

In Settings, open the Developer Garden and enter the Testing Arena. Open the Workbench with F4 or controller Start and select **Tuning → Visuals**. Choose melee contact, projectile contact or Brittle rupture. Use one reference target, a three-target cluster or a six-target ring. Play, pause or step the preview in increments of 1/60 s. Choose a parameter under **Tune** to keep its controls near the preview. Search and Modified only can display multiple matching controls. Switching between Production baseline and Experimental preserves the current time, orientation and cosmetic seed. Repeat reuses the fixture. An edit applies on the next replay. The equipped-skill option retains the existing class-cue replay in the scene. Presets and review exports use the ordinary Workbench controls.

The production Rootblade contact scatters six warm splinters off the struck surface and briefly highlights the body at 32% strength. Projectiles use a narrower fan. Three small glint fragments mark the onset. Brittle rupture ejects nine faceted shards, three glint fragments and four pale dust flecks from the victim. The three-stack owner determines the rupture. Each victim still receives its own damage number. Only the first nearby rupture label appears in a 200 ms window by default. The large opening or closing footprint of Rime Bloom remains visible independently of these shards.

| Control | Weapon impact default (range) | Brittle rupture default (range) |
|---|---|---|
| Splinters / shards | 6 (2–14) | 9 (3–18) |
| Size | 1× (0.45–2×) | 1× (0.45–1.8×) |
| Initial velocity | 3.8 m/s (1–7) | 3 m/s (0.8–6) |
| Lifetime | 0.19 s (0.08–0.40) | 0.34 s (0.14–0.50) |
| Flash strength | 0.32 (0–1), glint and body highlight | 0.70 (0–1.5), localized glint |
| Tint hue | 39° (0–360°) | 195° (0–360°) |
| Additional controls | Impact emission 0.65 (0–4×) | Show every nearby rupture label, off or on, live combat |

All geometry and facet motion were authored procedurally in this project. The two effects share the splinter primitive and shader. They use no external artwork, particle textures or dynamic lights. Each burst uses one draw surface. The production impact submits 54 triangles and the rupture submits 96. The color picker sets hue directly and preserves the material's saturation and value.

For live review, load **Sustained damage**, select the Rootblade or Vine Bow through Build, close the Workbench and strike the target. Equip Frostbell in Core, spawn three stationary targets in a cluster and cast Rime Bloom toward their center. Evaluate the target silhouettes, hostile warning edges and timing at normal zoom. The neutral preview provides a frame-matched comparison for one, three or six simultaneous effects. A rendered frame-time sample on a capped system measures the experienced cadence. It cannot establish GPU headroom.

### Rendered prototype measurements

Godot 4.7.2, GL Compatibility, RTX 5080, 1100 × 720, VSync on and 120 FPS limit. Each sample ran for 6.5 s after setup. The ordinary single-target attack measured 8.75 ms p95 and three targets with Ember Wake and basic attacks measured 8.83 ms p95. VFX01 recorded 8.77 and 8.84 ms respectively. The new runs included occasional 26–27 ms frames. Whole-process draw calls on the final sample frames were 1,022 and 1,050, compared with 750 and 790 in VFX01. These include the parked Garden, arena, other effects and interface. A separate same-scene check found the hidden lab viewport already disabled, with 1,046–1,053 total draw calls across disabled and detached conditions. That check does not explain the cross-run difference. These short, capped measurements cannot identify the cause of the occasional slow frame or separate GPU time from CPU time.

The following stress samples fed confirmed-event-shaped receipts directly to the ordinary renderer in the solo arena. Separate real attacks verified admission, damage and shared Frost outcomes. Peak triangle counts cover the prototype geometry only.

| Presentation workload | Median | p95 | p99 | Peak bursts / triangles |
|---|---:|---:|---:|---:|
| One impact every 1.25 s | 8.57 ms | 8.76 ms | 9.03 ms | 1 / 54 |
| Three ruptures every 1.25 s | 8.00 ms | 8.72 ms | 8.91 ms | 3 / 288 |
| Six ruptures every 1.25 s | 8.01 ms | 8.81 ms | 9.05 ms | 6 / 576 |
| One impact every 90 ms | 8.21 ms | 8.76 ms | 9.04 ms | 3 / 162 |
| Six impacts and six ruptures every 120 ms | 8.26 ms | 8.72 ms | 8.87 ms | 30 / 2,376 |

The [gameplay comparison](vfx02-contact-gameplay.png) uses normal-camera frames from separate VFX01 and VFX02 fights. The [frame-matched Laboratory playback](vfx02-contact-playback.gif) shows the production prototypes beside a larger experimental treatment at the same presentation times. The experimental weapon contact uses 1.6× size, 5 m/s and a 32° hue. The experimental Frost rupture uses 1.55× size, 4.1 m/s and a 211° hue.

The three-target Rime Bloom capture shows one rupture caption and three damage numbers. The six-target ring shows one caption and six numbers. Each visual remains centered at its own victim. Rime Bloom's opening and closing labels can still overlap the numbers. The main artistic review questions are contact brightness on dark and pale targets, shard size at gameplay zoom, and legibility beside a hostile telegraph. Lower-end hardware and four-player rendering need separate measurements.

## Ordinary weapon motion and contact

The finished animation pose supplies two points on the distal edge of each supported prop. A short ribbon joins successive samples in world space. Anticipation starts up to 0.23 of a clip before release and sampling ends 0.19 after release. The prop owns its mesh and uses the shared `weapon_edge.gdshader`. Recovery fades the samples. A new weapon, interrupted strike, floor transition or large position correction clears them.

| Equipment | What the player sees |
|---|---|
| Rootblade and Harvest Scythe | The outer edge follows each reviewed forehand, backhand or crossing cut. |
| Briar Spear | The thrust leaves a fine line at the point. The alternating sweep shows the distal blade moving sideways. |
| Heartwood Maul | The overhead and lateral follow-through carry a broader edge and a short, heavier contact burst. |
| Graft Knives and Root Lash | Only the striking knife paints a shortened wake. The lash tracks its final moving link. |
| Vine Bow and Bark Arbalest | The arrow has a long shaft and fletching. The bolt has a shorter, heavier head. Both release at the reviewed socket. |
| Spore Staff, Thorn Wand, Seed Focus, Thorn Ring and Petal Fan | Each projectile keeps its own profile. The held seed and ring become flying models, the fan releases edged petals, and each receives a short directional wake. |
| Bloom Bell and Spore Censer | The existing rings and suspended bowl with its directional smoke communicate their radial and sweeping delivery. |

Travelling heads use the captured floor-local flight segment and elapsed time. The handoff uses the frozen weapon socket. Termination immediately hides the flying visual and remembers its ID against delayed duplicate releases. The existing confirmed-hit burst uses the projectile intersection recorded by the sweep. For a melee hit, which resolves against a body footprint, it uses the incoming face of that footprint before displacement. Damage text can continue to follow the displaced target. Ground contact outlines still use the resolved attack pattern.

An accepted dodge kicks six fading earth-colored flecks from the starting foot. Repeated nearby proc captions show their occurrence count. Numeric damage and active stack indicators remain individually visible. Short two-tone ticks lie inside the ordinary sweep, stomp, swipe, artillery and snare warnings. Existing authored boss warnings keep their own presentation.

### Reviewing and tuning ordinary attacks

From the Developer Garden enter the Testing Arena. Open **F4 → Tuning → Visuals → Reviewed weapon sequence**, choose the weapon and first attack or follow-up, and play, pause or step. Switch **Production baseline / Experimental** at the same elapsed time. The reference shot travels three metres in the private viewport. Use **Dodge foot scuff** for movement-only playback. For applied damage, load **Sustained damage** or **Spirit echoes**, spawn a single target or a cluster and attack in the arena. The live round and the private preview use the same weapon poses, edge shader and flight drawing.

| Workbench control | Production default | Range |
|---|---:|---:|
| Edge width | 1× | 0.3–1.6× |
| Edge persistence | 105 ms | 40–200 ms |
| Edge opacity | 0.68 | 0–1 |
| Flight wake opacity | 0.55 | 0–1 |
| Dodge foot scuff opacity | 0.65 | 0–1 |
| Show every repeated proc caption | Off | Off / On |

Knives use 66% of the selected persistence. Each active hand reuses one mesh, samples up to 120 times per second and retains up to 24 points (46 triangles). The wake, fletching, foot scuffs and warning ticks share their existing event surfaces. The edge shader and geometry are project-authored. Contact particle count, hue, speed and body-flash controls remain in **Weapon contact**. The ordinary client uses production values. An authorized solo developer session can save, reset and export differences through the existing presets.

### VFX04 rendered comparison

[Before and after at the gameplay camera](vfx04-weapon-comparison.jpg) · [Side-by-side motion study](vfx04-weapon-motion.webp). The recordings use separate live fights on VFX03 and VFX04, with the same camera, formation and weapon. The motion study crops the original frames and plays at half speed. The private Laboratory supplies fixed-phase comparisons when matching the frame exactly matters.

[Rootbound Pilgrim sweep at encounters 2, 10 and 16](vfx04-sweep-warnings.jpg). The inside-edge ticks distinguish the danger arc from the player's plain footprint on all three surfaces. Foreground foliage still obscures part of the encounter-10 arc. The short knife wake and dodge dust are deliberately quiet at ordinary zoom. Their prominence during dense fights remains an artistic review decision.

Each frame-time sample ran for 6.5 seconds in the solo Testing Arena at 1100 × 720 on an RTX 5080, Godot 4.7.2 GL Compatibility, with VSync off. The baseline used VFX03. A 120 FPS limit was applied for the capped column, then removed. Numbers are milliseconds per whole rendered frame.

| Workload | Capped p95, before → after | Uncapped p95, before → after | VFX04 uncapped median / worst | VFX04 peak simultaneous combat effects |
|---|---:|---:|---:|---:|
| Single-target Rootblade | 8.65 → 8.65 | 3.54 → 3.57 | 3.18 / 26.36 | 2 |
| Repeated Graft Knives | 8.66 → 8.66 | 3.78 → 3.83 | 3.40 / 26.28 | 2 |
| Three targets, Frost Core and ordinary strikes | 8.76 → 8.79 | 3.93 → 3.98 | 3.47 / 26.55 | 7 |

VFX02 reported 8.75 ms capped p95 for single-target combat and 8.83 ms for its overlapping-effects workload with VSync on. VFX03's Garden measurements describe a different scene. The peaks above count active combat receipts, excluding actor-owned edge strips and floating captions. The warmed camera recordings peaked at 13 edge samples for the Rootblade, spear and maul (24 triangles per strip) and nine for a knife (16 triangles). Weapon contact retains six splinters and three glints (54 triangles). The dodge uses six triangles. Short runs on this machine leave the 26 ms outliers, GPU headroom, lower-end devices and four-player rendering open for review.

## Reviewing the three affinity families

Enter the solo Developer Testing Arena from the Developer Garden. Open **F4 → Tuning → Visuals** to play Ember Wake, both Rime Bloom phases, Thorn Line, the circular Thorn patch, or each target status. **Brittle rupture** retains its separate contact preview. Choose one, three or six instances. Pause, step by 1/60 second, or switch between baseline and experimental settings at the same time and seed. Save the preferred differences in **Presets** and use the existing review export.

For actual combat, load **Sustained damage** and place Ember Fern, Frostbell or Thorn Bloom in the Core and Form slots. Try an Ember Wake lengthwise along a row of targets, a Frost cast centered on a cluster, or a Rootblade hit alongside an existing Thorn Line. In the **Build** and **Upgrades** tabs, a Vanguard Warden with Thorn Core, Frost Form, Fire Catalyst and Shatterwave can combine a bramble field, Brittle weapon hits and Burning from Root Quake. A Frost Core with Shatterwave makes the difference between target fracture and area damage easier to see.

| Family | Workbench controls | Ordinary combat cue |
|---|---|---|
| Fire | Flame height and flicker, ember lift speed, smoke opacity | Rooted fire persists over the admitted lane. The smaller body flame and stack count follow Burning. |
| Frost | Petal height, frost mist opacity, existing fragment count, size, speed, lifetime, hue and flash | Two opening stacks, then an ordinary closing stack at 625 ms. Three shared stacks fracture on the affected target. |
| Thorn | Bramble girth and thorn height | The Core draws a transverse capsule. Form and Catalyst patches grow from their confirmed positions. Bleed persists on the body after leaving the patch. The Bleeding marker, sap particles, and Hemorrhagic Rupture use a readable red, distinct from green bramble growth. |
| All three | Target-marking opacity and the existing detailed captions setting | The compact status icons and counts remain available at zero decorative opacity. |

The Fire Form applies Burning on direct weapon contact. Its Catalyst uses supported offensive applications, actual blocks or a single-use response to incoming damage. Ordinary Burning ticks every 250 ms on the combat owner’s clock. Frost Form and mapped Catalyst contacts add Brittle, which expires after 3.6 seconds without refreshing. The remaining one or two crystals show this shared stack count. Thorn Form can create a 1.25 m patch for 4.6 seconds. Catalyst growth lasts four seconds with a 1.85 m ordinary or 2.4 m ward radius. Ordinary Bleed lasts 4.5 seconds after application and ticks every 900 ms. Art follows the confirmed status and field boundaries, including changes from legal upgrades.

### VFX05A rendered evidence

The [moving comparison](vfx05a-affinity-motion.webp) pairs independent VFX04 and VFX05A fights at the same camera and sampling interval. Each panel shows the whole viewport above an original-scale detail. The [stress recording](vfx05a-affinity-stress.webp) includes six confirmed ruptures in one cluster, three enemies burning along the same trail, overlapping families, Shatterwave and Flashover.

Measurements used the solo Testing Arena, an RTX 5080, Godot 4.7.2 GL Compatibility, 1100 × 720 and VSync disabled. Each sample covers 6.5 seconds of whole-frame time. The recordings use a separate run so image readback stays outside the timing samples.

| Core and Rootblade workload | Capped p95, VFX04 → VFX05A | Uncapped p95, VFX04 → VFX05A |
|---|---:|---:|
| Ember Wake | 8.83 → 8.81 ms | 4.01 → 3.97 ms |
| Rime Bloom | 8.74 → 8.80 ms | 4.12 → 3.87 ms |
| Thorn Line | 8.74 → 8.76 ms | 3.74 → 3.74 ms |

| VFX05A stress scene | 120 FPS median / p95 / worst (ms) | Uncapped median / p95 / worst (ms) | Sampled peak affinity batches / triangles |
|---|---:|---:|---:|
| Three burning targets in one trail | 8.52 / 8.95 / 46.92 | 3.62 / 4.21 / 10.40 | 4 / 566 |
| Six clustered ruptures | 8.32 / 8.87 / 14.64 | 3.63 / 4.29 / 8.85 | 19 / 836 |
| Three overlapping bramble fields | 8.07 / 8.80 / 9.41 | 3.43 / 3.95 / 8.87 | 4 / 2,170 |
| Three families on a Vanguard Warden | 8.07 / 8.74 / 10.31 | 3.46 / 4.01 / 9.74 | 4 / 542 |

The stress capture sampled visible affinity meshes every 100 ms. Counts include target marks and fracture fragments, and exclude ordinary captions and the footprint outlines. One Fire field shares a single batch for 25 flame masks, 19 ember masks, eight smoke masks and its charred roots. Overlapping translucent layers still incur overdraw. Three Thorn fields submitted the most triangles, while simultaneous ruptures required the most separate batches. These short samples do not isolate GPU cost. Lower-end graphics and rendered multiplayer performance remain unmeasured.

The reported stress samples used a fresh disposable save root and logged zero engine errors. Reopening an unusually long disposable path produced 14 OpenGL shader-cache initialization errors at startup. A blank project with no game scripts reproduced all 14 on its second launch in that path. The same blank project logged zero on both launches in a short disposable path. The engine initializes its cache directories in this routine. [Godot GL Compatibility cache initialization](https://github.com/godotengine/godot/blob/ed1daf0bf/drivers/gles3/shader_gles3.cpp)

The focused planner still reports both pre-existing Garden layout mismatches in `experiment_garden.gd`, identified as `saved_garden_layout_3` and `saved_garden_layout_15`. VFX05A ran the scoped affinity, status, developer-session, expedition accounting and ordinary multiplayer fixtures directly. Their results are independent of the Garden layout evidence.

At normal zoom, the flame reads along the length of the field and the radial Frost petals leave gaps through which enemies remain visible. The six-target case still crowds the overhead stack counts. Review the contrast of those counts and of the burgundy Bleed motes on dark enemies before increasing density or emission.

## Installed verification

Updated the highest desktop revision, `Mystical Garden v0.5.2.0.exe`. All 73 source suites have current passing evidence (28 executed and 45 reused in the final connected run, following the focused run). All 40 selected packaged suites passed, plus startup/catalog and real host/three-guest connection smoke. The installed file matches the verified package SHA-256: `590ba2d95469db81347c121a6846ca81ac2cafc925a49ad0a3e24efcc1326dd7`.

The previous EXE is preserved at `.godot/release/backup-20261110-002313-Mystical Garden v0.5.2.0.exe`. Source notes and original changed files are in `docs/change-backups/20261110-combat-readability`. Use the updated EXE on every co-op machine so all players receive the new visual feedback.

## Water, Wood and Vital visual review

In the Developer Garden, enter the Testing Arena and open **F4 → Visuals**. Choose Dewfall, either direction of Tidal Return, Drenched, Ironbark, Bark Armor, absorption, a splinter, Vital Bloom, Vitality or applied regeneration. Pause a playback and switch between baseline and experimental at the same frame. The formations, frame step, individual resets, named presets and review export work with all eleven entries.

| Family | Live tuning | What to look for in combat |
|---|---|---|
| Water | Water opacity 0.15–1.00 and crest height 0.5–1.6× | Dewfall folds a translucent sheet across the sweep. The return has a lower crest, softer tint and opposite direction. Drenched droplets follow published Saturation. Monsoon rings stay radial. |
| Wood | Grain contrast 0–1 and bark or splinter girth 0.6–1.4× | The plates sit beside the torso. A real absorption flicks chips off the armor while ordinary expiry retires it quietly. Splinterburst consumes the armor and sends fragments outward. Short wood fibres connect a confirmed secondary hit to its actual source. |
| Vital | Petal lift 0.55–1.5× and pollen visibility 0–1 | Rounded petals unfold near the ground. Small leaves identify recipients who still have Vitality. Applied regeneration shows a modest amount and a few rising motes. A maximum-HP grant alone produces neither. |

For an actual fight, load **Sustained damage**, equip Dewcap, Ironroot or Lantern Moss in Core, Form and Catalyst, then cast and strike. Use missing HP to see an applied restoration. Disable practice invincibility to see Bark absorb a real hit. A Vanguard Warden with Ironroot Core, Lantern Moss Form and Dewcap Catalyst can show all three families at once. Monsoon and Splinterburst can be added through the ordinary eligibility-aware editor.

[Before and after](vfx05b-comparison.jpg) · [Three Core abilities in motion](vfx05b-affinity-motion.webp) · [Monsoon, armor expenditure and overlapping affinities through expiry](vfx05b-mixed-affinities.webp)

The before-and-after recording pairs independent solo fights with the same build, arena setup, camera and sampling interval. The full viewport and the original-scale detail show how much of the character remains visible. Wood occupies the sides, Vital sits near the feet and Water crosses the ground or follows a wet target. Dense fights can still overlap the compact status counts and damage numbers. Returning ring captions move behind detailed captions and repeated nearby outbound captions share a count. All healing and damage numbers retain their own receipts.

### Render measurements

Godot 4.7.2, GL Compatibility, RTX 5080, 1100 × 720, VSync off. Each row uses 6.5 seconds per cap. The camera recordings were taken outside the timing windows. In the ordinary Water, Wood and Vital trials, capped p95 changed from 8.86, 8.74 and 8.66 ms on VFX05A to 8.90, 8.71 and 8.67 ms. The corresponding uncapped p95 values changed from 3.85, 3.82 and 3.70 ms to 4.05, 3.74 and 3.71 ms. Independent fights vary in contact count and timing.

| Stress workload | 120 FPS median / p95 / worst (ms) | Uncapped median / p95 / worst (ms) | Peak new art batches / triangles |
|---|---:|---:|---:|
| Six concurrent Water wave or ring phases, final captions | 8.33 / 9.01 / 33.59 | 3.75 / 4.48 / 8.37 | 11 / 800 |
| Protection, absorption, splinters and Splinterburst | 8.38 / 8.71 / 10.18 | 3.53 / 4.04 / 10.05 | 3 / 56 |
| Bark, Vital regeneration and Water restoration | 8.13 / 8.85 / 9.85 | 3.60 / 4.17 / 9.27 | 10 / 600 |
| Ember Wake with Wood and Vital | 8.32 / 9.04 / 29.80 | 3.78 / 4.39 / 10.55 | 4 / 158 |
| Dewfall with Brittle and Bleed | 8.09 / 8.89 / 9.65 | 3.67 / 4.24 / 8.39 | 4 / 224 |

An earlier capped Monsoon run had a 263.17 ms frame. Two fresh-process follow-ups had first-run maxima of 32.96 and 33.59 ms and same-process warm maxima of 9.61 and 9.55 ms. The original spike remains unexplained. GPU and CPU costs were not separately profiled. Peaks were sampled every 45 ms and count only the new affinity batches. Each silhouette shares geometry and each active receipt owns one material and instance. Overlapping translucent water surfaces still blend on the same pixels. All five extended capture scenes finished with zero transient combat effects and zero remaining Water, Wood or Vital body marks.

### Verification and review limits

Focused checks covered baseline and upgraded abilities, real HP changes, split Water contributions, recipient-based mitigation, expenditure, expedition statistics and Archive settlement. The developer lifecycle check exercised the eleven previews, six-target playback, same-frame tuning, presets, isolation and cleanup. Ordinary two-player Wood and Vital fixtures verified that guests received their own body art. Two- and four-player Water fixtures rendered a source-owned tide's positive healing on the receiving guests. The check correlates new host and guest receipts by serial because a later enemy hit can change the recipient's HP before inspection. Multiplayer checks ran headlessly. The graphical measurements and recordings are solo.

The two previously recorded Garden layout mismatches and the long-path OpenGL startup evidence remain documented above. Artistic review should focus on Bark contrast against brown terrain, the resting leaves at ordinary zoom, and legibility of overlapping amounts in a Monsoon.

## Storm, Spirit and Void visual review (VFX05C)

**Storm.** Chain Spark sends a narrow, irregular filament between each pair of resolved contact positions. Short secondary filaments rejoin that same segment. Conductor forks and its return use their own confirmed paths. A zero-length discharge gives a small contact spark. Form and Catalyst use finer filaments. The Storm damage receipt retains the number and a restrained body flash, so the electrical path stays visible through a cluster.

**Spirit.** Phantom Step draws soft threads between the actual departure and landing. Spiritstride wisps follow the moving traveller's feet. Ordinary dodge retains its short foot scuff. Mirrorstep has a pale upper silhouette and the equipped weapon. On release it plays the captured attack clip, with a short trail for suitable weapons. Wraithcast has weight around the feet, a dark lower silhouette and a broken anchor. Each stored manifestation disappears independently on consumption, expiry or invalidation. Fading Trace and supported shadow casts retain their own cues.

**Void.** Gravity Well has a broken perimeter at the resolved radius, inward-curving dust and a small dark center. A lingering Well continues to gather after the first collapse. The additional Singularity has a denser spiral and its own implosion. Rift Shear draws a brief crossing pinch at the actual affected target. Form grip is smaller. Catalyst repulsion moves outward. All curves use local geometry and soft shader edges, keeping silhouettes and the terrain visible through overlapping fields.

### Manual comparison

Open the Developer Garden from Settings, enter the Testing Arena and press **F4 → Visuals**. Choose Chain Spark, Phantom Step, either Spirit manifestation, Mirrorstep release, Gravity Well, its collapse, Singularity or Rift Shear. Pause and switch between **Production baseline** and **Experimental** at the same time, or advance one frame. Formation selects one, three or six instances. The existing Presets tab supports saving and exporting these six local controls.

| Control | Baseline | Allowed range |
|---|---:|---:|
| Storm filament width | 1× | 0.45–1.70× |
| Storm irregularity | 1× | 0.20–1.60× |
| Spirit silhouette opacity | 0.49 | 0.15–0.80 |
| Spirit wisp visibility | 0.72 | 0.15–1.00 |
| Void dust speed | 1× | 0.40–1.80× |
| Void dark-core opacity | 0.48 | 0.10–0.70 |

For actual combat, use **Sustained damage** with Storm Reed, Ghost Fern or Void Willow. The **Spirit echoes** scenario provides a legal dual-transformation build. Dash, use a basic attack, then cast a supported class ability to see the separate releases. A Void Willow Core with Rift Shear and Singularity allows a lingering field and an additional field to overlap. A Storm Reed Core with Conductor and six clustered targets shows branching and returns.

The recordings pair independent fights at the normal game camera. The comparison recording includes both the viewport and a detail crop. The timings and selected builds correspond across the two runs. Enemy decisions, attack rolls and damage numbers can differ. [Before and after](vfx05c-comparison.jpg) · [Three families in motion](vfx05c-affinity-motion.webp) · [Ordinary dodge, single contact, fields and mixed encounters](vfx05c-encounters.webp)

### Render measurements

Godot 4.7.2, OpenGL Compatibility, RTX 5080, 1100 × 720, VSync off. Each workload ran for 6.5 seconds on a fresh practice round at 120 FPS, then on a second round at 120 FPS and a third uncapped. All four workloads used the seed-zero, depth-one practice floor and a Vanguard Warden with a Rootblade. Storm used six clustered targets and Conductor. Spirit used three targets and both transformations. Void used three targets, Rare Rift Shear and Singularity. The mixed run used six targets. Practice invincibility and ability cooldown bypass were enabled. Each trial exercised accepted attacks and casts. The trials share a process. “First” means the first encounter with that workload. The driver’s shader cache could already be warm. Readback, screenshot encoding and triangle sampling were disabled during timing.

| Workload | VFX05B warm p95, capped / uncapped (ms) | VFX05C first capped p95 / worst (ms) | VFX05C warm capped median / p95 / worst (ms) | VFX05C uncapped median / p95 / worst (ms) |
|---|---:|---:|---:|---:|
| Six-target Conductor | 8.83 / 4.41 | 8.82 / 29.24 | 8.13 / 8.78 / 10.03 | 3.60 / 4.23 / 7.84 |
| Coexisting echoes and shadows | 8.70 / 4.33 | 8.67 / 19.28 | 8.28 / 8.67 / 10.01 | 3.54 / 4.11 / 9.20 |
| Overlapping Wells and Singularity | 9.15 / 5.58 | 9.12 / 9.79 | 8.58 / 9.14 / 9.68 | 3.77 / 4.66 / 9.29 |
| Void Core with Storm Form and Spirit Catalyst | 9.10 / 4.51 | 9.08 / 9.70 | 8.62 / 9.09 / 9.65 | 3.69 / 4.42 / 9.03 |

An earlier uncaptured first-use Storm trial recorded **310.41 ms** at 570 ms into the round. The immediate repeat peaked at 10.24 ms. An earlier screenshot run saw 338.77 ms and included image readback. The final fresh-process Storm trial peaked at 29.24 ms and its repeat at 10.03 ms. The Compatibility pipeline counters reported zero changes during the final samples. This evidence leaves the first-use spike unattributed. The separate VFX05B Monsoon spike of **263.17 ms** remains unexplained.

An early Spirit prototype repeatedly initialized a practice battlefield to assemble each weapon. That version reached 113.58 ms in a warmed run. Attaching the prop directly to its temporary rig brought the equivalent final maximum to 10.01 ms. Each strip silhouette shares a mesh. Each visible manifestation owns its rig and private skin material. The shader shades translucent surfaces locally without copying the screen. CPU/GPU separation, lower-end hardware and rendered four-player performance remain unmeasured.

During separate gameplay captures, seven simultaneous Storm strips used 812 triangles. The Spirit sequence reached four manifestations and seven strip batches, with 968 strip triangles in addition to the traveller meshes. Overlapping Void effects reached nine batches and 3,252 strip triangles. Sampling can miss very brief peaks. After the last lingering field expired, the renderer reported zero live field hints and zero transient combat effects.

### Verification and artistic review

Focused solo fixtures checked accepted contacts, immunity and displacement, independent preparations, duplicate requests, real HP, weighted attribution, recipient mitigation, Archive rollback and settlement. The developer lifecycle fixture checked build replacement, display-only playback, formation changes, frame-matched comparisons, named presets, reset, export and ordinary-session isolation. Ordinary two- and four-player loopback fixtures exercised all three families, guest-side art and normal admission. Multiplayer verification used headless processes. One repeat of the two-player Spirit fixture (run `vfx05c17956529139401`) completed the manifestation and cooldown assertions, then timed out waiting for the guest's ordinary three-card checkpoint offer. Both the earlier run and the immediate retry (`vfx05c17956530072710`) completed the entire fixture. The checkpoint timeout remains unexplained.

At ordinary zoom the reduced Storm flash exposes the enemies under the branches. Simultaneous Spirit preparations can share one position. The darker anchor remains visible underneath the brighter traveller, although individual weapons become difficult to count. The Void rim remains thin around enemy sweeps and its darker center draws attention where several wells coincide. The movement recording includes actual hostile sweeps. In the Ranger sequence Mirrorstep releases two arrows. Bramble Snare leaves the separate Wraithcast shadows waiting for a supported cast or their own expiry. The relative brightness of Storm, co-located Spirit bodies and stacked Void centers are the main artistic review decisions. The two existing Garden layout validation mismatches and the long-path OpenGL startup issue remain recorded above.

## VFX06A · Native class releases

The fifteen focus practice scenarios pair each class’s real Q and R with three reusable targets. Open the Developer Garden, enter Testing Arena and choose a focus under Scenarios. In Visuals, Root Quake, Spore Nova, Hunter’s Salvo, Grave Sweep and Warding Chime support the same pause, step, comparison and preset controls as the affinity previews. Stroke opacity and thickness are local artistic settings. The widths of the Salvo lanes and the angular extent of Grave Sweep still come from the cast.

| Class | Focus and native release |
|---|---|
| Warden | Rootkeeper grows short roots at the caster, Vanguard raises counter thorns, and Bastion braces toward the captured facing. Ground seams run to Root Quake’s resolved radius at the actual center, including a reachable anchor. |
| Weaver | Cultivate Bloom opens petals at the selected ground point. Spore Nova unfolds shorter drifting leaf strokes around its own center. Interwoven Bind and Silk Shelter retain their weaving and shelter patterns. |
| Ranger | Hunter’s Salvo sends three feathered streaks down the accepted lane. Luring Snare and Bramble Snare turn their tips inward at the trap. Briar Retreat keeps its retreat path and trap marker. |
| Reaper | Blood Harvest cuts a circular sweep. Grave Sweep uses only the resolved cone. Siphon Cut closes a small sickle at the selected enemy. Actual healing remains on the separate healing receipt. Veil Passage keeps its movement line. |
| Oracle | Foretell draws descending marks, Guiding Bell draws inward beats, Living Sanctuary opens a low canopy, and Warding Chime sends outward pulses. Recipient wards remain owned by protection state. |

The shader draws nine tapered strips with 20 segments per strip from one cached mesh, regardless of card count. Focus releases use their existing release durations. Persistent fields, actual hit responses and reviewed character clips retain their own lifetimes. The before/after recordings show independent fights with corresponding builds. Their hits and enemy decisions can differ. [Five class encounters](vfx06-class.webp)

At 1100 × 720 on the RTX 5080, five 4.2-second class workloads had first-use capped p95 of 8.70–8.83 ms, warm capped p95 of 8.71–8.83 ms and warm uncapped p95 of 4.30–4.85 ms. The first Warden capture with image readback peaked at 393.75 ms. The subsequent no-readback Warden trial peaked at 30.90 ms on first use, then 10.69 ms capped. An isolated uncapped probe separated mesh/material creation from first draw and GPU synchronization. With the existing Gravity Well shader drawn first, its construction took 2.32 ms and the draw wait took 116.39 ms. First Root Quake then took 1.75 ms to construct and 11.40 ms to draw. Its repeat took 0.05 and 0.22 ms. Moving the first draw to an existing shader moved most of the stall with it. This identifies a renderer first-use component without establishing the cause of the full capture spike.

## VFX06B · Reading the build

The current card catalog contains 137 definitions with 12 single-ownership cards. Q/R identity comes from the five class kits and fifteen connected focuses. Changes to damage, cooldown, potency or stack limits use ordinary contact feedback. Greater resolved reach, time or area appears through its existing cast, projectile, field or status owner. Effects never scale their brightness with the number of cards.

| Build behavior | Visual evidence and trigger |
|---|---|
| Avalanche and Shatterwave | Each stack accepted from Avalanche sends a short drift of ice petals from the original rupture to that recipient. Shatterwave has a separate outward broken ice rim at its resolved radius. Nearby wave captions share a count. Normal single-target ruptures retain their original fracture. |
| Bloodletting and Harvest | Bloodletting draws burgundy bracts closing on the accepted enemy. Harvest sheds a short gold-green leaf cluster at the attacker only when an attack actually spends filled bonus HP. Switching the skill on, having unused capacity and taking damage have distinct outcomes. |
| Echoing Growth and Dew Shelter | Echoing Growth repeats the bloom’s petal motif at the field center on its actual secondary pulse. Its scenario uses finite targets because the trigger checks that the primary hit reduced HP. Dew Shelter retains the existing applied Ward indicator on each eligible recipient. |
| Wildfire, Monsoon, Splinterburst and Conductor | Existing mechanics already distinguish the spreading Fire source, additional outgoing/returning Water rings, Bark consumption before an actual burst, and confirmed electrical forks and returns. Their established art remains in use. |
| Mirrorstep and Wraithcast | Preparations at exactly the same location share a small type/count label. The stationary shadow has wider dissolve bands than the weapon echo. Their independent lifetimes, real release points, reviewed weapon clips and separate cancellations are preserved. |
| Singularity and Rift Shear | The dark interior is attenuated in proportion to the number of overlapping cores. Distinct field rims, inward orbits and confirmed shear and collapse cues remain visible. Overlap is recalculated when the active hint layout changes. |
| Grafts and adaptations | Honed Edge, Reinforced Frame, Quickened Ritual and Extended Reach use their published values. Silken Mycelium has a taut strand, Prismatic Gill a delayed mirrored streak, and Chorus Node a rippled strand for each accepted secondary recipient. Ordinary hits retain their original presentation. Funeral Petal retains its earned charge/spend feedback, Cinder Antler its actual timed field, and Grasping Rootlet its post-clear loot movement. |

The two new shader materials use the same project-authored 360-triangle strip mesh. Each release has a private material. No external assets were used. Build stroke opacity (0.25–1.0) and width (0.5–1.5×) operate locally. The Visuals tab adds eight payoff previews to the five class previews. Change any stroke setting under Experimental, pause, step or return to Production baseline at the same instant. Existing presets and exports carry the source fingerprint.

In Scenarios, select any focus or named Unique, or choose **Graft responses** for the three contact adaptations and Honed Edge. **Spirit echoes** exercises two eligible transformations. Dash, attack, then use Hunter’s Salvo while the shadows are still present. **Avalanche practice** combines Avalanche with Shatterwave. **Singularity practice** combines Singularity with Rift Shear. The normal build editor validates every acquisition. In the Spirit comparison, the earlier fight uses Bramble Snare and leaves the shadows prepared. The later fight uses Hunter’s Salvo to show their spell release after the weapon echoes fire. [Before and after in three advanced fights](vfx06-advanced.webp) · [Nine active encounters](vfx06-encounters.webp)

At the game camera, the mint healing amount and its dark outline now fade together. It draws above other captions during returning Water and Vital effects. In Nightbloom encounters the pale ridges separate Bark plates on brown ground and a rose highlight separates sap from the purple enemy. Against clustered enemies, the compact stack labels can still compete with numbers. Co-located Spirit labels describe the bodies even when a particular weapon is obscured. Diagnostic captions can be enabled under Visuals.

### Advanced-build frame times

Godot 4.7.2, OpenGL Compatibility, solo RTX 5080, 1100 × 720, VSync off. Each row is three 4.2-second rounds of actual practice combat. The first round is the first appearance of that setup in this process. Driver caches may be warm. The two following rounds use the same build and inputs. Rendering ran without screenshot readback or geometry counting. All times are milliseconds.

| Encounter | First 120 FPS p95 / worst | Warm 120 FPS p95 / worst | Warm uncapped p95 / worst |
|---|---:|---:|---:|
| Avalanche and Shatterwave | 9.05 / 41.38 | 8.95 / 10.91 | 5.60 / 35.64 |
| Mirrorstep and Wraithcast | 8.91 / 51.59 | 8.87 / 32.00 | 5.05 / 16.94 |
| Rift Shear and Singularity | 9.09 / 11.85 | 9.07 / 30.07 | 5.31 / 31.13 |
| Three contact adaptations | 8.79 / 30.71 | 8.82 / 9.81 | 5.12 / 10.12 |
| Harvest with Vital regeneration | 8.86 / 31.97 | 8.86 / 30.68 | 4.89 / 30.40 |

A separate recording session with image readback saw isolated frames of 248.68 ms for Frost, 495.22 ms for Spirit and 235.86 ms for Harvest. An isolated resource probe drew an existing Gravity Well first (2.23 ms setup, 121.31 ms synchronous draw), then the first Avalanche transfer (1.62 ms setup, 66.92 ms draw). Repeating the Avalanche transfer took 0.09 ms to set up and 0.32 ms to draw. Subsequent styles sharing that shader took roughly 0.04 ms to set up and 0.25–0.36 ms to draw. This measures time waiting for a draw and does not isolate shader compilation from other driver work. The longer capture spikes and occasional warm outliers remain unexplained. No low-end or multiplayer rendering measurements were taken.

The three recordings contain 145 class-comparison frames, 87 advanced-comparison frames and 395 encounter frames. The longer encounter recording includes actual restored health, paid expenditure, accepted transfers and field expiration. Frame-matched tuning comparisons are available in the laboratory independently of these gameplay recordings.

### Verification and outstanding reliability findings

Disposable solo checks passed for native class actions, combat presentation, Frost, Thorn, Vital, Spirit, Void, native grafts, expedition statistics and Archive departure settlement. The Developer Arena lifecycle check reconstructed the legal scenarios, removed upgrades, reset the round, compared the same playback frame, and saved, loaded and exported new visual settings. It also compared actual combat events and party statistics before and after the preview sequence. All rendering and frame-time measurements used solo practice.

Ordinary headless loopback passed for two-player Warden and Vital and four-player Weaver, Wood and native grafts. Two four-player Frost runs (vfx061795655757856 and vfx061795655997409) completed the Frost interactions and fifth-client refusal, then missed a guest’s three-card checkpoint offer. After the host timed out, other guest test processes reported a freed lambda capture while waiting. A two-player Water run (vfx061795656151828) confirmed guest healing from the returning tide and then timed out at the same offer. The four-player Frost check passed end to end on the third run (vfx061795656293456). Two runs on the unchanged VFX05C baseline also passed. VFX05C had previously recorded this symptom in a Spirit fixture. These results leave the cause and frequency of the intermittent offer failure open. No checkpoint input, offer, settlement or networking owner changed in VFX06.

The separate ordinary guest expedition-summary timeout, two saved Garden layout validation mismatches, long-path renderer startup issue, 263.17 ms Monsoon frame, 310.41 ms first-use Storm frame and earlier isolated Fire and Garden stalls remain open. The focused planner still names both original Garden scopes. Cooperative developer practice remains deferred.

### Spectral replay verification

Rewinding an animated spectral release rebuilds the pose rig and attached weapon from its captured appearance and loadout. The glyph and tuned skin survive the rewind. Forward playback continues sampling the same rig at 60 Hz. Seeking a Rootblade Mirrorstep release from 0.40 s to 0.02 s matched a fresh release across the weapon and all 65 sampled bones. Its three late trail samples cleared. A 24-loop headless repeat held the same engine resource count after warm-up. The laboratory fixture compares animation position, transforms and trail history across repeat, frame step, restart and experimental playback.
