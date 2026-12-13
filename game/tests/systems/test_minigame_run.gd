extends TestCase


func _rules() -> MinigameRules:
	var r := MinigameRules.new()
	r.starting_lives = 3
	r.max_lives = 3
	r.hits_per_tier = PackedInt32Array([5, 3])
	r.tier_value_step = 0.5
	r.multiplier_thresholds = PackedInt32Array([2, 4])
	r.multiplier_step_after_last = 3
	r.xp_rate = 0.1
	return r


func test_multiplier_steps() -> void:
	var r := _rules()
	assert_eq(r.multiplier_for_streak(0), 1)
	assert_eq(r.multiplier_for_streak(2), 2)
	assert_eq(r.multiplier_for_streak(4), 3)
	assert_eq(r.multiplier_for_streak(7), 4)  # past the last threshold: +1 every 3


func test_miss_drops_one_multiplier_step() -> void:
	var r := _rules()
	assert_eq(r.multiplier_for_streak(r.streak_after_miss(5)), 2)
	assert_eq(r.streak_after_miss(3), 0)


func test_hit_uses_current_multiplier_and_tier_value() -> void:
	var run := MinigameRun.new(_rules())
	assert_almost_eq(run.record_hit(10.0), 10.0)
	assert_almost_eq(run.record_hit(10.0), 10.0)
	assert_almost_eq(run.record_hit(10.0), 20.0)  # streak 2 → x2
	assert_almost_eq(run.score, 40.0)


func test_tier_advances_and_regains_life() -> void:
	var r := _rules()
	r.tiers_per_life = 1
	var run := MinigameRun.new(r)
	run.record_miss()
	assert_eq(run.lives, 2)
	for i in 5:
		run.record_hit(1.0)
	assert_eq(run.tier, 2)
	assert_eq(run.lives, 3)
	assert_almost_eq(run.get_tier_value(), 1.5)


func test_lives_come_back_only_every_few_tiers() -> void:
	var r := _rules()
	r.tiers_per_life = 3
	var run := MinigameRun.new(r)
	run.record_miss()
	var lives_at_tier: Dictionary[int, int] = {}
	for i in 5 + 3 * 5:
		run.record_hit(1.0)
		lives_at_tier[run.tier] = run.lives
	assert_eq(lives_at_tier[2], 2)
	assert_eq(lives_at_tier[3], 2)
	assert_eq(lives_at_tier[4], 3, "tier 4 gives the life back")
	assert_false(r.regains_life_at(1))
	assert_true(r.regains_life_at(7))
	r.tiers_per_life = 0
	assert_false(r.regains_life_at(4))


func test_perfect_counts_double_for_streak_and_tier() -> void:
	var r := _rules()
	r.perfect_weight = 2
	var run := MinigameRun.new(r)
	run.record_hit(1.0, true)
	assert_eq(run.streak, 2)
	assert_eq(run.get_multiplier(), 2, "a perfect reaches the first threshold (2)")
	run.record_hit(1.0, true)
	run.record_hit(1.0, true)  # 6 tier hits, 5 needed for tier 2
	assert_eq(run.tier, 2)
	assert_eq(run.tier_hits, 1, "the overshoot carries over")
	assert_eq(run.hits, 3)


func test_hits_per_tier_list_repeats_last() -> void:
	var r := _rules()
	assert_eq(r.hits_for_tier(1), 5)
	assert_eq(r.hits_for_tier(2), 3)
	assert_eq(r.hits_for_tier(9), 3)
	var run := MinigameRun.new(r)
	for i in 8:
		run.record_hit(1.0)
	assert_eq(run.tier, 3)


func test_run_ends_when_out_of_lives() -> void:
	var run := MinigameRun.new(_rules())
	var ended := [false]
	run.ended.connect(func(_s: float) -> void: ended[0] = true)
	run.record_miss()
	run.record_miss()
	assert_false(run.is_over)
	run.record_miss()
	assert_true(run.is_over)
	assert_true(ended[0])
	assert_almost_eq(run.record_hit(10.0), 0.0, 0.0001, "no scoring after the end")


func test_xp_from_score() -> void:
	var run := MinigameRun.new(_rules())
	run.record_hit(50.0)
	assert_almost_eq(run.get_xp(), 5.0)


func test_a_bonus_scores_without_touching_the_streak() -> void:
	var rules := MinigameRules.new()
	var run := MinigameRun.new(rules)
	run.record_hit(10.0)
	var streak := run.streak
	var tier_hits := run.tier_hits
	assert_almost_eq(run.add_bonus(30.0), 30.0)
	assert_eq(run.streak, streak)
	assert_eq(run.tier_hits, tier_hits)


func test_a_life_can_be_regained_up_to_the_max() -> void:
	var rules := MinigameRules.new()
	rules.starting_lives = 3
	rules.max_lives = 3
	var run := MinigameRun.new(rules)
	assert_false(run.regain_life(), "already full")
	run.record_miss()
	assert_true(run.regain_life())
	assert_eq(run.lives, 3)
