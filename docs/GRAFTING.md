# Wilds monster grafting

## Current altar

Every Wilds floor starts with a 12.5% chance of a Grafting Altar, plus 5 percentage points for each consecutive floor without one. After 18 misses, the next floor guarantees an altar. The chance resets as soon as an altar appears, even if nobody uses it. The host records one roll for the whole party and keeps both the decision and the miss count when the expedition is saved.

Interact with an altar in range to inspect your own pack. A carried trophy reveals its matching adaptation, and an acquired adaptation stays visible for the expedition. Carrying an ordinary trophy also opens the four reinforcement choices. The offering shows the source, cost and carried quantity before purchase.

Each traveler can buy **one graft per altar** and may keep buying at later altars throughout the expedition. Each purchase consumes **one carried trophy**. For a reinforcement, choose which ordinary trophy to spend. A boss trophy buys only its matching adaptation. A unique adaptation can be acquired once per expedition. Reinforcements can be repeated while the displayed stat can still improve. Garden stock must first be packed, and protected pouch stock must be moved into the pack to spend.

The host validates the living traveler, current floor, altar range, material, remaining purchases and offer revision before debiting the trophy and recording the acquisition together. Opening the menu, inspecting a choice or receiving a refusal spends nothing. The receipts stay with the traveler through floor changes, a guarded expedition save and a co-op rejoin. Returning to the Garden ends that expedition's grafts. [Graft ledger](../expedition_grafts.gd) · [Combat effects](../native_grafts.gd) · [Trophy drops and saved stock](MONSTER_REWARDS.md)

### Reinforcements

| Reinforcement | Change per purchase | Effective limit |
|---|---|---|
| Honed Edge | +3 to the basic attack damage roll before defenses | +12 from grafting |
| Reinforced Frame | Up to +5 maximum HP, preserving current HP | +40 shared with other native capacity bonuses |
| Quickened Ritual | Up to 0.25 s shorter cooldowns on newly activated native class abilities | 0.9 s total reduction from grafting |
| Extended Reach | +0.20 m to basic attack reach, including projectiles | +0.60 m from grafting |

### Trophy adaptations

All twenty-four sources and their expedition recipes appear below. The first twenty trophies can also pay for reinforcements. The last four are boss trophies.

| Source | Carried trophy | Adaptation | What the traveler gains |
|---|---|---|---|
| Brambleknot | Brambleknot Hook | Bramble Hook | Basic hits pull the target up to 0.8 m closer, once per 3 s. Enemies in wind-up resist. |
| Nightbloom | Nightbloom Pollen | Afterbloom | Every second basic hit marks the survivor for a 5-damage spore burst after 0.4 s. Cover breaks the follow-up. |
| Mouldmass | Mouldmass Cyst | Clinging Mould | A basic hit within 2 m roots the survivor for 0.6 s, once per 4 s. |
| Pollenveil | Pollenveil Bellcap | Sheltering Pollen | Every third basic hit primes a 4 HP heal for the visible traveler missing the most health within 3 m, including yourself. |
| Wickerthorn | Wickerthorn Spine | Wicker Riposte | Basic hits deal 4 extra damage to an enemy winding up an attack. |
| Mantlefern | Mantlefern Sinew | Fern Ward | An eligible basic-attack kill grants one Ward for 2 s when you have none. |
| Blightbell | Blightbell Spore Sac | Blightbed | A basic hit plants a 1.5 m spore bed that pulses for 4 damage each second. It lasts 2.2 s and can grow once per 5 s. |
| Rootwrought Colossus | Rootwrought Heartwood | Timber Blow | A basic hit adds 0.9 m of knockback and 0.15 s of stagger, once per 3.5 s. Heavy or anchored foes resist displacement. |
| Huskwhorl | Huskwhorl Shell Splinter | Shellwhorl | Every third basic hit primes a 5-damage ring against other visible enemies within 2 m of you. |
| Sporemidden | Sporemidden Brood Heart | Broodburst | An eligible basic-attack kill scatters spores for 6 damage to up to two visible enemies within 2.8 m of the kill. |
| Stalkling | Stalkling Sprout | Sprout Lunge | Your basic hit deals 3 extra damage if the enemy is at full health on impact. |
| Coilpod | Coilpod Shell | Coil Snare | Three consecutive basic hits on one surviving enemy root it for 0.8 s. |
| Lanternmaw | Lanternmaw Lure | Lantern Draw | A basic hit from at least 3 m away pulls the enemy up to 1.8 m closer, once per 4 s. Enemies in wind-up resist. |
| Seamroot | Seamroot Tendril | Seam Lash | A basic hit lashes up to 3 m past its target for 6 damage to one enemy behind it, once per 2 s. Walls block the lash. |
| Thornweft | Thornweft Mycelium | Thornweft Link | A basic hit links to another visible enemy within 3 m for half the strike roll. |
| Gravegraft | Gravegraft Funeral Petal | Funeral Petal | An eligible basic-attack kill earns a Death Charge. A qualifying hit spends one for +10 damage. Shares a three-charge limit with Death’s Due. |
| Hookthief | Hookthief Rootlet | Grasping Rootlet | After clearing the floor, draw reachable loose loot within 3.5 m for pickup. Personal drops retain their owner. |
| Cinderbole | Cinderbole Emberwood | Emberwood Field | A basic hit grows a 1.8 m field for 2.6 s. It pulses for 10 damage each second, with 4 s between fields. |
| Wiltshade | Wiltshade Prism | Wiltshade Echo | Every third qualifying basic hit primes an echo for half the strike roll against another visible enemy within 3 m. |
| Chorusreed | Chorusreed Resonator | Chorus Node | Every fourth qualifying basic hit primes a 10-damage pulse against other visible enemies within 3.2 m of impact. |
| The Orchard That Walks | Orchard Heartwood | Orchard Stance | After standing still for 1 s, deal 5 extra damage on basic hits. Moving breaks the stance. |
| The Drowned Congregation | Congregation Pearl | Pearl Spring | An eligible basic-attack kill opens a 2.2 m pool for 2.5 s. Each pulse heals nearby travelers for 3–5 HP and clears movement slow. |
| The Hollow Matriarch | Matriarch Spindle | Spindle Bind | A basic hit roots one other visible enemy within 3 m of the target for 1.2 s, once per 4 s. |
| The Nameless Bloom | Nameless Stigma | Bloom Corona | A basic hit deals 8 damage after 0.35 s to all other visible enemies within 3.5 m of impact, once per 5 s. |

