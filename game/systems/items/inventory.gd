class_name Inventory
extends RefCounted
## The hero's bag: consumables by count (D-118; gear and materials were removed).
## Holds no reference to the hero (avoids a cycle): methods take it.

## Item id → count.
var stacks: Dictionary[StringName, int] = {}


func add(def: ItemDef, count: int = 1) -> void:
	if def and count > 0:
		stacks[def.id] = stacks.get(def.id, 0) + count


func count(id: StringName) -> int:
	return stacks.get(id, 0)


## Removes items. Returns false (and removes nothing) if there aren't enough.
func remove(id: StringName, amount: int = 1) -> bool:
	if count(id) < amount:
		return false
	stacks[id] -= amount
	if stacks[id] <= 0:
		stacks.erase(id)
	return true


## Uses one consumable on the hero. Returns HP healed, or -1 if it can't be used.
func use(id: StringName, hero: Hero) -> float:
	var def := ItemDef.load_by_id(id)
	if def == null or not remove(id):
		return -1.0
	var before := hero.hp
	# Field Medicine (D-103) raises item_heal_bonus; it works in and out of fights.
	var heal := def.heal * (1.0 + hero.stats.get_value(&"item_heal_bonus"))
	hero.hp = minf(hero.hp + heal, hero.max_hp())
	return hero.hp - before


## Consumables the hero holds, in a stable order.
func consumables() -> Array[ItemDef]:
	var out: Array[ItemDef] = []
	var ids := stacks.keys()
	ids.sort()
	for id: StringName in ids:
		var def := ItemDef.load_by_id(id)
		if def:
			out.append(def)
	return out


func to_save() -> Dictionary:
	var st := {}
	for id: StringName in stacks:
		st[String(id)] = stacks[id]
	return {"stacks": st}


## Replaces the contents from save data. Unknown items are skipped.
func load_save(data: Dictionary) -> void:
	stacks.clear()
	var st: Dictionary = data.get("stacks", {})
	for key: String in st:
		if ItemDef.load_by_id(StringName(key)):
			stacks[StringName(key)] = int(st[key])
