extends TestCase


func _rules() -> MinigameRules:
	var r := MinigameRules.new()
	r.starting_lives = 1
	r.max_lives = 1
	r.hits_per_tier = PackedInt32Array([2])
	return r


func _run(hits: int) -> MinigameRun:
	var run := MinigameRun.new(_rules())
	for i in hits:
		run.record_hit(10.0)
	run.record_miss()
	return run


func test_runs_are_banked() -> void:
	var s := TrainingSession.new()
	var a := _run(5)
	var b := _run(1)
	s.add_run(a)
	s.add_run(b)
	assert_eq(s.runs, 2)
	assert_almost_eq(s.total_xp, a.get_xp() + b.get_xp())
	assert_almost_eq(s.total_score, a.score + b.score)
	assert_eq(s.best_tier, a.tier)
	assert_almost_eq(s.best_score, a.score)


func test_xp_so_far_counts_the_live_run() -> void:
	var s := TrainingSession.new()
	s.add_run(_run(3))
	var live := MinigameRun.new(_rules())
	live.record_hit(10.0)
	assert_almost_eq(s.xp_so_far(live), s.total_xp + live.get_xp())


func test_finish_trains_the_skill_once() -> void:
	var hero := (load("res://data/hero/starting_hero.tres") as HeroDef).create_hero()
	var s := TrainingSession.new()
	for i in 4:
		s.add_run(_run(20))
	var gain := s.finish(hero, &"swordplay")
	assert_true(hero.get_skill(&"swordplay").level > 0)
	assert_eq(gain.from_level, 0)
	assert_eq(gain.to_level, hero.get_skill(&"swordplay").level, "one bar animation for the whole session")


# --- placeholder minigame (D-108) ------------------------------------------------------

func test_placeholder_training_grants_exact_levels() -> void:
	var hero := (load("res://data/hero/starting_hero.tres") as HeroDef).create_hero()
	var skill := hero.get_skill(&"shieldwork")
	var before := skill.level
	var block_before := hero.stats.get_value(&"block_reduction")
	assert_eq(PlaceholderTraining.grant_levels(hero, &"shieldwork"), PlaceholderTraining.LEVELS_PER_PRESS)
	assert_eq(skill.level, before + PlaceholderTraining.LEVELS_PER_PRESS)
	assert_true(skill.discovered)
	assert_true(hero.stats.get_value(&"block_reduction") > block_before, "its effects apply")
