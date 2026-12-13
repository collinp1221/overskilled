extends Control
## Bolt Deflection scene (Shieldwork training, D-158, D-159): rough placeholder presentation.
## All rules live in BoltDeflectionGame. This draws the arena, plays sounds and forwards the
## mouse: the shield follows it anywhere, a click deflects.
## Debug args: --autofinish=<seconds>, --autostart (skip the title), --autoplay (guarding bot).

const TUNING := "res://data/minigames/bolt_deflection.tres"
const SKILL := &"shieldwork"

const BOLT_COLOR := Color(0.55, 0.85, 1.0)
const DEFLECT_COLOR := Color(1.0, 0.86, 0.35)
const WARD_COLOR := Color(0.7, 0.6, 1.0)
const BROKEN_COLOR := Color(1.0, 0.35, 0.3)
## The intercept's target circle: the approach ring closes onto it at impact.
const TARGET_RADIUS := 22.0
## Seconds a judged bolt's effect stays on screen.
const FX_TIME := 0.45

enum State { READY, PLAYING, OVER }

## After a fail the next run starts at once at tier 1 (D-072 to D-074).
const RESTART_LEAD_IN := 1.5  # TODO(tuning)

var _state := State.READY
var _game: BoltDeflectionGame
var _autoplay := false
var _autofinish := 0.0
var _frame_clock := false
var _elapsed := 0.0
var _run_started := 0.0
var _start_usec := 0
var _popups: Array[Dictionary] = []
## Effects: {kind: "spark" | "break" | "crack" | "mend", pos, at (elapsed)}.
var _fx: Array[Dictionary] = []
var _result: TrainingResult
var _session: TrainingSession
var _quitting := false
var _coach_text := ""
var _shield_pos := BoltDeflectionGame.ARENA_CENTER

@onready var _block_sfx := _make_player(SfxSynth.thwack())
@onready var _deflect_sfx := _make_player(SfxSynth.ding())
@onready var _hit_sfx := _make_player(SfxSynth.buzz())
@onready var _whiff_sfx := _make_player(SfxSynth.tick())
@onready var _crack_sfx := _make_player(SfxSynth.fanfare())


func _ready() -> void:
	if Game.hero.discover(SKILL):  # entering a minigame reveals its skill (D-107)
		Game.system_prompt(Game.hero.get_skill(SKILL).discovery_line())
	var args := OS.get_cmdline_user_args() + OS.get_cmdline_args()
	_autoplay = "--autoplay" in args
	for a: String in args:
		if a.begins_with("--autofinish="):
			_autofinish = a.trim_prefix("--autofinish=").to_float()
	_frame_clock = not Engine.get_write_movie_path().is_empty()
	_result = TrainingResult.new()
	add_child(_result)
	if "--autostart" in args:
		_start()


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _make_player(stream: AudioStream) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.max_polyphony = 4
	add_child(p)
	return p


func _now() -> float:
	if _frame_clock:
		return _elapsed - _run_started
	return (Time.get_ticks_usec() - _start_usec) / 1_000_000.0


func _start() -> void:
	_session = TrainingSession.new()
	_quitting = false
	_new_run()


func _new_run(restart: bool = false) -> void:
	_result.hide()
	_game = BoltDeflectionGame.new(load(TUNING) as BoltDeflectionTuning, 0, RESTART_LEAD_IN if restart else -1.0)
	_game.bolt_judged.connect(_on_bolt_judged)
	_game.emitter_struck.connect(_on_emitter_struck)
	_game.ward_changed.connect(_on_ward_changed)
	_game.whiffed.connect(_on_whiffed)
	_game.mistimed.connect(_on_mistimed)
	_game.run.ended.connect(_on_run_ended)
	_game.run.tier_changed.connect(_on_tier_changed)
	_game.move_shield(_shield_pos)
	if not restart:
		_popups.clear()
	_coach_text = "Guard the wards!"
	_run_started = _elapsed
	_start_usec = Time.get_ticks_usec()
	_state = State.PLAYING
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN  # the shield is the cursor


