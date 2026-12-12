extends TestCase
## The potions bag (D-118: gear, materials, shops and crafting were removed).


func _hero() -> Hero:
	return (load("res://data/hero/starting_hero.tres") as HeroDef).create_hero()


func _potion() -> ItemDef:
	return ItemDef.load_by_id(&"potion")


func _dummy(stats: Dictionary = {}) -> EnemyDef:
	var d := EnemyDef.new()
	d.id = &"dummy"
	d.display_name = "Dummy"
	var s := {&"hp": 40, &"atk": 5, &"def": 0, &"spd": 10}
	s.merge(stats, true)
	for k: StringName in s:
		d.stats[k] = float(s[k])
	d.attacks = [AttackDef.make("Bite", AttackDef.Type.NATURAL)] as Array[AttackDef]
	d.xp = 10
	return d


func test_the_hero_has_a_fixed_sword_and_no_gear() -> void:
	var hero := _hero()
	assert_eq(hero.attack_damage_type, &"slash")
	assert_almost_eq(hero.stats.get_value(&"atk"), 12.0, 0.0001, "the old starting sword is in base ATK")
	assert_almost_eq(hero.stats.get_value(&"def"), 7.0, 0.0001, "the old starting vest is in base DEF")
	assert_true(hero.inventory.stacks.is_empty())


func test_stacks() -> void:
	var inv := Inventory.new()
	inv.add(_potion(), 3)
	assert_eq(inv.count(&"potion"), 3)
	assert_true(inv.remove(&"potion", 2))
	assert_false(inv.remove(&"potion", 2), "not enough")
	assert_eq(inv.count(&"potion"), 1)


func test_potion_heals_up_to_max() -> void:
	var hero := _hero()
	hero.inventory.add(_potion(), 2)
	hero.hp = 20.0
	assert_almost_eq(hero.inventory.use(&"potion", hero), 50.0)
	assert_almost_eq(hero.inventory.use(&"potion", hero), hero.max_hp() - 70.0)
	assert_almost_eq(hero.inventory.use(&"potion", hero), -1.0, 0.0001, "none left")


func test_potion_takes_the_hero_turn() -> void:
	var hero := _hero()
	hero.inventory.add(_potion())
	var b := Battle.new(hero, [_dummy({&"hp": 1000, &"spd": 1})] as Array[EnemyDef], 1)
	b.manual_turns = true
	while not b.is_awaiting_hero():
		b.step()
	b.focus = 0.0
	assert_true(b.can_use_item(&"potion"), "no Focus needed (D-088)")
	b.hero_unit.hp = 30.0
	var events := b.hero_use_item(&"potion")
	assert_eq(events[0]["type"], "item")
	assert_almost_eq(b.hero_unit.hp, 80.0)
	assert_eq(hero.inventory.count(&"potion"), 0)
	assert_false(b.is_awaiting_hero(), "it used the turn")


func test_potion_drops_go_to_the_bag() -> void:
	var hero := _hero()
	var e := _dummy()
	e.drops = [DropDef.make(&"potion", 1.0, 2)] as Array[DropDef]
	var b := Battle.new(hero, [e] as Array[EnemyDef], 1)
	b.run_to_end()
	assert_true(b.won())
	assert_eq(hero.inventory.count(&"potion"), 2)
	assert_eq(b.rewards["items"], {"Potion": 2} as Dictionary[String, int])


func test_absorption_heals_enemies_too() -> void:
	var b := Battle.new(_hero(), [_dummy({&"fire_resist": 1.5})] as Array[EnemyDef], 1)
	b.enemies[0].hp = 10.0
	var e := b._hit(b.hero_unit, b.enemies[0], 1.0, AttackDef.Type.WEAPON, &"fire", "test")
	assert_eq(e[0]["type"], "absorb")
	assert_true(b.enemies[0].hp > 10.0)


func test_hero_absorbs_fire() -> void:
	var hero := _hero()
	hero.stats.get_stat(&"fire_resist").add_modifier(StatModifier.new(StatModifier.Type.FLAT, 1.5, &"test"))
	var fire := _dummy()
	fire.attacks = [AttackDef.make("Breath", AttackDef.Type.MAGIC, 1.0, &"fire")] as Array[AttackDef]
	var b := Battle.new(hero, [fire] as Array[EnemyDef], 1)
	b.hero_unit.hp = 50.0
	var e := b._hit(b.enemies[0], b.hero_unit, 1.0, AttackDef.Type.MAGIC, &"fire", "Breath")
	assert_eq(e[0]["type"], "absorb")
	assert_true(b.hero_unit.hp > 50.0)
