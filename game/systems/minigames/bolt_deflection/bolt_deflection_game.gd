class_name BoltDeflectionGame
extends RefCounted
## Bolt Deflection logic (Shieldwork minigame, D-158 to D-160). Node-free and time-driven: the
## scene calls move_shield(pos) as the mouse moves, update(now) every frame and click(now) on a
## click. Times are seconds since start; positions are arena units (the 1280 × 720 screen).
## Emitters around the edge fire bolts at three wards in the middle. Each bolt has an
## intercept point just in front of its ward: the shield there and a click as it arrives
## deflect it back at its emitter (a perfect if the click is close, D-160). Deflects crack
## emitters, which go dark for a while. A bolt that gets through (shield elsewhere, no click, or
## a mistimed click) breaks its ward and ends the run. See docs/design/minigames/bolt-deflection.md.

signal bolt_judged(bolt: Bolt)
## A deflected bolt reached its emitter (cracked: it went dark).
signal emitter_struck(emitter: int, cracked: bool)
signal ward_changed(ward: int, intact: bool)
## A click with no bolt near: clicks are locked for a moment.
signal whiffed(now: float)
## A click near a bolt but outside its window (`early` true: before it): it will get through.
signal mistimed(bolt: Bolt, early: bool)

const ARENA_CENTER := Vector2(640, 400)
const WARD_COUNT := 3
## Wards stand on this circle, in a triangle with one at the top.
const WARD_RADIUS := 130.0
## Emitters stand on this ellipse, at eight slots; tiers light them in SLOT_ORDER (spread out).
const EMITTER_RADII := Vector2(560, 268)
const EMITTER_SLOTS := 8
const SLOT_ORDER: Array[int] = [7, 3, 1, 5, 0, 4, 2, 6]

var tuning: BoltDeflectionTuning
var run: MinigameRun
var shield_pos: Vector2 = ARENA_CENTER
## Bolts not yet judged (and future ones already planned), by impact time.
var bolts: Array[Bolt] = []
var ward_positions: Array[Vector2] = []
var ward_intact: Array[bool] = []
var emitter_positions: Array[Vector2] = []
## Per emitter slot: hits left before it cracks, and when a cracked one rekindles.
var emitter_hp: Array[int] = []
var emitter_dark_until: Array[float] = []
## Deflected bolts flying home: {emitter, from (Vector2), left, arrive}.
var returns: Array[Dictionary] = []

var _rng := RandomNumberGenerator.new()
var _tier: BoltDeflectionTier
var _next_volley: float
var _locked_until: float = -1.0
## The bot's planned click offset per bolt (autoplay_step).
var _bot_offsets: Dictionary[Bolt, float] = {}


## seed 0 = random. `lead_in` >= 0 overrides the time before the first bolt (D-074).
func _init(p_tuning: BoltDeflectionTuning, p_seed: int = 0, lead_in: float = -1.0) -> void:
	tuning = p_tuning
	run = MinigameRun.new(tuning.rules)
	if p_seed == 0:
		_rng.randomize()
	else:
		_rng.seed = p_seed
	_tier = tuning.tier_params(1)
	run.tier_changed.connect(_on_tier_changed)
	for i in WARD_COUNT:
		ward_positions.append(ARENA_CENTER + Vector2.from_angle(-PI / 2.0 + TAU * i / WARD_COUNT) * WARD_RADIUS)
		ward_intact.append(true)
	for i in EMITTER_SLOTS:
		var a := -PI / 2.0 + TAU * i / EMITTER_SLOTS
		emitter_positions.append(ARENA_CENTER + Vector2(cos(a) * EMITTER_RADII.x, sin(a) * EMITTER_RADII.y))
		emitter_hp.append(tuning.emitter_hp)
		emitter_dark_until.append(-1.0)
	_next_volley = (lead_in if lead_in >= 0.0 else tuning.start_delay) + _tier.travel_time


func move_shield(pos: Vector2) -> void:
	shield_pos = pos


func covers(point: Vector2) -> bool:
	return shield_pos.distance_to(point) <= tuning.shield_radius


func is_locked(now: float) -> bool:
	return now < _locked_until


## Emitter slots lit at this tier (cracked ones included).
func active_emitters() -> Array[int]:
	var out: Array[int] = []
	for i in mini(_tier.emitters, EMITTER_SLOTS):
		out.append(SLOT_ORDER[i])
	return out


func is_dark(emitter: int, now: float) -> bool:
	return now < emitter_dark_until[emitter]


