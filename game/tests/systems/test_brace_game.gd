extends TestCase


func _game(seed: int = 7) -> BraceGame:
	return BraceGame.new(BraceTuning.make_default(), seed, 0.0)


## A game with one strike of the given kind, landing at t = 1.
func _with_strike(duration: float = 0.0, sweep: Vector2 = Vector2.ZERO) -> Array:
	var g := _game()
	g.strikes.clear()
	g._grid_end = 1000.0  # no planned strikes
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


func test_strikes_land_inside_the_area() -> void:
	var g := _game(3)
	for tier in [1, 3, 5, 7]:
		g._on_tier_changed(tier)
		g.update(tier * 20.0)
	for s: BraceStrike in g.strikes:
		assert_true(g.tuning.area.grow(1.0).has_point(s.start) and g.tuning.area.grow(1.0).has_point(s.end))


func test_blows_land_on_the_beat_grid() -> void:
	var g := _game(5)
	g._on_tier_changed(3)
	g.update(30.0)
	var half := g.beat_length() / 2.0
	var first := g.strikes[0].impact_time
	for s: BraceStrike in g.strikes:
		var steps := (s.impact_time - first) / half
		assert_almost_eq(steps, roundf(steps), 0.001, "on a half-beat")


func test_a_phrase_sets_the_rhythm_and_the_hold_lengths() -> void:
	var g := _game()
	var t := BraceTier.make(120.0, ["x.h---s-"], ["line"])
	g._tier = t
	g.strikes.clear()
	var start := g._grid_end
	g._plan_phrase()
	assert_eq(g.strikes.size(), 3)
	assert_almost_eq(g.strikes[0].impact_time, start)
	assert_almost_eq(g.strikes[1].impact_time, start + 0.5, 0.0001, "two half-beats on (120 BPM)")
	assert_almost_eq(g.strikes[1].duration, 0.75, 0.0001, "h--- holds three half-beats")
	assert_false(g.strikes[1].is_sweep())
	assert_true(g.strikes[2].is_sweep())
	assert_almost_eq(g.strikes[2].duration, 0.25, 0.0001)
	assert_almost_eq(g._grid_end, start + (4 + t.rest_beats) * 0.5, 0.0001, "4 beats, then the rest")


func test_the_construct_stomps_every_beat_from_the_count_in() -> void:
	var g := _game()
	var stomps: Array[int] = []
	g.beat.connect(func(i: int) -> void: stomps.append(i))
	g.update(g.tuning.count_in_beats * g.beat_length() - 0.01)
	assert_eq(stomps.size(), g.tuning.count_in_beats, "the count-in")
	assert_true(g.strikes[0].impact_time >= g.tuning.count_in_beats * g.beat_length() - 0.001,
		"the first blow comes after it")


func test_tiers_speed_up_and_add_holds_and_sweeps() -> void:
	var t := BraceTuning.make_default()
	assert_false("h" in "".join(t.tier_params(1).phrases))
	assert_true("h" in "".join(t.tier_params(4).phrases))
	assert_true("s" in "".join(t.tier_params(5).phrases))
	assert_true(t.tier_params(7).bpm > t.tier_params(1).bpm)
	var far := t.tier_params(40)
	assert_true(far.bpm <= t.max_bpm, "the tempo caps")


func test_rings_take_beats_and_never_less_than_the_floor() -> void:
	var g := _game()
	assert_almost_eq(g.warning(), g._tier.warning_beats * g.beat_length(), 0.0001)
	g._tier = BraceTier.make(400.0, ["x"], ["line"])
	assert_almost_eq(g.warning(), g.tuning.min_warning, 0.0001)


