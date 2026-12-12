extends TestCase


func _hero() -> Hero:
	return (load("res://data/hero/starting_hero.tres") as HeroDef).create_hero()


func _item(id: StringName) -> ItemDef:
	return ItemDef.load_by_id(id)


# --- inventory & equipment --------------------------------------------------------

func test_starting_gear_is_equipped() -> void:
	var hero := _hero()
	assert_eq(hero.inventory.weapon().def.id, &"wooden_sword")
	assert_eq(hero.inventory.equipped[&"armor"].def.id, &"padded_vest")
	assert_almost_eq(hero.stats.get_value(&"atk"), 12.0, 0.0001, "10 base + 2 sword")
	assert_almost_eq(hero.stats.get_value(&"def"), 7.0, 0.0001, "5 base + 2 vest")


func test_stacks() -> void:
	var inv := Inventory.new()
	inv.add(_item(&"potion"), 3)
	assert_eq(inv.count(&"potion"), 3)
	assert_true(inv.remove(&"potion", 2))
	assert_false(inv.remove(&"potion", 2), "not enough")
	assert_eq(inv.count(&"potion"), 1)


func test_equip_swaps_and_unequip_removes_bonus() -> void:
	var hero := _hero()
	var iron := hero.inventory.add(_item(&"iron_sword"))
	hero.inventory.equip(iron, hero)
	assert_eq(hero.inventory.weapon(), iron)
	assert_almost_eq(hero.stats.get_value(&"atk"), 16.0, 0.0001, "the wooden sword's +2 is gone")
	assert_eq(hero.inventory.gear.size(), 3, "the wooden sword stays in the bag")
	hero.inventory.unequip(&"weapon", hero)
	assert_almost_eq(hero.stats.get_value(&"atk"), 10.0)


func test_accessories_fill_both_slots() -> void:
	var hero := _hero()
	var a := hero.inventory.add(_item(&"ember_charm"))
	var b := hero.inventory.add(_item(&"ember_charm"))
	hero.inventory.equip(a, hero)
	hero.inventory.equip(b, hero)
	assert_eq(hero.inventory.equipped[&"accessory1"], a)
	assert_eq(hero.inventory.equipped[&"accessory2"], b)
	assert_almost_eq(hero.stats.get_value(&"fire_resist"), 0.4)


func test_gear_can_grant_traits() -> void:
	var hero := _hero()
	assert_false(hero.traits.has(&"riposte"))
	var ring := hero.inventory.add(_item(&"duelists_ring"))
	hero.inventory.equip(ring, hero)
	assert_true(hero.traits.has(&"riposte"))
	hero.inventory.unequip(&"accessory1", hero)
	assert_false(hero.traits.has(&"riposte"))


func test_wrong_slot_is_refused() -> void:
	var hero := _hero()
	var vest := hero.inventory.add(_item(&"padded_vest"))
	assert_false(hero.inventory.equip(vest, hero, &"weapon"))


func test_potion_heals_up_to_max() -> void:
	var hero := _hero()
	hero.inventory.add(_item(&"potion"), 2)
	hero.hp = 20.0
	assert_almost_eq(hero.inventory.use(&"potion", hero), 50.0)
	assert_almost_eq(hero.inventory.use(&"potion", hero), hero.max_hp() - 70.0)
	assert_almost_eq(hero.inventory.use(&"potion", hero), -1.0, 0.0001, "none left")


# --- trade --------------------------------------------------------------------

func test_buy_and_sell() -> void:
	var hero := _hero()
	var world := WorldState.new()
	world.gold = 20
	assert_eq(Trade.buy(_item(&"iron_sword"), hero, world), "Not enough gold.")
	assert_eq(Trade.buy(_item(&"potion"), hero, world), "")
	assert_eq(world.gold, 5)
	assert_eq(Trade.sell_stack(&"potion", hero, world), "")
	assert_eq(world.gold, 12, "sells for half")
	assert_eq(Trade.sell_piece(hero.inventory.weapon(), hero, world), "Unequip it first.")


