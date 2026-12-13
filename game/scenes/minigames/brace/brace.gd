extends Control
## Brace Drill scene (Shieldwork, an experiment, D-161): first person. A sparring construct
## strikes at points on the screen; the shield follows the mouse, the button braces. All rules
## live in BraceGame. Not wired to the Threshold yet: run the scene directly.
## Debug args: --autofinish=<seconds>, --autostart (skip the title), --autoplay (bracing bot).

const TUNING := "res://data/minigames/brace.tres"
const SKILL := &"shieldwork"

## Where strikes come from: the sparring construct's body, ahead of the hero.
const FOE_CENTER := Vector2(640, 300)
const TARGET_RADIUS := 36.0
const STRIKE_COLOR := Color(0.55, 0.85, 1.0)
const HEAVY_COLOR := Color(1.0, 0.6, 0.3)
const GOLD := Color(1.0, 0.86, 0.35)
const RESTART_LEAD_IN := 1.5  # TODO(tuning)

enum State { READY, PLAYING, OVER }

var _state := State.READY
var _game: BraceGame
var _autoplay := false
var _autofinish := 0.0
var _frame_clock := false
var _elapsed := 0.0
var _run_started := 0.0
var _start_usec := 0
var _popups: Array[Dictionary] = []
## Impacts drawn for a moment: {pos, color, at}.
var _fx: Array[Dictionary] = []
var _result: TrainingResult
var _session: TrainingSession
var _quitting := false
var _coach_text := ""
var _shield_pos := Vector2(640, 420)
## When the last strike landed on the shield (a flash and a jolt).
var _jolt_at := -10.0
## When the construct last stomped (D-162), and whether it was the bar's first beat.
var _stomp_at := -10.0
var _stomp_accent := false

@onready var _brace_sfx := _make_player(SfxSynth.thwack())
@onready var _perfect_sfx := _make_player(SfxSynth.ding())
@onready var _hit_sfx := _make_player(SfxSynth.buzz())
@onready var _whiff_sfx := _make_player(SfxSynth.tick())
@onready var _stomp_sfx := _make_player(SfxSynth.drum(false))
@onready var _stomp_accent_sfx := _make_player(SfxSynth.drum(true))
@onready var _offbeat_sfx := _make_offbeat_player()


func _ready() -> void:
	if Game.hero.discover(SKILL):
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


## The half-beat tick (D-165): the stomp's drum, higher and softer.
func _make_offbeat_player() -> AudioStreamPlayer:
	var p := _make_player(SfxSynth.drum(false))
	p.pitch_scale = 1.9
	p.volume_db = -7.0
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
	_game = BraceGame.new(load(TUNING) as BraceTuning, 0, RESTART_LEAD_IN if restart else -1.0)
	_game.strike_judged.connect(_on_strike_judged)
	_game.beat.connect(_on_beat)
	_game.offbeat.connect(_offbeat_sfx.play.bind(0.0))
	_game.tempo_changed.connect(_on_tempo_changed)
	_game.whiffed.connect(_on_whiffed)
	_game.mistimed.connect(_on_mistimed)
	_game.run.ended.connect(_on_run_ended)
	_game.run.tier_changed.connect(_on_tier_changed)
	_game.aim(_shield_pos)
	_game.bracing = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if not restart:
		_popups.clear()
	_coach_text = "Brace when it lands!"
	_run_started = _elapsed
	_start_usec = Time.get_ticks_usec()
	_state = State.PLAYING
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN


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
			_game.aim(_shield_pos)
		_game.update(now)
	queue_redraw()


## Brace presses are read before the GUI, so no control on screen can take them.
func _input(event: InputEvent) -> void:
	var mouse := event as InputEventMouseButton
	if mouse == null or mouse.button_index != MOUSE_BUTTON_LEFT or _state != State.PLAYING or _autoplay:
		return
	_game.aim(_shield_pos)
	if mouse.pressed:
		_game.press(_now())
	else:
		_game.release(_now())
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

