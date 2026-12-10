# Individual monster rewards and first enemy expansion

## Current rewards

Nineteen ordinary Wilds species, one naturally hatched offspring and four expedition bosses each supply a distinct trophy. A successful roll produces a personal ground item at the kill site for the eligible traveler. Picking it up places it in carried inventory. Travelers can deliberately drop items to share them, protect eligible cargo in their safe pouch or extract with it. Leaving a floor retires its loose drops. The Inventory shows each trophy’s source and altar use. [Current species, trophies and recipes](GRAFTING.md#trophy-adaptations)

| Defeated source | Personal material roll | Other rewards per eligible traveler |
|---|---|---|
| Ordinary scout | 4% base, with depth and adaptation bonuses | 1 Essence spark, 1 class XP tenth and species familiarity |
| Ordinary leader | Same base, plus a guardian bonus on the guardian floor | 2 sparks, 3 XP tenths and species familiarity |
| Stalkling hatched by a natural Sporemidden | Ordinary material chance for a Stalkling Sprout | Item only |
| Expedition boss | 60% for its matching boss trophy | 12 sparks, 24 XP tenths, species familiarity and one Ancient Mystery Seed |

The ordinary roll adds 0.05 percentage points per floor after the first, up to 1.5 points from depth, 1.5 points for an adapted enemy and 8 points for a guardian-floor leader. The total is capped at 15%. The host matches the dead creature's loot tags to the item catalog. Four sparks make one spendable Essence and ten XP tenths make one class XP. Clearing a floor also credits two expedition Essence. [Reward balance](../assets/content/balance.json) · [Chance calculation](../combat_director.gd) · [Boss definitions](../assets/enemies/catalog.json) · [Expedition wallet](../expedition_wallet.gd)

Each living, profile-ready Wilds party member at defeat gets their own roll regardless of who landed the final blow. The host freezes awards against the floor epoch and spawn identity. A duplicate notification, a save retry or the second death of a reanimated body cannot roll that kill again. Personal drop custody follows the traveler’s identity across peer rebinding. [Reward receipts](../monster_rewards.gd) · [Host settlement](../game.gd)

### Stalkling and saved stock

A Stalkling with a valid birth record from a natural Sporemidden can drop its sprout, even if the parent died first. This is an item-only receipt. It leaves Essence, XP, species familiarity and ordinary defeat credit unchanged. Boss-created copies, offspring of summoned parents, unmarked brood and other summoned bodies remain ineligible for trophy rewards. The Stalkling stays an encounter-only combat identity at index 24. [Hatch and drop eligibility](../enemy_sporemidden.gd) · [Encounter-only catalog](../assets/enemies/summoned.json)

Existing inventory, stash and pouch quantities keep their published item IDs and component order. In particular, **Shepherd Knot stock now reads Stalkling Sprout** and buys Sprout Lunge or an ordinary reinforcement. It retains item `monster_10` and component key `monster:root_shepherd` at part index 41. Historical Root Shepherd familiarity stays in its original species slot. Root Shepherd is retired from ordinary selection. Current drops and display names use the trophy’s explicit source species, independent of its saved item number. [Part definitions](../weapon_parts.gd) · [Published component order](../assets/content/part_order.json) · [Current altar](GRAFTING.md#current-altar)

## Historical first enemy expansion

The following milestone records the original thirteen-species roster, tuning and installed-component system. Current play uses the reward and altar rules above.

The roster now contains 13 species. New entries are appended to preserve saved enemy IDs, component IDs and personal familiarity:

- Root Shepherd (floor 3+, Grove/Hollow): a bowed antlered plant with a crook. Requires two combat escorts. Its telegraphed command focuses nearby allies on a live player for a short coordinated advance. Drop: Shepherd Knot, adding a target and recovery pressure when grafted.
- Hollowback Grazer (floor 4+, Grove/Mire): a four-legged infested grazer with layered fungal shelves. Nearby allies receive one point of damage reduction, with a minimum of one damage. It does not protect itself; killing it removes the aura immediately. Drop: Hollow Carapace, adding maximum health and knockback.
- Lantern Lure (floor 5+, Mire/Hollow): a bent stem suspending a warm glowing bladder in a root cage. Its marked circle resolves into damage, slow and a short terrain-constrained pull toward the creature. Dodging the circle avoids all three. Drop: Lure Bladder, adding pull and recovery pressure.

Editable Blender sources are assets/source/enemies/*.blend. Regenerate individual species through tools/make_enemies.py -- SPECIES_ID. All use the same growth and adaptation sockets, death animation and encounter templates.

Each natural enemy death prepares exactly one reward event. Every active, living party member receives equal automatic essence sparks and class XP tenths, and an independent part roll based on the actual dead species and mutation tags. Supports receive full party credit; the final blow is not contested. Summoned brood award none of these rewards. Duplicate death events cannot award twice.

Initial tuning: ordinary enemies give 0.25 essence and 0.1 class XP; encounter leaders give 0.5 essence and 0.3 XP. Four sparks become one spendable essence, and ten XP tenths become one existing class XP unit. Existing class levels and earned XP are preserved. Fractional XP persists and appears in the class tree. The existing two-essence floor-clear bonus remains; clearing a floor no longer grants extra class XP or a group monster-part roll. Seed bundles and caches remain separate from monster parts.

Ordinary part chance starts at 4%, with small depth/adaptation bonuses; a guardian bonus applies only to an actual leader at a guardian floor. The total cap is 15%. Tune values in assets/content/balance.json. Part selection uses the dead creature's species and mutation tags, never a randomly selected member of the defeated group.

Successful parts appear at the kill location as personal ground items and discovered map markers. Other players cannot see or pick them up. A player can pick up their part, then deliberately drop it using the inventory to share it. Parts are carried loot: extraction banks them, and normal loss/pouch rules apply. Unclaimed ground drops disappear when leaving the floor. Essence and XP require no pickup; run essence resets when the expedition ends, while class XP remains earned even on failure.

Rewards are batched briefly and committed through the existing cross-file transaction system. Rolls are prepared once before persistence, so a failed save retains the exact pending rewards without rerolling. XP, monster familiarity, personal drops and party wallets roll back together. Notifications publish after successful settlement. Protocol 6 requires matching builds.

Checks cover individual non-final kills, per-owner visibility and pickup authorization, equal party credit, duplicate suppression, summon exclusion, bounded rates, XP persistence, save rollback/retry, all three enemy behaviors, four-player delivery and reconnect, and exported runtime behavior.

Each of the three new grafts also has a weighted Rare checkpoint upgrade: Shepherd Dominion, Canopy Remnant and Luring Undertow. These enter the card pool only while the matching component is installed; purchased effects remain after replacing the graft.
