extends TestCase

const DIR := "user://test_saves"


func _store() -> SaveStore:
	var store := SaveStore.new(DIR)
	for slot in range(1, SaveStore.SLOT_COUNT + 1):
		store.delete(slot)
	return store


func _def() -> HeroDef:
	return load("res://data/hero/starting_hero.tres") as HeroDef


func _played_hero() -> Hero:
	var hero := _def().create_hero()
	hero.get_skill(&"swordplay").restore(250, 0.0, true)  # past Cleave (200)
	hero.get_skill(&"swordplay").apply_to(hero)
	hero.train(&"footwork", 7.0)  # level 1 + 2 XP (5 per level at first)
	hero.grant_xp_bonus(&"guardian:overworld:5,3", Hero.TRAINING_XP, 2.0)
	hero.get_skill(&"fire_resistance").discovered = true
	hero.hp = 42.0
	return hero


func _played_world() -> WorldState:
	var w := WorldState.new()
	w.map_id = "overworld"
	w.pos = Vector2i(12, 7)
	w.gold = 321
	w.set_flag("opened:overworld:12,24")
	w.inn_map_id = "threshold"
	w.inn_pos = Vector2i(3, 4)
	var bytes := PackedByteArray()
	bytes.resize(10)
	bytes[3] = 1
	w.explored["overworld"] = bytes
	return w


func test_round_trip() -> void:
	var store := _store()
	var hero := _played_hero()
	assert_eq(store.save(2, hero, _played_world()), OK)
	var loaded := store.load_slot(2, _def())
	assert_false(loaded.is_empty())
	var h: Hero = loaded["hero"]
	var w: WorldState = loaded["world"]
	assert_almost_eq(h.hp, 42.0)
	assert_eq(h.get_skill(&"swordplay").level, 250)
	assert_eq(h.get_skill(&"footwork").level, 1)
	assert_almost_eq(h.get_skill(&"footwork").xp, 2.0)
	assert_almost_eq(h.xp_multiplier(&"swordplay"), 2.0, 0.0001, "guardian bonus kept")
	assert_true(h.get_skill(&"fire_resistance").discovered)
	assert_false(h.get_skill(&"endurance").discovered)
	assert_almost_eq(h.stats.get_value(&"atk"), hero.stats.get_value(&"atk"), 0.0001, "skill + level bonuses re-applied")
	assert_true(h.abilities.has(&"cleave"))
	assert_eq(w.map_id, "overworld")
	assert_eq(w.pos, Vector2i(12, 7))
	assert_eq(w.gold, 321)
	assert_true(w.has_flag("opened:overworld:12,24"))
	assert_eq(w.inn_map_id, "threshold")
	assert_eq(w.inn_pos, Vector2i(3, 4))
	assert_eq(w.explored["overworld"][3], 1)
	assert_eq(w.explored["overworld"].size(), 10)
	store.delete(2)


func test_slots_are_independent_and_overwritable() -> void:
	var store := _store()
	var w := _played_world()
	store.save(1, _def().create_hero(), w)
	w.gold = 5
	store.save(3, _played_hero(), w)
	assert_false(store.has_save(2))
	assert_eq((store.load_slot(1, _def())["world"] as WorldState).gold, 321)
	assert_eq((store.load_slot(3, _def())["world"] as WorldState).gold, 5)
	w.gold = 77
	assert_eq(store.save(1, _def().create_hero(), w), OK, "saving over a slot works")
	assert_eq((store.load_slot(1, _def())["world"] as WorldState).gold, 77)
	assert_true(store.describe(1).contains("77 gold"))
	assert_eq(store.describe(2), "Empty")
	store.delete(1)
	store.delete(3)