func _on_strike_judged(s: BraceStrike) -> void:
	var pos := s.end if s.is_hold() else s.start
	match s.result:
		BraceStrike.Result.PERFECT:
			_popup("PERFECT!", pos + Vector2(0, -56), GOLD)
			_fx.append({"pos": pos, "color": GOLD, "at": _elapsed})
			_perfect_sfx.play()
			_jolt_at = _elapsed
		BraceStrike.Result.GOOD:
			_popup("good", pos + Vector2(0, -56), Color.LIGHT_GREEN)
			_fx.append({"pos": pos, "color": STRIKE_COLOR, "at": _elapsed})
			_brace_sfx.play()
			_jolt_at = _elapsed
		BraceStrike.Result.HIT:
			_popup("HIT!", pos + Vector2(0, -56), Color.TOMATO)
			_fx.append({"pos": pos, "color": Color.TOMATO, "at": _elapsed})
			_hit_sfx.play()


## The construct stomps the beat (D-162): a drum, accented on each bar's first beat.
func _on_beat(index: int) -> void:
	_stomp_at = _elapsed
	_stomp_accent = index % 4 == 0
	(_stomp_accent_sfx if _stomp_accent else _stomp_sfx).play()


## A new tempo is coming, after a count-in at it (D-163).
func _on_tempo_changed(bpm: float) -> void:
	_coach_text = "New tempo: %d. Listen..." % int(bpm)


func _on_whiffed(_now: float) -> void:
	_whiff_sfx.play()


func _on_mistimed(s: BraceStrike, early: bool) -> void:
	_popup("Too Early" if early else "Too Late", s.start + Vector2(0, 58), Color(1.0, 0.6, 0.5))


func _on_tier_changed(tier: int) -> void:
	_popup("TIER %d" % tier, Vector2(size.x / 2.0, 80), Color.SKY_BLUE)
	var t := _game.tuning.tier_params(tier)
	var prev := _game.tuning.tier_params(tier - 1)
	var now_p := "".join(t.phrases)
	var prev_p := "".join(prev.phrases)
	if "s" in now_p and not "s" in prev_p:
		_coach_text = "Sweeps: follow them!"
	elif "h" in now_p and not "h" in prev_p:
		_coach_text = "Heavy blows: hold it!"
	elif now_p.count("x") > prev_p.count("x") and t.bpm == prev.bpm:
		_coach_text = "Combinations!"
	elif t.bpm <= prev.bpm:
		_coach_text = "New rhythms!"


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
	SystemStyle.draw_construct_space(self, Rect2(Vector2.ZERO, size), size.y * 0.6, _elapsed)
	_draw_foe()
	var now := _now() if _game and _state == State.PLAYING else 0.0
	if _state == State.PLAYING:
		_draw_shield(now)
		_draw_strikes(now)
	_draw_fx()
	match _state:
		State.READY:
			_draw_center_text(font, "Brace Drill  -  Shieldwork Training (experiment)\n\nThe sparring construct stomps a beat and strikes on it. Each blow shows where it lands.\nMove your shield there and brace (click) as the ring closes.\nHeavy blows: hold the brace until they're spent.\nSweeps: hold, and follow them with the shield.\nOne blow through and you start over at tier 1.\n\nMouse: move the shield    Click / hold: brace\n\nSpace: Start    Esc: Back (Esc while training: Finish)", 21)
		State.PLAYING, State.OVER:
			_draw_hud(font)
	_draw_popups(font)


## The sparring construct, ahead: a tall figure of light, swaying, its arms raised.
func _draw_foe() -> void:
	const A := 0.5  # dimmed, further back: the strikes in front must read first
	# The stomp (D-162): it dips and flares on each beat, and a ring runs out across the floor.
	var stomp := clampf(1.0 - (_elapsed - _stomp_at) / 0.2, 0.0, 1.0)
	var sway := 6.0 * sin(_elapsed * 1.7)
	var c := FOE_CENTER + Vector2(sway, 10.0 * stomp * stomp)
	var glow := 0.4 + 0.2 * sin(_elapsed * 3.0) + 0.5 * stomp
	draw_set_transform(Vector2(640, size.y * 0.6 + 6), 0.0, Vector2(1.0, 0.25))
	draw_circle(Vector2.ZERO, 90.0, Color(0, 0, 0, 0.4))
	var ring := 1.0 - stomp
	if _stomp_at > 0.0 and ring < 1.0:
		draw_arc(Vector2.ZERO, 90.0 + 260.0 * ring, 0, TAU, 64,
			Color(SystemStyle.GRID, (0.55 if _stomp_accent else 0.3) * (1.0 - ring)), 3.0)
	draw_set_transform(Vector2.ZERO)
	SystemStyle.draw_construct_rect(self, Rect2(c + Vector2(-38, -60), Vector2(76, 120)), glow, A)
	SystemStyle.draw_construct_circle(self, c + Vector2(0, -92), 26.0, glow, A)
	draw_circle(c + Vector2(0, -92), 6.0, Color(STRIKE_COLOR, (0.5 + 0.4 * glow) * A))
	for side: float in [-1.0, 1.0]:
		var shoulder := c + Vector2(side * 38.0, -48)
		var hand := c + Vector2(side * 92.0, -110 + 10.0 * sin(_elapsed * 2.3 + side))
		draw_line(shoulder, hand, Color(SystemStyle.EDGE, 0.7 * A), 10.0)
		SystemStyle.draw_construct_circle(self, hand, 14.0, glow, A)
	SystemStyle.draw_construct_rect(self, Rect2(c + Vector2(-34, 60), Vector2(26, 90)), glow * 0.6, A)
	SystemStyle.draw_construct_rect(self, Rect2(c + Vector2(8, 60), Vector2(26, 90)), glow * 0.6, A)


