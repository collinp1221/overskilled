class_name Trade
extends RefCounted
## Buying, selling, crafting and upgrading (D-035, D-036). Pure rules: gold lives in
## WorldState, items in the hero's Inventory. Each action returns "" on success,
## otherwise the reason it failed (shown to the player).
## See docs/design/systems/items.md.

const SELL_RATE := 0.5  # TODO(tuning)
const UPGRADE_GOLD_GROWTH := 1.5  # TODO(tuning)
## Upgrade materials needed = 1 + upgrade / UPGRADE_MATERIAL_STEP.
const UPGRADE_MATERIAL_STEP := 3  # TODO(tuning)


## Bartering (D-106): buying and selling teach it, per gold traded. Its stats lower buy
## prices (`buy_discount`, toward 30%) and raise the sell rate (`sell_bonus`, toward +15%,
## so 65%). Both grow from the same skill, so selling always pays less than buying.
## `learned` (optional) collects Bartering's level-up lines for the screen.


## What the hero pays for `item` (at least 1 gold).
static func buy_price(item: ItemDef, hero: Hero = null) -> int:
	return maxi(1, roundi(item.value * (1.0 - _stat(hero, &"buy_discount"))))


static func buy(item: ItemDef, hero: Hero, world: WorldState, learned: Array[String] = []) -> String:
	var price := buy_price(item, hero)
	if world.gold < price:
		return "Not enough gold."
	world.gold -= price
	hero.inventory.add(item)
	learned.append_array(FieldLearning.learn(hero, "traded", price))
	return ""


static func sell_price(item: ItemDef, upgrade: int = 0, hero: Hero = null) -> int:
	return int(item.value * (SELL_RATE + _stat(hero, &"sell_bonus")) * (1.0 + upgrade * 0.5))


## Sells one stackable item.
static func sell_stack(id: StringName, hero: Hero, world: WorldState, learned: Array[String] = []) -> String:
	var def := ItemDef.load_by_id(id)
	if def == null or not hero.inventory.remove(id):
		return "You don't have that."
	var price := sell_price(def, 0, hero)
	world.gold += price
	learned.append_array(FieldLearning.learn(hero, "traded", price))
	return ""


static func sell_piece(piece: GearPiece, hero: Hero, world: WorldState, learned: Array[String] = []) -> String:
	if hero.inventory.is_equipped(piece):
		return "Unequip it first."
	if not hero.inventory.remove_piece(piece):
		return "You don't have that."
	var price := sell_price(piece.def, piece.upgrade, hero)
	world.gold += price
	learned.append_array(FieldLearning.learn(hero, "traded", price))
	return ""


static func _stat(hero: Hero, id: StringName) -> float:
	return hero.stats.get_value(id) if hero and hero.stats.has_stat(id) else 0.0


static func missing_for_recipe(recipe: RecipeDef, hero: Hero, world: WorldState) -> String:
	if world.gold < recipe.gold:
		return "Not enough gold."
	for id: StringName in recipe.inputs:
		if hero.inventory.count(id) < recipe.inputs[id]:
			var def := ItemDef.load_by_id(id)
			return "Needs %d %s." % [recipe.inputs[id], def.display_name if def else String(id)]
	return ""


static func craft(recipe: RecipeDef, hero: Hero, world: WorldState) -> String:
	var missing := missing_for_recipe(recipe, hero, world)
	if not missing.is_empty():
		return missing
	world.gold -= recipe.gold
	for id: StringName in recipe.inputs:
		hero.inventory.remove(id, recipe.inputs[id])
	hero.inventory.add(recipe.output)
	return ""


## {gold: int, material: StringName, count: int} to go from piece.upgrade to +1.
static func upgrade_cost(piece: GearPiece) -> Dictionary:
	return {
		"gold": int(maxf(piece.def.value, 10.0) * pow(UPGRADE_GOLD_GROWTH, piece.upgrade)),
		"material": piece.def.upgrade_material,
		"count": 1 + piece.upgrade / UPGRADE_MATERIAL_STEP,
	}


static func upgrade(piece: GearPiece, hero: Hero, world: WorldState) -> String:
	var cost := upgrade_cost(piece)
	var material: StringName = cost["material"]
	if world.gold < int(cost["gold"]):
		return "Not enough gold."
	if material != &"" and hero.inventory.count(material) < int(cost["count"]):
		var def := ItemDef.load_by_id(material)
		return "Needs %d %s." % [cost["count"], def.display_name if def else String(material)]
	world.gold -= int(cost["gold"])
	if material != &"":
		hero.inventory.remove(material, int(cost["count"]))
	piece.upgrade += 1
	hero.inventory.apply_all(hero)
	return ""