func _process(delta: float) -> void:
	_elapsed += delta
	if _state == State.PLAYING and _autofinish > 0.0 and _elapsed >= _autofinish:
		_quitting = true
		_game.run.end()
	if not _autoplay:
		_shield_pos = get_local_mouse_position()
	if _state == State.PLAYING:
		var now := _now()
		if _autoplay:
			_game.autoplay_step(now)
			_shield_pos = _game.shield_pos
		else:
			_game.move_shield(_shield_pos)
		_game.update(now)
	queue_redraw()


## Clicks are read here, before the GUI, so no control on screen can take them.
func _input(event: InputEvent) -> void:
	var mouse := event as InputEventMouseButton
	if mouse and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT and _state == State.PLAYING:
		_game.move_shield(_shield_pos)
		_game.click(_now())
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match _state:
		State.READY, State.OVER:
			if key.keycode in [KEY_SPACE, KEY_ENTER] and _result.is_animating():
				_result.skip()
			elif key.keycode == KEY_SPACE:
				_start()
			elif key.keycode == KEY_ESCAPE:
				get_tree().change_scene_to_file(Game.return_scene)
		State.PLAYING:
			if key.keycode == KEY_ESCAPE:
				_quitting = true
				_game.run.end()


# --- game signals -------------------------------------------------------------

func _on_bolt_judged(bolt: Bolt) -> void:
	var pos := bolt.intercept
	match bolt.result:
		Bolt.Result.DEFLECTED:
			_popup("DEFLECT!", pos + Vector2(0, -40), DEFLECT_COLOR)
			_deflect_sfx.play()
		Bolt.Result.BLOCKED:
			_popup("block", pos + Vector2(0, -40), Color.LIGHT_GREEN)
			_fx.append({"kind": "spark", "pos": pos, "dir": (bolt.intercept - bolt.origin).normalized(), "at": _elapsed})
			_block_sfx.play()
		Bolt.Result.HIT:
			_hit_sfx.play()


func _on_emitter_struck(emitter: int, cracked: bool) -> void:
	var pos := _game.emitter_positions[emitter]
	_fx.append({"kind": "crack" if cracked else "spark", "pos": pos, "dir": Vector2.ZERO, "at": _elapsed})
	if cracked:
		_popup("EMITTER CRACKED", pos + Vector2(0, -50), DEFLECT_COLOR)
		_crack_sfx.play()
	else:
		_block_sfx.play()


func _on_ward_changed(ward: int, intact: bool) -> void:
	var pos := _game.ward_positions[ward]
	_fx.append({"kind": "mend" if intact else "break", "pos": pos, "dir": Vector2.ZERO, "at": _elapsed})
	_popup("WARD MENDED" if intact else "WARD BROKEN", pos + Vector2(0, -60), WARD_COLOR if intact else BROKEN_COLOR)


func _on_whiffed(_now: float) -> void:
	_whiff_sfx.play()
	_popup("too early", _shield_pos + Vector2(0, 60), Color(1, 1, 1, 0.6))


func _on_mistimed(bolt: Bolt, early: bool) -> void:
	_popup("Early" if early else "Late", bolt.intercept + Vector2(0, 44), Color(1, 1, 1, 0.75))


func _on_tier_changed(tier: int) -> void:
	_popup("TIER %d" % tier, Vector2(size.x / 2.0, 70), Color.SKY_BLUE)
	var params := _game.tuning.tier_params(tier)
	var prev := _game.tuning.tier_params(tier - 1)
	if params.max_volley > prev.max_volley:
		_coach_text = "Volleys! More than one."
	elif params.emitters > prev.emitters:
		_coach_text = "Another emitter wakes."
	elif params.travel_time < prev.travel_time:
		_coach_text = "Faster!"


func _on_run_ended(_final_score: float) -> void:
	_session.add_run(_game.run)
	if _quitting:
		_finish_session()
	else:
		_new_run.call_deferred(true)


