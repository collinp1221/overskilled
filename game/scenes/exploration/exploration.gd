extends Control
## Exploration scene: rough placeholder presentation (D-021). All rules live in
## Explorer. This draws the map, forwards input and switches scenes.
## Debug args: --autowalk=<letters> walks a path of U/D/L/R steps (for recordings); --sneak
## starts in sneak mode; --stage=<id> starts a run of that stage (from the hub).
## Hub and stages (D-114): the hub's stage board opens a stage list; in a stage, R retreats
## (press twice), M toggles the auto-map, and clearing it shows a result panel.

const TILE := 32
const STEP_DELAY := 0.13
## Stages walk faster (D-114).
const STAGE_STEP_DELAY := 0.09  # TODO(tuning)
## Seconds the first R press waits for the second (retreat confirm).
const RETREAT_CONFIRM := 2.0
## Auto-map tile size in pixels.
const MINIMAP_TILE := 4
## Walking speed while sneaking (D-104): 70% of normal.
const SNEAK_SPEED := 0.7  # TODO(tuning)
const STATUS_SCENE := "res://scenes/main/main.tscn"
const BATTLE_SCENE := "res://scenes/battle/battle.tscn"
const MINIGAME_SCENES := {
	"strike_calls": "res://scenes/minigames/strike_calls/strike_calls.tscn",
	"swinging_sandbags": "res://scenes/minigames/swinging_sandbags/swinging_sandbags.tscn",
	"shieldwork_placeholder": "res://scenes/minigames/shieldwork_placeholder/shieldwork_placeholder.tscn",
}
const TERRAIN_COLORS := {
	".": Color(0.36, 0.56, 0.27),
	"\"": Color(0.18, 0.4, 0.18),
	"=": Color(0.62, 0.52, 0.33),
	"^": Color(0.47, 0.44, 0.42),
	"~": Color(0.2, 0.36, 0.68),
	"#": Color(0.26, 0.24, 0.27),
	"_": Color(0.6, 0.55, 0.45),
	":": Color(0.33, 0.31, 0.31),
	"*": Color(0.015, 0.012, 0.035),
	"+": Color(0.2, 0.19, 0.26),
}
## The hub's constructs and console (D-121).
const CONSTRUCT_COLOR := Color(0.45, 0.85, 1.0)
const CONSOLE_COLOR := Color(0.75, 0.55, 1.0)
const KEY_DIRS := {
	KEY_UP: Vector2i.UP, KEY_W: Vector2i.UP,
	KEY_DOWN: Vector2i.DOWN, KEY_S: Vector2i.DOWN,
	KEY_LEFT: Vector2i.LEFT, KEY_A: Vector2i.LEFT,
	KEY_RIGHT: Vector2i.RIGHT, KEY_D: Vector2i.RIGHT,
}
const MAX_LOG := 5
const MAX_LOG_LINES := 7
const LOG_FONT_SIZE := 17

var _explorer: Explorer
var _log: PackedStringArray = []
var _step_timer := 0.0
## Remaining scripted steps. Static so the walk continues after a battle or minigame.
static var _autowalk: String = ""
static var _autowalk_read := false
## Overlays (D-114): "" (none), "board" (stage list) or "clear" (stage result).
var _overlay := ""
var _board_cursor := 0
var _clear_result: Dictionary = {}
var _retreat_armed := -10.0
var _clock := 0.0
static var _show_minimap := true


