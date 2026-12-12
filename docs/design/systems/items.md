# Items & equipment

**Status:** Prototype. Rough M1 slice built (D-021, D-037).
**Code:** `game/systems/items/` (`item_def.gd`, `gear_piece.gd`, `inventory.gd`, `trade.gd`,
`shop_def.gd`, `recipe_def.gd`), `game/systems/combat/drop_def.gd`; scenes `game/scenes/inventory/`, `game/scenes/trade/`
**Data:** `game/data/items/`, `game/data/shops/`, `game/data/recipes/`, drops in `game/data/enemies/`
**Tests:** `game/tests/systems/test_items.gd`, item checks in `game/tests/data/test_game_data.gd`

## Purpose

The third kind of exploration reward (D-025), and a power layer of its own. Gear makes
the hero stronger through the same pipeline as everything else: stat modifiers plus
granted behaviors (D-015). Upgrading keeps favorite gear relevant forever (Disgaea spirit).

## Agreed (2026-12-09)

- **Slots (D-034):** weapon, armor, and 2 accessories.
- **What gear does (D-034):** stats, plus **traits and abilities** (same effect model as
  skills), plus the **weapon sets the attack's type and element** (e.g. a fire sword).
- **Sources (D-035):** chests and secrets, shops, enemy drops, crafting from materials.
- **Escalation (D-036):** gear is **upgradable** with no level cap. Favorite pieces stay
  relevant instead of being replaced.

## Details (approved, D-037)

### Item kinds
| Kind | Stacks | Examples |
|---|---|---|
| Weapon | no | Wooden Sword, Iron Sword, Ember Blade |
| Armor | no | Padded Vest, Leather Armor |
| Accessory | no | Duelist's Ring (Riposte), Ember Charm (+fire_resist) |
| Consumable | yes | Potion (heal 50 HP) |
| Material | yes | Slime Gel, Bat Wing, Wolf Pelt, Ember Scale |

### Gear reuses the skill effect model
An `ItemDef` holds the same `SkillEffect` list as a skill (StatGrant, TraitUnlock,
AbilityUnlock). The effect's "level" is the item's **upgrade level** (+0, +1, ...),
so a StatGrant with `flat = 5, per_level = 2` gives ATK 5 at +0 and 25 at +10.
Effects are tagged with source `equip:<slot>`, so unequipping removes them cleanly.
One mechanism serves both skills and gear, with no new stat maths (architecture rule 2).

### Weapons and attacks
A weapon has `attack_type` (weapon / magic) and `element` (none, fire, ...). The hero's
Attack, abilities and Riposte use them. Fire-weak enemies take more damage
(resist below 0 = weakness, same formula). Slimes are weak to fire, ember bats immune.
No weapon = unarmed: natural type (can't be parried). Lower ATK comes from not having the weapon's bonus.

### Resistance above 100% absorbs (D-038)
For the hero **and** enemies: resist > 1 turns that element's damage into healing
(`damage × (1 − resist)` goes negative). This must be **very rare and hard** to get.
Currently only a maxed-out Ember Charm reaches it (+0 = 20%, +5% per upgrade:
immune at +16, absorbing from +17, with exponentially growing upgrade costs).

### Upgrading (D-036)
At a **smith**: +1 upgrade level costs gold and materials, both growing with the level.
```
gold cost  = base_value × 1.5 ^ upgrade_level      # TODO(tuning)
materials  = the item's upgrade material × (1 + upgrade_level / 3)
```
Later: an item-world-style dungeon *inside* an item as the deep upgrade path (P6).

### Shops, drops, crafting
- **Shop** marker in towns: `shop <shop id>`. A `ShopDef` lists items and prices. Selling pays 50%.
  **Bartering (D-106)** changes both: buy price = value × (1 − `buy_discount`), at least 1;
  sell rate = 50% + `sell_bonus`. Code: `Trade.buy_price`, `Trade.sell_price(def, upgrade, hero)`.
- **Drops:** `EnemyDef.drops = [{item, chance}]`. Materials are common, gear is rare.
- **Crafting** at the smith: `RecipeDef` = materials + gold → item. The smith also upgrades.
- **Chests:** `chest item <item id>` (the current placeholder becomes real).

### Consumables in combat
Potions can be used from the status screen, or in battle on the hero's turn (it takes the
turn, no Focus, D-088). **Field Medicine** (D-103) raises how much they heal, everywhere.

### Inventory
No weight or size limit for now. Gear pieces are individual (each has its own upgrade
level). Consumables and materials stack.

### Save format
Inventory and equipment are added to saves, as save **version 2** (the first real use of
the migration hook: version 1 saves load with an empty inventory and starter gear).

### How the rough slice plays
- **I** (or the status screen) opens the inventory (D-039, D-041): equipment slots on the left, the bag as
  a list with an icon per row in the middle, details on the right. Arrows move, Tab switches,
  Enter equips / unequips / uses, double-click works too. Focusing a slot highlights bag items
  that fit it. `ItemDef.icon` will hold sprites.
- Town: **$** = General Store (Buy / Sell, Tab switches), **H** = smith (Craft / Upgrade).
- Battle: Focus keys list abilities first, then consumables.
- Chests: the hidden overworld chest holds the Duelist's Ring, and a cave chest holds 3 Potions.

### Rough M1 slice (breadth first, D-021)
1. Item data, inventory, 4 equipment slots, effects applied through the stat pipeline.
2. Weapon attack type and element in combat. Potions as a Focus action.
3. About 12 items (list above). The hero starts with a Wooden Sword and a Padded Vest.
4. Town: a shop and a smith (craft and upgrade). Drops on every enemy. Items in chests.
5. A rough inventory/equipment screen (from the status screen).
6. Save version 2.

## Open questions

- Random affixes/rarity tiers (Diablo-style), or only hand-made items?
- Should training minigames have gear of their own (training weights, etc.)? Not chosen for now.
- Do accessories ever stack the same trait for a stronger effect?
