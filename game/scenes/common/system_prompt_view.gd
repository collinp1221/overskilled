class_name SystemPromptView
extends Control
## System Prompts (D-122): how the System speaks to the hero. Skill discoveries, level-ups,
## ranks and XP bonuses show here as framed prompt windows at the top of the screen, over
## every scene. Game owns the queue (Game.system_prompt) and one instance of this view, on a
## CanvasLayer, so prompts carry over scene changes. Placeholder look (D-021).

const WIDTH := 560.0
const TOP := 70.0  # below the map HUD (D-135)
const GAP := 8.0
const FONT_SIZE := 17
const HEADER_SIZE := 11
const PAD := Vector2(18, 12)
const MAX_SHOWN := 3
const FADE_IN := 0.25
const FADE_OUT := 0.45
## An alone prompt (D-221): this long after the last other prompt has gone, it shows by itself,
## larger and lower, for ALONE_LIFE seconds; nothing else shows until it's gone.
const ALONE_PAUSE := 1.0  # TODO(tuning)
const ALONE_LIFE := 5.0  # TODO(tuning)
const ALONE_FADE_IN := 0.9
const ALONE_FONT_SIZE := 26
const ALONE_WIDTH := 640.0
const BG := SystemStyle.BG
const EDGE := SystemStyle.EDGE
const TEXT := SystemStyle.TEXT

## Prompts on screen: {text, age, life, alone}.
var _shown: Array[Dictionary] = []
## Seconds since the screen last had a prompt on it (for an alone prompt's pause).
var _empty_for: float = 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Seconds a prompt stays up: longer text stays longer.
static func life_for(text: String) -> float:
	return clampf(2.6 + text.length() / 28.0, 2.6, 6.5)  # TODO(tuning)


func _process(delta: float) -> void:
	for p: Dictionary in _shown:
		p["age"] = float(p["age"]) + delta
	_shown = _shown.filter(func(p: Dictionary) -> bool: return float(p["age"]) < float(p["life"]))
	_empty_for = _empty_for + delta if _shown.is_empty() else 0.0
	while not Game.prompts_held and _shown.size() < MAX_SHOWN and not Game.system_prompts.is_empty():
		if _shown.size() == 1 and bool(_shown[0]["alone"]):
			break  # an alone prompt keeps the screen to itself
		var next: Dictionary = Game.system_prompts[0]
		var text: String = next["text"]
		if bool(next["alone"]):
			if not _shown.is_empty() or _empty_for < ALONE_PAUSE:
				break  # waits for the others to go, then a beat of nothing
			Game.system_prompts.pop_front()
			_shown.append({"text": text, "age": 0.0, "life": ALONE_LIFE, "alone": true})
			break
		Game.system_prompts.pop_front()
		_shown.append({"text": text, "age": 0.0, "life": life_for(text), "alone": false})
	if not _shown.is_empty() or visible:
		queue_redraw()


func clear() -> void:
	_shown.clear()
	_empty_for = 0.0


func _draw() -> void:
	var font := get_theme_default_font()
	var y := TOP
	for p: Dictionary in _shown:
		var age: float = p["age"]
		var life: float = p["life"]
		if bool(p["alone"]):  # D-221: by itself, larger, a third of the way down, fading in slowly
			var a := minf(clampf(age / ALONE_FADE_IN, 0.0, 1.0), clampf((life - age) / FADE_OUT, 0.0, 1.0))
			var vp := get_viewport_rect().size
			draw_prompt(self, font, String(p["text"]), Vector2((vp.x - ALONE_WIDTH) / 2.0, vp.y * 0.3),
				ALONE_WIDTH, a, ALONE_FONT_SIZE)
			continue
		var alpha := minf(clampf(age / FADE_IN, 0.0, 1.0), clampf((life - age) / FADE_OUT, 0.0, 1.0))
		var slide := (1.0 - clampf(age / FADE_IN, 0.0, 1.0)) * -10.0
		var h := draw_prompt(self, font, String(p["text"]), Vector2((get_viewport_rect().size.x - WIDTH) / 2.0,
			y + slide), WIDTH, alpha)
		y += h + GAP


## Draws one System Prompt window with its top-left at `at` on any canvas item (the intro uses
## it too, larger). Returns its height.
static func draw_prompt(ci: CanvasItem, font: Font, text: String, at: Vector2, width: float, alpha: float,
		font_size: int = FONT_SIZE) -> float:
	var line_h := font_size * 1.3
	var lines := _wrap(font, text, width - PAD.x * 2.0, font_size)
	var h := PAD.y * 2.0 + 16.0 + lines.size() * line_h
	var box := Rect2(at, Vector2(width, h))
	ci.draw_rect(box, Color(BG, BG.a * alpha))
	ci.draw_rect(box, Color(EDGE, 0.35 * alpha), false, 1.0)
	SystemStyle.draw_corners(ci, box, Color(EDGE, 0.95 * alpha))
	# Header: a small diamond and "SYSTEM".
	var hp := box.position + Vector2(PAD.x, PAD.y + 6.0)
	ci.draw_colored_polygon(PackedVector2Array([hp + Vector2(0, -4), hp + Vector2(4, 0), hp + Vector2(0, 4),
		hp + Vector2(-4, 0)]), Color(EDGE, alpha))
	ci.draw_string(font, hp + Vector2(10, 4), "S Y S T E M", HORIZONTAL_ALIGNMENT_LEFT, -1, HEADER_SIZE,
		Color(EDGE, 0.8 * alpha))
	for i in lines.size():
		ci.draw_string(font, box.position + Vector2(PAD.x, PAD.y + 16.0 + font_size + i * line_h), lines[i],
			HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(TEXT, alpha))
	return h


static func _wrap(font: Font, text: String, width: float, font_size: int = FONT_SIZE) -> PackedStringArray:
	var out: PackedStringArray = []
	var line := ""
	for word: String in text.split(" "):
		var next := word if line.is_empty() else line + " " + word
		if not line.is_empty() and font.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width:
			out.append(line)
			line = word
		else:
			line = next
	out.append(line)
	return out