func test_a_new_tempo_gets_its_own_count_in() -> void:
	var g := _game()
	g._plan_phrase()  # a phrase at tier 1's tempo
	var changes: Array[float] = []
	g.tempo_changed.connect(func(bpm: float) -> void: changes.append(bpm))
	var faster := BraceTier.make(g._tier.bpm + 30.0, ["x..."], ["line"])
	g._tier = faster
	g.strikes.clear()
	var from := g._grid_end
	g._plan_phrase()
	assert_eq(changes, [faster.bpm] as Array[float])
	assert_almost_eq(g.strikes[0].impact_time, from + g.tuning.count_in_beats * faster.beat_length(), 0.0001,
		"the first blow waits out the count-in at the new tempo")
	g.strikes.clear()
	from = g._grid_end
	g._plan_phrase()
	assert_almost_eq(g.strikes[0].impact_time, from, 0.0001, "the same tempo: no count-in")


func test_a_bot_survives_and_climbs_into_holds() -> void:
	var g := _game(11)
	var now := 0.0
	while now < 70.0 and not g.run.is_over:
		g.autoplay_step(now)
		g.update(now)
		now += 1.0 / 60.0
	assert_false(g.run.is_over, "the bot braces everything")
	assert_true(g.run.tier >= 4, "and reaches the heavy strikes (got %d)" % g.run.tier)


func test_phrases_start_on_a_bar() -> void:
	var g := _game(9)
	var bar := g.beat_length() * BraceGame.BAR_BEATS
	for k in 12:
		var from := g._grid_end
		g._plan_phrase()
		var bars := (g._grid_end - from) / bar
		assert_almost_eq(bars, roundf(bars), 0.0001, "whole bars")


func test_blows_on_screen_together_keep_apart() -> void:
	var t := BraceTuning.make_default()
	for tier in [1, 3, 5, 7]:
		var g := _game(tier * 7)
		g._on_tier_changed(tier)
		g.update(60.0)
		for a: BraceStrike in g.strikes:
			for b: BraceStrike in g.strikes:
				if a == b or b.show_time > a.impact_time or a.show_time > b.impact_time:
					continue  # never on screen together
				assert_true(a.start.distance_to(b.start) >= t.min_separation * 0.99,
					"tier %d: %s and %s overlap" % [tier, a.start, b.start])


func test_blows_half_a_beat_apart_are_paired_and_off_beats_tick() -> void:
	var g := _game()
	g._tier = BraceTier.make(120.0, ["x.x.xx.."], ["line"])
	g.strikes.clear()
	var ticks: Array[int] = []
	g.offbeat.connect(func() -> void: ticks.append(1))
	g._plan_phrase()
	assert_eq(g.strikes.size(), 4)
	assert_true(g.strikes[0].follows == null and g.strikes[1].follows == null and g.strikes[2].follows == null)
	assert_true(g.strikes[3].follows == g.strikes[2], "the 4th follows the 3rd half a beat on")
	var off := g.strikes[3].impact_time
	g.strikes.clear()  # only the ticks matter here, not judging the blows
	g._grid_end = 1000.0  # plan nothing more
	g.update(off - 0.01)
	assert_eq(ticks.size(), 0, "no tick before the off-beat")
	g.update(off)
	assert_eq(ticks.size(), 1, "one tick, on the off-beat blow")


func test_a_hold_ends_a_beat_before_the_next_blow() -> void:
	# In half-beats: a hold at k with d dashes ends at k + max(d, 1); the next blow, or the next
	# phrase's first (at the bar's end at the soonest), comes 2 or more later (D-166).
	var t := BraceTuning.make_default()
	for tier in t.tiers.size():
		for phrase: String in t.tiers[tier].phrases:
			var bar := ceili(phrase.length() / 8.0) * 8
			for k in phrase.length():
				if not phrase[k] in ["h", "s"]:
					continue
				var d := 0
				while k + d + 1 < phrase.length() and phrase[k + d + 1] == "-":
					d += 1
				var end := k + maxi(d, 1)
				var next := bar
				for j in range(k + 1, phrase.length()):
					if phrase[j] in ["x", "h", "s"]:
						next = j
						break
				assert_true(next - end >= 2, "tier %d %s: a beat after the hold" % [tier + 1, phrase])