func _draw_strikes(now: float) -> void:
	# Latest first, so the next strike to land is drawn on top.
	var list := _game.strikes.duplicate()
	list.reverse()
	var shown: Array[BraceStrike] = []
	for s: BraceStrike in list:
		if now >= s.show_time:
			shown.append(s)
	# Two layers: the projectiles in flight underneath, every target and ring above them, so a
	# blow never hides a target.
	for s: BraceStrike in shown:
		if not s.holding:
			_draw_projectile(s, s.approach(now))
	# Pairs, half a beat apart (D-165): small arrows from the first to the second (osu's follow
	# points), not a band, which read as a path to drag along (D-166). Under the targets.
	for s: BraceStrike in shown:
		var f := s.follows
		if f != null and f in _game.strikes:
			_draw_follow_points(f.start, s.start, Color(_strike_color(s), 0.4 + 0.5 * f.approach(now)))
	for s: BraceStrike in shown:
		_draw_target(s, now)


## Arrows spaced along the gap between two targets, pointing from `from` to `to`.
func _draw_follow_points(from: Vector2, to: Vector2, color: Color) -> void:
	var gap := to - from
	var dir := gap.normalized()
	var length := gap.length() - TARGET_RADIUS * 2.0
	var count := clampi(int(length / 26.0), 1, 5)
	for i in count:
		var at := from + dir * (TARGET_RADIUS + length * (i + 0.5) / count)
		var side := dir.orthogonal() * 8.0
		draw_polyline(PackedVector2Array([at - dir * 5.0 + side, at + dir * 5.0, at - dir * 5.0 - side]),
			color, 3.0)


func _strike_color(s: BraceStrike) -> Color:
	if s.fumbled:
		return Color.TOMATO
	return HEAVY_COLOR if s.is_hold() else STRIKE_COLOR


## A strike's target circle where it lands, and the approach ring closing on it (osu-style).
func _draw_target(s: BraceStrike, now: float) -> void:
	var a := s.approach(now)
	var color := _strike_color(s)
	# A sweep's path, and its end.
	if s.is_sweep():
		draw_line(s.start, s.end, Color(color, 0.25), TARGET_RADIUS * 1.6)
		draw_arc(s.end, TARGET_RADIUS * 0.8, 0, TAU, 32, Color(color, 0.5), 2.0)
	var at := s.point(now)
	draw_circle(at, TARGET_RADIUS, Color(color, 0.12 + 0.18 * a))
	draw_arc(at, TARGET_RADIUS, 0, TAU, 40, Color(color, 0.5 + 0.5 * a), 3.0)
	if s.is_hold():
		var held := clampf((now - s.impact_time) / s.duration, 0.0, 1.0) if s.holding else 0.0
		draw_arc(at, TARGET_RADIUS - 8.0, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - held), 40, Color(color, 0.9), 6.0)
	if not s.holding and not s.fumbled:
		draw_arc(at, lerpf(TARGET_RADIUS * 3.2, TARGET_RADIUS, a), 0, TAU, 48, Color(GOLD, 0.3 + 0.7 * a), 3.0)


