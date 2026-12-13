extends TestCase


func _game(seed: int = 7) -> BoltDeflectionGame:
	return BoltDeflectionGame.new(BoltDeflectionTuning.make_default(), seed, 0.0)


## Plans the first volley and returns its first bolt.
func _first(g: BoltDeflectionGame) -> Bolt:
	g.update(0.0)
	return g.bolts[0]


func test_a_covered_bolt_is_blocked() -> void:
	var g := _game()
	var b := _first(g)
	g.aim(b.angle + deg_to_rad(20.0))
	g.update(b.impact_time)
	assert_eq(b.result, Bolt.Result.PENDING, "waits out the late click window")
	g.update(b.impact_time + 0.1)
	assert_eq(b.result, Bolt.Result.BLOCKED)
	assert_eq(g.run.hits, 1)
	assert_false(g.run.is_over)


func test_an_uncovered_bolt_ends_the_run() -> void:
	var g := _game()
	var b := _first(g)
	g.aim(b.angle + PI)
	g.update(b.impact_time)
	assert_eq(b.result, Bolt.Result.HIT)
	assert_true(g.run.is_over, "one life (D-073)")


func test_a_click_just_before_impact_deflects() -> void:
	var g := _game()
	var b := _first(g)
	g.aim(b.angle)
	g.click(b.impact_time - 0.05)
	g.update(b.impact_time)
	assert_eq(b.result, Bolt.Result.DEFLECTED)
	assert_eq(g.run.streak, g.tuning.rules.perfect_weight, "a perfect counts double")


func test_a_click_just_after_a_block_deflects_too() -> void:
	var g := _game()
	var b := _first(g)
	g.aim(b.angle)
	g.update(b.impact_time + 0.01)
	g.click(b.impact_time + 0.03)
	assert_eq(b.result, Bolt.Result.DEFLECTED)


func test_a_click_with_the_shield_elsewhere_doesnt_save_you() -> void:
	var g := _game()
	var b := _first(g)
	g.aim(b.angle + PI)
	g.click(b.impact_time - 0.05)
	g.update(b.impact_time)
	assert_eq(b.result, Bolt.Result.HIT)


func test_spamming_clicks_locks_them() -> void:
	var g := _game()
	var b := _first(g)
	g.aim(b.angle)
	g.click(b.impact_time - 0.3)  # too early: a whiff
	assert_true(g.is_locked(b.impact_time - 0.05))
	g.click(b.impact_time - 0.05)  # locked: doesn't count
	g.update(b.impact_time + 0.1)
	assert_eq(b.result, Bolt.Result.BLOCKED, "blocked, not deflected")


func test_volleys_come_in_later_tiers() -> void:
	var t := BoltDeflectionTuning.make_default()
	assert_eq(t.tier_params(1).max_volley, 1)
	assert_true(t.tier_params(4).max_volley >= 2)
	var far := t.tier_params(30)
	assert_true(far.interval >= t.min_interval and far.travel_time >= t.min_travel, "floors hold")


func test_bolts_never_overlap_their_warning_too_tightly() -> void:
	var g := _game(3)
	g.run.tier = 6
	g._on_tier_changed(6)
	g.update(20.0)
	var last := -INF
	for b: Bolt in g.bolts:
		assert_true(b.impact_time - last >= g.tuning.tier_params(6).volley_gap - 0.0001)
		last = b.impact_time


func test_a_bot_that_aims_survives_and_scores() -> void:
	var g := _game(11)
	var now := 0.0
	while now < 60.0 and not g.run.is_over:
		g.autoplay_step(now)
		g.update(now)
		now += 1.0 / 60.0
	assert_false(g.run.is_over, "the bot keeps the shield on target")
	assert_true(g.run.tier >= 3, "and climbs tiers (got %d)" % g.run.tier)
