class_name SystemStyle
extends RefCounted
## The System's look (D-122, D-129): what the System shows the hero is drawn as framed System
## windows, and what it runs (training) happens in a construct space in the void. Static drawing
## helpers for any CanvasItem, so every screen shares one palette and frame. Placeholder art (D-021).

## The window: near-black blue, a faint cyan edge, bright corner brackets.
const BG := Color(0.03, 0.045, 0.08, 0.93)
const EDGE := Color(0.55, 0.85, 1.0)
const TEXT := Color(0.9, 0.96, 1.0)
const DIM_TEXT := Color(0.75, 0.85, 0.95, 0.7)
## The void, and the grid the System lays over it for its constructs.
const VOID := Color(0.015, 0.012, 0.035)
const GRID := Color(0.45, 0.75, 1.0)
const CONSTRUCT_FILL := Color(0.07, 0.11, 0.17)
const HEADER_SIZE := 11
const CORNER := 10.0


## A framed System window. `header` follows "SYSTEM" in the header line ("" for none).
## Returns the y where content can start (below the header).
static func draw_window(ci: CanvasItem, font: Font, r: Rect2, header: String = "", alpha: float = 1.0) -> float:
	draw_frame(ci, r, alpha)
	var hp := r.position + Vector2(18, 18)
	ci.draw_colored_polygon(PackedVector2Array([hp + Vector2(0, -4), hp + Vector2(4, 0), hp + Vector2(0, 4),
		hp + Vector2(-4, 0)]), Color(EDGE, alpha))
	# Narrow windows drop "SYSTEM ·", then the letter spacing, so the header fits inside the frame.
	var room := r.end.x - (hp.x + 10.0) - 12.0
	var text := spaced("System") + ("   ·   " + spaced(header) if not header.is_empty() else "")
	for option: String in [spaced(header), header.to_upper()]:
		if header.is_empty() or font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, HEADER_SIZE).x <= room:
			break
		text = option
	ci.draw_string(font, hp + Vector2(10, 4), text, HORIZONTAL_ALIGNMENT_LEFT, room, HEADER_SIZE,
		Color(EDGE, 0.8 * alpha))
	return r.position.y + 34.0


## A window without a header line (small readouts).
static func draw_frame(ci: CanvasItem, r: Rect2, alpha: float = 1.0) -> void:
	ci.draw_rect(r, Color(BG, BG.a * alpha))
	ci.draw_rect(r, Color(EDGE, 0.35 * alpha), false, 1.0)
	draw_corners(ci, r, Color(EDGE, 0.95 * alpha))


## Lock-on brackets around a circle of `radius` at `c` (the System marking something it sees).
static func draw_lock(ci: CanvasItem, c: Vector2, radius: float, color: Color, length: float = 9.0,
		width: float = 2.0) -> void:
	draw_corners(ci, Rect2(c - Vector2(radius, radius), Vector2(radius, radius) * 2.0), color, length, width)


## A thin System gauge: dark track, a fill, a cyan edge.
static func draw_gauge(ci: CanvasItem, r: Rect2, fraction: float, fill: Color) -> void:
	ci.draw_rect(r, Color(0.06, 0.09, 0.14, 0.95))
	ci.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(fraction, 0.0, 1.0), r.size.y)), fill)
	ci.draw_rect(r, Color(EDGE, 0.45), false, 1.0)


## Short bright brackets on each corner.
static func draw_corners(ci: CanvasItem, r: Rect2, c: Color, length: float = CORNER, width: float = 2.0) -> void:
	for corner: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		var sx := 1.0 if corner.x == r.position.x else -1.0
		var sy := 1.0 if corner.y == r.position.y else -1.0
		ci.draw_line(corner, corner + Vector2(length * sx, 0), c, width)
		ci.draw_line(corner, corner + Vector2(0, length * sy), c, width)


## "Training" → "T R A I N I N G": the System's header lettering.
static func spaced(text: String) -> String:
	return " ".join(text.to_upper().split(""))