## The blow itself, flying from the construct's hand and growing as it nears: a spinning
## diamond of light with a trail, not a circle, so only targets are round. It fades over the
## last of its flight, so it never sits on its target as the ring closes.
func _draw_projectile(s: BraceStrike, a: float) -> void:
	var fade := clampf((1.0 - a) / 0.25, 0.0, 1.0)
	if fade <= 0.0:
		return
	var hand := FOE_CENTER + Vector2(-92.0 if s.start.x < 640.0 else 92.0, -110)
	var pos := hand.lerp(s.start, a * a)
	var tail := hand.lerp(s.start, maxf(a - 0.12, 0.0) ** 2)
	var r := lerpf(5.0, 16.0, a * a)
	var tint := Color.WHITE.lerp(_strike_color(s), 0.25)
	draw_line(tail, pos, Color(tint, 0.35 * fade), r * 0.8)
	var spin := _elapsed * 8.0
	var points := PackedVector2Array()
	for k in 4:
		points.append(pos + Vector2.from_angle(spin + k * PI / 2.0) * r * (1.0 if k % 2 == 0 else 0.6))
	draw_colored_polygon(points, Color(tint, 0.85 * fade))


func _draw_fx() -> void:
	var alive: Array[Dictionary] = []
	for f: Dictionary in _fx:
		var age: float = _elapsed - float(f["at"])
		if age > 0.4:
			continue
		alive.append(f)
		var k := age / 0.4
		var color: Color = f["color"]
		draw_arc(f["pos"], TARGET_RADIUS + 60.0 * k, 0, TAU, 40, Color(color, 1.0 - k), 5.0 * (1.0 - k) + 1.0)
	_fx = alive


## The shield, first person: a big round shield where the mouse is. Raised (brighter, bigger)
## while braced; a jolt when a blow lands on it.
func _draw_shield(now: float) -> void:
	var r := _game.tuning.shield_radius
	var braced := _game.bracing
	var jolt := clampf(1.0 - (_elapsed - _jolt_at) / 0.15, 0.0, 1.0)
	var pos := _shield_pos + Vector2(0, 6.0 * jolt)
	var scale := (1.08 if braced else 1.0)
	var locked := _game.is_locked(now)
	var edge := Color(SystemStyle.EDGE, 0.4) if locked else (GOLD if braced else SystemStyle.EDGE)
	draw_circle(pos, r * scale, Color(SystemStyle.CONSTRUCT_FILL, 0.55 if braced else 0.3))
	draw_arc(pos, r * scale, 0, TAU, 56, edge, 5.0 if braced else 3.0)
	draw_arc(pos, r * scale - 9.0, 0, TAU, 56, Color(edge, 0.35), 1.5)
	draw_circle(pos, 9.0, Color(edge, 0.8))
	if jolt > 0.0:
		draw_circle(pos, r * scale, Color(1, 1, 1, 0.15 * jolt))


func _draw_hud(font: Font) -> void:
	var run := _game.run
	draw_string(font, Vector2(30, 50), "Score %d" % int(run.score), HORIZONTAL_ALIGNMENT_LEFT, -1, 30)
	draw_string(font, Vector2(30, 90), "x%d   Streak %d" % [run.get_multiplier(), run.streak], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.GOLD)
	draw_string(font, Vector2(30, 125), "Tier %d" % run.tier, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, SystemStyle.EDGE)
	var r := Rect2(940, 30, 310, 84)
	var y := SystemStyle.draw_window(self, font, r, "Construct")
	draw_string(font, Vector2(r.position.x + 18, y + 26), _coach_text, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 36, 22,
		SystemStyle.TEXT)
	if _session:
		var xp := _session.xp_so_far(_game.run) * Game.hero.xp_multiplier(SKILL)
		draw_string(font, Vector2(30, 158), "Run %d   Training XP +%d   Esc: Finish" % [
			_session.runs + (0 if _game.run.is_over else 1), int(xp)], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1, 1, 1, 0.75))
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
		draw_string(font, (p["pos"] as Vector2) + Vector2(-110, -age * 40), p["text"],
			HORIZONTAL_ALIGNMENT_CENTER, 220, 20, color)
	_popups = alive


func _draw_center_text(font: Font, text: String, font_size: int) -> void:
	SystemStyle.draw_window(self, font, Rect2(170, 130, 940, 440), "Training Construct")
	draw_multiline_string(font, Vector2(190, 200), text, HORIZONTAL_ALIGNMENT_CENTER, 900, font_size, -1,
		SystemStyle.TEXT)