func _ready() -> void:
	Game.return_scene = scene_file_path
	_explorer = Explorer.new(Game.world, Game.hero)
	_explorer.sneaking = Game.sneaking
	_explorer.message.connect(_on_message)
	_explorer.fight_started.connect(_on_fight_started)
	_explorer.minigame_requested.connect(_on_minigame_requested)
	_explorer.map_changed.connect(_on_map_changed)
	_explorer.stage_board_requested.connect(_on_stage_board)
	_explorer.stage_cleared.connect(_on_stage_cleared)
	_explorer.system_prompt.connect(Game.system_prompt)
	_log = Game.exploration_log
	var debug_stage := ""
	if not _autowalk_read:
		_autowalk_read = true
		for arg: String in OS.get_cmdline_user_args() + OS.get_cmdline_args():
			if arg.begins_with("--autowalk="):
				_autowalk = arg.trim_prefix("--autowalk=").to_upper()
			elif arg == "--sneak":
				Game.sneaking = true
				_explorer.sneaking = true
			elif arg.begins_with("--stage="):
				debug_stage = arg.trim_prefix("--stage=")
	_explorer.start()
	if not Game.fight_result.is_empty() and not Game.pending_fight.is_empty():
		_explorer.resume_fight(Game.pending_fight)
		_explorer.resolve_fight(Game.fight_result["won"], Game.fight_result["gold"],
			float(Game.fight_result.get("enemy_hp_left", 0.0)), bool(Game.fight_result.get("fled", false)))
	Game.pending_fight = {}
	Game.fight_result = {}
	if not debug_stage.is_empty() and StageDef.load_by_id(StringName(debug_stage)):
		_explorer.enter_stage(StageDef.load_by_id(StringName(debug_stage)))


func _process(delta: float) -> void:
	_clock += delta
	if not _overlay.is_empty():
		queue_redraw()
		return
	if _explorer.in_stage():
		Game.world.stage_time += delta
	_step_timer -= delta
	if _step_timer <= 0.0:
		var dir := _held_direction()
		if dir != Vector2i.ZERO:
			_explorer.try_move(dir)
			var delay := STAGE_STEP_DELAY if _explorer.in_stage() else STEP_DELAY
			_step_timer = delay / (SNEAK_SPEED if Game.sneaking else 1.0)
	queue_redraw()


func _held_direction() -> Vector2i:
	if not _autowalk.is_empty() and not _explorer.is_fighting():
		var c := _autowalk[0]
		_autowalk = _autowalk.substr(1)
		match c:
			"U": return Vector2i.UP
			"D": return Vector2i.DOWN
			"L": return Vector2i.LEFT
			"R": return Vector2i.RIGHT
		return Vector2i.ZERO
	for key: Key in KEY_DIRS:
		if Input.is_key_pressed(key):
			return KEY_DIRS[key]
	return Vector2i.ZERO


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if not _overlay.is_empty():
		_overlay_input(key)
		return
	if key.keycode == KEY_R and _explorer.in_stage():
		if _clock - _retreat_armed <= RETREAT_CONFIRM:
			_retreat_armed = -10.0
			_explorer.retreat()
		else:
			_retreat_armed = _clock
			_on_message("Retreat to the hub? Press R again. You keep everything you found.")
		return
	if key.keycode == KEY_M:
		_show_minimap = not _show_minimap
		return
	if KEY_DIRS.has(key.keycode):
		_step_timer = 0.0  # respond immediately to a fresh press
	elif key.keycode == KEY_C:
		Game.sneaking = not Game.sneaking
		_explorer.sneaking = Game.sneaking
		_on_message("You move quietly: fewer random fights, a slower walk." if Game.sneaking
			else "You stop sneaking.")
	elif key.keycode == KEY_P:
		_explorer.drink_potion()
	elif key.keycode == KEY_TAB or key.keycode == KEY_ESCAPE:
		get_tree().change_scene_to_file(STATUS_SCENE)


# --- stages (D-114) -------------------------------------------------------------

func _on_stage_board() -> void:
	_overlay = "board"
	_board_cursor = clampi(_board_cursor, 0, maxi(StageDef.load_all().size() - 1, 0))


func _on_stage_cleared(result: Dictionary) -> void:
	_clear_result = result
	_overlay = "clear"


func _overlay_input(key: InputEventKey) -> void:
	match _overlay:
		"clear":
			if key.keycode in [KEY_SPACE, KEY_ENTER, KEY_ESCAPE]:
				_overlay = ""
		"board":
			var stages := StageDef.load_all()
			if key.keycode in [KEY_UP, KEY_W]:
				_board_cursor = posmod(_board_cursor - 1, maxi(stages.size(), 1))
			elif key.keycode in [KEY_DOWN, KEY_S]:
				_board_cursor = posmod(_board_cursor + 1, maxi(stages.size(), 1))
			elif key.keycode in [KEY_ESCAPE, KEY_BACKSPACE]:
				_overlay = ""
			elif key.keycode in [KEY_SPACE, KEY_ENTER] and not stages.is_empty():
				var stage := stages[_board_cursor]
				if _explorer.is_stage_open(stage):
					_overlay = ""
					_explorer.enter_stage(stage)