func _finish_session() -> void:
	_state = State.OVER
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var mult := Game.hero.xp_multiplier(SKILL)
	var xp := _session.total_xp
	var gain := _session.finish(Game.hero, SKILL)
	var lines := "Runs: %d    Best tier: %d    Total score: %d\nShieldwork XP +%d%s" % [
		_session.runs, _session.best_tier, int(_session.total_score), int(xp * mult),
		"  (x%s)" % String.num(mult, 2) if not is_equal_approx(mult, 1.0) else ""]
	_result.show_result("Training Over!", lines, gain)


func _popup(text: String, pos: Vector2, color: Color) -> void:
	_popups.append({"text": text, "pos": pos, "color": color, "born": _elapsed})


# --- drawing ------------------------------------------------------------------

func _draw() -> void:
	var font := get_theme_default_font()
	SystemStyle.draw_construct_space(self, Rect2(Vector2.ZERO, size), size.y, _elapsed)  # no floor: top-down
	_draw_floor()
	var now := _now() if _game and _state == State.PLAYING else 0.0
	_draw_emitters(now)
	_draw_wards()
	# The shield under the bolts: its approach rings must stay visible while it's in place.
	if _state == State.PLAYING:
		_draw_shield(now)
	if _game and _state != State.READY:
		_draw_bolts(now)
		_draw_returns(now)
	_draw_fx()
	match _state:
		State.READY:
			_draw_center_text(font, "Bolt Deflection  -  Shieldwork Training\n\nEmitters fire bolts of light at the three wards.\nThe shield follows your mouse: put it where the ring closes.\nClick as the bolt strikes to deflect it back at its emitter.\nThree deflects crack an emitter, and mend a broken ward.\nLose all three wards and you start over at tier 1.\n\nMouse: move the shield    Click: deflect\n\nSpace: Start    Esc: Back (Esc while training: Finish)", 21)
		State.PLAYING, State.OVER:
			_draw_hud(font)
	_draw_popups(font)


## A flat construct floor: rings and spokes around the wards.
func _draw_floor() -> void:
	var c := BoltDeflectionGame.ARENA_CENTER
	var radii := BoltDeflectionGame.EMITTER_RADII
	for k in range(1, 5):
		var f := k / 4.0
		_draw_ellipse(c, radii * f, Color(SystemStyle.GRID, 0.05 + 0.04 * f), 1.0)
	for i in BoltDeflectionGame.EMITTER_SLOTS:
		var a := -PI / 2.0 + TAU * i / BoltDeflectionGame.EMITTER_SLOTS
		draw_line(c, c + Vector2(cos(a) * radii.x, sin(a) * radii.y), Color(SystemStyle.GRID, 0.06), 1.0)