### Coil Snare and Fern Ward

Coil Snare uses a Coilpod Shell. Three consecutive basic hits against the same surviving enemy root it for 0.8 seconds. The streak belongs to the actual enemy spawn. Hits start a new streak after the four-second cooldown.

Fern Ward uses Mantlefern Sinew. An eligible basic-attack kill grants one Ward for two seconds when the traveler has no Ward. The grant starts a six-second cooldown. Summoned enemies do not grant a Ward. It uses the same protection owner as other Wards.

## Historical workbench

> **Historical milestone (superseded by CR05/modern cutover).** Current grafts are cumulative expedition acquisitions, with prices, caps, prerequisites and execution owned by `expedition_grafts.gd` and `native_grafts.gd`. See [modern gameplay cutover](ARCHITECTURE.md#modern-gameplay-cutover) and [graft ledger](ARCHITECTURE.md#ar01-graft-ledger). The fourth installed trophy slot, chance/replacement roll and old V/G action described below are retired. The existing monster-material IDs and historical compatibility records survive. Do not restore the old slot to satisfy an old fixture.

Press **E or G** beside a grafting altar to open the specialized fourth-slot workbench. Opening the menu consumes nothing. The left side shows the current weapon, its three plant slots, installed monster component and resolved attributes. The right side lists only carried monster trophies, their tags, the player's success chance and the resolved weapon after a successful graft.

Choose a component and press **Attempt graft** or **Attempt replacement**. Each attempt consumes exactly one selected carried monster part. Materials in Garden storage cannot be used remotely; pack them at the Wilds gate or find them during the expedition.

A successful graft installs the component. At a later altar, a successful replacement sacrifices the previous component and installs the new one. A failed replacement consumes the new component but preserves the installed one. The old component is never refunded to inventory. The same installed component cannot be installed again, and a newly installed graft cannot be replaced at that same encounter's altar. The three plant slots and already purchased expedition upgrades remain intact.

Altars now appear every **eight encounters**, down from every four: encounters 8, 16, 24 and so on. They remain available during combat and stay excluded from the Heart finale. Their discovered map icon and procedural placement continue to use the existing system. Grafting does not pause the Wilds. Moving away or returning to the Garden closes the menu.

The system reuses the weapon resolver and monster-part catalog, so adding a monster part automatically makes its carried component eligible for this menu and its preview. The host validates range, altar presence, component ownership, monster-only slot rules and replacement timing for every attempt.

Verification: focused tests cover altar frequency, E/G opening without spending, carried-only choices, chance and stat previews, exact item consumption, same-altar rejection, successful and failed later replacements, preserved slots/upgrades, out-of-range and invalid requests, and cleanup on Garden return. Shrine/map visibility, class weapons, checkpoint flow and full solo gameplay checks also passed. Initial, replacement and empty-inventory screens were rendered and reviewed.

The exported Windows build passed the focused grafting test, including replacement behavior and previews. The refreshed playable EXE launched successfully.
