extends Control
## Swinging Sandbags scene: rough placeholder presentation (D-042, D-043). All rules live in
## SandbagsGame. This draws the state, plays sounds and forwards key presses.
## Debug args: --autofinish=<seconds> (end the session then, for recordings), --autostart (skip the title), --autoplay (dodging bot).

const TUNING := "res://data/minigames/swinging_sandbags.tres"
const SKILL := &"footwork"

const LANE_WIDTH := 170.0
const BEAM_Y := 150.0
const FLOOR_Y := 600.0
const HERO_Y := 600.0
## How long before its pass a bag is drawn as dangerous: the shadow turns red and a
## ring closes on it, landing exactly at the pass (the same cue as Strike Calls).
const DANGER_TIME := 0.6

enum State { READY, PLAYING, OVER }

## After a fail the next run starts at once at tier 1 (D-072, D-073), with this much quiet
## time before the first input is needed (D-074).
const RESTART_LEAD_IN := 2.0  # TODO(tuning). Strike Calls uses 1.2 (D-075)

var _state := State.READY
var _game: SandbagsGame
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
var _result: TrainingResult
## The whole training session: runs restart on a loss, XP is banked (D-072).
var _session: TrainingSession
## Set when the player ends training (Esc), so the run's end finishes the session.
var _quitting := false
var _coach_text := ""

@onready var _whoosh := _make_player(SfxSynth.drum(false))
@onready var _perfect := _make_player(SfxSynth.drum(true))
@onready var _thud := _make_player(SfxSynth.thwack())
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
	_game = SandbagsGame.new(load(TUNING) as SandbagsTuning, 0, RESTART_LEAD_IN if restart else -1.0)
	_game.pass_resolved.connect(_on_pass_resolved)
	_game.lanes_changed.connect(_on_lanes_changed)
	_game.run.ended.connect(_on_run_ended)
	_game.run.tier_changed.connect(_on_tier_changed)
	if not restart:
		_popups.clear()
	_coach_text = "Keep moving!"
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
			_game.autoplay_step(now)
		_game.update(now)
	queue_redraw()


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
			match key.keycode:
				KEY_ESCAPE:
					_quitting = true
					_game.run.end()
				KEY_LEFT, KEY_A:
					_game.step(-1, _now())
				KEY_RIGHT, KEY_D:
					_game.step(1, _now())


# --- game signals -------------------------------------------------------------

func _on_pass_resolved(bag: Sandbag, result: SandbagsGame.Result) -> void:
	var pos := Vector2(_bag_x(bag), FLOOR_Y - 90)
	match result:
		SandbagsGame.Result.PERFECT:
			_popup("CLOSE CALL!", pos, Color.GOLD)
			_perfect.play()
		SandbagsGame.Result.DODGE:
			_popup("dodge", pos, Color.LIGHT_GREEN)
			_whoosh.play()
		SandbagsGame.Result.HIT:
			_popup("OOF", pos, Color.TOMATO)
			_thud.play()
			_buzz.play()
		SandbagsGame.Result.NONE:
			_whoosh.play()


func _on_lanes_changed(count: int) -> void:
	_coach_text = "Another lane! %d now." % count


func _on_tier_changed(tier: int) -> void:
	_popup("TIER %d" % tier, Vector2(640, 110), Color.SKY_BLUE)
	var params := _game.tuning.tier_params(tier)
	var prev := _game.tuning.tier_params(tier - 1)
	if params.max_gap_distance > prev.max_gap_distance:
		_coach_text = "Long dashes! Watch the far side."
	elif params.max_bags > prev.max_bags:
		_coach_text = "Several at once! Find the gap."
	elif params.wave_interval < prev.wave_interval:
		_coach_text = "Faster!"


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
	var lines := "Runs: %d    Best tier: %d    Total score: %d\nFootwork XP +%d%s" % [
		_session.runs, _session.best_tier, int(_session.total_score), int(xp * mult),
		"  (x%s)" % String.num(mult, 2) if not is_equal_approx(mult, 1.0) else ""]
	_result.show_result("Training Over!", lines, gain)


func _popup(text: String, pos: Vector2, color: Color) -> void:
	_popups.append({"text": text, "pos": pos, "color": color, "born": _elapsed})


# --- drawing ------------------------------------------------------------------

func _lane_count() -> int:
	return _game.lane_count() if _game else 3


func _lane_x(lane: float) -> float:
	return size.x / 2.0 + (lane - (_lane_count() - 1) / 2.0) * LANE_WIDTH


func _bag_x(bag: Sandbag) -> float:
	return _lane_x(bag.lane)


func _draw() -> void:
	var font := get_theme_default_font()
	SystemStyle.draw_construct_space(self, Rect2(Vector2.ZERO, size), 470.0, _elapsed)
	_draw_yard()
	match _state:
		State.READY:
			_draw_center_text(font, "Swinging Sandbags  -  Footwork Training\n\nThe construct swings bags at you on the beat. Step out of the way.\nWhen the ring closes, the bag hits.\nLeave at the last moment for a close call.\nOne hit and you start over at tier 1. Train as long as you like.\n\nA / D or Left / Right\n\nSpace: Start    Esc: Back (Esc while training: Finish)", 22)
		State.PLAYING:
			_draw_hud(font)
		State.OVER:
			_draw_hud(font)
	_draw_popups(font)