func test_corrupt_and_future_saves_are_rejected() -> void:
	var store := _store()
	DirAccess.make_dir_recursive_absolute(DIR)
	var f := FileAccess.open(store.slot_path(1), FileAccess.WRITE)
	f.store_string("{not json")
	f.close()
	assert_true(store.load_slot(1, _def()).is_empty())
	assert_eq(store.describe(1), "Unreadable save")
	f = FileAccess.open(store.slot_path(2), FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": SaveStore.VERSION + 1, "hero": {}, "world": {}}))
	f.close()
	assert_true(store.load_slot(2, _def()).is_empty())
	store.delete(1)
	store.delete(2)


func test_unknown_and_missing_skills_are_tolerated() -> void:
	var hero := _def().create_hero()
	hero.load_save({"level": 1, "skills": {"no_such_skill": {"level": 3}, "shieldwork": {"level": 2}}})
	assert_eq(hero.get_skill(&"shieldwork").level, 2)
	assert_eq(hero.get_skill(&"swordplay").level, 0, "skills missing from the save keep defaults")


func test_v2_saves_scale_skill_levels_and_drop_caps() -> void:
	var store := _store()
	var data := {"version": 2, "hero": {"level": 3, "skills": {
		"swordplay": {"level": 7, "xp": 120.0, "cap": 15, "discovered": true},
		"fire_resistance": {"level": 0, "xp": 80.9, "cap": 15, "discovered": true}}}, "world": {}}
	var migrated := store._migrate(data)
	assert_eq(int(migrated["version"]), SaveStore.VERSION)
	var s: Dictionary = migrated["hero"]["skills"]["swordplay"]
	assert_eq(int(s["level"]), 141, "7 x 20, plus 120 / 2263 XP of the next old level = 1 more")
	assert_almost_eq(float(s["xp"]), 0.0)
	assert_false(s.has("cap"))
	var fire: Dictionary = migrated["hero"]["skills"]["fire_resistance"]
	assert_eq(int(fire["level"]), 16, "81% of old level 1 becomes 16 levels, not a found skill at Lv 0")


func test_saving_works_in_the_hub_and_in_stages() -> void:
	# D-194 (was hub only, D-114).
	assert_true(Explorer.load_map_file(Explorer.HUB_MAP).allow_save)
	for st: StageDef in StageDef.load_all():
		for id: String in st.maps:
			assert_true(Explorer.load_map_file(id).allow_save, "%s allows saving" % id)
	assert_false(MapData.parse("x", "[map]\nname = X\nsave = false\n\n[grid]\n.\n").allow_save, "a map can opt out")


func test_a_save_mid_stage_resumes_the_run() -> void:
	var store := _store()
	var hero := _def().create_hero()
	var world := WorldState.new()
	world.set_flag(Explorer.FLAG_ARRIVED)
	var ex := Explorer.new(world, hero, Explorer.load_map_file, 1)
	ex.start()
	assert_true(ex.enter_stage(StageDef.load_by_id(&"greenhollow_trail")))
	world.gold = 40
	world.stage_time = 75.0
	var pos := world.pos
	assert_eq(store.save(1, hero, world), OK)
	var loaded := store.load_slot(1, _def())
	var ex2 := Explorer.new(loaded["world"], loaded["hero"], Explorer.load_map_file, 1)
	ex2.start()
	assert_true(ex2.in_stage())
	assert_eq(ex2.current_stage().id, &"greenhollow_trail")
	assert_eq(ex2.map.id, "greenhollow_trail")
	assert_eq(ex2.world.pos, pos)
	assert_almost_eq(ex2.world.stage_time, 75.0)
	assert_eq(ex2.world.stage_gold_start, 0, "a fall still loses what the run gained")


func test_stage_run_state_round_trips() -> void:
	var w := WorldState.new()
	w.stage_id = "greenhollow_trail"
	w.stage_gold_start = 40
	w.stage_time = 12.5
	w.stage_best_times["greenhollow_trail"] = 300.0
	var back := WorldState.from_save(w.to_save())
	assert_eq(back.stage_id, "greenhollow_trail")
	assert_eq(back.stage_gold_start, 40)
	assert_almost_eq(back.stage_time, 12.5)
	assert_almost_eq(back.stage_best_times["greenhollow_trail"], 300.0)


func test_v3_saves_keep_the_hero_and_restart_the_world() -> void:
	var data := {"version": 3, "hero": {"level": 4, "skills": {"swordplay": {"level": 90}},
		"xp_bonuses": {"guardian:overworld:30,10": {"stat": "training_xp", "factor": 2.0}}},
		"world": {"map_id": "cave", "pos": [5, 5], "gold": 77, "flags": ["opened:overworld:12,24"]}}
	var migrated := _store()._migrate(data)
	assert_eq(int(migrated["version"]), SaveStore.VERSION)
	assert_eq(int(migrated["hero"]["skills"]["swordplay"]["level"]), 90, "skills kept")
	assert_true((migrated["hero"]["xp_bonuses"] as Dictionary).is_empty(), "sample bonuses dropped")
	var w := WorldState.from_save(migrated["world"])
	assert_eq(w.map_id, WorldState.START_MAP)
	assert_eq(w.pos, WorldState.NO_POS)
	assert_eq(w.gold, 77)
	assert_false(w.has_flag("opened:overworld:12,24"))



func test_v4_saves_rename_parry_to_shieldwork() -> void:
	var data := {"version": 4, "hero": {"level": 8, "skills": {"parry": {"level": 125, "xp": 3.0, "discovered": true}},
		"xp_bonuses": {"shrine:greyfang_caverns:4,2": {"stat": "training_xp:parry", "factor": 2.0}}},
		"world": {"gold": 5}}
	var migrated := _store()._migrate(data)
	assert_eq(int(migrated["version"]), SaveStore.VERSION)
	var skills: Dictionary = migrated["hero"]["skills"]
	assert_false(skills.has("parry"))
	assert_eq(int(skills["shieldwork"]["level"]), 125)
	assert_eq(migrated["hero"]["xp_bonuses"]["shrine:greyfang_caverns:4,2"]["stat"], "training_xp:shieldwork")
	var hero := (load("res://data/hero/starting_hero.tres") as HeroDef).create_hero()
	hero.load_save(migrated["hero"])
	assert_eq(hero.get_skill(&"shieldwork").level, 125)
	assert_almost_eq(hero.xp_multiplier(&"shieldwork"), 2.0 * hero.stats.get_value(Hero.TRAINING_XP), 0.001)

func test_inventory_round_trip() -> void:
	var store := _store()
	var hero := _def().create_hero()
	hero.inventory.add(ItemDef.load_by_id(&"potion"), 4)
	store.save(1, hero, _played_world())
	var h: Hero = store.load_slot(1, _def())["hero"]
	assert_eq(h.inventory.count(&"potion"), 4)
	store.delete(1)


func test_version_1_saves_still_load() -> void:
	var store := _store()
	DirAccess.make_dir_recursive_absolute(DIR)
	var f := FileAccess.open(store.slot_path(1), FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 1, "hero": {"level": 2, "skills": {}},
		"world": _played_world().to_save()}))
	f.close()
	var loaded := store.load_slot(1, _def())
	assert_false(loaded.is_empty())
	var h: Hero = loaded["hero"]
	assert_false(h.has_skill(&"battle_experience"), "migrated all the way: Battle Experience is gone (D-185)")
	assert_almost_eq(h.stats.get_value(&"atk"), 12.0, 0.0001, "12 base (with the fixed sword, D-118)")
	store.delete(1)


