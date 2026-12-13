extends Control
## Bolt Deflection scene (Shieldwork training, D-158): rough placeholder presentation. All
## rules live in BoltDeflectionGame. This draws the state, plays sounds and forwards the mouse:
## its angle around the hero aims the shield, a click deflects.
## Debug args: --autofinish=<seconds>, --autostart (skip the title), --autoplay (aiming bot).

const TUNING := "res://data/minigames/bolt_deflection.tres"
const SKILL := &"shieldwork"

## The shield ring around the hero, and where bolts appear.
const RING_RADIUS := 110.0
const SPAWN_RADIUS := 560.0
const BOLT_COLOR := Color(0.55, 0.85, 1.0)
const DEFLECT_COLOR := Color(1.0, 0.86, 0.35)
## Seconds a judged bolt's effect (spark, bounce) stays on screen.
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
## Judged bolts still drawn: {angle, result, at (elapsed)}.
var _fx: Array[Dictionary] = []
var _result: TrainingResult
var _session: TrainingSession
var _quitting := false
var _coach_text := ""
## The shield's drawn angle (follows the game's, for the title screen too).
var _shield_angle := -PI / 2.0

@onready var _block_sfx := _make_player(SfxSynth.thwack())
@onready var _deflect_sfx := _make_player(SfxSynth.ding())
@onready var _hit_sfx := _make_player(SfxSynth.buzz())
@onready var _whiff_sfx := _make_player(SfxSynth.tick())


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


func _center() -> Vector2:
	return Vector2(size.x / 2.0, size.y * 0.56)


func _start() -> void:
	_session = TrainingSession.new()
	_quitting = false
	_new_run()


func _new_run(restart: bool = false) -> void:
	_result.hide()
	_game = BoltDeflectionGame.new(load(TUNING) as BoltDeflectionTuning, 0, RESTART_LEAD_IN if restart else -1.0)
	_game.bolt_judged.connect(_on_bolt_judged)
	_game.whiffed.connect(_on_whiffed)
	_game.run.ended.connect(_on_run_ended)
	_game.run.tier_changed.connect(_on_tier_changed)
	_game.aim(_shield_angle)
	if not restart:
		_popups.clear()
	_coach_text = "Guard yourself!"
	_run_started = _elapsed
	_start_usec = Time.get_ticks_usec()
	_state = State.PLAYING


func _process(delta: float) -> void:
	_elapsed += delta
	if _state == State.PLAYING and _autofinish > 0.0 and _elapsed >= _autofinish:
		_quitting = true
		_game.run.end()
	if not _autoplay:
		var to_mouse := get_local_mouse_position() - _center()
		if to_mouse.length() > 8.0:
			_shield_angle = to_mouse.angle()
	if _state == State.PLAYING:
		var now := _now()
		if _autoplay:
			_game.autoplay_step(now)
			_shield_angle = _game.shield_angle
		else:
			_game.aim(_shield_angle)
		_game.update(now)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouseButton
	if mouse and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT and _state == State.PLAYING:
		_game.aim(_shield_angle)
		_game.click(_now())
		return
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
	_fx.append({"angle": bolt.angle, "result": bolt.result, "at": _elapsed})
	var pos := _center() + Vector2.from_angle(bolt.angle) * (RING_RADIUS + 60.0)
	match bolt.result:
		Bolt.Result.DEFLECTED:
			_popup("DEFLECT!", pos, DEFLECT_COLOR)
			_deflect_sfx.play()
		Bolt.Result.BLOCKED:
			_popup("block", pos, Color.LIGHT_GREEN)
			_block_sfx.play()
		Bolt.Result.HIT:
			_popup("OOF", pos, Color.TOMATO)
			_hit_sfx.play()


func _on_whiffed(_now: float) -> void:
	_whiff_sfx.play()
	_popup("too early", _center() + Vector2(0, RING_RADIUS + 70.0), Color(1, 1, 1, 0.6))


