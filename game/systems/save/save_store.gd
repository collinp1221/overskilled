class_name SaveStore
extends RefCounted
## Save slots on disk (D-033): SLOT_COUNT JSON files, one per slot.
## Only progress is saved (Hero.to_save, WorldState.to_save). Content comes from data.
## See docs/design/systems/save-load.md.

const SLOT_COUNT := 3
## 1: hero + world. 2: hero.inventory (items, D-034).
const VERSION := 9
const DEFAULT_DIR := "user://saves"

var dir: String


## `p_dir` lets tests use a scratch folder.
func _init(p_dir: String = DEFAULT_DIR) -> void:
	dir = p_dir


func slot_path(slot: int) -> String:
	return dir.path_join("slot_%d.json" % slot)


func has_save(slot: int) -> bool:
	return FileAccess.file_exists(slot_path(slot))


## Writes hero + world to the slot. Writes a temp file first, so a crash mid-save
## can't destroy the old save.
func save(slot: int, hero: Hero, world: WorldState) -> Error:
	assert(slot >= 1 and slot <= SLOT_COUNT, "Bad slot %d" % slot)
	DirAccess.make_dir_recursive_absolute(dir)
	var data := {
		"version": VERSION,
		"saved_at": Time.get_datetime_string_from_system(false, true),
		"summary": {"name": hero.display_name, "total_level": hero.total_level(), "map_id": world.map_id, "gold": world.gold},
		"hero": hero.to_save(),
		"world": world.to_save(),
	}
	var tmp := slot_path(slot) + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	return DirAccess.rename_absolute(tmp, slot_path(slot))


## The raw save data, or {} if the slot is empty, unreadable or from a newer version.
func read(slot: int) -> Dictionary:
	if not has_save(slot):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(slot_path(slot)))
	var data: Dictionary = parsed if parsed is Dictionary else {}
	if data.is_empty() or not data.has("hero") or not data.has("world"):
		push_warning("Save slot %d is corrupt" % slot)
		return {}
	if int(data.get("version", 0)) > VERSION:
		push_warning("Save slot %d is from a newer version" % slot)
		return {}
	return _migrate(data)


## Loads a slot into a fresh hero built from `hero_def`. Returns {hero, world}, or {} on failure.
func load_slot(slot: int, hero_def: HeroDef) -> Dictionary:
	var data := read(slot)
	if data.is_empty():
		return {}
	var hero := hero_def.create_hero()
	hero.load_save(data["hero"])
	return {"hero": hero, "world": WorldState.from_save(data["world"])}


## Short description for slot menus, e.g. "Total Lv 812 · Ashford · 120 gold · 2026-12-09 14:02".
func describe(slot: int) -> String:
	var data := read(slot)
	if data.is_empty():
		return "Empty" if not has_save(slot) else "Unreadable save"
	var s: Dictionary = data.get("summary", {})
	var level := "Total Lv %d" % int(s["total_level"]) if s.has("total_level") else "Lv %d" % int(s.get("level", 1))
	if s.has("name"):
		level = "%s · %s" % [String(s["name"]), level]
	return "%s · %s · %d gold · %s" % [level, String(s.get("map_id", "?")).capitalize(),
		int(s.get("gold", 0)), String(data.get("saved_at", "")).left(16)]


func delete(slot: int) -> void:
	if has_save(slot):
		DirAccess.remove_absolute(slot_path(slot))


## Upgrades older save formats step by step. Add a case per VERSION bump.
## Brings older save data (or a bug snapshot, D-197) up to VERSION.
func migrate(data: Dictionary) -> Dictionary:
	return _migrate(data)


