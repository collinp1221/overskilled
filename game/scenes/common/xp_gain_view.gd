class_name XpGainView
extends Control
## Animated XP bars for a result screen (training and combat). Plays a list of XpGain with
## every bar filling at once (D-111): each bar fills, every level-up flashes, pops the level, rings
## a rising note and throws sparks; milestones and the end of a bar play a fanfare.
## A rank-up (D-078) pauses the bar, flashes, shows a banner and recolors the bar.
## Many bars switch to compact rows, then to columns, so they fit the view's size (D-111).
## Pacing comes from XpBarTimeline. The parent forwards "skip" input (skip()).

signal finished

const ROW_HEIGHT := 102.0  # bar, then two lines of gains (D-111)
const BAR_Y := 34.0
const BAR_HEIGHT := 20.0
## Compact rows (D-111), used when the full rows don't fit.
const COMPACT_ROW := 58.0
const COMPACT_BAR_Y := 24.0
const COMPACT_BAR_HEIGHT := 12.0
const COLUMN_GAP := 32.0
const PRE_DELAY := 0.15  # TODO(tuning)
## Fanfares closer together than this play once (bars finish together now).
const FANFARE_SPACING := 0.12
## Semitones for consecutive level-ups (major pentatonic), held at the top once reached.
const NOTES: Array[int] = [0, 2, 4, 7, 9, 12, 14, 16, 19]
const DING_SPACING := 0.055
const TICK_SPACING := 0.07
const HERO_COLOR := Color(1.0, 0.78, 0.3)
const SKILL_COLOR := Color(0.35, 0.75, 1.0)
const GOLD := Color(1.0, 0.86, 0.35)
## How long a rank-up holds its bar, and how long its banner shows.
const RANK_HOLD := 0.9  # TODO(tuning)
const BANNER_TIME := 1.6  # TODO(tuning)
## A newly discovered skill's row (D-140): scanned in by the System, then marked "NEW SKILL".
const REVEAL_TIME := 0.6  # TODO(tuning)

## Lines a full row may use for its unlocks (milestones). They wrap; when they don't fit, the
## latest are kept and the rest counted ("+2 more"). Rows stack, so only a lone row (the
## training result) has room for more than one.
var milestone_lines: int = 1
## Between items on a gains line.
const GAP := "   "

var _gains: Array[XpGain] = []
var _timelines: Array[XpBarTimeline] = []
var _starts: Array[float] = []
## Per bar: {level, progress, ups, pop (time of the last level-up), milestones (shown count), done,
## held (seconds paused for rank-ups so far)}.
var _rows: Array[Dictionary] = []
var _t := 0.0
var _end_time := 0.0
var _done := false
var _last_ding := -10.0
var _last_tick := -10.0
var _last_fanfare := -10.0
## {pos, vel, age, color}
var _sparks: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
## The latest rank-up: {text, color, row, t}; empty when none.
var _banner: Dictionary = {}

var _ding: AudioStreamPlayer
var _fanfare: AudioStreamPlayer
var _tick: AudioStreamPlayer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ding = _make_player(SfxSynth.ding(), -4.0)
	_fanfare = _make_player(SfxSynth.fanfare(), -2.0)
	_tick = _make_player(SfxSynth.tick(), -12.0)


