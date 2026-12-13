extends Control
## The opening (D-127): a few seconds on Earth, the hero wishing for more, the System answering,
## then the void and the Threshold. Plays once, after New Game's name entry.
## Space / Enter: next beat. Esc: skip. Placeholder art and text (D-021).

## The beats. Narration lines fade in and out over the room; then the System Prompts; then the
## fade to the void. TODO(story): the user owns this text; it's a first draft.
const LINES: PackedStringArray = [
	"Earth. Another ordinary night.",
	"The same room. The same glow of the same screen.",
	"Days that blur together. Nothing ever really changes.",
	"Just once, you think, I want to be more than this.",
]
const LINE_TIME := 3.6  # TODO(tuning)
const LINE_FADE := 0.7
const PROMPT_TIME := 6.0  # both prompts, the second after PROMPT_GAP
const PROMPT_GAP := 2.0
const FADE_TIME := 2.8
const PROMPT_WIDTH := 620.0
const PROMPT_FONT := 22

const ROOM_BG := Color(0.05, 0.06, 0.1)
const NIGHT := Color(0.08, 0.1, 0.18)
const WINDOW_LIGHT := Color(1.0, 0.82, 0.45)
const SCREEN_GLOW := Color(0.55, 0.7, 1.0)
const VOID := Color(0.015, 0.012, 0.035)

## 0..LINES.size()-1 = narration, then PROMPTS, then FADE.
var _beat := 0
var _t := 0.0
var _clock := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _prompts_beat() -> int:
	return LINES.size()


func _fade_beat() -> int:
	return LINES.size() + 1


func _beat_time(beat: int) -> float:
	if beat < LINES.size():
		return LINE_TIME
	return PROMPT_TIME if beat == _prompts_beat() else FADE_TIME


func _process(delta: float) -> void:
	_clock += delta
	_t += delta
	if _t >= _beat_time(_beat):
		_next()
	queue_redraw()


func _next() -> void:
	if _beat >= _fade_beat():
		_finish()
		return
	_beat += 1
	_t = 0.0


func _finish() -> void:
	set_process(false)
	get_tree().change_scene_to_file.call_deferred(Game.EXPLORATION_SCENE)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
			# During the prompts, the first press shows the second prompt at once.
			if _beat == _prompts_beat() and _t < PROMPT_GAP:
				_t = PROMPT_GAP
			else:
				_next()
		KEY_ESCAPE:
			_finish()
		_:
			return
	get_viewport().set_input_as_handled()


func _draw() -> void:
	var font := get_theme_default_font()
	var vs := get_viewport_rect().size
	# How much of Earth is left: all of it during narration, flickering during the prompts,
	# then gone.
	var earth := 1.0
	if _beat == _prompts_beat():
		earth = 0.55 + 0.25 * sin(_clock * 23.0) * sin(_clock * 7.0)
	elif _beat >= _fade_beat():
		earth = maxf(0.0, 0.5 - _t / FADE_TIME * 1.5)
	draw_rect(Rect2(Vector2.ZERO, vs), VOID)
	_draw_room(vs, earth)
	if _beat >= _prompts_beat():
		_draw_void_specks(vs, 1.0 - earth)
	if _beat < LINES.size():
		var a := minf(clampf(_t / LINE_FADE, 0, 1), clampf((LINE_TIME - _t) / LINE_FADE, 0, 1))
		draw_string(font, Vector2(0, vs.y - 90), LINES[_beat], HORIZONTAL_ALIGNMENT_CENTER, vs.x, 24,
			Color(0.92, 0.9, 0.86, a))
	else:
		_draw_prompts(font, vs)
	draw_string(font, Vector2(0, vs.y - 24), "Space: Next    Esc: Skip", HORIZONTAL_ALIGNMENT_CENTER, vs.x, 14,
		Color(1, 1, 1, 0.3))


## A dark room at night: a window onto lit buildings, a desk, a glowing screen.
func _draw_room(vs: Vector2, a: float) -> void:
	if a <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, vs), Color(ROOM_BG, a))
	var win := Rect2(vs.x * 0.12, vs.y * 0.14, vs.x * 0.3, vs.y * 0.42)
	draw_rect(win, Color(NIGHT, a))
	for i in 46:
		var h := hash(i * 7919)
		var p := win.position + Vector2(float(h % 1000) / 1000.0 * (win.size.x - 8), win.size.y * 0.35
			+ float((h / 1000) % 1000) / 1000.0 * (win.size.y * 0.65 - 8))
		var lit := 0.4 + 0.3 * float((h / 7) % 3)
		draw_rect(Rect2(p, Vector2(5, 7)), Color(WINDOW_LIGHT, a * lit * 0.6))
	draw_rect(win, Color(0.2, 0.2, 0.25, a), false, 4.0)
	draw_line(Vector2(win.get_center().x, win.position.y), Vector2(win.get_center().x, win.end.y),
		Color(0.2, 0.2, 0.25, a), 3.0)
	# Desk and screen.
	var desk_y := vs.y * 0.68
	draw_rect(Rect2(vs.x * 0.46, desk_y, vs.x * 0.44, 10), Color(0.16, 0.13, 0.12, a))
	var screen := Rect2(vs.x * 0.55, desk_y - vs.y * 0.24, vs.x * 0.26, vs.y * 0.2)
	var flicker := 0.85 + 0.15 * sin(_clock * 1.3)
	for r: float in [0.75, 0.6, 0.45]:  # a soft glow: overlapping faint discs
		draw_circle(screen.get_center(), screen.size.x * r, Color(SCREEN_GLOW, a * 0.018 * flicker))
	draw_rect(screen.grow(4), Color(0.08, 0.08, 0.1, a))
	draw_rect(screen, Color(SCREEN_GLOW, a * 0.35 * flicker))
	draw_rect(Rect2(screen.get_center() + Vector2(-6, screen.size.y / 2 + 4), Vector2(12, desk_y
		- screen.end.y - 4)), Color(0.08, 0.08, 0.1, a))


## The void showing through as Earth goes.
func _draw_void_specks(vs: Vector2, a: float) -> void:
	for i in 140:
		var h := hash(i * 104729)
		var p := Vector2(float(h % 1280) / 1280.0 * vs.x, float((h / 1280) % 720) / 720.0 * vs.y)
		var tw := 0.25 + 0.2 * sin(_clock * 0.8 + float(h % 100))
		draw_circle(p, 1.2 if h % 3 else 1.8, Color(0.7, 0.65, 1.0, a * tw))


## "Desire for growth detected." then "Candidate: <name>. Accepted."
func _draw_prompts(font: Font, vs: Vector2) -> void:
	var t := _t if _beat == _prompts_beat() else PROMPT_TIME
	var fade := 1.0 if _beat == _prompts_beat() else clampf(1.0 - _t / (FADE_TIME * 0.6), 0, 1)
	var x := (vs.x - PROMPT_WIDTH) / 2.0
	var y := vs.y * 0.34
	var a1 := clampf(t / 0.35, 0, 1) * fade
	var h := SystemPromptView.draw_prompt(self, font, "Desire for growth detected.", Vector2(x, y), PROMPT_WIDTH,
		a1, PROMPT_FONT)
	if t >= PROMPT_GAP:
		var a2 := clampf((t - PROMPT_GAP) / 0.35, 0, 1) * fade
		SystemPromptView.draw_prompt(self, font, "Candidate: %s. Accepted." % Game.hero.display_name,
			Vector2(x, y + h + 14), PROMPT_WIDTH, a2, PROMPT_FONT)
