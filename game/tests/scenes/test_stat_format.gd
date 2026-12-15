extends TestCase


func test_names() -> void:
	assert_eq(StatFormat.stat_name(&"atk"), "ATK")
	assert_eq(StatFormat.stat_name(&"dodge_chance"), "Dodge Chance")
	assert_eq(StatFormat.stat_name(&"some_new_stat"), "Some New Stat")


func test_numbers() -> void:
	assert_eq(StatFormat.value(&"atk", 27.6), "27.6")
	assert_eq(StatFormat.value(&"atk", 10.0), "10")
	assert_eq(StatFormat.value(&"spd", 0.05), "0.05", "small plain numbers are not percentages")
	assert_eq(StatFormat.value(&"dodge_chance", 0.1204), "12.04%")
	assert_eq(StatFormat.delta(&"atk", 4.6), "+4.6")
	assert_eq(StatFormat.delta(&"def", -1.0), "-1")
	assert_eq(StatFormat.delta(&"fire_resist", 0.004), "+0.4%")
	assert_eq(StatFormat.factor(1.5), "x1.5")
	assert_eq(StatFormat.value(&"perfect_strike_bonus", 1.0), "100%")
	assert_eq(StatFormat.delta(&"parry_chance", 0.00025), "+0.025%", "tiny steps keep their digits")
	assert_eq(StatFormat.num(0.0), "0")


func test_slayer_bonuses_read_as_damage_to_a_family() -> void:
	# The skill is "Beast Slayer"; its bonus says what it does.
	assert_eq(StatFormat.stat_name(&"beast_slayer"), "Damage to Beasts")
	assert_eq("%s %s" % [StatFormat.delta(&"plant_slayer", 0.011), StatFormat.stat_name(&"plant_slayer")],
		"+1.1% Damage to Plants")