## "4:07"
static func _time_text(seconds: float) -> String:
	var s := int(seconds)
	return "%d:%02d" % [s / 60, s % 60]


# --- explorer signals -----------------------------------------------------------

func _on_message(text: String) -> void:
	_log.append(text)
	while _log.size() > MAX_LOG:
		_log.remove_at(0)
	Game.exploration_log = _log


func _on_map_changed(map: MapData) -> void:
	if map.id != Game.last_announced_map:
		Game.last_announced_map = map.id
		_on_message("— %s —" % map.display_name)


func _on_fight_started(fight: Dictionary) -> void:
	Game.pending_fight = fight
	get_tree().change_scene_to_file.call_deferred(BATTLE_SCENE)


func _on_minigame_requested(minigame_id: String) -> void:
	if MINIGAME_SCENES.has(minigame_id):
		get_tree().change_scene_to_file(MINIGAME_SCENES[minigame_id])
	else:
		_on_message("This trainer teaches something not built yet (%s)." % minigame_id)


# --- drawing ------------------------------------------------------------------

func _draw() -> void:
	var map := _explorer.map
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	var center := size / 2.0
	var origin := center - (Vector2(_explorer.world.pos) + Vector2(0.5, 0.5)) * TILE
	var first := Vector2i(floori(-origin.x / TILE), floori(-origin.y / TILE))
	var count := Vector2i(ceili(size.x / TILE) + 1, ceili(size.y / TILE) + 1)
	var font := get_theme_default_font()
	if map.id == Explorer.HUB_MAP:
		# The void goes on past the map's edge (D-121).
		draw_rect(Rect2(Vector2.ZERO, size), TERRAIN_COLORS["*"])
		for y in range(first.y, first.y + count.y):
			for x in range(first.x, first.x + count.x):
				var q := Vector2i(x, y)
				if not map.in_bounds(q):
					_draw_terrain_detail("*", Rect2(origin + Vector2(q) * TILE, Vector2(TILE, TILE)), q)
	for y in range(maxi(first.y, 0), mini(first.y + count.y, map.height)):
		for x in range(maxi(first.x, 0), mini(first.x + count.x, map.width)):
			var p := Vector2i(x, y)
			if not _explorer.is_explored(p):
				continue
			var rect := Rect2(origin + Vector2(p) * TILE, Vector2(TILE, TILE))
			var t := map.terrain_at(p)
			draw_rect(rect, TERRAIN_COLORS.get(t, Color.MAGENTA))
			_draw_terrain_detail(t, rect, p)
			var marker := _explorer.visible_marker_at(p)
			if marker:
				_draw_marker(marker, rect, font)
			else:
				_draw_sensed(p, rect, font)
	# Hero
	# Sneaking (D-104): a dimmer, smaller hero.
	var hero_r := TILE * (0.3 if Game.sneaking else 0.36)
	draw_circle(center, hero_r, Color(0.75, 0.8, 0.9, 0.6) if Game.sneaking else Color.WHITE)
	draw_circle(center, hero_r, Color.BLACK, false, 2.0)
	_draw_hud(font, map)
	if not _overlay.is_empty():
		_draw_overlay(font)


## A faint "?" where the hero sensed a secret they can't make out yet (D-077).
func _draw_sensed(p: Vector2i, rect: Rect2, font: Font) -> void:
	for m: MapMarker in _explorer.map.markers_at(p):
		if _explorer.is_sensed(m):
			draw_string(font, rect.position + Vector2(0, TILE * 0.72), "?", HORIZONTAL_ALIGNMENT_CENTER,
				TILE, int(TILE * 0.6), Color(1, 1, 1, 0.55))
			return