func test_craft_needs_materials_and_gold() -> void:
	var hero := _hero()
	var world := WorldState.new()
	var recipe := load("res://data/recipes/ember_blade.tres") as RecipeDef
	world.gold = 1000
	assert_true(Trade.craft(recipe, hero, world).begins_with("Needs"))
	hero.inventory.add(_item(&"wolf_pelt"), 2)
	hero.inventory.add(_item(&"ember_scale"), 3)
	assert_eq(Trade.craft(recipe, hero, world), "")
	assert_eq(world.gold, 1000 - recipe.gold)
	assert_eq(hero.inventory.count(&"wolf_pelt"), 0)
	assert_true(hero.inventory.gear.any(func(p: GearPiece) -> bool: return p.def.id == &"ember_blade"))


func test_upgrade_scales_effects_and_costs_grow() -> void:
	var hero := _hero()
	var world := WorldState.new()
	world.gold = 100000
	hero.inventory.add(_item(&"slime_gel"), 100)
	var sword := hero.inventory.weapon()
	var first := Trade.upgrade_cost(sword)
	assert_eq(Trade.upgrade(sword, hero, world), "")
	assert_eq(sword.upgrade, 1)
	assert_almost_eq(hero.stats.get_value(&"atk"), 13.0, 0.0001, "+1 per upgrade on the equipped sword")
	for i in 9:
		Trade.upgrade(sword, hero, world)
	assert_eq(sword.upgrade, 10)
	assert_almost_eq(hero.stats.get_value(&"atk"), 22.0)
	assert_true(int(Trade.upgrade_cost(sword)["gold"]) > int(first["gold"]) * 10)
	assert_true(int(Trade.upgrade_cost(sword)["count"]) > int(first["count"]))


func test_upgrade_without_materials_fails() -> void:
	var hero := _hero()
	var world := WorldState.new()
	world.gold = 100000
	assert_true(Trade.upgrade(hero.inventory.weapon(), hero, world).begins_with("Needs"))
	assert_eq(hero.inventory.weapon().upgrade, 0)


func test_ember_charm_reaches_absorption_only_when_maxed() -> void:
	var hero := _hero()
	var charm := hero.inventory.add(_item(&"ember_charm"))
	hero.inventory.equip(charm, hero)
	charm.upgrade = 16
	hero.inventory.apply_all(hero)
	assert_almost_eq(hero.stats.get_value(&"fire_resist"), 1.0, 0.0001, "+16: immune")
	charm.upgrade = 17
	hero.inventory.apply_all(hero)
	assert_true(hero.stats.get_value(&"fire_resist") > 1.0, "+17: absorbs")


# --- combat -----------------------------------------------------------------------

func _dummy(stats: Dictionary = {}) -> EnemyDef:
	var e := EnemyDef.new()
	e.id = &"dummy"
	e.display_name = "Dummy"
	for k: StringName in {&"hp": 40, &"atk": 5, &"def": 0, &"spd": 10}:
		e.stats[k] = 40.0 if k == &"hp" else (5.0 if k == &"atk" else (0.0 if k == &"def" else 10.0))
	for k: StringName in stats:
		e.stats[k] = float(stats[k])
	e.attacks = [AttackDef.make("Bite", AttackDef.Type.NATURAL)] as Array[AttackDef]
	return e


func _first_hit(events: Array[Dictionary]) -> Dictionary:
	for e: Dictionary in events:
		if e["type"] in ["hit", "absorb", "dodge", "parry"]:
			return e
	return {}


func test_weapon_element_used_by_hero() -> void:
	var hero := _hero()
	hero.inventory.equip(hero.inventory.add(_item(&"ember_blade")), hero)
	var b := Battle.new(hero, [_dummy({&"fire_resist": -0.5})] as Array[EnemyDef], 1)
	var hit := _first_hit(b.step())
	assert_eq(hit["damage_type"], &"fire")
	assert_true(float(hit["damage"]) > 15.0, "weak to fire: 1.5× damage, got %s" % hit["damage"])


func test_unarmed_attacks_are_natural() -> void:
	var hero := _hero()
	hero.inventory.unequip(&"weapon", hero)
	var b := Battle.new(hero, [_dummy({&"parry_chance": 1.0})] as Array[EnemyDef], 1)
	assert_eq(_first_hit(b.step())["type"], "hit", "natural attacks can't be parried")
	var armed := Battle.new(_hero(), [_dummy({&"parry_chance": 1.0})] as Array[EnemyDef], 1)
	assert_eq(_first_hit(armed.step())["type"], "parry", "sword attacks can be")


