class_name Inventory
extends RefCounted
## The hero's items (D-034): stackable items by count, gear as individual pieces,
## and 4 equipment slots. Equipping applies the piece's effects to the hero with
## source "equip:<slot>". Holds no reference to the hero (avoids a cycle): methods take it.

const SLOTS: Array[StringName] = [&"weapon", &"armor", &"accessory1", &"accessory2"]

## Stackable items (consumables, materials): id → count.
var stacks: Dictionary[StringName, int] = {}
## Every gear piece owned, equipped or not.
var gear: Array[GearPiece] = []
## slot → piece (or absent).
var equipped: Dictionary[StringName, GearPiece] = {}


## Adds an item. Gear gets one new piece per count. Returns the last piece made (gear) or null.
func add(def: ItemDef, count: int = 1, upgrade: int = 0) -> GearPiece:
	if def.stacks():
		stacks[def.id] = stacks.get(def.id, 0) + count
		return null
	var piece: GearPiece = null
	for i in count:
		piece = GearPiece.new(def, upgrade)
		gear.append(piece)
	return piece


func count(id: StringName) -> int:
	return stacks.get(id, 0)


## Removes stackable items. Returns false (and removes nothing) if there aren't enough.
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
	if def == null or def.kind != ItemDef.Kind.CONSUMABLE or not remove(id):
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
		if def and def.kind == ItemDef.Kind.CONSUMABLE:
			out.append(def)
	return out


## Removes an unequipped gear piece (selling). Returns false if it's equipped or not owned.
func remove_piece(piece: GearPiece) -> bool:
	if is_equipped(piece) or not gear.has(piece):
		return false
	gear.erase(piece)
	return true


func is_equipped(piece: GearPiece) -> bool:
	return equipped.values().has(piece)


## Gear pieces in the bag (not equipped). Equipped gear lives in its slot (D-039).
func bag_gear() -> Array[GearPiece]:
	var out: Array[GearPiece] = []
	for p: GearPiece in gear:
		if not is_equipped(p):
			out.append(p)
	return out


## Stackable item ids in a stable order.
func stack_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(stacks.keys())
	out.sort()
	return out


func weapon() -> GearPiece:
	return equipped.get(&"weapon", null)


## Slots a piece can go in.
static func slots_for(def: ItemDef) -> Array[StringName]:
	match def.kind:
		ItemDef.Kind.WEAPON:
			return [&"weapon"]
		ItemDef.Kind.ARMOR:
			return [&"armor"]
		ItemDef.Kind.ACCESSORY:
			return [&"accessory1", &"accessory2"]
	return []


## Equips a piece. `slot` = &"" picks the first fitting slot (a free one if possible).
## Whatever was in the slot goes back to the bag. Returns false if it doesn't fit.
func equip(piece: GearPiece, hero: Hero, slot: StringName = &"") -> bool:
	var fits := slots_for(piece.def)
	if fits.is_empty() or not gear.has(piece):
		return false
	if slot == &"":
		slot = fits[0]
		for s: StringName in fits:
			if not equipped.has(s):
				slot = s
				break
	elif not fits.has(slot):
		return false
	for s: StringName in equipped.keys():
		if equipped[s] == piece:
			unequip(s, hero)
	equipped[slot] = piece
	_apply_slot(slot, hero)
	return true


func unequip(slot: StringName, hero: Hero) -> void:
	equipped.erase(slot)
	hero.clear_source(_source(slot))


## Re-applies all equipment (after loading, or after a piece was upgraded).
func apply_all(hero: Hero) -> void:
	for slot: StringName in SLOTS:
		_apply_slot(slot, hero)


func _apply_slot(slot: StringName, hero: Hero) -> void:
	hero.clear_source(_source(slot))
	var piece: GearPiece = equipped.get(slot, null)
	if piece:
		piece.apply_to(hero, _source(slot))


static func _source(slot: StringName) -> StringName:
	return StringName("equip:%s" % slot)


func to_save() -> Dictionary:
	var pieces := []
	for p: GearPiece in gear:
		var slot := ""
		for s: StringName in equipped:
			if equipped[s] == p:
				slot = String(s)
		pieces.append({"id": String(p.def.id), "upgrade": p.upgrade, "slot": slot})
	var st := {}
	for id: StringName in stacks:
		st[String(id)] = stacks[id]
	return {"stacks": st, "gear": pieces}


## Replaces the contents from save data. Unknown items are skipped. Re-applies equipment.
func load_save(data: Dictionary, hero: Hero) -> void:
	for slot: StringName in SLOTS:
		unequip(slot, hero)
	stacks.clear()
	gear.clear()
	var st: Dictionary = data.get("stacks", {})
	for key: String in st:
		if ItemDef.load_by_id(StringName(key)):
			stacks[StringName(key)] = int(st[key])
	for p: Dictionary in data.get("gear", []):
		var def := ItemDef.load_by_id(StringName(String(p.get("id", ""))))
		if def == null or not def.is_gear():
			continue
		var piece := add(def, 1, int(p.get("upgrade", 0)))
		var slot := StringName(String(p.get("slot", "")))
		if slot != &"" and slots_for(def).has(slot):
			equipped[slot] = piece
	apply_all(hero)