func _draw_terrain_detail(t: String, rect: Rect2, p: Vector2i) -> void:
	match t:
		"^":
			draw_colored_polygon(PackedVector2Array([
				rect.position + Vector2(4, TILE - 4), rect.position + Vector2(TILE / 2.0, 5),
				rect.position + Vector2(TILE - 4, TILE - 4)]), Color(0.36, 0.33, 0.31))
		"\"":
			draw_circle(rect.get_center() + Vector2(-5, 2), 7, Color(0.12, 0.3, 0.12))
			draw_circle(rect.get_center() + Vector2(6, -3), 6, Color(0.12, 0.3, 0.12))
		"~":
			draw_line(rect.position + Vector2(6, 12), rect.position + Vector2(16, 12), Color(0.4, 0.55, 0.85), 2)
		"#":
			draw_rect(rect.grow(-1), Color(0.2, 0.19, 0.21), false, 1.0)
		"*":
			# The void: faint specks, fixed per tile, a few slowly pulsing.
			var h := hash(p)
			if h % 5 == 0:
				var at := rect.position + Vector2(h % 29 + 2, (h / 29) % 29 + 2)
				var a := 0.25 + 0.2 * sin(_clock * 0.8 + float(h % 100))
				draw_circle(at, 1.2 if h % 3 else 1.8, Color(0.7, 0.65, 1.0, a))
		"+":
			draw_rect(rect.grow(-1), Color(0.26, 0.25, 0.34), false, 1.0)


func _draw_marker(m: MapMarker, rect: Rect2, font: Font) -> void:
	var c := rect.get_center()
	var label := m.symbol
	var color := Color.WHITE
	match m.kind:
		"door":
			color = Color(0.85, 0.55, 0.2)
			draw_rect(rect.grow(-3), color)
		"enemy":
			color = Color(0.85, 0.2, 0.2)
			draw_circle(c, TILE * 0.38, color)
			label = m.arg(0, "?").left(1).to_upper()
		"elite":
			color = Color(0.6, 0.1, 0.45)
			draw_circle(c, TILE * 0.42, Color(1, 0.8, 0.3))
			draw_circle(c, TILE * 0.36, color)
			label = m.arg(0, "?").left(1).to_upper()
		"guardian":
			color = Color(0.55, 0.05, 0.1)
			draw_rect(rect.grow(-1), color)
			label = "G"
		"trainer":
			# A training construct (D-121): a glowing obelisk.
			var glow := 0.5 + 0.3 * sin(_clock * 2.0 + c.x * 0.1)
			draw_circle(c, TILE * 0.48, Color(CONSTRUCT_COLOR, 0.12 * glow))
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -15), c + Vector2(7, -4), c + Vector2(5, 13),
				c + Vector2(-5, 13), c + Vector2(-7, -4)]), Color(0.12, 0.2, 0.28))
			draw_polyline(PackedVector2Array([c + Vector2(0, -15), c + Vector2(7, -4), c + Vector2(5, 13),
				c + Vector2(-5, 13), c + Vector2(-7, -4), c + Vector2(0, -15)]), Color(CONSTRUCT_COLOR, 0.6 + 0.4 * glow), 1.5)
			draw_circle(c + Vector2(0, -2), 2.5, Color(CONSTRUCT_COLOR, glow))
			label = ""
		"stages":
			# The stage console (D-121).
			var pulse := 0.6 + 0.4 * sin(_clock * 1.5)
			draw_circle(c, TILE * 0.6, Color(CONSOLE_COLOR, 0.1 * pulse))
			draw_rect(Rect2(c - Vector2(13, 9), Vector2(26, 16)), Color(0.1, 0.08, 0.16))
			draw_rect(Rect2(c - Vector2(11, 7), Vector2(22, 10)), Color(CONSOLE_COLOR, 0.35 + 0.4 * pulse))
			draw_rect(Rect2(c - Vector2(13, 9), Vector2(26, 16)), CONSOLE_COLOR, false, 1.5)
			draw_line(c + Vector2(0, 7), c + Vector2(0, 13), Color(0.3, 0.25, 0.4), 3)
			label = ""
		"npc", "inn":
			color = {"npc": Color(0.3, 0.5, 0.9), "inn": Color(0.6, 0.35, 0.75)}[m.kind]
			draw_circle(c, TILE * 0.38, color)
			label = {"npc": "?", "inn": "Z"}[m.kind]
		"chest":
			color = Color(0.5, 0.45, 0.4) if _explorer.is_opened(m) else Color(0.95, 0.8, 0.2)
			draw_rect(Rect2(c - Vector2(11, 8), Vector2(22, 16)), color)
			label = ""
		"shrine":
			color = Color(0.4, 0.5, 0.55) if _explorer.is_opened(m) else Color(0.3, 0.95, 0.95)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -13), c + Vector2(12, 0), c + Vector2(0, 13), c + Vector2(-12, 0)]), color)
			label = ""
		"sign":
			draw_rect(Rect2(c - Vector2(10, 9), Vector2(20, 12)), Color(0.75, 0.6, 0.4))
			draw_line(c + Vector2(0, 3), c + Vector2(0, 13), Color(0.5, 0.38, 0.25), 3)
			label = ""
		_:
			return
	if not label.is_empty():
		draw_string(font, rect.position + Vector2(0, 22), label, HORIZONTAL_ALIGNMENT_CENTER, TILE, 18, Color.WHITE)


