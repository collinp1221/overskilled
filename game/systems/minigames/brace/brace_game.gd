class_name BraceGame
extends RefCounted
## Brace Drill logic (Shieldwork, an experiment, D-161): first person, osu-style. A sparring
## construct's strikes land at points on the screen; each shows an approach ring. Put the
## shield there (aim) and brace (press) as the ring closes. Heavy strikes need the brace held
## to their end; sweeps also need the shield to follow them. One failure ends the run.
## Node-free and time-driven: the scene calls aim(pos), press(now), release(now), update(now).
## See docs/design/minigames/brace-drill.md.

signal strike_judged(strike: BraceStrike)
## A brace with no strike near: bracing is locked for a moment.
signal whiffed(now: float)
## A brace near a strike but off time (`early`: before it): it will get through.
signal mistimed(strike: BraceStrike, early: bool)

var tuning: BraceTuning
var run: MinigameRun
var shield_pos: Vector2
## Pending strikes (and planned ones), by impact time.
var strikes: Array[BraceStrike] = []
## The brace button is down.
var bracing: bool = false

var _rng := RandomNumberGenerator.new()
var _tier: BraceTier
var _next: float
var _last_pos: Vector2
var _locked_until: float = -1.0
## The bot's planned brace offset per strike.
var _bot_offsets: Dictionary[BraceStrike, float] = {}


func _init(p_tuning: BraceTuning, p_seed: int = 0, lead_in: float = -1.0) -> void:
	tuning = p_tuning
	run = MinigameRun.new(tuning.rules)
	if p_seed == 0:
		_rng.randomize()
	else:
		_rng.seed = p_seed
	_tier = tuning.tier_params(1)
	run.tier_changed.connect(_on_tier_changed)
	shield_pos = tuning.area.get_center()
	_last_pos = shield_pos
	_next = (lead_in if lead_in >= 0.0 else tuning.start_delay) + _tier.warning


func aim(pos: Vector2) -> void:
	shield_pos = pos


func covers(point: Vector2, slack: float = 1.0) -> bool:
	return shield_pos.distance_to(point) <= tuning.shield_radius * slack


func is_locked(now: float) -> bool:
	return now < _locked_until


func update(now: float) -> void:
	if run.is_over:
		return
	while now >= _next - _tier.warning:
		_plan_combo()
	for s: BraceStrike in strikes.duplicate():
		if run.is_over:
			return
		if s.is_judged():
			continue
		if s.holding:
			if not covers(s.point(now), tuning.follow_slack):
				_judge(s, BraceStrike.Result.HIT)  # the shield slipped off it
			elif now >= s.impact_time + s.duration:
				_finish_hold(s)
			continue
		if now < s.impact_time:
			continue
		if s.fumbled:
			_judge(s, BraceStrike.Result.HIT)
		elif s.press_time >= 0.0:
			_land(s, now)  # braced early: judged as it lands
		elif now > s.impact_time + tuning.good_window:
			_judge(s, BraceStrike.Result.HIT)  # never braced


## The brace button goes down: it goes to the nearest strike within click_reach of landing.
func press(now: float) -> void:
	bracing = true
	if run.is_over or is_locked(now):
		return
	update(now)
	var nearest: BraceStrike = null
	for s: BraceStrike in strikes:
		if s.is_judged() or s.press_time >= 0.0 or s.fumbled:
			continue
		var dt := absf(now - s.impact_time)
		if dt <= tuning.click_reach and (nearest == null or dt < absf(now - nearest.impact_time)):
			nearest = s
	if nearest == null:
		_locked_until = now + tuning.whiff_lockout
		whiffed.emit(now)
		return
	var offset := now - nearest.impact_time
	if absf(offset) > tuning.good_window:
		nearest.fumbled = true
		mistimed.emit(nearest, offset < 0.0)
		return
	nearest.press_time = now
	if now >= nearest.impact_time:
		_land(nearest, now)


