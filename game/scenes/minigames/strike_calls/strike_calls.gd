extends Control
## Strike Calls scene: rough placeholder presentation (D-021). All rules live in
## StrikeCallsGame. This draws the state, plays sounds and forwards key presses.
## Debug args: --autofinish=<seconds> (end the session then, for recordings), --autostart (skip the title), --autoplay (perfect bot).

const TUNING := "res://data/minigames/strike_calls.tres"
const SKILL := &"swordplay"

const ZONE_RADIUS := 34.0
const RING_START := 130.0
const DUMMY_CENTER := Vector2(640, 390)
const ZONE_OFFSETS := {
	StrikeCall.Zone.HIGH: Vector2(0, -170),
	StrikeCall.Zone.LEFT: Vector2(-120, -10),
	StrikeCall.Zone.RIGHT: Vector2(120, -10),
	StrikeCall.Zone.LOW: Vector2(0, 160),
	StrikeCall.Zone.CENTRE: Vector2(0, -10),
}
const ZONE_KEYS := {
	StrikeCall.Zone.HIGH: "W",
	StrikeCall.Zone.LEFT: "A",
	StrikeCall.Zone.RIGHT: "D",
	StrikeCall.Zone.LOW: "S",
	StrikeCall.Zone.CENTRE: "Space",
}
const ZONE_NAMES := {
	StrikeCall.Zone.HIGH: "HIGH!",
	StrikeCall.Zone.LEFT: "LEFT!",
	StrikeCall.Zone.RIGHT: "RIGHT!",
	StrikeCall.Zone.LOW: "LOW!",
	StrikeCall.Zone.CENTRE: "CENTRE!",
}
const KEY_TO_ZONE := {
	KEY_W: StrikeCall.Zone.HIGH, KEY_UP: StrikeCall.Zone.HIGH,
	KEY_A: StrikeCall.Zone.LEFT, KEY_LEFT: StrikeCall.Zone.LEFT,
	KEY_D: StrikeCall.Zone.RIGHT, KEY_RIGHT: StrikeCall.Zone.RIGHT,
	KEY_S: StrikeCall.Zone.LOW, KEY_DOWN: StrikeCall.Zone.LOW,
	KEY_SPACE: StrikeCall.Zone.CENTRE,
}

enum State { READY, PLAYING, OVER }

## After a fail the next run starts at once at tier 1 (D-072, D-073), with this much quiet
## time before the first input is needed (D-074).
const RESTART_LEAD_IN := 1.2  # TODO(tuning)

var _state := State.READY
var _game: StrikeCallsGame
var _autoplay := false
## --autofinish=<seconds>: end the training session after this long (0 = off).
var _autofinish := 0.0
## Movie Maker mode advances time per frame, so use frame time there instead of the wall clock.
var _frame_clock := false
var _elapsed := 0.0
## _elapsed when the current run started (frame-clock mode measures run time from it).
var _run_started := 0.0
var _start_usec := 0
## Floating feedback: {text, pos, color, born}.
var _popups: Array[Dictionary] = []
var _flashes: Dictionary = {}  # Zone → time of last hit
var _coach_text := ""
var _result: TrainingResult
## The whole training session: runs restart on a loss, XP is banked (D-072).
var _session: TrainingSession
## Set when the player ends training (Esc), so the run's end finishes the session.
var _quitting := false

@onready var _drum := _make_player(SfxSynth.drum(false))
@onready var _drum_accent := _make_player(SfxSynth.drum(true))
@onready var _thwack := _make_player(SfxSynth.thwack())
@onready var _buzz := _make_player(SfxSynth.buzz())


func _ready() -> void:
	if Game.hero.discover(SKILL):  # entering a minigame reveals its skill (D-107)
		Game.system_prompt(Game.hero.get_skill(SKILL).discovery_line())
	# Also check engine args: PowerShell strips a bare `--` when calling tools/godot.ps1.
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


## A new training session, starting with its first run.
func _start() -> void:
	_session = TrainingSession.new()
	_quitting = false
	_new_run()


## A fresh run (tier 1) inside the current session. A restart after a fail gets a short
## lead-in and keeps the feedback popups on screen (D-074).
func _new_run(restart: bool = false) -> void:
	_result.hide()
	_game = StrikeCallsGame.new(load(TUNING) as StrikeCallsTuning, 0, RESTART_LEAD_IN if restart else 0.0)
	_game.beat.connect(_on_beat)
	_game.call_added.connect(_on_call_added)
	_game.call_judged.connect(_on_call_judged)
	_game.stray_strike.connect(_on_stray_strike)
	_game.run.ended.connect(_on_run_ended)
	_game.run.tier_changed.connect(_on_tier_changed)
	if not restart:
		_popups.clear()
	_flashes.clear()
	_coach_text = "Ready..."
	_run_started = _elapsed
	_start_usec = Time.get_ticks_usec()
	_state = State.PLAYING