func _draw_hud(font: Font, map: MapData) -> void:
	draw_rect(Rect2(0, 0, size.x, 40), Color(0, 0, 0, 0.6))
	var hero := Game.hero
	var top := "%s    %s    Total Lv %d    HP %d/%d    Gold %d" % [
		hero.display_name, map.display_name, hero.total_level(), ceili(hero.hp), ceili(hero.max_hp()), Game.world.gold]
	if _explorer.in_stage():
		top += "    Time %s" % _time_text(Game.world.stage_time)
	draw_string(font, Vector2(16, 27), top, HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
	var keys := "Move: WASD / Arrows   P: Potion (%d)   Tab: Status   C: Sneak %s" % [Game.hero.inventory.count(&"potion"), "On" if Game.sneaking else "Off"]
	if _explorer.in_stage():
		keys += "   R: Retreat   M: Map"
	draw_string(font, Vector2(size.x - 716, 27), keys, HORIZONTAL_ALIGNMENT_RIGHT, 700, 16, Color(1, 1, 1, 0.7))
	if _explorer.in_stage() and _show_minimap:
		_draw_minimap(map)
	# Long messages (NPC lines) wrap; the oldest lines drop off past MAX_LOG_LINES.
	var lines: Array[Dictionary] = []  # {text, alpha}
	for i in _log.size():
		var alpha := 0.45 + 0.55 * float(i + 1) / _log.size()
		for line: String in _wrap(font, _log[i], size.x - 32, LOG_FONT_SIZE):
			lines.append({"text": line, "alpha": alpha})
	lines = lines.slice(maxi(lines.size() - MAX_LOG_LINES, 0))
	var log_h := 24 * lines.size() + 16
	draw_rect(Rect2(0, size.y - log_h, size.x, log_h), Color(0, 0, 0, 0.6))
	for i in lines.size():
		draw_string(font, Vector2(16, size.y - log_h + 26 + i * 24), lines[i]["text"],
			HORIZONTAL_ALIGNMENT_LEFT, -1, LOG_FONT_SIZE, Color(1, 1, 1, float(lines[i]["alpha"])))



## The auto-map (D-114): explored tiles of the stage map, top right, with the hero, unopened
## chests and any guardian seen.
func _draw_minimap(map: MapData) -> void:
	var t := MINIMAP_TILE
	var area := Rect2(size.x - map.width * t - 16, 52, map.width * t, map.height * t)
	draw_rect(area.grow(4), Color(0, 0, 0, 0.6))
	for y in map.height:
		for x in map.width:
			var p := Vector2i(x, y)
			if not _explorer.is_explored(p):
				continue
			var c: Color = TERRAIN_COLORS.get(map.terrain_at(p), Color.MAGENTA)
			var m := _explorer.visible_marker_at(p)
			if m and m.kind == "guardian":
				c = Color(0.9, 0.15, 0.2)
			elif m and m.kind == "chest" and not _explorer.is_opened(m):
				c = Color(0.95, 0.8, 0.2)
			draw_rect(Rect2(area.position + Vector2(p) * t, Vector2(t, t)), c)
	var hero_at := area.position + (Vector2(Game.world.pos) + Vector2(0.5, 0.5)) * t
	draw_circle(hero_at, t * 0.9, Color.WHITE)


## The stage board and the stage result (D-114), over the map.
func _draw_overlay(font: Font) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.55))
	var panel := Rect2((size.x - 720) / 2.0, 90, 720, 460)
	draw_rect(panel, Color(0.08, 0.1, 0.2, 0.95))
	draw_rect(panel, Color(1, 1, 1, 0.8), false, 2.0)
	var x := panel.position.x + 32
	var y := panel.position.y + 50
	if _overlay == "clear":
		var r := _clear_result
		draw_string(font, Vector2(panel.position.x, y), "STAGE CLEAR", HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, 40,
			Color(1.0, 0.86, 0.35))
		draw_string(font, Vector2(panel.position.x, y + 44), String(r["name"]), HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, 22)
		var best := ""
		if r["new_best"]:
			best = "   NEW BEST!"
		elif not r["first_clear"]:
			best = "   (best %s)" % _time_text(r["best_time"])
		var lines: Array[String] = [
			"Time  %s%s" % [_time_text(r["time"]), best],
			"Gold  %+d" % int(r["gold"]),
			"Secrets  %d / %d" % [int(r["secrets_found"]), int(r["secrets_total"])],
		]
		if r["first_clear"]:
			lines.append("First clear!")
		for i in lines.size():
			draw_string(font, Vector2(x + 140, y + 120 + i * 40), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 24)
		draw_string(font, Vector2(panel.position.x, panel.end.y - 24), "Space: Back to the Hub",
			HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, 16, Color(1, 1, 1, 0.6))
		return
	draw_string(font, Vector2(x, y), "Stages", HORIZONTAL_ALIGNMENT_LEFT, -1, 30)
	var stages := StageDef.load_all()
	for i in stages.size():
		var st := stages[i]
		var row_y := y + 50 + i * 84
		var open := _explorer.is_stage_open(st)
		var alpha := 1.0 if open else 0.4
		if i == _board_cursor:
			draw_rect(Rect2(x - 12, row_y - 24, panel.size.x - 40, 78), Color(1, 1, 1, 0.08))
			draw_colored_polygon(PackedVector2Array([Vector2(x - 6, row_y - 12), Vector2(x + 4, row_y - 6),
				Vector2(x - 6, row_y)]), Color(1.0, 0.86, 0.35))
		var status := "Locked"
		if open:
			var sec := _explorer.stage_secrets(st)
			status = "Secrets %d/%d" % [sec["found"], sec["total"]]
			if Game.world.is_stage_cleared(st.id):
				status = "Cleared   Best %s   %s" % [_time_text(Game.world.stage_best_times.get(String(st.id), 0.0)), status]
			else:
				status = "New   " + status
		draw_string(font, Vector2(x + 14, row_y), st.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 1, 1, alpha))
		draw_string(font, Vector2(x + 14, row_y), status, HORIZONTAL_ALIGNMENT_RIGHT, panel.size.x - 80, 16,
			Color(1.0, 0.86, 0.35, alpha))
		var desc := _wrap(font, st.description, panel.size.x - 80, 15)
		for j in mini(desc.size(), 2):
			draw_string(font, Vector2(x + 14, row_y + 24 + j * 19), desc[j], HORIZONTAL_ALIGNMENT_LEFT, -1, 15,
				Color(1, 1, 1, 0.7 * alpha))
	draw_string(font, Vector2(panel.position.x, panel.end.y - 24), "W/S: Choose    Space / Enter: Go    Esc: Back",
		HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, 16, Color(1, 1, 1, 0.6))


## Splits text into lines no wider than `width`, breaking at spaces.
static func _wrap(font: Font, text: String, width: float, font_size: int) -> PackedStringArray:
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