## The brace button comes up: a held strike let go before its end gets through.
func release(now: float) -> void:
	bracing = false
	if run.is_over:
		return
	update(now)
	for s: BraceStrike in strikes.duplicate():
		if s.holding:
			if now >= s.impact_time + s.duration - tuning.release_grace:
				_finish_hold(s)
			else:
				_judge(s, BraceStrike.Result.HIT)
		elif s.is_hold() and s.press_time >= 0.0 and not s.is_judged() and now < s.impact_time:
			s.press_time = -1.0  # let go before a heavy one landed: brace again in time


## A braced strike lands: the shield must be there. Taps are judged now; holds begin.
func _land(s: BraceStrike, now: float) -> void:
	if not covers(s.start):
		_judge(s, BraceStrike.Result.HIT)
	elif s.is_hold():
		if not bracing:
			_judge(s, BraceStrike.Result.HIT)
		else:
			s.holding = true
			if now >= s.impact_time + s.duration:
				_finish_hold(s)
	else:
		_judge(s, _grade(s))


func _finish_hold(s: BraceStrike) -> void:
	s.holding = false
	run.add_bonus(tuning.points_hold)
	_judge(s, _grade(s))


func _grade(s: BraceStrike) -> BraceStrike.Result:
	return BraceStrike.Result.PERFECT if absf(s.press_time - s.impact_time) <= tuning.perfect_window \
		else BraceStrike.Result.GOOD


## Bot for recordings and tests: follows the next strike, braces on time (perfect `skill` of
## the time) and holds heavy ones to the end.
func autoplay_step(now: float, skill: float = 0.8) -> void:
	for s: BraceStrike in strikes:
		if s.is_judged() or now < s.show_time:
			continue
		aim(shield_pos.move_toward(s.point(now), 70.0))
		if not _bot_offsets.has(s):
			_bot_offsets[s] = 0.02 if _rng.randf() < skill else 0.09
		if s.press_time < 0.0 and now >= s.impact_time - _bot_offsets[s] and covers(s.start):
			press(now)
		elif s.holding and now >= s.impact_time + s.duration:
			release(now)
		elif not s.is_hold() and s.press_time >= 0.0 and bracing:
			release(now)
		return
	if bracing:
		release(now)


func _plan_combo() -> void:
	var count := _rng.randi_range(_tier.min_combo, maxi(_tier.min_combo, _tier.max_combo))
	var t := _next
	for i in count:
		var s := BraceStrike.new()
		s.start = _pick_point(_last_pos)
		s.end = s.start
		s.impact_time = t
		s.show_time = t - _tier.warning
		if _rng.randf() < _tier.hold_chance:
			s.duration = _tier.hold_time
			if _rng.randf() < _tier.sweep_chance:
				var dir := Vector2.from_angle(_rng.randf_range(0.0, TAU))
				s.end = _clamp(s.start + dir * _rng.randf_range(140.0, 240.0))
		strikes.append(s)
		_last_pos = s.end
		t += s.duration + _tier.combo_gap
	_next = t - _tier.combo_gap + _tier.interval


func _pick_point(from: Vector2) -> Vector2:
	for attempt in 12:
		var p := from + Vector2.from_angle(_rng.randf_range(0.0, TAU)) * _rng.randf_range(_tier.min_jump, _tier.max_jump)
		if tuning.area.has_point(p):
			return p
	return _clamp(tuning.area.get_center() + Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0))
		* tuning.area.size * 0.4)


func _clamp(p: Vector2) -> Vector2:
	return p.clamp(tuning.area.position, tuning.area.end)


func _judge(s: BraceStrike, result: BraceStrike.Result) -> void:
	s.result = result
	s.holding = false
	strikes.erase(s)
	_bot_offsets.erase(s)
	strike_judged.emit(s)
	match result:
		BraceStrike.Result.PERFECT:
			run.record_hit(tuning.points_perfect, true)
		BraceStrike.Result.GOOD:
			run.record_hit(tuning.points_good)
		BraceStrike.Result.HIT:
			run.record_miss()


func _on_tier_changed(tier: int) -> void:
	_tier = tuning.tier_params(tier)