func _draw_ellipse(c: Vector2, radii: Vector2, color: Color, width: float) -> void:
	var pts := PackedVector2Array()
	for i in 73:
		var a := TAU * i / 72.0
		pts.append(c + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	draw_polyline(pts, color, width)


func _draw_emitters(now: float) -> void:
	if _game == null:
		return
	var lit := _game.active_emitters()
	var positions := _game.emitter_positions
	for e in positions.size():
		var p := positions[e]
		if not e in lit:
			SystemStyle.draw_construct_circle(self, p, 18.0, 0.0, 0.25)
			continue
		var dark := _game.is_dark(e, now)
		var glow := 0.0 if dark else 0.5 + 0.5 * sin(_elapsed * 4.0 + e)
		SystemStyle.draw_construct_circle(self, p, 22.0, glow, 0.5 if dark else 1.0)
		if not dark:
			draw_circle(p, 8.0, Color(BOLT_COLOR, 0.5 + 0.4 * glow))
		# Its strength: one pip per deflect it can still take.
		var hp: int = _game.emitter_hp[e]
		for i in _game.tuning.emitter_hp:
			var pip := p + Vector2((i - (_game.tuning.emitter_hp - 1) / 2.0) * 12.0, 34.0)
			draw_circle(pip, 3.5, DEFLECT_COLOR if i < hp and not dark else Color(1, 1, 1, 0.15))


func _draw_wards() -> void:
	var positions: Array[Vector2] = []
	var intact: Array[bool] = []
	if _game:
		positions = _game.ward_positions
		intact = _game.ward_intact
	else:
		for i in BoltDeflectionGame.WARD_COUNT:
			positions.append(BoltDeflectionGame.ARENA_CENTER + Vector2.from_angle(-PI / 2.0 + TAU * i
				/ BoltDeflectionGame.WARD_COUNT) * BoltDeflectionGame.WARD_RADIUS)
			intact.append(true)
	for w in positions.size():
		var p := positions[w]
		var ok := intact[w]
		var bob := 3.0 * sin(_elapsed * 2.0 + w * 2.0) if ok else 0.0
		var top := p + Vector2(0, -34 + bob)
		var crystal := PackedVector2Array([top, p + Vector2(16, -6 + bob), p + Vector2(0, 22 + bob), p + Vector2(-16, -6 + bob)])
		draw_set_transform(p + Vector2(0, 30), 0.0, Vector2(1.0, 0.35))
		draw_circle(Vector2.ZERO, 26.0, Color(WARD_COLOR, 0.18 if ok else 0.05))
		draw_set_transform(Vector2.ZERO)
		if ok:
			draw_circle(p + Vector2(0, -6 + bob), 30.0, Color(WARD_COLOR, 0.08 + 0.04 * sin(_elapsed * 3.0 + w)))
			draw_colored_polygon(crystal, Color(WARD_COLOR, 0.55))
			crystal.append(crystal[0])
			draw_polyline(crystal, Color(1, 1, 1, 0.9), 2.0)
		else:
			# Broken: two dim shards on the floor.
			draw_colored_polygon(PackedVector2Array([p + Vector2(-18, 20), p + Vector2(-6, 4), p + Vector2(-2, 22)]),
				Color(WARD_COLOR, 0.25))
			draw_colored_polygon(PackedVector2Array([p + Vector2(4, 22), p + Vector2(12, 0), p + Vector2(20, 20)]),
				Color(WARD_COLOR, 0.25))


func _draw_bolts(now: float) -> void:
	for bolt: Bolt in _game.bolts:
		if now < bolt.spawn_time:
			continue
		var p := bolt.progress(now)
		var dir := (bolt.intercept - bolt.origin).normalized()
		# Its path, faint, and the approach ring closing on the intercept point (osu-style).
		draw_line(bolt.origin, bolt.intercept, Color(BOLT_COLOR, 0.06 + 0.06 * p), 2.0)
		# Target circle and approach ring (osu-style): click when the ring meets the circle.
		var target := Color(BOLT_COLOR, 0.25) if bolt.missed_click else Color(BOLT_COLOR, 0.45 + 0.45 * p)
		draw_circle(bolt.intercept, TARGET_RADIUS, Color(BOLT_COLOR, 0.08 + 0.1 * p))
		draw_arc(bolt.intercept, TARGET_RADIUS, 0, TAU, 40, target, 2.5)
		if not bolt.missed_click:
			draw_arc(bolt.intercept, lerpf(TARGET_RADIUS * 3.5, TARGET_RADIUS, p), 0, TAU, 48,
				Color(DEFLECT_COLOR, 0.3 + 0.7 * p), 3.0)
		var head := bolt.position(now)
		var tail := head - dir * 46.0
		draw_line(tail, head, Color(BOLT_COLOR, 0.35), 9.0)
		draw_line(tail, head, Color(1, 1, 1, 0.9), 3.0)
		draw_circle(head, 7.0, Color(BOLT_COLOR, 0.9))
		draw_circle(head, 3.5, Color.WHITE)


## Deflected bolts flying home, gold.
func _draw_returns(now: float) -> void:
	for r: Dictionary in _game.returns:
		var from: Vector2 = r["from"]
		var to := _game.emitter_positions[int(r["emitter"])]
		var k := clampf((now - float(r["left"])) / maxf(float(r["arrive"]) - float(r["left"]), 0.001), 0.0, 1.0)
		var head := from.lerp(to, k)
		var dir := (to - from).normalized()
		draw_line(head - dir * 50.0, head, Color(DEFLECT_COLOR, 0.4), 9.0)
		draw_line(head - dir * 50.0, head, Color(1, 1, 1, 0.9), 3.0)
		draw_circle(head, 7.0, DEFLECT_COLOR)


func _draw_fx() -> void:
	var alive: Array[Dictionary] = []
	for f: Dictionary in _fx:
		var age: float = _elapsed - float(f["at"])
		var life := FX_TIME * (2.0 if f["kind"] in ["crack", "break", "mend"] else 1.0)
		if age > life:
			continue
		alive.append(f)
		var k := age / life
		var at: Vector2 = f["pos"]
		match String(f["kind"]):
			"spark":
				var dir: Vector2 = f["dir"]
				for i in 6:
					var spread := (-dir if dir != Vector2.ZERO else Vector2.UP).rotated((i - 2.5) * 0.5) * (10.0 + 40.0 * k)
					draw_circle(at + spread, 3.0 * (1.0 - k), Color(BOLT_COLOR, 1.0 - k))
			"crack":
				draw_arc(at, 20.0 + 70.0 * k, 0, TAU, 40, Color(DEFLECT_COLOR, 1.0 - k), 4.0)
			"break":
				draw_arc(at, 20.0 + 60.0 * k, 0, TAU, 40, Color(BROKEN_COLOR, 1.0 - k), 4.0)
			"mend":
				draw_arc(at, 80.0 - 60.0 * k, 0, TAU, 40, Color(WARD_COLOR, 1.0 - k), 4.0)
	_fx = alive


## The shield, where the mouse is: a round construct shield, dimmed while clicks are locked.
func _draw_shield(now: float) -> void:
	var r := _game.tuning.shield_radius
	var locked := _game.is_locked(now)
	var edge := Color(SystemStyle.EDGE, 0.4) if locked else SystemStyle.EDGE
	draw_circle(_shield_pos, r, Color(SystemStyle.CONSTRUCT_FILL, 0.4))
	draw_arc(_shield_pos, r, 0, TAU, 48, edge, 3.0)
	draw_circle(_shield_pos, 5.0, edge)


func _draw_hud(font: Font) -> void:
	var run := _game.run
	draw_string(font, Vector2(30, 50), "Score %d" % int(run.score), HORIZONTAL_ALIGNMENT_LEFT, -1, 30)
	draw_string(font, Vector2(30, 90), "x%d   Streak %d" % [run.get_multiplier(), run.streak], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.GOLD)
	draw_string(font, Vector2(30, 125), "Tier %d   Wards %d / %d" % [run.tier, run.lives, run.rules.max_lives],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 20, SystemStyle.EDGE)
	_draw_readout(font)
	_draw_session_line(font)
	if _autoplay:
		draw_string(font, Vector2(30, 700), "AUTOPLAY", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.ORANGE)


func _draw_popups(font: Font) -> void:
	var alive: Array[Dictionary] = []
	for p: Dictionary in _popups:
		var age: float = _elapsed - float(p["born"])
		if age > 0.8:
			continue
		alive.append(p)
		var color: Color = p["color"]
		color.a *= 1.0 - age / 0.8
		draw_string(font, (p["pos"] as Vector2) + Vector2(-120, -age * 40), p["text"],
			HORIZONTAL_ALIGNMENT_CENTER, 240, 20, color)
	_popups = alive


func _draw_center_text(font: Font, text: String, font_size: int) -> void:
	SystemStyle.draw_window(self, font, Rect2(200, 130, 880, 440), "Training Construct")
	draw_multiline_string(font, Vector2(220, 200), text, HORIZONTAL_ALIGNMENT_CENTER, 840, font_size, -1,
		SystemStyle.TEXT)


func _draw_session_line(font: Font) -> void:
	if _session == null:
		return
	var xp := _session.xp_so_far(_game.run) * Game.hero.xp_multiplier(SKILL)
	draw_string(font, Vector2(30, 158), "Run %d   Training XP +%d   Esc: Finish" % [_session.runs + (0 if _game.run.is_over else 1), int(xp)],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1, 1, 1, 0.75))


func _draw_readout(font: Font) -> void:
	var r := Rect2(940, 30, 310, 84)
	var y := SystemStyle.draw_window(self, font, r, "Construct")
	draw_string(font, Vector2(r.position.x + 18, y + 26), _coach_text, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 36, 22,
		SystemStyle.TEXT)
