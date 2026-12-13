class_name BoltDeflectionGame
extends RefCounted
## Bolt Deflection logic (Shieldwork minigame, D-158). Node-free and time-driven: the scene
## calls aim(angle) as the mouse moves, update(now) every frame and click(now) on a click.
## Times are seconds since start; angles are radians, 0 = right, clockwise on screen.
## The shield circles the hero. Bolts fly in from every side, in volleys. A bolt that reaches
## the shield ring with the shield over it is blocked; with a click just in time, deflected (a
## perfect). One that gets past ends the run. See docs/design/minigames/bolt-deflection.md.

signal bolt_spawned(bolt: Bolt)
signal bolt_judged(bolt: Bolt)
## A click with no bolt to deflect: clicks are locked for a moment.
signal whiffed(now: float)

var tuning: BoltDeflectionTuning
var run: MinigameRun
## The shield's angle (radians).
var shield_angle: float = -PI / 2.0
## Bolts not yet judged (and future ones already planned), by impact time.
var bolts: Array[Bolt] = []

var _rng := RandomNumberGenerator.new()
var _tier: BoltDeflectionTier
var _next_volley: float
var _last_angle: float = -PI / 2.0
var _locked_until: float = -1.0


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
	_next_volley = (lead_in if lead_in >= 0.0 else tuning.start_delay) + _tier.travel_time


func aim(angle: float) -> void:
	shield_angle = angle


## Whether the shield covers `angle` now.
func covers(angle: float) -> bool:
	return absf(angle_difference(shield_angle, angle)) <= deg_to_rad(tuning.shield_half_arc)


func is_locked(now: float) -> bool:
	return now < _locked_until


func update(now: float) -> void:
	if run.is_over:
		return
	# Plan a volley as soon as its first bolt is due to appear.
	while now >= _next_volley - _tier.travel_time:
		_plan_volley()
	for bolt: Bolt in bolts.duplicate():
		if run.is_over:
			return
		if bolt.is_judged():
			continue
		if not bolt.covered and now >= bolt.impact_time:
			if not covers(bolt.angle):
				_judge(bolt, Bolt.Result.HIT)
				continue
			bolt.covered = true
			if bolt.click_time >= 0.0:
				_judge(bolt, Bolt.Result.DEFLECTED)
				continue
		if bolt.covered and now > bolt.impact_time + tuning.deflect_late:
			_judge(bolt, Bolt.Result.BLOCKED)


## A click: deflects the bolt in its window (just before impact, or just after a block).
func click(now: float) -> void:
	if run.is_over or is_locked(now):
		return
	update(now)  # impacts due by now resolve first, so a late click is judged at its own time
	for bolt: Bolt in bolts:
		if bolt.is_judged():
			continue
		if bolt.covered and now <= bolt.impact_time + tuning.deflect_late:
			_judge(bolt, Bolt.Result.DEFLECTED)
			return
		if not bolt.covered and bolt.click_time < 0.0 and now >= bolt.impact_time - tuning.deflect_early:
			bolt.click_time = now
			return
	_locked_until = now + tuning.whiff_lockout
	whiffed.emit(now)


## Bot for recordings: aims at the next bolt, and clicks on time `skill` of the time.
func autoplay_step(now: float, skill: float = 0.8) -> void:
	for bolt: Bolt in bolts:
		if bolt.is_judged() or now < bolt.spawn_time:
			continue
		aim(rotate_toward(shield_angle, bolt.angle, 0.35))
		if not bolt.covered and bolt.click_time < 0.0 and now >= bolt.impact_time - 0.03 and covers(bolt.angle) \
				and _rng.randf() < skill:
			click(now)
		return


func _plan_volley() -> void:
	var count := _rng.randi_range(_tier.min_volley, maxi(_tier.min_volley, _tier.max_volley))
	var turn := deg_to_rad(_tier.max_turn)
	var angle := _last_angle + _rng.randf_range(-turn, turn)
	var t := _next_volley
	for i in count:
		if i > 0:
			t += _tier.volley_gap
			var vt := deg_to_rad(_tier.volley_turn)
			angle += _rng.randf_range(-vt, vt)
		var bolt := Bolt.new()
		bolt.angle = wrapf(angle, -PI, PI)
		bolt.impact_time = t
		bolt.spawn_time = t - _tier.travel_time
		bolts.append(bolt)
		bolt_spawned.emit(bolt)
	_last_angle = angle
	_next_volley = t + _tier.interval


func _judge(bolt: Bolt, result: Bolt.Result) -> void:
	bolt.result = result
	bolts.erase(bolt)
	bolt_judged.emit(bolt)
	match result:
		Bolt.Result.DEFLECTED:
			run.record_hit(tuning.points_deflect, true)
		Bolt.Result.BLOCKED:
			run.record_hit(tuning.points_block)
		Bolt.Result.HIT:
			run.record_miss()


func _on_tier_changed(tier: int) -> void:
	_tier = tuning.tier_params(tier)