func test_v8_saves_drop_the_removed_skills() -> void:
	# D-185: Battle Experience is gone; Evasion and Bulwark folded into Footwork and Shieldwork.
	var data := {"version": 5, "hero": {"level": 8, "combat_xp": 120.0, "skills": {"swordplay": {"level": 90},
		"evasion": {"level": 30}, "bulwark": {"level": 20}}}, "world": {}}
	var migrated := _store()._migrate(data)
	assert_eq(int(migrated["version"]), SaveStore.VERSION)
	var hero: Dictionary = migrated["hero"]
	assert_false(hero.has("level"))
	for id: String in ["battle_experience", "evasion", "bulwark"]:
		assert_false((hero["skills"] as Dictionary).has(id), id)
	assert_eq(int(hero["skills"]["swordplay"]["level"]), 90)


func test_v6_saves_drop_gear_materials_and_bartering() -> void:
	var data := {"version": 6, "hero": {"skills": {"bartering": {"level": 40}, "swordplay": {"level": 9}},
		"xp_bonuses": {"shrine:x:1,1": {"stat": "training_xp:bartering", "factor": 2.0}},
		"inventory": {"stacks": {"potion": 3, "wolf_pelt": 5}, "gear": [{"id": "iron_sword", "upgrade": 2, "slot": "weapon"}]}},
		"world": {}}
	var migrated := _store()._migrate(data)
	assert_eq(int(migrated["version"]), SaveStore.VERSION)
	var hero: Dictionary = migrated["hero"]
	assert_eq(hero["inventory"], {"stacks": {"potion": 3}})
	assert_false((hero["skills"] as Dictionary).has("bartering"))
	assert_true((hero["xp_bonuses"] as Dictionary).is_empty())


func test_v7_saves_move_from_ashford_to_the_threshold() -> void:
	var data := {"version": 7, "hero": {}, "world": {"map_id": "ashford", "pos": [16, 3],
		"inn_map_id": "ashford", "inn_pos": [16, 3], "flags": ["found:ashford:3,3", "stage_cleared:greenhollow_trail"],
		"explored": {"ashford": "AAAA"}}}
	var w := WorldState.from_save(_store()._migrate(data)["world"])
	assert_eq(w.map_id, "threshold")
	assert_eq(w.pos, WorldState.NO_POS, "the Threshold's spawn")
	assert_eq(w.inn_map_id, "threshold")
	assert_false(w.has_flag("found:ashford:3,3"))
	assert_true(w.has_flag("stage_cleared:greenhollow_trail"))
	assert_false(w.explored.has("ashford"))


func test_hero_name_round_trips_and_shows_in_the_slot() -> void:
	var store := _store()
	var hero := _played_hero()
	hero.display_name = "Ada"
	assert_eq(store.save(1, hero, _played_world()), OK)
	var h: Hero = store.load_slot(1, _def())["hero"]
	assert_eq(h.display_name, "Ada")
	assert_true(store.describe(1).begins_with("Ada · "))
	assert_eq(Combatant.for_hero(h).display_name, "Ada")
