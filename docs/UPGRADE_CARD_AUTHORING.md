# Author an Upgrade Card

Use [the catalog](../affinity_card_catalog.gd) for the card ID, copy, prerequisites and values. The [expedition ledger](../affinity_card_ledger.gd) owns offers and acquisitions, and the named combat consumer owns the effect. Keep existing IDs stable for suspended expeditions.

The catalog also loads the [Warden and Ranger weapon cards](../warden_ranger_cards.gd), [Weaver, Reaper and Oracle weapon cards](../weaver_reaper_oracle_cards.gd) and [equipped-part synergies](../part_synergy_cards.gd). Weapon cards require the selected weapon and its executable basic attack. Follow-ups require their parent. Part synergies require all named slot capabilities. Use the existing ledger for rarity, copy limits and offers in each case.

## Card face and details

- Give the card a short title. Use the names the player sees elsewhere, such as *Basic attack*, *Brittle* and *Ironbark*.
- Write one sentence with the action, effect and an amount where it matters. Put the trigger first if it limits when the effect happens. For example, “Ironbark's Bark Armor lasts +%s s.”
- Keep the rendered sentence within 100 characters at every rarity. Use one `%s` for the offered amount and `%%` for a literal percent in that sentence. The catalog formats milliseconds as seconds, centimetres as metres, basis points as percentages and thousandths of a stack as stack fractions.
- Keep authored **Details** within 160 characters. Use player-facing units on the face and in the preview. Flashover, for example, converts 75% of one HP to “0.75 damage per stack.” Explain a timer, range, charge cost, or important restriction when it changes how someone plays. The menu already shows rarity, scope and the projected contribution. Copy history appears after the player has acquired a copy.
- Use **Unique** for a once-per-expedition unlock. For repeatable numerical cards, set the per-card copy limit and test useful headroom. Active cards use the two extra skill slots. Total card acquisitions have no expedition-wide limit.

## Gameplay and feedback

1. Set `requires` to the actual executable capability or equipped slot. Keep eligibility, rarities and effect ownership separate. Give numerical cards four values in rarity order and give Unique cards a fixed value.
2. Point `consumer` at the script and method that consumes the contribution. Record the exact runtime event in `trigger`. Use the existing combat owner to apply the effect. Wire feedback to accepted hits, grants, or fields so it follows the same target and lifetime in solo and co-op.
3. Add an assertion to the relevant family or weapon fixture. Acquire the card through the checkpoint path, trigger it with the correct build, and compare the actual outcome against the stated value. Test refusal, expiry, or removal when it changes the promise.
4. Extend the existing combat-event or status renderer for visible effects. Follow the accepted target, origin, radius and expiry. Use the live preparation or grant to project a persistent effect, as Spirit preparations do in `spirit_affinity.gd` and `combat_status.gd`. Check consumption, expiry, floor cleanup and Reduced Motion.
5. Run the family fixture and `ec01_affinity_cards`. Its catalog check formats every rarity of every card. Use the party fixture for changes to offers, acquisition, or replication and render new feedback in the normal combat camera.