func _process(delta: float) -> void:
	_elapsed += delta
	if _state == State.PLAYING and _autofinish > 0.0 and _elapsed >= _autofinish:
		_quitting = true
		_game.run.end()
	if _state == State.PLAYING:
		var now := _now()
		if _autoplay:
			# Strike before update(), so a slow frame can't expire a call first.
			for call: StrikeCall in _game.pending_calls():
				if not call.is_feint and now >= call.time:
					_game.press(call.zone, call.time)
		_game.update(now)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match _state:
		State.READY:
			if key.keycode == KEY_SPACE:
				_start()
			elif key.keycode == KEY_ESCAPE:
				get_tree().change_scene_to_file(Game.return_scene)
		State.PLAYING:
			if key.keycode == KEY_ESCAPE:
				_quitting = true
				_game.run.end()
			elif KEY_TO_ZONE.has(key.keycode):
				_game.press(KEY_TO_ZONE[key.keycode], _now())
		State.OVER:
			if key.keycode in [KEY_SPACE, KEY_ENTER] and _result.is_animating():
				_result.skip()
			elif key.keycode == KEY_SPACE:
				_start()
			elif key.keycode == KEY_ESCAPE:
				get_tree().change_scene_to_file(Game.return_scene)


# --- game signals -------------------------------------------------------------

func _on_beat(index: int) -> void:
	if index % 4 == 0:
		_drum_accent.play()
	else:
		_drum.play()


func _on_call_added(call: StrikeCall) -> void:
	_coach_text = "Don't!" if call.is_feint else ZONE_NAMES[call.zone]


func _on_call_judged(call: StrikeCall) -> void:
	var pos := _zone_pos(call.zone) + Vector2(0, -ZONE_RADIUS - 14)
	match call.result:
		StrikeCall.Result.PERFECT:
			_popup("PERFECT", pos, Color.GOLD)
			_flashes[call.zone] = _now()
			_thwack.play()
		StrikeCall.Result.GOOD:
			_popup("GOOD", pos, Color.LIGHT_GREEN)
			_flashes[call.zone] = _now()
			_thwack.play()
		StrikeCall.Result.MISS:
			_popup("MISS", pos, Color.TOMATO)
			_buzz.play()
		StrikeCall.Result.AVOIDED:
			_popup("good restraint", pos, Color.LIGHT_GRAY)


func _on_stray_strike(zone: StrikeCall.Zone) -> void:
	_popup("MISS", _zone_pos(zone) + Vector2(0, -ZONE_RADIUS - 14), Color.TOMATO)
	_buzz.play()


func _on_tier_changed(tier: int) -> void:
	_popup("TIER %d" % tier, Vector2(640, 110), Color.SKY_BLUE)


func _on_run_ended(_final_score: float) -> void:
	_session.add_run(_game.run)
	if _quitting:
		_finish_session()
	else:
		# The run is lost: training goes straight on from tier 1 (D-072 to D-074).
		_new_run.call_deferred(true)


## Ends training: the banked XP goes to the skill, and the result screen shows it.
func _finish_session() -> void:
	_state = State.OVER
	var mult := Game.hero.xp_multiplier(SKILL)
	var xp := _session.total_xp
	var gain := _session.finish(Game.hero, SKILL)
	var lines := "Runs: %d    Best tier: %d    Total score: %d\nSwordplay XP +%d%s" % [
		_session.runs, _session.best_tier, int(_session.total_score), int(xp * mult),
		"  (x%s)" % String.num(mult, 2) if not is_equal_approx(mult, 1.0) else ""]
	_result.show_result("Training Over!", lines, gain)


func _popup(text: String, pos: Vector2, color: Color) -> void:
	_popups.append({"text": text, "pos": pos, "color": color, "born": _elapsed})


# --- drawing ------------------------------------------------------------------

func _zone_pos(zone: StrikeCall.Zone) -> Vector2:
	return DUMMY_CENTER + ZONE_OFFSETS[zone]


func _draw() -> void:
	var font := get_theme_default_font()
	SystemStyle.draw_construct_space(self, Rect2(Vector2.ZERO, size), 560.0, _elapsed)
	_draw_dummy()
	match _state:
		State.READY:
			_draw_center_text(font, "Strike Calls  -  Swordplay Training\n\nStrike the lit spot ON the beat, when the ring closes.\nDon't strike red calls.\nOne miss and you start over at tier 1. Train as long as you like.\n\nW A S D / Arrows,  Space = Centre (later tiers)\n\nSpace: Start    Esc: Back (Esc while training: Finish)", 22)
		State.PLAYING:
			_draw_calls()
			_draw_hud(font)
		State.OVER:
			_draw_hud(font)
	_draw_popups(font)


