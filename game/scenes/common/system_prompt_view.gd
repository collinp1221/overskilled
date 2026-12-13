class_name SystemPromptView
extends Control
## System Prompts (D-122): how the System speaks to the hero. Skill discoveries, level-ups,
## ranks and XP bonuses show here as framed prompt windows at the top of the screen, over
## every scene. Game owns the queue (Game.system_prompt) and one instance of this view, on a
## CanvasLayer, so prompts carry over scene changes. Placeholder look (D-021).

const WIDTH := 560.0
const TOP := 52.0
const GAP := 8.0
const FONT_SIZE := 17
const HEADER_SIZE := 11
const PAD := Vector2(18, 12)
const MAX_SHOWN := 3
const FADE_IN := 0.25
const FADE_OUT := 0.45
const BG := Color(0.03, 0.045, 0.08, 0.93)
const EDGE := Color(0.55, 0.85, 1.0)
const TEXT := Color(0.9, 0.96, 1.0)

## Prompts on screen: {text, age, life}.
var _shown: Array[Dictionary] = []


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
	while _shown.size() < MAX_SHOWN and not Game.system_prompts.is_empty():
		var text: String = Game.system_prompts.pop_front()
		_shown.append({"text": text, "age": 0.0, "life": life_for(text)})
	if not _shown.is_empty() or visible:
		queue_redraw()


func clear() -> void:
	_shown.clear()


func _draw() -> void:
	var font := get_theme_default_font()
	var y := TOP
	for p: Dictionary in _shown:
		var age: float = p["age"]
		var life: float = p["life"]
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
	_draw_corners(ci, box, Color(EDGE, 0.95 * alpha))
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


## Short bright brackets on each corner.
static func _draw_corners(ci: CanvasItem, r: Rect2, c: Color) -> void:
	var l := 10.0
	for corner: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		var sx := 1.0 if corner.x == r.position.x else -1.0
		var sy := 1.0 if corner.y == r.position.y else -1.0
		ci.draw_line(corner, corner + Vector2(l * sx, 0), c, 2.0)
		ci.draw_line(corner, corner + Vector2(0, l * sy), c, 2.0)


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
