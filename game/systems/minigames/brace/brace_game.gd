class_name BraceGame
extends RefCounted
## Brace Drill logic (Shieldwork, an experiment, D-161): first person, osu-style. A sparring
## construct's strikes land at points on the screen; each shows an approach ring. Put the
## shield there (aim) and brace (press) as the ring closes. Heavy strikes need the brace held
## to their end; sweeps also need the shield to follow them. One failure ends the run.
## On a beat (D-162): the construct stomps every beat, and strikes come in phrases (rhythms
## from the tier's data, one character per half-beat) that form shapes on screen.
## Node-free and time-driven: the scene calls aim(pos), press(now), release(now), update(now).
## See docs/design/minigames/brace-drill.md.

signal strike_judged(strike: BraceStrike)
## A stomp: one per beat, the count-ins included.
signal beat(index: int)
## A blow lands between two stomps, on the half-beat (D-165): the construct ticks it.
signal offbeat
## The next phrases come at a new tempo, after a count-in at it (D-163). Emitted when planned.
signal tempo_changed(bpm: float)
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

const BAR_BEATS := 4
## Placements tried before accepting one that crowds the screen.
const PLACE_TRIES := 30

var _rng := RandomNumberGenerator.new()
var _tier: BraceTier
## The beat grid, built as phrases are planned: beats still to sound, and where the next
## phrase starts (always on a beat).
var _beat_times: PackedFloat64Array = []
var _beats_sounded: int = 0
## Half-beat times still to tick (blows landing between stomps, D-165).
var _tick_times: PackedFloat64Array = []
var _grid_end: float
## The tempo phrases were last planned at: a change brings a re-count-in (D-163).
var _planned_bpm: float = 0.0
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
	_grid_end = lead_in if lead_in >= 0.0 else tuning.start_delay
	for i in tuning.count_in_beats:
		_beat_times.append(_grid_end)
		_grid_end += _tier.beat_length()


func aim(pos: Vector2) -> void:
	shield_pos = pos


func covers(point: Vector2, slack: float = 1.0) -> bool:
	return shield_pos.distance_to(point) <= tuning.shield_radius * slack


func is_locked(now: float) -> bool:
	return now < _locked_until


func update(now: float) -> void:
	if run.is_over:
		return
	while now >= _grid_end - warning() - _tier.beat_length():
		_plan_phrase()
	while not _beat_times.is_empty() and now >= _beat_times[0]:
		_beat_times.remove_at(0)
		beat.emit(_beats_sounded)
		_beats_sounded += 1
	while not _tick_times.is_empty() and now >= _tick_times[0]:
		_tick_times.remove_at(0)
		offbeat.emit()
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


func beat_length() -> float:
	return _tier.beat_length()


## Seconds an approach ring takes now (D-163): the tier's beats, never under min_warning.
func warning() -> float:
	return maxf(_tier.warning_beats * _tier.beat_length(), tuning.min_warning)


## Plans the next phrase (D-162): its rhythm from the tier's phrases, its blows placed in a
## shape, and the beats it spans (plus the rest after it) added to the grid.
func _plan_phrase() -> void:
	# A new tempo (D-163): stomps it for a count-in before any blow comes on it.
	if _planned_bpm > 0.0 and not is_equal_approx(_tier.bpm, _planned_bpm):
		for i in tuning.count_in_beats:
			_beat_times.append(_grid_end)
			_grid_end += _tier.beat_length()
		tempo_changed.emit(_tier.bpm)
	_planned_bpm = _tier.bpm
	var phrase: String = _tier.phrases[_rng.randi_range(0, _tier.phrases.size() - 1)]
	var half := _tier.beat_length() / 2.0
	var start := _grid_end
	# The rhythm: each blow's step and how many half-beats it's held.
	var steps: Array[int] = []
	var holds: Array[int] = []
	var kinds: Array[String] = []
	for k in phrase.length():
		var c := phrase[k]
		if c in ["x", "h", "s"]:
			steps.append(k)
			kinds.append(c)
			holds.append(0)
		elif c == "-" and not holds.is_empty():
			holds[-1] += 1
	var points := _place(steps.size(), start + steps[0] * half if not steps.is_empty() else start)
	var dir := Vector2.from_angle(_rng.randf_range(0.0, TAU))
	var prev: BraceStrike = null
	for i in steps.size():
		var s := BraceStrike.new()
		s.impact_time = start + steps[i] * half
		s.show_time = s.impact_time - warning()
		s.start = points[i]
		s.end = s.start
		if kinds[i] != "x":
			s.duration = maxi(holds[i], 1) * half
			if kinds[i] == "s":
				var side := dir.orthogonal() * (1.0 if _rng.randf() < 0.5 else -1.0)
				s.end = _clamp(s.start + side * _tier.spacing * 1.2)
		# Half a beat after the blow before it: a pair (D-165). Off the beat: the construct ticks it.
		if prev != null and steps[i] - steps[i - 1] == 1:
			s.follows = prev
		if steps[i] % 2 == 1:
			_tick_times.append(s.impact_time)
		strikes.append(s)
		prev = s
		_last_pos = s.end
	# Whole bars (D-164): the next phrase starts on a bar's first beat, the accented stomp.
	var beats := ceili(phrase.length() / 2.0) + _tier.rest_beats
	beats = ceili(beats / float(BAR_BEATS)) * BAR_BEATS
	for b in beats:
		_beat_times.append(start + b * _tier.beat_length())
	_grid_end = start + beats * _tier.beat_length()