func _make_player(stream: AudioStream, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = db
	p.max_polyphony = 6
	add_child(p)
	return p


## Starts animating `gains` (an empty list finishes at once).
func play(gains: Array[XpGain]) -> void:
	_gains = gains
	_timelines.clear()
	_starts.clear()
	_rows.clear()
	_sparks.clear()
	_banner = {}
	_t = 0.0
	_done = false
	# Every bar starts together (D-111); the screen ends when the longest one does.
	_end_time = PRE_DELAY
	for g: XpGain in gains:
		var tl := XpBarTimeline.new(g.start_progress(), g.end_progress())
		_timelines.append(tl)
		_starts.append(PRE_DELAY)
		_end_time = maxf(_end_time, PRE_DELAY + tl.duration())
		_rows.append({"level": g.from_level, "progress": g.start_progress(), "ups": 0, "pop": -10.0,
			"milestones": 0, "done": false, "held": 0.0})
	if gains.is_empty():
		_finish()


func is_done() -> bool:
	return _done


## Jumps every bar to its end (one fanfare if anything leveled).
func skip() -> void:
	if _done:
		return
	_t = _end_time
	_banner = {}  # skipping jumps past any rank-up's banner too
	_update_rows(true)
	for row: Dictionary in _rows:
		if int(row["ups"]) > 0:
			_fanfare.play()
			break
	_finish()


## Height `count` bars need when given at most `max_height` (D-111): full rows if they fit,
## else compact rows, in as many columns as it takes.
static func height_for(count: int, max_height: float) -> float:
	count = maxi(count, 1)
	if count * ROW_HEIGHT <= max_height:
		return count * ROW_HEIGHT
	var cols := maxi(ceili(count * COMPACT_ROW / maxf(max_height, COMPACT_ROW)), 1)
	return ceili(float(count) / cols) * COMPACT_ROW


## The current layout for the view's size: {compact, cols, per_col, row_h, col_w}.
func _layout() -> Dictionary:
	var n := maxi(_gains.size(), 1)
	if n * ROW_HEIGHT <= size.y + 0.5:
		return {"compact": false, "cols": 1, "per_col": n, "row_h": ROW_HEIGHT, "col_w": size.x}
	var cols := maxi(ceili(n * COMPACT_ROW / maxf(size.y + 0.5, COMPACT_ROW)), 1)
	return {"compact": true, "cols": cols, "per_col": ceili(float(n) / cols), "row_h": COMPACT_ROW,
		"col_w": (size.x - (cols - 1) * COLUMN_GAP) / cols}


## Where row `i` sits.
func _row_rect(i: int) -> Rect2:
	var l := _layout()
	var col := i / int(l["per_col"])
	var line := i % int(l["per_col"])
	return Rect2(col * (float(l["col_w"]) + COLUMN_GAP), line * float(l["row_h"]), l["col_w"], l["row_h"])


func _bar_rect(i: int) -> Rect2:
	var row := _row_rect(i)
	var compact: bool = _layout()["compact"]
	return Rect2(row.position.x, row.position.y + (COMPACT_BAR_Y if compact else BAR_Y), row.size.x,
		COMPACT_BAR_HEIGHT if compact else BAR_HEIGHT)


func _play_fanfare() -> void:
	if _t - _last_fanfare >= FANFARE_SPACING:
		_last_fanfare = _t
		_fanfare.play()


func _finish() -> void:
	_done = true
	finished.emit()


func _process(delta: float) -> void:
	# The clock keeps running once the bars are done, so a late rank-up's banner (and the
	# level pops) still fade out instead of freezing on screen.
	_t += delta
	if not _done:
		_update_rows(false)
		if _t >= _end_time:
			_finish()
	for s: Dictionary in _sparks:
		s["age"] = float(s["age"]) + delta
		s["vel"] = (s["vel"] as Vector2) + Vector2(0, 700) * delta
		s["pos"] = (s["pos"] as Vector2) + (s["vel"] as Vector2) * delta
	_sparks = _sparks.filter(func(s: Dictionary) -> bool: return float(s["age"]) < 0.7)
	queue_redraw()


func _update_rows(quiet: bool) -> void:
	for i in _rows.size():
		var row := _rows[i]
		var local := _t - _starts[i] - float(row["held"])
		if _t < _starts[i]:
			continue
		# Never backwards: while a rank-up holds the bar, local time catches up first.
		var p := maxf(_timelines[i].progress_at(maxf(local, 0.0)), float(row["progress"]))
		var moved := p > float(row["progress"])
		row["progress"] = p
		var level := floori(p + 0.000001)
		var old: int = row["level"]
		if level > old:
			row["ups"] = int(row["ups"]) + level - old
			row["level"] = level
			row["pop"] = _t
			if not quiet:
				_burst(i)
				if _t - _last_ding >= DING_SPACING:
					_last_ding = _t
					var note: int = NOTES[mini(int(row["ups"]) - 1, NOTES.size() - 1)]
					_ding.pitch_scale = pow(2.0, note / 12.0)
					_ding.play()
		elif moved and not quiet and _t - _last_tick >= TICK_SPACING:
			_last_tick = _t
			_tick.pitch_scale = 1.0 + (p - floorf(p)) * 0.5
			_tick.play()
		var shown: int = row["milestones"]
		var stones := _gains[i].milestones
		var rank_up := -1
		while shown < stones.size() and int(stones[shown]["level"]) <= level:
			if int(stones[shown].get("rank", 0)) > 0:
				rank_up = shown
			shown += 1
			if not quiet:
				_play_fanfare()
		if rank_up >= 0 and not quiet:
			_rank_up(i, stones[rank_up])
		row["milestones"] = shown
		if local >= _timelines[i].duration() and not row["done"]:
			row["done"] = true
			if not quiet and int(row["ups"]) > 0:
				_play_fanfare()


## A rank-up: hold this bar (the others keep going), banner, flash, a second fanfare.
func _rank_up(i: int, stone: Dictionary) -> void:
	var r: int = stone["rank"]
	var ranks := SkillRanks.get_default()
	_banner = {"text": "%s  —  %s!" % [_gains[i].label.to_upper(), ranks.rank_name(r).to_upper()],
		"sub": stone["text"], "color": ranks.rank_color(r, GOLD), "row": i, "t": _t}
	_rows[i]["held"] = float(_rows[i]["held"]) + RANK_HOLD
	_end_time = maxf(_end_time, _starts[i] + float(_rows[i]["held"]) + _timelines[i].duration())
	_fanfare.pitch_scale = 1.0
	_fanfare.play()
	for k in 3:
		_burst(i)


func _burst(row: int) -> void:
	if _sparks.size() > 160:
		return
	var bar := _bar_rect(row)
	var origin := Vector2(bar.end.x, bar.get_center().y)
	var color := _bar_color(row, int(_rows[row]["level"]))
	for k in 8:
		_sparks.append({"pos": origin, "age": 0.0,
			"vel": Vector2(_rng.randf_range(-260.0, 120.0), _rng.randf_range(-420.0, -80.0)),
			"color": color.lerp(Color.WHITE, _rng.randf_range(0.2, 0.8))})


# --- drawing ------------------------------------------------------------------

func _draw() -> void:
	var font := get_theme_default_font()
	if _gains.is_empty():
		draw_string(font, Vector2(0, 30), "No XP gained.", HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, Color(1, 1, 1, 0.6))
		return
	for i in _gains.size():
		_draw_row(font, i)
	_draw_banner(font)
	for s: Dictionary in _sparks:
		var c: Color = s["color"]
		var life := 1.0 - float(s["age"]) / 0.7
		c.a = life
		draw_circle(s["pos"], 2.0 + 3.0 * life, c)
		draw_circle(s["pos"], 1.5 + 1.0 * life, Color(1, 1, 1, life))


func _draw_row(font: Font, i: int) -> void:
	var g := _gains[i]
	var row := _rows[i]
	var rect := _row_rect(i)
	var x := rect.position.x
	var y := rect.position.y
	var width := rect.size.x
	var compact: bool = _layout()["compact"]
	var text_size := 18 if compact else 22
	var text_y := y + (18.0 if compact else 24.0)
	var started := _t >= _starts[i]
	var alpha := 1.0 if started else 0.45
	var since_pop := _t - float(row["pop"])
	var pop := exp(-since_pop * 9.0)  # 1 right at a level-up, fading fast (text pops)
	var flash := exp(-since_pop * 18.0)  # shorter, for the bar itself
	var level: int = row["level"]
	var base := _bar_color(i, level)
	var ups: int = row["ups"]
	# Name and level (the level number pops on each level-up).
	var name_text := "%s" % g.label
	draw_string(font, Vector2(x, text_y), name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, Color(1, 1, 1, alpha))
	var name_w := font.get_string_size(name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x
	# Levels gained, right-aligned, growing a little with the count.
	# Compact rows (narrow columns) show just "+44", so long names still fit.
	var up_text := "" if ups <= 0 else "+%d" % ups if compact else "+%d LEVEL%s" % [ups, "S" if ups > 1 else ""]
	var up_size := 17 if compact else 20 + mini(ups, 40) / 4
	var up_w := font.get_string_size(up_text, HORIZONTAL_ALIGNMENT_LEFT, -1, up_size).x if ups > 0 else 0.0
	var rank_name := SkillRanks.get_default().rank_name(g.rank_at(level))
	var lv_text := "Lv %d" % level + ("  %s" % rank_name if not rank_name.is_empty() else "")
	var lv_pos := Vector2(x + name_w + 14, text_y)
	# A long name and rank shrink to stay clear of the gain, then drop the rank.
	var room := width - (name_w + 14) - up_w - 14
	var lv_size := text_size
	while lv_size > text_size - 4 and font.get_string_size(lv_text, HORIZONTAL_ALIGNMENT_LEFT, -1, lv_size).x > room:
		lv_size -= 1
	if font.get_string_size(lv_text, HORIZONTAL_ALIGNMENT_LEFT, -1, lv_size).x > room:
		lv_text = "Lv %d" % level
		lv_size = text_size
	var lv_color := Color.WHITE.lerp(GOLD, minf(pop * 1.5 + (0.6 if ups > 0 else 0.0), 1.0))
	lv_color.a = alpha
	_draw_scaled(font, lv_text, lv_pos, lv_size, 1.0 + 0.6 * pop, lv_color)
	if g.discovered:
		var lv_w := font.get_string_size(lv_text, HORIZONTAL_ALIGNMENT_LEFT, -1, lv_size).x
		_draw_new_tag(font, Vector2(lv_pos.x + lv_w + 14, text_y), compact)
	if ups > 0:
		_draw_scaled(font, up_text, Vector2(x + width - up_w, text_y), up_size, 1.0 + 0.35 * pop, GOLD, up_w)
	# The bar.
	var bar := _bar_rect(i)
	draw_rect(bar, Color(0.06, 0.09, 0.14, 0.95 * alpha))
	var p: float = row["progress"]
	var fill := p - floorf(p)
	var fill_color := base.lerp(Color.WHITE, clampf(flash * 1.2, 0.0, 1.0))
	fill_color.a = alpha
	if fill > 0.0:
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * fill, bar.size.y)), fill_color)
		# Bright leading edge.
		var head := bar.position.x + bar.size.x * fill
		draw_rect(Rect2(head - 3, bar.position.y - 2, 3, bar.size.y + 4), Color(1, 1, 1, 0.9 * alpha))
	# Level-up flash over the whole bar, and a glow that swells around it.
	if flash > 0.02:
		draw_rect(bar, Color(1, 1, 1, 0.35 * flash))
	if pop > 0.02:
		draw_rect(bar.grow(3.0 + 6.0 * pop), Color(base.r, base.g, base.b, 0.7 * pop), false, 2.0)
	draw_rect(bar, Color(SystemStyle.EDGE, 0.35 * alpha), false, 1.0)
	# Tick marks every tenth of the bar: the System measuring.
	for k in range(1, 10):
		var tx := bar.position.x + bar.size.x * k / 10.0
		draw_line(Vector2(tx, bar.end.y - 4), Vector2(tx, bar.end.y), Color(SystemStyle.EDGE, 0.3 * alpha), 1.0)
	# Under the bar: milestones crossed (gold), then what the levels so far grant (green), one flow
	# that wraps by item and never runs past the row: what doesn't fit becomes "+N more".
	var items: Array[Dictionary] = []
	var shown: int = row["milestones"]
	# Unlocks, plus only the latest rank reached (earlier ranks had their banner).
	var last_rank := -1
	for k in shown:
		if int(g.milestones[k].get("rank", 0)) > 0:
			last_rank = k
	for k in shown:
		if int(g.milestones[k].get("rank", 0)) == 0 or k == last_rank:
			items.append({"text": String(g.milestones[k]["text"]), "color": GOLD})
	for st: Dictionary in g.stat_gains(level):
		items.append({"text": _fmt_gain(st), "color": Color(0.6, 1.0, 0.6, alpha)})
	var flow_size := 14 if compact else 15
	var max_lines := 1 if compact else (2 if milestone_lines <= 1 else milestone_lines + 1)
	var lines := _flow(font, items, width, flow_size, max_lines)
	var line_y := bar.end.y + (17.0 if compact else 20.0)
	for line: Array in lines:
		var lx := x
		for item: Dictionary in line:
			draw_string(font, Vector2(lx, line_y), item["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, flow_size, item["color"])
			lx += font.get_string_size(String(item["text"]) + GAP, HORIZONTAL_ALIGNMENT_LEFT, -1, flow_size).x
		line_y += 20.0
	# A new skill's flavour line, faded in once the row is scanned (D-141). Full rows only, when
	# the flow left it a line.
	if g.discovered and not compact and lines.size() < max_lines and not g.discovery_text.is_empty():
		var a := clampf((_t - REVEAL_TIME) / 0.4, 0.0, 1.0)
		draw_string(font, Vector2(x, line_y), g.discovery_text, HORIZONTAL_ALIGNMENT_LEFT, width, 15,
			Color(SystemStyle.EDGE, 0.85 * a * alpha))
	if g.discovered:
		_draw_reveal(rect)


## Lays `items` ({text, color}) out in lines of `width`, wrapping between items, in at most
## `max_lines` lines. What doesn't fit is dropped from the end and counted: "+2 more".
static func _flow(font: Font, items: Array[Dictionary], width: float, font_size: int,
		max_lines: int) -> Array[Array]:
	var lines: Array[Array] = []
	var line: Array[String] = []
	for n in items.size():
		var text := String(items[n]["text"])
		line.append(text)
		if lines.is_empty() or _text_w(font, GAP.join(line), font_size) > width:
			line = [text]
			if lines.size() == max_lines:
				# Full: put the count of what's left on the last line, dropping items to fit it.
				var last: Array = lines[-1]
				var left := items.size() - n
				while last.size() > 1 and _text_w(font, _joined(last) + GAP + "+%d more" % left, font_size) > width:
					last.pop_back()
					left += 1
				last.append({"text": "+%d more" % left, "color": Color(1, 1, 1, 0.6)})
				return lines
			lines.append([items[n]])
		else:
			lines[-1].append(items[n])
	return lines


static func _text_w(font: Font, text: String, font_size: int) -> float:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


static func _joined(items: Array) -> String:
	var texts: PackedStringArray = []
	for it: Dictionary in items:
		texts.append(String(it["text"]))
	return GAP.join(texts)


## "NEW SKILL", in a small gold frame after the level, pulsing gently.
func _draw_new_tag(font: Font, at: Vector2, compact: bool) -> void:
	var size_px := 12 if compact else 14
	var text := SystemStyle.spaced("NEW SKILL") if not compact else "NEW"
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
	var h := size_px + 8.0
	var box := Rect2(at.x, at.y - h + 4.0, w + 14.0, h)
	var glow := 0.55 + 0.45 * sin(_t * 4.0)
	draw_rect(box, Color(GOLD, 0.12 + 0.1 * glow))
	draw_rect(box, Color(GOLD, 0.5 + 0.5 * glow), false, 1.5)
	draw_string(font, Vector2(box.position.x + 7.0, at.y - 1.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, GOLD)


## A new skill's row is scanned in left to right, then keeps gold corner brackets.
func _draw_reveal(rect: Rect2) -> void:
	var r := rect.grow_individual(8, 4, 8, -2)
	var reveal := clampf(_t / REVEAL_TIME, 0.0, 1.0)
	if reveal < 1.0:
		var edge := r.position.x + r.size.x * reveal
		draw_rect(Rect2(edge, r.position.y, r.end.x - edge, r.size.y), Color(SystemStyle.BG, 1.0))
		draw_rect(Rect2(edge - 2.0, r.position.y, 3.0, r.size.y), Color(SystemStyle.EDGE, 0.9))
		draw_rect(Rect2(edge - 24.0, r.position.y, 22.0, r.size.y), Color(SystemStyle.EDGE, 0.12))
	var settle := exp(-maxf(_t - REVEAL_TIME, 0.0) * 1.5)
	SystemStyle.draw_corners(self, r, Color(GOLD, 0.45 + 0.55 * settle), 10.0, 2.0)


## Skill bars take their rank's color (D-078); the hero bar stays gold.
func _bar_color(i: int, level: int) -> Color:
	var g := _gains[i]
	if g.is_hero:
		return HERO_COLOR
	return SkillRanks.get_default().rank_color(g.rank_at(level), SKILL_COLOR)


## True while a rank-up's banner is on screen.
func banner_showing() -> bool:
	return not _banner.is_empty() and _t - float(_banner["t"]) <= BANNER_TIME


## The rank-up banner across the bar's row, plus a full-view flash as it appears.
func _draw_banner(font: Font) -> void:
	if not banner_showing():
		return
	var age := _t - float(_banner["t"])
	var fade := clampf((BANNER_TIME - age) / 0.4, 0.0, 1.0)
	var flash := exp(-age * 8.0)
	if flash > 0.02:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.3 * flash))
	var color: Color = _banner["color"]
	var y := _row_rect(int(_banner["row"])).position.y + 2.0
	var h := maxf(_layout()["row_h"], ROW_HEIGHT)
	y = minf(y, size.y - h + 8.0)
	var grow := 1.0 + 0.25 * exp(-age * 7.0)
	var band := Rect2(-12, y, size.x + 24, h - 8)
	draw_rect(band, Color(SystemStyle.BG, 0.95 * fade))
	draw_rect(band, Color(color, 0.5 * fade), false, 1.5)
	SystemStyle.draw_corners(self, band, Color(color, fade), 16.0, 3.0)
	var title: String = _banner["text"]
	var tw := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
	_draw_scaled(font, title, Vector2((size.x - tw) / 2.0, y + 42), 34, grow, Color(color, fade))
	draw_string(font, Vector2(0, y + 74), _banner["sub"], HORIZONTAL_ALIGNMENT_CENTER, size.x, 20,
		Color(1, 1, 1, 0.9 * fade))


## Draws text scaled around its left middle (or its right middle when `right_width` > 0,
## for right-aligned text), so it grows in place.
func _draw_scaled(font: Font, text: String, pos: Vector2, font_size: int, scale: float, color: Color,
		right_width: float = 0.0) -> void:
	var anchor := pos + Vector2(right_width, -font_size * 0.35)
	draw_set_transform(anchor, 0.0, Vector2(scale, scale))
	draw_string(font, pos - anchor, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
	draw_set_transform(Vector2.ZERO)


static func _fmt_gain(s: Dictionary) -> String:
	var stat: StringName = s["stat"]
	var d: float = s["delta"]
	if bool(s["percent"]):  # a PERCENT_ADD / PERCENT_MULT grant: a fraction of the stat
		return "%s%% %s" % [("+" if d >= 0.0 else "") + StatFormat.num(d * 100.0), StatFormat.stat_name(stat)]
	return "%s %s" % [StatFormat.delta(stat, d), StatFormat.stat_name(stat)]
