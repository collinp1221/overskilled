extends TestCase


func _game(seed: int = 7) -> BoltDeflectionGame:
	return BoltDeflectionGame.new(BoltDeflectionTuning.make_default(), seed, 0.0)


## Plans the first volley and returns its first bolt.
func _first(g: BoltDeflectionGame) -> Bolt:
	g.update(0.0)
	return g.bolts[0]


## Deflects `b` cleanly and lets it fly home.
func _deflect(g: BoltDeflectionGame, b: Bolt) -> void:
	g.move_shield(b.intercept)
	g.click(b.impact_time - 0.03)
	g.update(b.impact_time)
	g.update(b.impact_time + g.tuning.return_time + 0.01)


func test_bolts_fly_from_a_lit_emitter_at_a_ward() -> void:
	var g := _game()
	var b := _first(g)
	assert_true(b.emitter in g.active_emitters())
	assert_almost_eq(b.intercept.distance_to(g.ward_positions[b.ward]), g.tuning.guard_distance, 0.01,
		"met just in front of its ward")


func test_the_shield_over_the_intercept_blocks() -> void:
	var g := _game()
	var b := _first(g)
	g.move_shield(b.intercept + Vector2(30, 0))
	g.update(b.impact_time)
	assert_eq(b.result, Bolt.Result.PENDING, "waits out the late click window")
	g.update(b.impact_time + 0.1)
	assert_eq(b.result, Bolt.Result.BLOCKED)
	assert_eq(g.run.hits, 1)


func test_a_bolt_that_gets_through_breaks_its_ward() -> void:
	var g := _game()
	var b := _first(g)
	g.move_shield(b.intercept + Vector2(300, 0))
	g.update(b.impact_time)
	assert_eq(b.result, Bolt.Result.HIT)
	assert_false(g.ward_intact[b.ward])
	assert_eq(g.run.lives, BoltDeflectionGame.WARD_COUNT - 1)
	assert_false(g.run.is_over, "the other wards still stand")


func test_losing_every_ward_ends_the_run() -> void:
	var g := _game()
	g.move_shield(Vector2(-1000, -1000))
	var now := 0.0
	while not g.run.is_over and now < 60.0:
		g.update(now)
		now += 0.05
	assert_true(g.run.is_over)
	assert_eq(g.ward_intact.count(true), 0)


func test_a_click_just_in_time_deflects_back_at_the_emitter() -> void:
	var g := _game()
	var b := _first(g)
	g.move_shield(b.intercept)
	g.click(b.impact_time - 0.05)
	g.update(b.impact_time)
	assert_eq(b.result, Bolt.Result.DEFLECTED)
	assert_eq(g.run.streak, g.tuning.rules.perfect_weight, "a perfect counts double")
	assert_eq(g.emitter_hp[b.emitter], g.tuning.emitter_hp, "still in flight")
	g.update(b.impact_time + g.tuning.return_time + 0.01)
	assert_eq(g.emitter_hp[b.emitter], g.tuning.emitter_hp - 1, "struck its emitter")


func test_a_click_just_after_a_block_deflects_too() -> void:
	var g := _game()
	var b := _first(g)
	g.move_shield(b.intercept)
	g.update(b.impact_time + 0.01)
	g.click(b.impact_time + 0.03)
	assert_eq(b.result, Bolt.Result.DEFLECTED)


func test_a_click_with_the_shield_elsewhere_doesnt_save_the_ward() -> void:
	var g := _game()
	var b := _first(g)
	g.move_shield(b.intercept + Vector2(300, 0))
	g.click(b.impact_time - 0.05)
	g.update(b.impact_time)
	assert_eq(b.result, Bolt.Result.HIT)


func test_clicking_with_no_bolt_near_locks_clicks() -> void:
	var g := _game()
	var b := _first(g)
	g.move_shield(b.intercept)
	g.click(b.impact_time - 0.8)  # nowhere near: a whiff
	assert_true(g.is_locked(b.impact_time - 0.5))
	assert_false(g.is_locked(b.impact_time - 0.3), "only briefly")


func test_a_slightly_early_click_costs_only_that_deflect() -> void:
	var g := _game()
	var b := _first(g)
	g.move_shield(b.intercept)
	g.click(b.impact_time - 0.25)  # early, but near the bolt
	assert_true(b.missed_click)
	assert_false(g.is_locked(b.impact_time - 0.2), "no lockout")
	g.click(b.impact_time - 0.05)  # a second try at the same bolt doesn't count
	g.update(b.impact_time + 0.2)
	assert_eq(b.result, Bolt.Result.BLOCKED, "blocked, not deflected")
	assert_false(g.run.is_over)


func test_the_deflect_window_spans_impact() -> void:
	for offset: float in [-0.12, 0.0, 0.07]:
		var g := _game()
		var b := _first(g)
		g.move_shield(b.intercept)
		if offset > 0.0:
			g.update(b.impact_time)
		g.click(b.impact_time + offset)
		g.update(b.impact_time + 0.2)
		assert_eq(b.result, Bolt.Result.DEFLECTED, "click at %+.2f s" % offset)


func test_cracking_an_emitter_mends_a_ward_and_darkens_it() -> void:
	var g := _game(5)
	var b := _first(g)
	g.move_shield(b.intercept + Vector2(300, 0))
	g.update(b.impact_time)  # breaks b's ward
	var broken := b.ward
	assert_false(g.ward_intact[broken])
	var e := b.emitter
	g.emitter_hp[e] = 1
	# One more bolt from the same emitter, at a ward still standing.
	var next := Bolt.new()
	next.emitter = e
	next.ward = g.ward_intact.find(true)
	next.origin = g.emitter_positions[e]
	next.intercept = g.ward_positions[next.ward]
	next.spawn_time = b.impact_time
	next.impact_time = b.impact_time + 0.5
	g.bolts.push_front(next)
	var score := g.run.score
	_deflect(g, next)
	assert_true(g.ward_intact[broken], "a cracked emitter mends the last broken ward")
	assert_eq(g.run.lives, BoltDeflectionGame.WARD_COUNT)
	assert_true(g.is_dark(e, next.impact_time + 1.0), "goes dark")
	assert_true(g.run.score > score + g.tuning.points_deflect, "crack bonus")
	g.update(next.impact_time + g.tuning.rekindle_time + 1.0)
	assert_eq(g.emitter_hp[e], g.tuning.emitter_hp, "rekindles at full strength")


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
	assert_false(g.run.is_over, "the bot keeps the wards standing")
	assert_true(g.run.tier >= 3, "and climbs tiers (got %d)" % g.run.tier)