## Where a phrase's `n` blows land (D-164): a shape kept clear of blows still on screen when its
## first blow appears (`from` is when it lands). Tries start near the last blow, later ones
## anywhere in the area; if none fits, the least crowded try is used.
func _place(n: int, from: float) -> Array[Vector2]:
	var live: Array[Vector2] = []
	for s: BraceStrike in strikes:
		if s.result == BraceStrike.Result.PENDING and s.impact_time + s.duration >= from - warning():
			live.append(s.start)
			live.append(s.end)
	var best: Array[Vector2] = []
	var best_gap := -1.0
	for attempt in PLACE_TRIES:
		var out := _shape(n, attempt >= PLACE_TRIES / 2)
		var gap := _gap(out, live)
		if gap > best_gap:
			best = out
			best_gap = gap
		if gap >= tuning.min_separation:
			break
	return best


## The smallest distance between the points, and from them to `live`.
func _gap(points: Array[Vector2], live: Array[Vector2]) -> float:
	var gap := INF
	var seen := live.duplicate()
	for p: Vector2 in points:
		for q: Vector2 in seen:
			gap = minf(gap, p.distance_to(q))
		seen.append(p)
	return gap


## One of the tier's shapes, near the last blow (or anywhere, if `anywhere`), inside the area.
func _shape(n: int, anywhere: bool = false) -> Array[Vector2]:
	var shape: String = _tier.shapes[_rng.randi_range(0, _tier.shapes.size() - 1)]
	var d := Vector2.from_angle(_rng.randf_range(0.0, TAU))
	var p0 := _last_pos + Vector2.from_angle(_rng.randf_range(0.0, TAU)) * _rng.randf_range(
		_tier.spacing, maxf(_tier.phrase_jump, _tier.spacing))
	if anywhere:
		var area := tuning.area
		p0 = Vector2(_rng.randf_range(area.position.x, area.end.x), _rng.randf_range(area.position.y, area.end.y))
	var out: Array[Vector2] = []
	var angle0 := _rng.randf_range(0.0, TAU)
	for i in n:
		match shape:
			"line":
				out.append(p0 + d * _tier.spacing * i)
			"jump":  # a zigzag that moves on, never back to the same spot
				out.append(p0 + d * _tier.spacing * 0.6 * i
					+ d.orthogonal() * _tier.spacing * (0.6 if i % 2 == 1 else -0.6))
			_:  # "triangle": round its corners, a step out each lap so they don't overlap
				out.append(p0 + Vector2.from_angle(angle0 + TAU * i / 3.0)
					* _tier.spacing * (0.8 + 0.7 * floorf(i / 3.0)))
	# Move the whole shape inside the area (squeezing it only if it can't fit).
	var box := Rect2(out[0], Vector2.ZERO)
	for p: Vector2 in out:
		box = box.expand(p)
	var shift := Vector2.ZERO
	var area := tuning.area
	shift.x = maxf(area.position.x - box.position.x, 0.0) + minf(area.end.x - box.end.x, 0.0)
	shift.y = maxf(area.position.y - box.position.y, 0.0) + minf(area.end.y - box.end.y, 0.0)
	for i in out.size():
		out[i] = _clamp(out[i] + shift)
	return out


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