func _migrate(data: Dictionary) -> Dictionary:
	if int(data.get("version", 0)) <= 1:
		# v1 → v2: no inventory yet. Hero.load_save keeps the starting gear when it's missing.
		data["version"] = 2
	if int(data.get("version", 0)) == 2:
		# v2 → v3 (D-047): skills have ~20x the levels and no caps. Scale levels, turn the
		# progress into the next old level into new levels (so partial progress isn't lost),
		# drop caps. Guardian cap bonuses from v2 are not converted to XP multipliers.
		var hero: Dictionary = data.get("hero", {})
		var skills: Dictionary = hero.get("skills", {})
		for id: String in skills:
			var s: Dictionary = skills[id]
			var old_level := int(s.get("level", 0))
			# The v2 curve, the same for every skill: 100 * (L + 1) ^ 1.5.
			var old_need := 100.0 * pow(old_level + 1.0, 1.5)
			var progress := clampf(float(s.get("xp", 0.0)) / old_need, 0.0, 0.999)
			s["level"] = old_level * 20 + floori(progress * 20.0)
			s["xp"] = 0.0
			s.erase("cap")
		data["version"] = 3
	if int(data.get("version", 0)) == 3:
		# v3 → v4 (D-059): the sample world was replaced by region 1 (Greenhollow). Old
		# positions, flags and fog don't fit the new maps, so the world restarts in Ashford.
		# The hero keeps levels, skills, items and gold. The sample guardian and shrine XP
		# bonuses are dropped so they don't stack with region 1's.
		var world: Dictionary = data.get("world", {})
		data["world"] = {"gold": world.get("gold", 0)}
		var hero: Dictionary = data.get("hero", {})
		hero["xp_bonuses"] = {}
		data["hero"] = hero
		data["version"] = 4
	if int(data.get("version", 0)) == 4:
		# v4 → v5 (D-101): the Parry skill was renamed Shieldwork. Move its level and any shrine
		# XP bonus on it to the new id.
		var hero: Dictionary = data.get("hero", {})
		var skills: Dictionary = hero.get("skills", {})
		if skills.has("parry"):
			skills["shieldwork"] = skills["parry"]
			skills.erase("parry")
		var bonuses: Dictionary = hero.get("xp_bonuses", {})
		for source: String in bonuses:
			var b: Dictionary = bonuses[source]
			if String(b.get("stat", "")) == "training_xp:parry":
				b["stat"] = "training_xp:shieldwork"
		data["version"] = 5
	if int(data.get("version", 0)) == 5:
		# v5 → v6 (D-117): the hero level became the Battle Experience skill. Hero level L is
		# skill level L - 1 (skills start at 0), and the XP toward the next level carries over.
		var hero: Dictionary = data.get("hero", {})
		var skills: Dictionary = hero.get("skills", {})
		var old_level := int(hero.get("level", 1))
		if not skills.has("battle_experience"):
			skills["battle_experience"] = {"level": maxi(old_level - 1, 0),
				"xp": float(hero.get("combat_xp", 0.0)), "discovered": true}
		hero["skills"] = skills
		hero.erase("level")
		hero.erase("combat_xp")
		data["hero"] = hero
		data["version"] = 6
	if int(data.get("version", 0)) == 6:
		# v6 → v7 (D-118): gear, materials, crafting and Bartering were removed. Only the
		# consumables (potions) stay in the bag.
		var hero: Dictionary = data.get("hero", {})
		var inv: Dictionary = hero.get("inventory", {})
		var stacks: Dictionary = inv.get("stacks", {})
		var kept := {}
		if stacks.has("potion"):
			kept["potion"] = stacks["potion"]
		hero["inventory"] = {"stacks": kept}
		var skills: Dictionary = hero.get("skills", {})
		skills.erase("bartering")
		var bonuses: Dictionary = hero.get("xp_bonuses", {})
		for source: String in bonuses.keys():
			if String((bonuses[source] as Dictionary).get("stat", "")) == "training_xp:bartering":
				bonuses.erase(source)
		data["hero"] = hero
		data["version"] = 7
	if int(data.get("version", 0)) == 7:
		# v7 → v8 (D-121): the hub Ashford became the Threshold, a different map. Anyone there
		# (or resting there) moves to the Threshold's spawn; Ashford's flags and fog are dropped.
		var world: Dictionary = data.get("world", {})
		for key: String in ["map_id", "inn_map_id"]:
			if String(world.get(key, "")) == "ashford":
				world[key] = "threshold"
				world[key.replace("map_id", "pos")] = [-1, -1]
		var kept: Array = []
		for f: Variant in world.get("flags", []):
			if not (":ashford:" in String(f)):
				kept.append(f)
		world["flags"] = kept
		var explored: Dictionary = world.get("explored", {})
		explored.erase("ashford")
		data["world"] = world
		data["version"] = 8
	if int(data.get("version", 0)) == 8:
		# v8 → v9 (D-185): Battle Experience was removed; Evasion folded into Footwork and
		# Bulwark into Shieldwork (their levels are dropped, not merged).
		var hero: Dictionary = data.get("hero", {})
		var skills: Dictionary = hero.get("skills", {})
		for id: String in ["battle_experience", "evasion", "bulwark"]:
			skills.erase(id)
		data["hero"] = hero
		data["version"] = 9
	return data
