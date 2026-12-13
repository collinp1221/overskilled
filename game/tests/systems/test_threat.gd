extends TestCase


func _hero() -> Hero:
	var hero := (load("res://data/hero/starting_hero.tres") as HeroDef).create_hero()
	hero.heal_full()
	return hero


func test_a_slime_is_negligible_and_the_rootwarden_severe_for_a_new_hero() -> void:
	var hero := _hero()
	assert_eq(Threat.assess(hero, ["slime"] as Array[String])["level"], Threat.Level.NEGLIGIBLE)
	assert_eq(Threat.assess(hero, ["rootwarden"] as Array[String])["level"], Threat.Level.SEVERE)


func test_assessing_leaves_the_hero_untouched() -> void:
	var hero := _hero()
	hero.hp = 40.0
	var before := hero.to_save()
	Threat.assess(hero, ["wolf", "bat"] as Array[String])
	assert_almost_eq(hero.hp, 40.0)
	assert_eq(hero.to_save(), before, "no XP, discoveries or loot from a simulated fight")


func test_levels_by_win_rate() -> void:
	assert_eq(Threat.level_for(1.0, 0.9), Threat.Level.NEGLIGIBLE)
	assert_eq(Threat.level_for(1.0, 0.5), Threat.Level.LOW)
	assert_eq(Threat.level_for(0.7, 0.5), Threat.Level.MODERATE)
	assert_eq(Threat.level_for(0.3, 0.5), Threat.Level.HIGH)
	assert_eq(Threat.level_for(0.1, 0.5), Threat.Level.SEVERE)
