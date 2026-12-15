extends SceneTree
## Writes playtest saves for the technique trials (D-191), run headless (see CLAUDE.md):
##   slot 1: the Trail cleared, the Dodge trial waiting at the proving ring
##   slot 2: the caves cleared (Dodge learned), the Focus trial waiting
##   slot 3: Hollowmere cleared (Dodge and Focus learned), the Block trial waiting
## Skill levels are the simulated medians at each clear (docs/design/balance.md). Existing slots
## are copied to user://saves_backup_<time>/ first; copy them back into user://saves to restore.
##
## Args (optional): --slots=1,3   only these slots

const HERO := "res://data/hero/starting_hero.tres"
## stage cleared last, its technique, the skill levels then, gold. TODO(tuning): from balance.md.
const SAVES := {
	1: {"stage": &"greenhollow_trail", "name": "Dodge Trial", "gold": 120,
		"skills": {&"swordplay": 110, &"endurance": 115}},
	2: {"stage": &"ember_caves", "name": "Focus Trial", "gold": 300,
		"skills": {&"swordplay": 230, &"endurance": 215, &"footwork": 100}},
	3: {"stage": &"hollowmere", "name": "Block Trial", "gold": 500,
		"skills": {&"swordplay": 350, &"endurance": 300, &"footwork": 170, &"composure": 140}},
}


func _init() -> void:
	var slots: Array[int] = []
	for a: String in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if a.begins_with("--slots="):
			for s: String in a.trim_prefix("--slots=").split(",", false):
				slots.append(int(s))
	if slots.is_empty():
		slots.assign(SAVES.keys())
	var store := SaveStore.new()
	_back_up(store)
	for slot: int in slots:
		var spec: Dictionary = SAVES[slot]
		var made := _make(spec)
		var err := store.save(slot, made["hero"], made["world"])
		print("slot %d: %s (%s)" % [slot, store.describe(slot), error_string(err)])
	quit()


func _back_up(store: SaveStore) -> void:
	var stamp := Time.get_datetime_string_from_system(false, false).replace(":", "-").replace("T", "_")
	var backup := "user://saves_backup_%s" % stamp
	var copied := 0
	for slot in range(1, SaveStore.SLOT_COUNT + 1):
		if store.has_save(slot):
			DirAccess.make_dir_recursive_absolute(backup)
			DirAccess.copy_absolute(store.slot_path(slot), backup.path_join("slot_%d.json" % slot))
			copied += 1
	if copied > 0:
		print("backed up %d slot(s) to %s" % [copied, ProjectSettings.globalize_path(backup)])


## A hero home at the Threshold right after clearing spec's stage for the first time.
func _make(spec: Dictionary) -> Dictionary:
	var hero := (load(HERO) as HeroDef).create_hero()
	hero.display_name = spec["name"]
	var levels: Dictionary = spec["skills"]
	for id: StringName in levels:
		var skill := hero.get_skill(id)
		skill.restore(levels[id], 0.0, true)
		skill.apply_to(hero)
	hero.inventory.add(load("res://data/items/potion.tres") as ItemDef, 3)
	var world := WorldState.new()
	world.map_id = Explorer.HUB_MAP
	world.set_flag(Explorer.FLAG_ARRIVED)
	world.gold = spec["gold"]
	var last := StageDef.load_by_id(spec["stage"])
	_clear(world, hero, last)
	# The last clear offers its technique; its trial waits at the proving ring.
	for m: String in last.clear_mechanics:
		hero.close_mechanic(StringName(m))
		world.set_flag(Explorer.TRIAL_FLAG + m)
	hero.heal_full()
	return {"hero": hero, "world": world}


## Marks the stage and everything before it cleared, with their techniques learned.
func _clear(world: WorldState, hero: Hero, stage: StageDef) -> void:
	for id: StringName in stage.requires:
		_clear(world, hero, StageDef.load_by_id(id))
	world.set_flag("stage_cleared:%s" % stage.id)
	for m: String in stage.clear_mechanics:
		hero.open_mechanic(StringName(m))
		world.set_flag(Explorer.TRIAL_FLAG + m)
