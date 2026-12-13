extends TestCase


func _hero() -> Hero:
	var hero := Hero.new()
	hero.stats.add_stat(&"atk", 10.0)
	hero.stats.add_stat(&"hp", 100.0)
	var d := SkillDef.new()
	d.id = &"swordplay"
	d.display_name = "Swordplay"
	d.xp_base = 100.0
	d.xp_growth = 1.0
	d.effects = [StatGrant.make(&"atk", 0.5), AbilityUnlock.make(&"cleave", 3)] as Array[SkillEffect]
	hero.add_skill(d)
	var hidden := SkillDef.new()
	hidden.id = &"secret"
	hidden.starts_hidden = true
	hidden.discovery_text = "Something stirs..."
	hero.add_skill(hidden)
	hero.open_mechanic(Hero.FOCUS)  # so Cleave's unlock shows (D-178)
	return hero


# --- XpGain -------------------------------------------------------------------

func test_skill_gain_from_snapshot() -> void:
	var hero := _hero()
	hero.train(&"swordplay", 50.0)
	var snap := XpGain.snapshot(hero)
	hero.train(&"swordplay", 375.0)  # 0.5 → 4.25
	var gains := XpGain.since(hero, snap)
	assert_eq(gains.size(), 1, "only the skill that moved")
	var g := gains[0]
	assert_eq(g.label, "Swordplay")
	assert_almost_eq(g.start_progress(), 0.5)
	assert_almost_eq(g.end_progress(), 4.25)
	assert_eq(g.levels_gained(), 4)
	var stats := g.stat_gains(4)
	assert_eq(stats.size(), 1)
	assert_almost_eq(float(stats[0]["delta"]), 2.0)
	assert_eq(g.milestones.size(), 1, "Cleave at level 3 was crossed")
	assert_eq(int(g.milestones[0]["level"]), 3)


func test_milestone_already_passed_is_not_shown() -> void:
	var hero := _hero()
	hero.train(&"swordplay", 400.0)
	var snap := XpGain.snapshot(hero)
	hero.train(&"swordplay", 100.0)
	assert_eq(XpGain.since(hero, snap)[0].milestones.size(), 0)


func test_nothing_moved_means_no_bars() -> void:
	var hero := _hero()
	var snap := XpGain.snapshot(hero)
	assert_eq(XpGain.since(hero, snap).size(), 0)


func test_hidden_skill_shows_once_discovered() -> void:
	var hero := _hero()
	var snap := XpGain.snapshot(hero)
	var secret := hero.get_skill(&"secret")
	hero.train(&"secret", 10.0)
	assert_eq(XpGain.since(hero, snap).size(), 0, "still hidden")
	secret.discovered = true
	var gains := XpGain.since(hero, snap)
	assert_eq(gains.size(), 1)
	assert_true(gains[0].discovered, "new since the snapshot: marked on the result screen (D-140)")
	assert_eq(gains[0].discovery_text, "Something stirs...", "its flavour line comes along (D-141)")
	var again := XpGain.snapshot(hero)
	hero.train(&"secret", 10.0)
	assert_false(XpGain.since(hero, again)[0].discovered, "already known")


# --- XpBarTimeline ------------------------------------------------------------

func test_partial_fill_without_level_up() -> void:
	var tl := XpBarTimeline.new(3.2, 3.7)
	assert_almost_eq(tl.progress_at(0.0), 3.2)
	assert_almost_eq(tl.progress_at(tl.duration()), 3.7)
	assert_true(tl.progress_at(tl.duration() * 0.5) > 3.45, "eases out: past halfway at half time")


func test_progress_is_monotonic_and_crosses_every_level() -> void:
	var tl := XpBarTimeline.new(2.4, 22.6)
	var last := 2.4
	var crossed := 0
	var t := 0.0
	while t <= tl.duration():
		var p := tl.progress_at(t)
		assert_true(p >= last - 0.00001, "monotonic at %f" % t)
		crossed += floori(p) - floori(last)
		last = p
		t += 0.001
	assert_eq(crossed, 20)
	assert_almost_eq(tl.progress_at(tl.duration() + 1.0), 22.6)


func test_bars_accelerate() -> void:
	var tl := XpBarTimeline.new(0.0, 10.0)
	var first := _time_to_reach(tl, 1.0)
	var second := _time_to_reach(tl, 2.0) - first
	var ninth := _time_to_reach(tl, 9.0) - _time_to_reach(tl, 8.0)
	assert_true(second < first, "second bar faster than the first")
	assert_true(ninth < second, "later bars faster still")


func test_huge_gains_stay_short() -> void:
	var tl := XpBarTimeline.new(0.5, 5000.5)
	assert_true(tl.duration() <= XpBarTimeline.MAX_LEVEL_UP_TIME + XpBarTimeline.LAST_FILL + 0.01,
		"5000 levels in %f s" % tl.duration())
	assert_almost_eq(tl.progress_at(tl.duration()), 5000.5)


func test_ends_exactly_on_a_level() -> void:
	var tl := XpBarTimeline.new(1.0, 4.0)
	assert_almost_eq(tl.progress_at(tl.duration()), 4.0)
	assert_true(tl.progress_at(tl.duration() - 0.01) < 4.0)


func _time_to_reach(tl: XpBarTimeline, p: float) -> float:
	var t := 0.0
	while tl.progress_at(t) < p and t < 100.0:
		t += 0.001
	return t


func test_focus_abilities_stay_quiet_until_focus_opens() -> void:
	# D-178: Power Strike comes with Swordplay 1, but arc 1 doesn't announce what it can't use.
	var hero := (load("res://data/hero/starting_hero.tres") as HeroDef).create_hero()
	hero.train(&"swordplay", 50.0)
	var closed := XpGain.for_skill(hero.get_skill(&"swordplay"), 0, 0.0, hero)
	assert_true(hero.get_skill_level(&"swordplay") >= 1)
	assert_false(closed.milestones.any(func(m: Dictionary) -> bool: return String(m["text"]).contains("Power Strike")))
	hero.open_mechanic(Hero.FOCUS)
	var open := XpGain.for_skill(hero.get_skill(&"swordplay"), 0, 0.0, hero)
	assert_true(open.milestones.any(func(m: Dictionary) -> bool: return String(m["text"]).contains("Power Strike")))