func _draw_dummy() -> void:
	# A training construct (D-129): dark shapes edged in the System's light, pulsing gently.
	var glow := 0.3 + 0.2 * sin(_elapsed * 2.0)
	SystemStyle.draw_construct_rect(self, Rect2(DUMMY_CENTER + Vector2(-22, -150), Vector2(44, 340)), glow)
	SystemStyle.draw_construct_rect(self, Rect2(DUMMY_CENTER + Vector2(-150, -24), Vector2(300, 28)), glow)
	SystemStyle.draw_construct_circle(self, DUMMY_CENTER + Vector2(0, -170), 48, glow)
	draw_circle(DUMMY_CENTER + Vector2(0, -170), 6, Color(SystemStyle.EDGE, 0.5 + glow))
	for zone: StrikeCall.Zone in ZONE_OFFSETS:
		var pos := _zone_pos(zone)
		var flash_age: float = _now() - float(_flashes.get(zone, -10.0)) if _state == State.PLAYING else 10.0
		var fill := Color(1, 1, 1, clampf(0.6 - flash_age * 2.0, 0.0, 0.6))
		draw_circle(pos, ZONE_RADIUS, SystemStyle.CONSTRUCT_FILL)
		draw_circle(pos, ZONE_RADIUS, fill)
		draw_arc(pos, ZONE_RADIUS, 0, TAU, 48, Color(SystemStyle.EDGE, 0.6), 2.0)
		draw_string(get_theme_default_font(), pos + Vector2(-40, ZONE_RADIUS + 22), ZONE_KEYS[zone],
			HORIZONTAL_ALIGNMENT_CENTER, 80, 16, SystemStyle.DIM_TEXT)


func _draw_calls() -> void:
	var now := _now()
	for call: StrikeCall in _game.pending_calls():
		if now < call.show_time:
			continue
		var pos := _zone_pos(call.zone)
		var progress := clampf((now - call.show_time) / (call.time - call.show_time), 0.0, 1.0)
		var color := Color.RED if call.is_feint else Color.YELLOW
		draw_circle(pos, ZONE_RADIUS, Color(color, 0.35 + 0.4 * progress))
		draw_arc(pos, lerpf(RING_START, ZONE_RADIUS, progress), 0, TAU, 64, color, 4.0)


func _draw_hud(font: Font) -> void:
	var run := _game.run
	draw_string(font, Vector2(30, 50), "Score %d" % int(run.score), HORIZONTAL_ALIGNMENT_LEFT, -1, 30)
	draw_string(font, Vector2(30, 90), "x%d   Streak %d" % [run.get_multiplier(), run.streak], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.GOLD)
	draw_string(font, Vector2(30, 125), "Tier %d   %d BPM" % [run.tier, int(_game.get_bpm())], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, SystemStyle.EDGE)
	for i in (run.rules.max_lives if run.rules.max_lives > 1 else 0):  # one life: no display (D-073)
		var c := Color.TOMATO if i < run.lives else Color(0.3, 0.3, 0.3)
		draw_circle(Vector2(1220 - i * 40, 45), 14, c)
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
		color.a = 1.0 - age / 0.7
		draw_string(font, (p["pos"] as Vector2) + Vector2(-100, -age * 40), p["text"],
			HORIZONTAL_ALIGNMENT_CENTER, 200, 22, color)
	_popups = alive


func _draw_center_text(font: Font, text: String, font_size: int) -> void:
	SystemStyle.draw_window(self, font, Rect2(240, 160, 800, 400), "Training Construct")
	draw_multiline_string(font, Vector2(260, 230), text, HORIZONTAL_ALIGNMENT_CENTER, 760, font_size, -1,
		SystemStyle.TEXT)


## Session progress under the run HUD: which run this is and the XP banked so far (D-072).
func _draw_session_line(font: Font) -> void:
	if _session == null:
		return
	var xp := _session.xp_so_far(_game.run) * Game.hero.xp_multiplier(SKILL)
	draw_string(font, Vector2(30, 158), "Run %d   Training XP +%d   Esc: Finish" % [_session.runs + (0 if _game.run.is_over else 1), int(xp)],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1, 1, 1, 0.75))


## The construct running the training speaks through a small System readout (D-129).
func _draw_readout(font: Font) -> void:
	var r := Rect2(940, 30, 310, 84)  # clear of System Prompts (top centre)
	var y := SystemStyle.draw_window(self, font, r, "Construct")
	draw_string(font, Vector2(r.position.x + 18, y + 26), _coach_text, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 36, 22,
		SystemStyle.TEXT)
