extends TestCase


func _hero() -> Hero:
	var hero := Hero.new()
	hero.stats.add_stat(&"atk", 10.0)
	var d := SkillDef.new()
	d.id = &"swordplay"
	d.xp_base = 100.0
	d.xp_growth = 1.0
	d.effects = [StatGrant.make(&"atk", 3.0)] as Array[SkillEffect]
	hero.add_skill(d)
	return hero


func test_training_updates_stats() -> void:
	var hero := _hero()
	assert_eq(hero.train(&"swordplay", 100.0), 1)
	assert_almost_eq(hero.stats.get_value(&"atk"), 13.0)
	hero.train(&"swordplay", 200.0)  # level 3 (flat curve: 100 per level)
	assert_almost_eq(hero.stats.get_value(&"atk"), 19.0)


func test_guardian_bonus_multiplies_training_xp() -> void:
	var hero := _hero()
	assert_true(hero.grant_xp_bonus(&"guardian:a", Hero.TRAINING_XP, 2.0))
	assert_false(hero.grant_xp_bonus(&"guardian:a", Hero.TRAINING_XP, 2.0), "once per source")
	assert_almost_eq(hero.xp_multiplier(&"swordplay"), 2.0)
	assert_eq(hero.train(&"swordplay", 100.0), 2)


func test_xp_bonuses_compound() -> void:
	var hero := _hero()
	hero.grant_xp_bonus(&"guardian:a", Hero.TRAINING_XP, 2.0)
	hero.grant_xp_bonus(&"guardian:b", Hero.TRAINING_XP, 2.0)
	hero.grant_xp_bonus(&"shrine:x", Hero.skill_xp_stat(&"swordplay"), 1.5)
	assert_almost_eq(hero.xp_multiplier(&"swordplay"), 6.0)


func test_guardian_multiplier_applies_to_every_skill() -> void:
	var hero := _hero()
	var d := SkillDef.new()
	d.id = &"endurance"
	d.source = SkillDef.Source.COMBAT
	d.xp_multiplier = 3.0
	d.effects = [StatGrant.make(&"atk", 1.0)] as Array[SkillEffect]
	hero.add_skill(d)
	hero.grant_xp_bonus(&"guardian:a", Hero.TRAINING_XP, 2.0)
	assert_almost_eq(hero.xp_multiplier(&"endurance"), 6.0, 0.0001, "own rate and guardians (every skill since D-185)")
	hero.grant_xp_bonus(&"shrine:e", Hero.skill_xp_stat(&"endurance"), 2.0)
	assert_almost_eq(hero.xp_multiplier(&"endurance"), 12.0, 0.0001, "shrines apply to any skill")


func test_xp_bonuses_survive_save_and_load() -> void:
	var hero := _hero()
	hero.stats.add_stat(&"hp", 100.0)
	hero.grant_xp_bonus(&"guardian:a", Hero.TRAINING_XP, 2.0)
	var fresh := _hero()
	fresh.stats.add_stat(&"hp", 100.0)
	fresh.load_save(hero.to_save())
	assert_almost_eq(fresh.xp_multiplier(&"swordplay"), 2.0)


func test_stat_ceiling_limits_the_value() -> void:
	var hero := _hero()
	var dodge := hero.stats.add_stat(&"dodge_chance", 0.0)
	dodge.ceiling = 0.6
	dodge.add_modifier(StatModifier.new(StatModifier.Type.FLAT, 0.75, &"test"))
	assert_almost_eq(hero.stats.get_value(&"dodge_chance"), 0.6)
	assert_almost_eq(dodge.get_uncapped_value(), 0.75)


func test_skill_lookup() -> void:
	var hero := _hero()
	assert_true(hero.has_skill(&"swordplay"))
	assert_eq(hero.get_skill(&"nope"), null)
	assert_eq(hero.skill_ids(), [&"swordplay"] as Array[StringName])


func test_describe_source() -> void:
	var hero := _hero()
	hero.train(&"swordplay", 200.0)
	assert_eq(hero.describe_source(&"skill:swordplay"), "%s Lv 2" % hero.get_skill(&"swordplay").def.display_name)
	assert_eq(hero.describe_source(&"guardian:overworld:5,3"), "Guardian (Overworld)")
	assert_eq(hero.describe_source(&"shrine:cave:1,2"), "Shrine (Cave)")
	assert_eq(hero.describe_source(&"mystery"), "mystery")


func test_total_level_sums_discovered_skills() -> void:
	var hero := _hero()
	var before := hero.total_level()
	hero.train(&"swordplay", 200.0)
	assert_eq(hero.total_level(), before + hero.get_skill(&"swordplay").level)
	var hidden := hero.get_skill(&"endurance")
	if hidden and not hidden.discovered:
		hidden.restore(40, 0.0, false)
		assert_eq(hero.total_level(), before + hero.get_skill(&"swordplay").level, "hidden skills don't count")


func test_names_are_cleaned() -> void:
	assert_eq(Hero.clean_name("  Ada   Lovelace "), "Ada Lovelace")
	assert_eq(Hero.clean_name("   "), Hero.DEFAULT_NAME)
	assert_eq(Hero.clean_name("A".repeat(40)).length(), Hero.MAX_NAME_LENGTH)


func test_focus_is_used_once_an_ability_costs_it() -> void:
	var hero := (load("res://data/hero/starting_hero.tres") as HeroDef).create_hero()
	hero.open_mechanic(Hero.FOCUS)
	assert_false(hero.uses_focus(), "a new hero has no Focus abilities (D-150)")
	var sw := hero.get_skill(&"swordplay")
	sw.restore(1, 0.0, true)
	sw.apply_to(hero)
	assert_true(hero.uses_focus(), "Power Strike at Swordplay 1")
	var closed := (load("res://data/hero/starting_hero.tres") as HeroDef).create_hero()
	closed.get_skill(&"swordplay").restore(1, 0.0, true)
	closed.get_skill(&"swordplay").apply_to(closed)
	assert_false(closed.uses_focus(), "hidden until Focus opens in arc 2 (D-178)")


func test_mechanics_are_saved() -> void:
	var hero := (load("res://data/hero/starting_hero.tres") as HeroDef).create_hero()
	hero.open_mechanic(Hero.DODGE)
	var copy := (load("res://data/hero/starting_hero.tres") as HeroDef).create_hero()
	copy.load_save(hero.to_save())
	assert_true(copy.has_mechanic(Hero.DODGE))
	assert_false(copy.has_mechanic(Hero.BLOCK))
	var data := hero.to_save()
	data.erase("mechanics")
	var old := (load("res://data/hero/starting_hero.tres") as HeroDef).create_hero()
	old.load_save(data)
	assert_true(old.has_mechanic(Hero.DODGE) and old.has_mechanic(Hero.BLOCK), "older saves keep both (D-183)")
	assert_false(old.has_mechanic(Hero.FOCUS))