func update(now: float) -> void:
	if run.is_over:
		return
	while now >= _next_volley - _tier.travel_time:
		_plan_volley(now)
	for r: Dictionary in returns.duplicate():
		if now >= float(r["arrive"]):
			returns.erase(r)
			_strike_emitter(int(r["emitter"]), now)
	for e: int in active_emitters():
		if emitter_hp[e] <= 0 and not is_dark(e, now):
			emitter_hp[e] = tuning.emitter_hp  # rekindled
	for bolt: Bolt in bolts.duplicate():
		if run.is_over:
			return
		if bolt.is_judged():
			continue
		if not bolt.covered and now >= bolt.impact_time:
			if bolt.fumbled or not covers(bolt.intercept):
				_judge(bolt, Bolt.Result.HIT, now)
				continue
			bolt.covered = true
			if bolt.click_time >= 0.0:
				_judge(bolt, _grade(bolt.click_time - bolt.impact_time), now)
				continue
		if bolt.covered and now > bolt.impact_time + tuning.good_window:
			_judge(bolt, Bolt.Result.HIT, now)  # never clicked


## A click goes to the nearest bolt within click_reach of its impact (D-160). In its good
## window it deflects it (before impact: once the shield is checked at impact; after: at once).
## Outside it, the bolt is fumbled and gets through. No bolt near: a whiff, clicks lock briefly.
func click(now: float) -> void:
	if run.is_over or is_locked(now):
		return
	update(now)  # impacts due by now resolve first, so a late click is judged at its own time
	var nearest: Bolt = null
	for bolt: Bolt in bolts:
		if bolt.is_judged() or bolt.click_time >= 0.0 or bolt.fumbled:
			continue
		var dt := absf(now - bolt.impact_time)
		if dt <= tuning.click_reach and (nearest == null or dt < absf(now - nearest.impact_time)):
			nearest = bolt
	if nearest == null:
		_locked_until = now + tuning.whiff_lockout
		whiffed.emit(now)
		return
	var offset := now - nearest.impact_time
	if absf(offset) > tuning.good_window:
		nearest.fumbled = true
		mistimed.emit(nearest, offset < 0.0)
	elif nearest.covered:
		_judge(nearest, _grade(offset), now)
	else:
		nearest.click_time = now


## Deflect grade by how far the click was from the impact.
func _grade(offset: float) -> Bolt.Result:
	return Bolt.Result.PERFECT if absf(offset) <= tuning.perfect_window else Bolt.Result.DEFLECTED


## Bot for recordings and tests: glides the shield to the next bolt's intercept and clicks
## every bolt, a perfect `skill` of the time and a plain deflect otherwise.
func autoplay_step(now: float, skill: float = 0.8) -> void:
	for bolt: Bolt in bolts:
		if bolt.is_judged() or now < bolt.spawn_time:
			continue
		move_shield(shield_pos.move_toward(bolt.intercept, 60.0))
		if not _bot_offsets.has(bolt):
			_bot_offsets[bolt] = 0.02 if _rng.randf() < skill else 0.09
		if bolt.click_time < 0.0 and now >= bolt.impact_time - _bot_offsets[bolt] and covers(bolt.intercept):
			click(now)
		return


func _plan_volley(now: float) -> void:
	var count := _rng.randi_range(_tier.min_volley, maxi(_tier.min_volley, _tier.max_volley))
	var t := _next_volley
	for i in count:
		if i > 0:
			t += _tier.volley_gap
		var lit: Array[int] = []
		for e: int in active_emitters():
			if not is_dark(e, now):
				lit.append(e)
		if lit.is_empty():
			break
		var bolt := Bolt.new()
		bolt.emitter = lit[_rng.randi_range(0, lit.size() - 1)]
		bolt.ward = _rng.randi_range(0, WARD_COUNT - 1)
		bolt.origin = emitter_positions[bolt.emitter]
		var to_ward := ward_positions[bolt.ward] - bolt.origin
		bolt.intercept = ward_positions[bolt.ward] - to_ward.normalized() * tuning.guard_distance
		bolt.impact_time = t
		bolt.spawn_time = t - _tier.travel_time
		bolts.append(bolt)
	_next_volley = t + _tier.interval


func _judge(bolt: Bolt, result: Bolt.Result, now: float) -> void:
	bolt.result = result
	bolts.erase(bolt)
	_bot_offsets.erase(bolt)
	bolt_judged.emit(bolt)
	match result:
		Bolt.Result.DEFLECTED, Bolt.Result.PERFECT:
			returns.append({"emitter": bolt.emitter, "from": bolt.intercept, "left": now, "arrive": now + tuning.return_time})
			var perfect := result == Bolt.Result.PERFECT
			run.record_hit(tuning.points_perfect if perfect else tuning.points_good, perfect)
		Bolt.Result.HIT:
			ward_intact[bolt.ward] = false
			ward_changed.emit(bolt.ward, false)
			run.record_miss()  # one life: the run ends (D-160)


func _strike_emitter(emitter: int, now: float) -> void:
	if emitter_hp[emitter] <= 0:
		return
	emitter_hp[emitter] -= 1
	var cracked := emitter_hp[emitter] <= 0
	if cracked:
		emitter_dark_until[emitter] = now + tuning.rekindle_time
		run.add_bonus(tuning.points_crack)
	emitter_struck.emit(emitter, cracked)


func _on_tier_changed(tier: int) -> void:
	_tier = tuning.tier_params(tier)
