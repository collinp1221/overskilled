extends TestCase


func _game(seed: int = 7) -> BoltDeflectionGame:
	return BoltDeflectionGame.new(BoltDeflectionTuning.make_default(), seed, 0.0)


## Plans the first volley and returns its first bolt.
func _first(g: BoltDeflectionGame) -> Bolt:
	g.update(0.0)
	return g.bolts[0]


## Deflects `b` with a click `offset` from its impact, and lets it fly home.
func _deflect(g: BoltDeflectionGame, b: Bolt, offset: float = -0.02) -> void:
	g.move_shield(b.intercept)
	if offset > 0.0:
		g.update(b.impact_time)
	g.click(b.impact_time + offset)
	g.update(b.impact_time + maxf(offset, 0.0))
	g.update(b.impact_time + g.tuning.return_time + 0.15)


func test_bolts_fly_from_a_lit_emitter_at_a_ward() -> void:
	var g := _game()
	var b := _first(g)
	assert_true(b.emitter in g.active_emitters())
	assert_almost_eq(b.intercept.distance_to(g.ward_positions[b.ward]), g.tuning.guard_distance, 0.01,
		"met just in front of its ward")


func test_a_click_close_to_impact_is_a_perfect_deflect() -> void:
	var g := _game()
	var b := _first(g)
	g.move_shield(b.intercept + Vector2(30, 0))  # anywhere over the intercept
	g.click(b.impact_time - 0.03)
	g.update(b.impact_time)
	assert_eq(b.result, Bolt.Result.PERFECT)
	assert_eq(g.run.streak, g.tuning.rules.perfect_weight, "a perfect counts double")


func test_a_click_in_the_wider_window_is_a_plain_deflect() -> void:
	for offset: float in [-0.1, 0.1]:
		var g := _game()
		var b := _first(g)
		_deflect(g, b, offset)
		assert_eq(b.result, Bolt.Result.DEFLECTED, "click at %+.2f s" % offset)
		assert_eq(g.run.streak, 1)


func test_a_deflect_strikes_its_emitter() -> void:
	var g := _game()
	var b := _first(g)
	g.move_shield(b.intercept)
	g.click(b.impact_time - 0.02)
	g.update(b.impact_time)
	assert_eq(g.emitter_hp[b.emitter], g.tuning.emitter_hp, "still in flight")
	g.update(b.impact_time + g.tuning.return_time + 0.01)
	assert_eq(g.emitter_hp[b.emitter], g.tuning.emitter_hp - 1)


func test_every_bolt_needs_a_click() -> void:
	var g := _game()
	var b := _first(g)
	g.move_shield(b.intercept)
	g.update(b.impact_time)
	assert_eq(b.result, Bolt.Result.PENDING, "a late click can still save it")
	g.update(b.impact_time + g.tuning.good_window + 0.01)
	assert_eq(b.result, Bolt.Result.HIT, "the shield alone doesn't stop it")
	assert_false(g.ward_intact[b.ward])
	assert_true(g.run.is_over, "one broken ward ends the run (D-160)")


func test_the_shield_elsewhere_lets_it_through() -> void:
	var g := _game()
	var b := _first(g)
	g.move_shield(b.intercept + Vector2(300, 0))
	g.click(b.impact_time - 0.02)
	g.update(b.impact_time)
	assert_eq(b.result, Bolt.Result.HIT)
	assert_true(g.run.is_over)


func test_a_mistimed_click_fumbles_the_bolt() -> void:
	var g := _game()
	var b := _first(g)
	g.move_shield(b.intercept)
	g.click(b.impact_time - 0.25)  # near, but too early
	assert_true(b.fumbled)
	assert_false(g.is_locked(b.impact_time - 0.2), "not a whiff")
	g.click(b.impact_time - 0.02)  # a second try at the same bolt doesn't count
	g.update(b.impact_time)
	assert_eq(b.result, Bolt.Result.HIT)


func test_clicking_with_no_bolt_near_locks_clicks() -> void:
	var g := _game()
	var b := _first(g)
	g.move_shield(b.intercept)
	g.click(b.impact_time - 0.8)
	assert_true(g.is_locked(b.impact_time - 0.6))
	assert_false(g.is_locked(b.impact_time - 0.3), "only briefly")
	g.click(b.impact_time - 0.02)
	g.update(b.impact_time)
	assert_eq(b.result, Bolt.Result.PERFECT)


func test_cracking_an_emitter_darkens_it_and_scores() -> void:
	var g := _game(5)
	var b := _first(g)
	g.emitter_hp[b.emitter] = 1
	var score := g.run.score
	_deflect(g, b)
	assert_true(g.is_dark(b.emitter, b.impact_time + 1.0), "goes dark")
	assert_true(g.run.score > score + g.tuning.points_perfect, "crack bonus")
	assert_eq(g.ward_intact.count(true), BoltDeflectionGame.WARD_COUNT)
	g.update(b.impact_time + g.tuning.rekindle_time + 1.0)
	assert_eq(g.emitter_hp[b.emitter], g.tuning.emitter_hp, "rekindles at full strength")


func test_dark_emitters_dont_fire() -> void:
	var g := _game()
	var lit := g.active_emitters()
	for e: int in lit.slice(1):
		g.emitter_hp[e] = 0
		g.emitter_dark_until[e] = 100.0
	g.update(30.0)
	for b: Bolt in g.bolts:
		assert_eq(b.emitter, lit[0])


func test_tiers_light_more_emitters_then_volleys() -> void:
	var t := BoltDeflectionTuning.make_default()
	assert_eq(t.rules.starting_lives, 1, "one life")
	assert_eq(t.tier_params(1).emitters, 2)
	assert_true(t.tier_params(3).emitters > t.tier_params(1).emitters)
	assert_true(t.tier_params(4).max_volley >= 2)
	var far := t.tier_params(30)
	assert_true(far.interval >= t.min_interval and far.travel_time >= t.min_travel, "floors hold")


func test_a_bot_that_guards_survives_and_climbs() -> void:
	var g := _game(11)
	var now := 0.0
	while now < 60.0 and not g.run.is_over:
		g.autoplay_step(now)
		g.update(now)
		now += 1.0 / 60.0
	assert_false(g.run.is_over, "the bot deflects everything")
	assert_true(g.run.tier >= 3, "and climbs tiers (got %d)" % g.run.tier)
