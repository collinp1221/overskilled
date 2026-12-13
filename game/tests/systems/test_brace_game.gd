extends TestCase


func _game(seed: int = 7) -> BraceGame:
	return BraceGame.new(BraceTuning.make_default(), seed, 0.0)


## A game with one strike of the given kind, landing at t = 1.
func _with_strike(duration: float = 0.0, sweep: Vector2 = Vector2.ZERO) -> Array:
	var g := _game()
	g.strikes.clear()
	g._next = 1000.0  # no planned strikes
	var s := BraceStrike.new()
	s.start = Vector2(640, 380)
	s.end = s.start + sweep
	s.impact_time = 1.0
	s.show_time = 0.0
	s.duration = duration
	g.strikes.append(s)
	return [g, s]


func test_a_brace_on_time_with_the_shield_there_is_perfect() -> void:
	var pair := _with_strike()
	var g: BraceGame = pair[0]
	var s: BraceStrike = pair[1]
	g.aim(s.start + Vector2(30, 0))
	g.press(0.98)
	g.update(1.0)
	assert_eq(s.result, BraceStrike.Result.PERFECT)


func test_a_brace_a_little_off_is_good() -> void:
	for t: float in [0.9, 1.1]:
		var pair := _with_strike()
		var g: BraceGame = pair[0]
		var s: BraceStrike = pair[1]
		g.aim(s.start)
		if t > 1.0:
			g.update(1.0)
		g.press(t)
		g.update(1.2)
		assert_eq(s.result, BraceStrike.Result.GOOD, "brace at %.2f" % t)


func test_no_brace_or_the_shield_elsewhere_ends_the_run() -> void:
	var pair := _with_strike()
	var g: BraceGame = pair[0]
	var s: BraceStrike = pair[1]
	g.aim(s.start)
	g.update(1.0 + g.tuning.good_window + 0.01)
	assert_eq(s.result, BraceStrike.Result.HIT, "the shield alone isn't a brace")
	assert_true(g.run.is_over)
	pair = _with_strike()
	g = pair[0]
	s = pair[1]
	g.aim(s.start + Vector2(300, 0))
	g.press(0.99)
	g.update(1.0)
	assert_eq(s.result, BraceStrike.Result.HIT)


func test_an_off_time_brace_fumbles_and_mashing_locks() -> void:
	var pair := _with_strike()
	var g: BraceGame = pair[0]
	var s: BraceStrike = pair[1]
	g.aim(s.start)
	g.press(0.75)  # near, too early
	assert_true(s.fumbled)
	g.release(0.76)
	g.press(0.99)
	g.update(1.0)
	assert_eq(s.result, BraceStrike.Result.HIT)
	pair = _with_strike()
	g = pair[0]
	g.press(0.2)  # nowhere near
	assert_true(g.is_locked(0.4))


func test_a_heavy_strike_must_be_held_to_its_end() -> void:
	var pair := _with_strike(0.6)
	var g: BraceGame = pair[0]
	var s: BraceStrike = pair[1]
	g.aim(s.start)
	g.press(0.99)
	g.update(1.0)
	assert_true(s.holding)
	g.update(1.3)
	g.release(1.35)  # too soon
	assert_eq(s.result, BraceStrike.Result.HIT)
	pair = _with_strike(0.6)
	g = pair[0]
	s = pair[1]
	g.aim(s.start)
	g.press(0.99)
	g.update(1.0)
	g.update(1.61)
	assert_eq(s.result, BraceStrike.Result.PERFECT, "held to the end")
	assert_true(g.run.score > g.tuning.points_perfect, "plus the hold bonus")


func test_a_sweep_must_be_followed() -> void:
	var pair := _with_strike(0.6, Vector2(200, 0))
	var g: BraceGame = pair[0]
	var s: BraceStrike = pair[1]
	g.aim(s.start)
	g.press(0.99)
	g.update(1.0)
	g.update(1.1)  # the strike moved 33 px; the shield stayed
	assert_eq(s.result, BraceStrike.Result.PENDING, "within the follow slack")
	g.update(1.5)
	assert_eq(s.result, BraceStrike.Result.HIT, "left behind")
	pair = _with_strike(0.6, Vector2(200, 0))
	g = pair[0]
	s = pair[1]
	g.aim(s.start)
	g.press(0.99)
	var t := 1.0
	while t < 1.62:
		g.aim(s.point(t))
		g.update(t)
		t += 0.02
	assert_eq(s.result, BraceStrike.Result.PERFECT, "followed to the end")


func test_strikes_land_inside_the_area_and_tiers_add_holds() -> void:
	var g := _game(3)
	g.update(40.0)
	for s: BraceStrike in g.strikes:
		assert_true(g.tuning.area.grow(1.0).has_point(s.start) and g.tuning.area.grow(1.0).has_point(s.end))
	var t := BraceTuning.make_default()
	assert_eq(t.tier_params(1).hold_chance, 0.0)
	assert_true(t.tier_params(4).hold_chance > 0.0)
	assert_true(t.tier_params(5).sweep_chance > 0.0)


func test_a_bot_survives_and_climbs_into_holds() -> void:
	var g := _game(11)
	var now := 0.0
	while now < 70.0 and not g.run.is_over:
		g.autoplay_step(now)
		g.update(now)
		now += 1.0 / 60.0
	assert_false(g.run.is_over, "the bot braces everything")
	assert_true(g.run.tier >= 4, "and reaches the heavy strikes (got %d)" % g.run.tier)