func _on_tier_changed(tier: int) -> void:
	_popup("TIER %d" % tier, Vector2(size.x / 2.0, 110), Color.SKY_BLUE)
	var params := _game.tuning.tier_params(tier)
	var prev := _game.tuning.tier_params(tier - 1)
	if params.max_volley > prev.max_volley:
		_coach_text = "Volleys! More than one."
	elif params.max_turn > prev.max_turn:
		_coach_text = "From any side now."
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
	SystemStyle.draw_construct_space(self, Rect2(Vector2.ZERO, size), size.y * 0.56, _elapsed)
	_draw_arena()
	if _game and _state != State.READY:
		_draw_bolts()
	_draw_fx()
	_draw_hero()
	_draw_shield()
	match _state:
		State.READY:
			_draw_center_text(font, "Bolt Deflection  -  Shieldwork Training\n\nThe construct fires bolts of light at you from every side.\nMove the mouse to circle your shield toward them.\nWhen the ring closes, the bolt strikes: click then to deflect it.\nOne bolt past your shield and you start over at tier 1.\n\nMouse: aim the shield    Click: deflect\n\nSpace: Start    Esc: Back (Esc while training: Finish)", 22)
		State.PLAYING, State.OVER:
			_draw_hud(font)
	_draw_popups(font)


func _draw_arena() -> void:
	var c := _center()
	var glow := 0.3 + 0.2 * sin(_elapsed * 2.0)
	# The construct's emitter ring far out, and the guard ring the shield moves on.
	draw_arc(c, SPAWN_RADIUS * 0.62, 0, TAU, 96, Color(SystemStyle.GRID, 0.12 + 0.08 * glow), 2.0)
	draw_arc(c, RING_RADIUS, 0, TAU, 72, Color(SystemStyle.EDGE, 0.18), 1.5)
	draw_set_transform(c + Vector2(0, 46), 0.0, Vector2(1.0, 0.3))
	draw_circle(Vector2.ZERO, 70.0, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO)


func _draw_bolts() -> void:
	var c := _center()
	var now := _now()
	for bolt: Bolt in _game.bolts:
		if now < bolt.spawn_time:
			continue
		var p := bolt.progress(now)
		var dir := Vector2.from_angle(bolt.angle)
		var hit_at := c + dir * RING_RADIUS
		# The approach ring (osu-style): closes on the impact point as the bolt arrives.
		var ring_alpha := 0.25 + 0.75 * p
		draw_arc(hit_at, lerpf(70.0, 16.0, p), 0, TAU, 40, Color(DEFLECT_COLOR, ring_alpha), 3.0)
		draw_circle(hit_at, 5.0, Color(BOLT_COLOR, 0.25 + 0.5 * p))
		# The bolt: a streak of light flying in along its line.
		var radius := lerpf(SPAWN_RADIUS, RING_RADIUS, p)
		var head := c + dir * radius
		var tail := c + dir * (radius + 46.0)
		draw_line(tail, head, Color(BOLT_COLOR, 0.35), 9.0)
		draw_line(tail, head, Color(1, 1, 1, 0.9), 3.0)
		draw_circle(head, 7.0, Color(BOLT_COLOR, 0.9))
		draw_circle(head, 3.5, Color.WHITE)


## Judged bolts: a spark on a block, a bolt flung back on a deflect, a flash on a hit.
func _draw_fx() -> void:
	var c := _center()
	var alive: Array[Dictionary] = []
	for f: Dictionary in _fx:
		var age: float = _elapsed - float(f["at"])
		if age > FX_TIME:
			continue
		alive.append(f)
		var k := age / FX_TIME
		var dir := Vector2.from_angle(float(f["angle"]))
		var at := c + dir * RING_RADIUS
		match int(f["result"]):
			Bolt.Result.DEFLECTED:
				var head := c + dir * lerpf(RING_RADIUS, SPAWN_RADIUS, k)
				draw_line(head, head - dir * 50.0, Color(DEFLECT_COLOR, 1.0 - k), 4.0)
				draw_arc(at, 12.0 + 50.0 * k, 0, TAU, 32, Color(DEFLECT_COLOR, 1.0 - k), 3.0)
			Bolt.Result.BLOCKED:
				for i in 5:
					var spread := dir.rotated((i - 2) * 0.45) * (10.0 + 40.0 * k)
					draw_circle(at + spread, 3.0 * (1.0 - k), Color(BOLT_COLOR, 1.0 - k))
			Bolt.Result.HIT:
				draw_circle(c, 40.0 + 30.0 * k, Color(1.0, 0.3, 0.25, 0.4 * (1.0 - k)))
	_fx = alive


