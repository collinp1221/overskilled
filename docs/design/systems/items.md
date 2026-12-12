# Items (consumables)

**Status:** Prototype. Cut down to consumables by D-118 (gear, materials, crafting, shops and
the smith were removed; gear comes back later as its own progression system).
**Code:** `game/systems/items/` (`item_def.gd`, `inventory.gd`), `game/systems/combat/drop_def.gd`
**Data:** `game/data/items/` (`potion.tres`), drops in `game/data/enemies/`
**Tests:** `game/tests/systems/test_items.gd`, item checks in `game/tests/data/test_game_data.gd`

## Purpose
A small bag of consumables, so a stage run can be stretched between fights. The old gear
system (D-034 to D-039) is gone: it didn't fit "everything is a skill" (D-115), and the user
wants to design gear (maybe under another name) and crafting as separate progression systems
that unlock later.

## Rules
- **The hero's sword and shield (D-118)** are fixed, not items: they can't be unequipped or
  changed. The sword makes the hero's Attack, abilities and Riposte weapon attacks of type
  **slash** (`HeroDef.attack_damage_type`); the shield is what Block and Shieldwork use. The old
  starting gear's stats are folded into base stats (ATK 12, DEF 7).
- **The bag** (`Inventory`): consumables by count, no limit. Only the **Potion** exists
  (heals 50 HP, raised by Field Medicine's `item_heal_bonus`).
- **Using potions:** in battle from Items (takes the turn, no Focus, D-088); on the map with
  **P** (not at full HP).
- **Sources:** chests (`chest item potion <n>`) and enemy drops (`EnemyDef.drops`, potions only).
  No shops: gold has no sink for now (D-118).
- **Damage types and weaknesses (D-102, D-112)** still work: enemies' tiers apply to the hero's
  slash attacks and to typed abilities. The mid-fight weapon swap is gone with the weapons.
- **Absorption (D-038):** resist above 100% heals; only enemies can reach it now.

## Data
`ItemDef`: `id`, `display_name`, `description`, `heal`. Save version 7 drops gear, materials
and Bartering from old saves; potions stay.

## Interactions
Combat (Items command, drops), Field Medicine (heals more, learned by healing), exploration
(chests, the P key), save/load.

## Open questions
- Gear and crafting come back as their own progression systems, unlocked later (D-118):
  what they're called, how they grow (by use, like skills?), and when they unlock.
- Gold has no sink until then.