func test_absorption_heals_enemies_too() -> void:
	var hero := _hero()
	hero.inventory.equip(hero.inventory.add(_item(&"ember_blade")), hero)
	var b := Battle.new(hero, [_dummy({&"fire_resist": 1.5})] as Array[EnemyDef], 1)
	b.enemies[0].hp = 10.0
	var hit := _first_hit(b.step())
	assert_eq(hit["type"], "absorb")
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


func test_potion_takes_the_hero_turn() -> void:
	var hero := _hero()
	hero.inventory.add(_item(&"potion"))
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


func test_drops_go_to_inventory() -> void:
	var hero := _hero()
	var e := _dummy()
	e.drops = [DropDef.make(&"wolf_pelt", 1.0, 2)] as Array[DropDef]
	var b := Battle.new(hero, [e] as Array[EnemyDef], 1)
	b.run_to_end()
	assert_true(b.won())
	assert_eq(hero.inventory.count(&"wolf_pelt"), 2)
	assert_eq(b.rewards["items"], {"Wolf Pelt": 2} as Dictionary[String, int])


func test_trade_actions_work_as_callables() -> void:
	# The trade scene stores actions as bound static Callables.
	var hero := _hero()
	var world := WorldState.new()
	world.gold = 100
	var action: Callable = Trade.buy.bind(_item(&"potion"), hero, world)
	assert_eq(action.call(), "")
	assert_eq(hero.inventory.count(&"potion"), 1)


func test_bag_excludes_equipped_gear() -> void:
	var hero := _hero()
	assert_eq(hero.inventory.bag_gear().size(), 0, "starting gear is all equipped")
	var iron := hero.inventory.add(_item(&"iron_sword"))
	assert_eq(hero.inventory.bag_gear(), [iron] as Array[GearPiece])
	hero.inventory.equip(iron, hero)
	assert_eq(hero.inventory.bag_gear().size(), 1, "the wooden sword moved to the bag")
	assert_eq(hero.inventory.bag_gear()[0].def.id, &"wooden_sword")


# --- Bartering (D-106) ----------------------------------------------------------------

func _trader() -> Hero:
	return (load("res://data/hero/starting_hero.tres") as HeroDef).create_hero()


func test_trading_teaches_bartering_by_gold() -> void:
	var hero := _trader()
	var world := WorldState.new()
	world.gold = 1000
	var skill := hero.get_skill(&"bartering")
	assert_eq(Trade.buy(_item(&"iron_sword"), hero, world), "")
	var after_sword := skill.xp + skill.level * 1000.0
	assert_true(after_sword > 0.0, "buying teaches")
	assert_eq(Trade.buy(_item(&"potion"), hero, world), "")
	assert_eq(Trade.sell_stack(&"potion", hero, world), "")
	assert_true(skill.xp + skill.level * 1000.0 > after_sword, "selling teaches too")


func test_bartering_improves_prices_but_selling_stays_below_buying() -> void:
	var hero := _trader()
	var sword := _item(&"iron_sword")
	assert_eq(Trade.buy_price(sword, hero), sword.value)
	assert_eq(Trade.sell_price(sword, 0, hero), int(sword.value * Trade.SELL_RATE))
	var skill := hero.get_skill(&"bartering")
	for level: int in [250, 1000, 100000]:
		skill.restore(level, 0.0, true)
		skill.apply_to(hero)
		var buy := Trade.buy_price(sword, hero)
		var sell := Trade.sell_price(sword, 0, hero)
		assert_true(buy < sword.value, "cheaper at %d" % level)
		assert_true(sell > int(sword.value * Trade.SELL_RATE), "sells for more at %d" % level)
		assert_true(sell < buy, "no buy-sell loop at %d" % level)
	assert_true(hero.stats.get_value(&"buy_discount") <= 0.3 + 0.0001)
	assert_true(hero.stats.get_value(&"sell_bonus") <= 0.15 + 0.0001)


func test_trade_reports_bartering_level_ups() -> void:
	var hero := _trader()
	var world := WorldState.new()
	world.gold = 100000
	var learned: Array[String] = []
	for i in 40:
		Trade.buy(_item(&"iron_sword"), hero, world, learned)
	assert_true(hero.get_skill(&"bartering").level > 0)
	assert_true(learned.size() > 0 and learned[0].begins_with("Bartering"))