func _draw_hero() -> void:
	var c := _center()
	var skin := Color(0.96, 0.8, 0.66)
	var tunic := Color(0.3, 0.55, 0.95)
	draw_rect(Rect2(c.x - 14, c.y + 8, 11, 30), tunic.darkened(0.35))
	draw_rect(Rect2(c.x + 3, c.y + 8, 11, 30), tunic.darkened(0.35))
	draw_rect(Rect2(c.x - 18, c.y - 26, 36, 38), tunic)
	draw_circle(Vector2(c.x, c.y - 42), 16, skin)
	draw_arc(Vector2(c.x, c.y - 46), 16, PI, TAU, 16, Color(0.35, 0.22, 0.12), 8.0)


## The shield: a curved plate on the guard ring, facing out toward `_shield_angle`.
func _draw_shield() -> void:
	var c := _center()
	var half := deg_to_rad(_game.tuning.shield_half_arc if _game else 28.0)
	var locked := _game != null and _state == State.PLAYING and _game.is_locked(_now())
	var edge := Color(SystemStyle.EDGE, 0.45) if locked else SystemStyle.EDGE
	var pts := PackedVector2Array()
	var steps := 14
	for i in steps + 1:
		pts.append(c + Vector2.from_angle(_shield_angle - half + 2.0 * half * i / steps) * (RING_RADIUS + 9.0))
	for i in range(steps, -1, -1):
		pts.append(c + Vector2.from_angle(_shield_angle - half + 2.0 * half * i / steps) * (RING_RADIUS - 9.0))
	draw_colored_polygon(pts, Color(SystemStyle.CONSTRUCT_FILL, 0.95))
	pts.append(pts[0])
	draw_polyline(pts, edge, 2.5)
	draw_circle(c + Vector2.from_angle(_shield_angle) * RING_RADIUS, 4.0, edge)


func _draw_hud(font: Font) -> void:
	var run := _game.run
	draw_string(font, Vector2(30, 50), "Score %d" % int(run.score), HORIZONTAL_ALIGNMENT_LEFT, -1, 30)
	draw_string(font, Vector2(30, 90), "x%d   Streak %d" % [run.get_multiplier(), run.streak], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.GOLD)
	draw_string(font, Vector2(30, 125), "Tier %d" % run.tier, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, SystemStyle.EDGE)
	_draw_readout(font)
	_draw_session_line(font)
	if _autoplay:
		draw_string(font, Vector2(30, 700), "AUTOPLAY", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.ORANGE)


func _draw_popups(font: Font) -> void:
	var alive: Array[Dictionary] = []
	for p: Dictionary in _popups:
		var age: float = _elapsed - float(p["born"])
		if age > 0.7:
			continue
		alive.append(p)
		var color: Color = p["color"]
		color.a *= 1.0 - age / 0.7
		draw_string(font, (p["pos"] as Vector2) + Vector2(-100, -age * 40), p["text"],
			HORIZONTAL_ALIGNMENT_CENTER, 200, 22, color)
	_popups = alive


func _draw_center_text(font: Font, text: String, font_size: int) -> void:
	SystemStyle.draw_window(self, font, Rect2(220, 140, 840, 420), "Training Construct")
	draw_multiline_string(font, Vector2(240, 210), text, HORIZONTAL_ALIGNMENT_CENTER, 800, font_size, -1,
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