## A construct space: the void, faint specks, and a glowing grid floor in perspective from
## `horizon` down, with a few slow scan lines. `clock` animates it.
static func draw_construct_space(ci: CanvasItem, r: Rect2, horizon: float, clock: float) -> void:
	ci.draw_rect(r, VOID)
	for i in 90:
		var h := hash(i * 104729)
		var p := r.position + Vector2(float(h % 1000) / 1000.0 * r.size.x, float((h / 1000) % 1000) / 1000.0
			* (horizon - r.position.y))
		var tw := 0.2 + 0.15 * sin(clock * 0.8 + float(h % 100))
		ci.draw_circle(p, 1.2 if h % 3 else 1.7, Color(0.7, 0.65, 1.0, tw))
	if horizon >= r.end.y:
		return  # no floor (a top-down space)
	# Floor: a soft band at the horizon, then converging lines and receding rows.
	var floor := Rect2(r.position.x, horizon, r.size.x, r.end.y - horizon)
	ci.draw_rect(floor, Color(0.03, 0.05, 0.09))
	var vanish := Vector2(r.get_center().x, horizon - 260.0)
	for k in range(-12, 13):
		var bottom := Vector2(r.get_center().x + k * 120.0, r.end.y)
		var top := vanish.lerp(bottom, 260.0 / (r.end.y - vanish.y))
		ci.draw_line(top, bottom, Color(GRID, 0.16), 1.0)
	for j in 9:
		var f := pow(float(j) / 8.0, 1.8)
		var y := lerpf(horizon, r.end.y, f)
		ci.draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Color(GRID, 0.08 + 0.14 * f), 1.0)
	ci.draw_line(Vector2(r.position.x, horizon), Vector2(r.end.x, horizon), Color(GRID, 0.45), 1.5)
	# A scan line sweeping down the floor.
	var scan := horizon + fposmod(clock * 60.0, r.end.y - horizon)
	ci.draw_line(Vector2(r.position.x, scan), Vector2(r.end.x, scan), Color(GRID, 0.12), 2.0)


## A construct shape: dark fill, glowing outline. `glow` 0..1 brightens it; `alpha` < 1 is a
## construct not yet materialized (a faint ghost, D-143).
static func draw_construct_rect(ci: CanvasItem, r: Rect2, glow: float = 0.0, alpha: float = 1.0) -> void:
	ci.draw_rect(r, Color(CONSTRUCT_FILL, CONSTRUCT_FILL.a * alpha))
	ci.draw_rect(r, Color(EDGE, (0.55 + 0.45 * glow) * alpha), false, 1.5)


static func draw_construct_circle(ci: CanvasItem, c: Vector2, radius: float, glow: float = 0.0,
		alpha: float = 1.0) -> void:
	ci.draw_circle(c, radius, Color(CONSTRUCT_FILL, CONSTRUCT_FILL.a * alpha))
	ci.draw_arc(c, radius, 0, TAU, 48, Color(EDGE, (0.55 + 0.45 * glow) * alpha), 1.5)


## A Theme for Godot controls in the System's look (D-134): buttons, text fields and panels.
## Set it on a screen's root (`theme = SystemStyle.make_theme()`); children inherit it.
static func make_theme() -> Theme:
	var t := Theme.new()
	var states := {
		"normal": [Color(BG, 0.85), Color(EDGE, 0.35), 1],
		"hover": [Color(0.07, 0.12, 0.2, 0.95), Color(EDGE, 0.75), 1],
		"pressed": [Color(EDGE, 0.25), EDGE, 1],
		"focus": [Color(0, 0, 0, 0), EDGE, 2],
		"disabled": [Color(BG, 0.4), Color(EDGE, 0.12), 1],
	}
	for state: String in states:
		var v: Array = states[state]
		t.set_stylebox(state, "Button", _box(v[0], v[1], v[2]))
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_focus_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color(TEXT, 0.3))
	t.set_stylebox("normal", "LineEdit", _box(Color(0.02, 0.03, 0.06, 0.95), Color(EDGE, 0.5), 1))
	t.set_stylebox("focus", "LineEdit", _box(Color(0, 0, 0, 0), EDGE, 2))
	t.set_color("font_color", "LineEdit", TEXT)
	t.set_color("font_placeholder_color", "LineEdit", Color(TEXT, 0.35))
	t.set_color("caret_color", "LineEdit", EDGE)
	t.set_stylebox("panel", "PanelContainer", _box(BG, Color(EDGE, 0.45), 1, 24))
	t.set_color("font_color", "Label", TEXT)
	return t


static func _box(bg: Color, border: Color, width: int, margin: float = 10.0) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = bg
	b.border_color = border
	b.set_border_width_all(width)
	b.set_content_margin_all(margin)
	return b
