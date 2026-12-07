# Player interface audit

## Player-facing surfaces

| Surface | Findings and changes |
|---|---|
| Title, Garden slots, character roster and recovery | Distinct task headings identify the three title pages. The Play page highlights the action appropriate to the selected Garden. Recovery actions can wrap and longer recovery notices can use multiple lines. Save, overwrite, deletion and recovery confirmations still provide their existing protections. |
| Character creation and customization | Name and class stay beside the live preview while appearance choices and body proportions scroll. Cancel and Create/Save stay below the form. Keyboard focus scrolls to the active customization field. Customize opens this screen for an existing traveler. |
| Settings and diagnostics | Gameplay, Display, Audio, Controls and Diagnostics use the same theme as the game menu. Settings applies a visible primary action and keeps the footer out of scrolling tab content. New profiles start fullscreen. Explicitly saved windowed choices are loaded on launch, and Display can switch mode. The Garden HUD setting also lives on Display. |
| Co-op setup and connection | Join by IP, Hosting Port and Share Your Garden use viewport-bounded dialogs with a scrolling body, visible feedback and a fixed action row. Escape dismisses the player dialogs from a focused text field. Connection progress, retry and party travel retain their own status and actions. |
| In-session menu and reference pages | Resume has first focus. Inventory, Field Guide and Wilds Bestiary share a row above session actions and settings. Each returns focus to its Game Menu button. The Bestiary shows names and descriptions from the active traveler’s Wilds encounters. Direct shortcuts open their pages independently. The Field Guide explains charged attacks and uses current bindings. |
| Inventory, weapon workbench, progression and collection views | The shared frame fits inventory, crafting and the Living Roots view. Seeds use deep purple and Heart research uses ember accents. Classes follows the inspected class palette from the Wilds Gate. Living Roots exposes those three gameplay tabs. Only the selected page’s controls are visible while it loads. The storage prompt uses the player’s inventory binding. |
| Garden interactions | The shared frame also covers bed, crop, station, seed selection and Altar views. Heart Offerings and Garden Knowledge now use the common dialog theme and focus-aware scrolling. Garden Development’s Inventory, Construct and Placed tabs and placement/refund prompts retain the existing preview, authority and confirmation flow. |
| Wilds checkpoints, grafting, bank and reports | The shared frame fits upgrade choices, affinity grafts, Returning Root, the live expedition summary and the final expedition report. Roots of Strength uses the original rarity borders on plum Growth Cards with a violet focus pulse. The Grafting Altar groups available improvements, shows resolved changes or a trigger and effect, and previews the trophy cost and balance. The Returning Root previews the one-unit transfer to Garden storage and the carried count after sending. The live Expedition Summary uses the active class’s Wilds Gate palette and equipped weapon silhouette. Its Combat, Active effects and Upgrades tabs keep stats, equipped affinity and graft effects, and acquired card details separate. Checkpoint keys use the configured bindings. The final Expedition Report opens on the party totals and shows each traveler’s breakdown on selection. A party extraction vote shows each response and returns the party only after unanimous consent. Abandonment retains its own confirmation and reward rules. |
| HUD, world cues and cinematic controls | The Garden Ledger shows carried seeds, available Knowledge and the Storage shortcut in the lower-right corner. Quiet Garden shows the shortcut alone. Both Garden layouts hide the health orb. The Wilds HUD keeps the existing floor trail and shows party class and HP together. The sealed-health line sits in the health orb. Attack and dodge stack to the left of the skill row with configured key hints and independent cooldown rings. A single woven row fits class and Core skills plus up to two distinct active Upgrade Card skills. The satchel sits at the lower right. The Corner Chart expands below encounter cues, fits discovered walkable routes in Explored, and centers the traveler in Nearby and compact views. The fallen-player Follow Strip shows the watched ally’s class, HP and revival guidance at the foot of the screen. Proximity cues show a compact name and configured action beside a reachable Garden or Wilds target. Confirmed pickups and harvests appear above the lower-right inventory HUD. Repeated gains of the same item combine and then fade. Save recovery notices remain visible while unresolved, and extraction keeps its dedicated vote controls. First Awakening opens with a brief title and a compact top-right Skip scene button that displays the configured shortcut. |

The Core, Form and Catalyst plant-part dropdowns use a shared 22-pixel icon slot for Empty and plant parts in both the closed picker and the popup. In rendered checks at 960×540 and 1366×768, the closed control stayed 42 logical pixels tall before and after selection. The focused build UI, gate crafting and loopback co-op suites passed.

## Wilds Gate redesign

The expedition class sets the palette. Warden uses Bark & brass, Ranger uses Fern green, Weaver uses Moonlit stone, Reaper uses Bramble dusk, and Oracle uses Sunlit ivory. The selected weapon and its silhouette sit at the center. Core, Form and Catalyst flank the weapon with a centered seed, paired leaves and spark. Each card opens its corresponding plant picker and effects preview. Equip reserves a part and Unequip releases it. Monster cargo and full build details use separate tabs.

The silhouette atlas uses orthographic alpha captures of the fifteen ordinary equipment models built by `weapon_visuals.gd`. It contains both Graft Talons and frames the resting Vine Bow with its string straight between the two limb tips. The UI maps each image to the existing weapon visual ID and tints the silhouette with the class palette. Rerender the corresponding atlas cell when approved weapon geometry changes.

The live Godot smoke selected all five classes and fifteen weapons through the Gate buttons and checked centered symbols and visible controls at 800×600, 960×540, 1366×768 and 1920×810. The local integration passed 22 focused Godot suites.

## Developer and preview interfaces

The inventory includes the Developer Garden and experimental terrain controls, Developer Testing Arena, scenario workbench and live tuning, Neural Arena and setup, combat balance preview, and terrain/art preview selectors. The common theme and viewport changes reach shared components. The audit kept the specialized authoring and training workflows as-is.

The fixed-resolution Garden, boss, botanical and network capture fixtures and the rendering benchmark use windowed settings in their disposable profiles.

## Scaling and navigation

The UI uses the authored 1100×720 canvas as its logical minimum. Aspect expansion uses extra space on wide or tall windows. The game centers each active player panel with a margin and applies proportionate scaling when its authored minimum exceeds the available room. Dense list and graph controls retain their own scroll areas. Fullscreen comes from the normal settings path so the display toggle and the persisted preference agree.

The fit checks cover desktop windows from 800×600 through 1920×810. Interface scale follows window size. A separate text-size preference and controller-only playthrough were outside this pass.

## Verification

Godot rendered the title pages and player dialogs and checked their bounds at 800×600, 960×540, 1280×800, 1366×768 and 1920×810. A fresh disposable Garden supplied the HUD, game menu, inventory, progression and weapon crafting previews at 960×540. A standalone window exercised both display modes, and the character and join dialogs accepted Escape while a text field had focus.

Fifteen focused Godot suites passed, including loopback co-op, the first Heart awakening, and Garden gate interactions. Ten planner scope self-tests passed. The rendering benchmark launched at 1100×720 with its disposable windowed preference.