func _draw_yard() -> void:
	var lanes := _lane_count()
	var left := _lane_x(-0.5)
	var right := _lane_x(lanes - 0.5)
	# Lane marks on the floor
	for i in lanes + 1:
		var x := _lane_x(i - 0.5)
		draw_line(Vector2(x, 480), Vector2(x, size.y), Color(SystemStyle.GRID, 0.3), 2.0)
	# Beam and posts: a construct frame (D-129).
	var glow := 0.3 + 0.2 * sin(_elapsed * 2.0)
	SystemStyle.draw_construct_rect(self, Rect2(left - 30, BEAM_Y, 18, 340), glow)
	SystemStyle.draw_construct_rect(self, Rect2(right + 12, BEAM_Y, 18, 340), glow)
	SystemStyle.draw_construct_rect(self, Rect2(left - 30, BEAM_Y - 18, right - left + 60, 22), glow)
	if _game == null:
		_draw_hero(_lane_x(1), false)
		return
	var now := _now()
	# Shadows first, then bags far to near, then the hero in front.
	var sorted: Array[Sandbag] = _game.bags.duplicate()
	sorted.sort_custom(_closer_last.bind(now))
	for bag: Sandbag in sorted:
		_draw_shadow(bag, now)
	for bag: Sandbag in sorted:
		_draw_bag(bag, now)
	var blink := _game.is_invulnerable(now) and int(now * 12.0) % 2 == 0
	if _state != State.READY:
		_draw_hero(_lane_x(_game.hero_lane), blink)


func _closer_last(a: Sandbag, b: Sandbag, now: float) -> bool:
	return a.reach(now) < b.reach(now)


func _reach(bag: Sandbag, now: float) -> float:
	return bag.reach(now)


func _draw_shadow(bag: Sandbag, now: float) -> void:
	var r := _reach(bag, now)
	var w := LANE_WIDTH * 0.8 * (0.3 + 0.7 * r)
	var lead := DANGER_TIME + bag.extra_time
	var danger := bag.next_pass - now < lead
	var c := Color(0.8, 0.1, 0.1, 0.25 + 0.4 * r) if danger else Color(0, 0, 0, 0.15 + 0.35 * r)
	var center := Vector2(_bag_x(bag), FLOOR_Y + 30)
	var full := LANE_WIDTH * 0.8 / 2.0
	draw_set_transform(center, 0.0, Vector2(1.0, 0.28))
	draw_circle(Vector2.ZERO, w / 2.0, c)
	var until := bag.next_pass - now
	if danger and until >= 0.0:
		var progress := 1.0 - until / lead
		draw_arc(Vector2.ZERO, lerpf(full + 70.0, full, progress), 0, TAU, 48, Color(1, 0.85, 0.2, 0.4 + 0.6 * progress), 5.0)
	draw_set_transform(Vector2.ZERO)


func _draw_bag(bag: Sandbag, now: float) -> void:
	var r := _reach(bag, now)
	var x := _bag_x(bag)
	var pos := Vector2(x, lerpf(300.0, 520.0, r))
	var scale := lerpf(0.55, 1.4, r)
	# A beam of light instead of a rope, and a construct block that brightens as it nears.
	draw_line(Vector2(x, BEAM_Y), pos, Color(SystemStyle.EDGE, 0.35), 1.0 + scale)
	var body := Rect2(pos - Vector2(32, 10) * scale, Vector2(64, 90) * scale)
	SystemStyle.draw_construct_rect(self, body, r)
	draw_line(body.position + Vector2(0, body.size.y * 0.3), body.position + Vector2(body.size.x, body.size.y * 0.3),
		Color(SystemStyle.EDGE, 0.3 + 0.4 * r), 1.5)


func _draw_hero(x: float, blink: bool) -> void:
	if blink:
		return
	var c := Color(0.3, 0.55, 0.95)
	draw_circle(Vector2(x, HERO_Y - 70), 18, Color(0.95, 0.8, 0.65))
	draw_rect(Rect2(x - 20, HERO_Y - 52, 40, 52), c)
	draw_rect(Rect2(x - 18, HERO_Y, 14, 30), c.darkened(0.3))
	draw_rect(Rect2(x + 4, HERO_Y, 14, 30), c.darkened(0.3))


func _draw_hud(font: Font) -> void:
	var run := _game.run
	draw_string(font, Vector2(30, 50), "Score %d" % int(run.score), HORIZONTAL_ALIGNMENT_LEFT, -1, 30)
	draw_string(font, Vector2(30, 90), "x%d   Streak %d" % [run.get_multiplier(), run.streak], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.GOLD)
	draw_string(font, Vector2(30, 125), "Tier %d   %d Lanes" % [run.tier, _game.lane_count()], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, SystemStyle.EDGE)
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
