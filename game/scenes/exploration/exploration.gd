extends Control
## Exploration scene: rough placeholder presentation (D-021). All rules live in
## Explorer. This draws the map, forwards input and switches scenes.
## Debug args: --autowalk=<letters> walks a path of U/D/L/R steps (for recordings); --sneak
## starts in sneak mode.

const TILE := 32
const STEP_DELAY := 0.13
## Walking speed while sneaking (D-104): 70% of normal.
const SNEAK_SPEED := 0.7  # TODO(tuning)
const STATUS_SCENE := "res://scenes/main/main.tscn"
const BATTLE_SCENE := "res://scenes/battle/battle.tscn"
const MINIGAME_SCENES := {
	"strike_calls": "res://scenes/minigames/strike_calls/strike_calls.tscn",
	"swinging_sandbags": "res://scenes/minigames/swinging_sandbags/swinging_sandbags.tscn",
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
}
const KEY_DIRS := {
	KEY_UP: Vector2i.UP, KEY_W: Vector2i.UP,
	KEY_DOWN: Vector2i.DOWN, KEY_S: Vector2i.DOWN,
	KEY_LEFT: Vector2i.LEFT, KEY_A: Vector2i.LEFT,
	KEY_RIGHT: Vector2i.RIGHT, KEY_D: Vector2i.RIGHT,
}
const MAX_LOG := 5
var _ff_rng := RandomNumberGenerator.new()
const MAX_LOG_LINES := 7
const LOG_FONT_SIZE := 17

var _explorer: Explorer
var _log: PackedStringArray = []
var _step_timer := 0.0
## Remaining scripted steps. Static so the walk continues after a battle or minigame.
static var _autowalk: String = ""
static var _autowalk_read := false


func _ready() -> void:
	Game.return_scene = scene_file_path
	_ff_rng.randomize()
	_explorer = Explorer.new(Game.world, Game.hero)
	_explorer.sneaking = Game.sneaking
	_explorer.message.connect(_on_message)
	_explorer.fight_started.connect(_on_fight_started)
	_explorer.minigame_requested.connect(_on_minigame_requested)
	_explorer.service_requested.connect(_on_service_requested)
	_explorer.map_changed.connect(_on_map_changed)
	_log = Game.exploration_log
	if not _autowalk_read:
		_autowalk_read = true
		for arg: String in OS.get_cmdline_user_args() + OS.get_cmdline_args():
			if arg.begins_with("--autowalk="):
				_autowalk = arg.trim_prefix("--autowalk=").to_upper()
			elif arg == "--sneak":
				Game.sneaking = true
				_explorer.sneaking = true
	_explorer.start()
	if not Game.fight_result.is_empty() and not Game.pending_fight.is_empty():
		_explorer.resume_fight(Game.pending_fight)
		_explorer.resolve_fight(Game.fight_result["won"], Game.fight_result["gold"],
			float(Game.fight_result.get("enemy_hp_left", 0.0)), bool(Game.fight_result.get("fled", false)))
	Game.pending_fight = {}
	Game.fight_result = {}


func _process(delta: float) -> void:
	_step_timer -= delta
	if _step_timer <= 0.0:
		var dir := _held_direction()
		if dir != Vector2i.ZERO:
			_explorer.try_move(dir)
			_step_timer = STEP_DELAY / (SNEAK_SPEED if Game.sneaking else 1.0)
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
	if KEY_DIRS.has(key.keycode):
		_step_timer = 0.0  # respond immediately to a fresh press
	elif key.keycode == KEY_F:
		Game.fast_forward = not Game.fast_forward
		_on_message("Fast-forward on: easy random fights resolve on the map." if Game.fast_forward
			else "Fast-forward off: every random fight plays out.")
	elif key.keycode == KEY_C:
		Game.sneaking = not Game.sneaking
		_explorer.sneaking = Game.sneaking
		_on_message("You move quietly: fewer random fights, a slower walk." if Game.sneaking
			else "You stop sneaking.")
	elif key.keycode == KEY_I:
		get_tree().change_scene_to_file(Game.INVENTORY_SCENE)
	elif key.keycode == KEY_TAB or key.keycode == KEY_ESCAPE:
		get_tree().change_scene_to_file(STATUS_SCENE)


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
	if fight.get("kind", "") == "random" and Game.fast_forward and _fast_forward(fight):
		return
	Game.pending_fight = fight
	get_tree().change_scene_to_file.call_deferred(BATTLE_SCENE)


## Easy random encounters resolve right here, in logic, with one log line (D-082).
func _fast_forward(fight: Dictionary) -> bool:
	var defs: Array[EnemyDef] = []
	for id: String in fight["enemies"]:
		var def := EnemyDef.load_by_id(StringName(id))
		if def == null:
			return false
		defs.append(def)
	if not FastForward.qualifies(Game.hero, defs, _ff_rng):
		return false
	var result := FastForward.run(Game.hero, defs)
	for line: String in result["lines"]:
		_on_message(line)
	_explorer.resolve_fight(result["won"], result["gold"], result["enemy_hp_left"], false, true)
	return true


func _on_service_requested(kind: String, arg: String) -> void:
	Game.trade = {"kind": kind, "arg": arg}
	get_tree().change_scene_to_file.call_deferred(Game.TRADE_SCENE)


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
	for y in range(maxi(first.y, 0), mini(first.y + count.y, map.height)):
		for x in range(maxi(first.x, 0), mini(first.x + count.x, map.width)):
			var p := Vector2i(x, y)
			if not _explorer.is_explored(p):
				continue
			var rect := Rect2(origin + Vector2(p) * TILE, Vector2(TILE, TILE))
			var t := map.terrain_at(p)
			draw_rect(rect, TERRAIN_COLORS.get(t, Color.MAGENTA))
			_draw_terrain_detail(t, rect)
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


## A faint "?" where the hero sensed a secret they can't make out yet (D-077).
func _draw_sensed(p: Vector2i, rect: Rect2, font: Font) -> void:
	for m: MapMarker in _explorer.map.markers_at(p):
		if _explorer.is_sensed(m):
			draw_string(font, rect.position + Vector2(0, TILE * 0.72), "?", HORIZONTAL_ALIGNMENT_CENTER,
				TILE, int(TILE * 0.6), Color(1, 1, 1, 0.55))
			return


func _draw_terrain_detail(t: String, rect: Rect2) -> void:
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
		"npc", "trainer", "inn", "shop", "smith":
			color = {"npc": Color(0.3, 0.5, 0.9), "trainer": Color(0.95, 0.75, 0.15), "inn": Color(0.6, 0.35, 0.75),
				"shop": Color(0.25, 0.65, 0.35), "smith": Color(0.5, 0.5, 0.6)}[m.kind]
			draw_circle(c, TILE * 0.38, color)
			label = {"npc": "?", "trainer": "!", "inn": "Z", "shop": "$", "smith": "H"}[m.kind]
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
	draw_string(font, Vector2(16, 27), "%s    Lv %d    HP %d/%d    Gold %d" % [
		map.display_name, hero.level, ceili(hero.hp), ceili(hero.max_hp()), Game.world.gold], HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
	draw_string(font, Vector2(size.x - 816, 27), "Move: WASD / Arrows   I: Items   Tab: Status   F: Fast-Forward %s   C: Sneak %s" % [
		"On" if Game.fast_forward else "Off", "On" if Game.sneaking else "Off"], HORIZONTAL_ALIGNMENT_RIGHT, 800, 16, Color(1, 1, 1, 0.7))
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
