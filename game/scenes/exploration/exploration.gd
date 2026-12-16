extends Control
## Exploration scene: rough placeholder presentation (D-021). All rules live in
## Explorer. This draws the map, forwards input and switches scenes.
## Debug args: --autowalk=<letters> walks a path of U/D/L/R steps, I presses the interact key
## (for recordings); --sneak
## starts in sneak mode; --stage=<id> starts a run of that stage (from the hub; the stages it
## requires count as cleared, with their mechanics open).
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
## The minimap, cached (see _draw_minimap): rebuilt when its key changes.
var _minimap_tex: ImageTexture
var _minimap_key := ""
## Walking speed while sneaking (D-104): 70% of normal.
const SNEAK_SPEED := 0.7  # TODO(tuning)
const STATUS_SCENE := "res://scenes/main/main.tscn"
const BATTLE_SCENE := "res://scenes/battle/battle.tscn"
const MINIGAME_SCENES := {
	"strike_calls": "res://scenes/minigames/strike_calls/strike_calls.tscn",
	"swinging_sandbags": "res://scenes/minigames/swinging_sandbags/swinging_sandbags.tscn",
	"brace_drill": "res://scenes/minigames/brace/brace.tscn",
}
const TERRAIN_COLORS := TerrainPalette.COLORS
## The hub's constructs and console (D-121).
const CONSTRUCT_COLOR := Color(0.45, 0.85, 1.0)
## Props that are training equipment (D-133): ghosts while training is locked (D-143).
const EQUIPMENT: Array[String] = ["dummy", "bag_frame", "shield_rack"]
## Which construct each piece of equipment belongs to: it lights up with it (D-182).
const EQUIPMENT_CONSTRUCT := {"dummy": "strike_calls", "bag_frame": "swinging_sandbags",
	"shield_rack": "brace_drill"}
## The hub drawn as a place, not a grid (D-132).
const HUB_GLIDE := 14.0  # how fast the camera catches up with the hero  # TODO(tuning)
## The top readout: stats on one line, keys on the next.
const HUD_HEIGHT := 56.0
const STAGE_GLIDE := 26.0  # faster in stages, where steps come quicker (D-135)  # TODO(tuning)
## Terrain drawn in this order (D-135): later layers spill over the edges of earlier ones, so
## forest, water, rock and walls get organic outlines over the ground.
const TERRAIN_LAYERS: Array[String] = [".", "=", ":", "_", "\"", "~", "^", "#"]
const STONE := Color(0.24, 0.23, 0.3)
const STONE_DARK := Color(0.13, 0.12, 0.17)
const RIM := Color(0.62, 0.55, 1.0)
const CONSOLE_COLOR := Color(0.75, 0.55, 1.0)
## The proving ring and its trials (D-191, D-192): the System's cyan.
const TRIAL_COLOR := Color(0.5, 0.85, 1.0)
const KEY_DIRS := {
	KEY_UP: Vector2i.UP, KEY_W: Vector2i.UP,
	KEY_DOWN: Vector2i.DOWN, KEY_S: Vector2i.DOWN,
	KEY_LEFT: Vector2i.LEFT, KEY_A: Vector2i.LEFT,
	KEY_RIGHT: Vector2i.RIGHT, KEY_D: Vector2i.RIGHT,
}
## Dialog box (D-146): text reveal speed, lines per page.
const DIALOG_CPS := 70.0  # TODO(tuning)
const DIALOG_LINES := 3
const DIALOG_FONT_SIZE := 20
## The stage list's row and world heading heights (D-211).
const BOARD_ROW := 84
const BOARD_HEADING := 30
## The interact hint over what the hero faces (D-146).
const INTERACT_VERBS := {"npc": "Talk", "sign": "Read", "chest": "Open", "shrine": "Touch",
	"trainer": "Train", "inn": "Rest", "stages": "Stages", "trials": "Trials", "enemy": "Fight", "elite": "Fight",
	"guardian": "Fight", "prop": "Examine"}
## The placeholder hero sprite (D-146): drawn in code until real art.
## Threat ratings on the fight hint (D-153), Negligible to Severe.
const THREAT_COLORS: Array[Color] = [Color(0.6, 0.65, 0.7), Color(0.55, 0.95, 0.55), Color(1.0, 0.86, 0.35),
	Color(1.0, 0.6, 0.3), Color(1.0, 0.35, 0.3)]
const HERO_SKIN := Color(0.96, 0.8, 0.66)
const HERO_HAIR := Color(0.36, 0.23, 0.15)
const HERO_TUNIC := Color(1.0, 0.72, 0.4)  # the warm one among the System's cyan (D-129)
const HERO_LEGS := Color(0.3, 0.28, 0.4)
const HERO_BOOTS := Color(0.2, 0.15, 0.12)
const HERO_LINE := Color(0.08, 0.06, 0.08)
const HERO_PALETTE := {"skin": HERO_SKIN, "hair": HERO_HAIR, "tunic": HERO_TUNIC, "legs": HERO_LEGS,
	"boots": HERO_BOOTS}
## NPCs are people too: a hunter's greens and browns, grey hair (thirty winters). Placeholder art.
const NPC_PALETTE := {"skin": Color(0.86, 0.68, 0.52), "hair": Color(0.62, 0.62, 0.6),
	"tunic": Color(0.34, 0.5, 0.3), "legs": Color(0.4, 0.3, 0.2), "boots": Color(0.22, 0.16, 0.1)}
const MAX_LOG := 5
const MAX_LOG_LINES := 7
const LOG_FONT_SIZE := 17

var _explorer: Explorer
var _log: PackedStringArray = []
var _step_timer := 0.0
## Remaining scripted steps. Static so the walk continues after a battle or minigame.
static var _autowalk: String = ""
static var _autowalk_read := false
## Overlays (D-114): "" (none), "board" (stage list), "trials" (the proving ring's list, D-192), "clear" (stage result) or "construct"
## (a training construct's menu, D-156).
var _overlay := ""
var _board_cursor := 0
## The construct whose menu is open, and its cursor: 0 = Train, 1 = Calibrate.
var _construct_id := ""
var _construct_cursor := 0
var _clear_result: Dictionary = {}
var _retreat_armed := -10.0
var _clock := 0.0
## The hub's camera, in tiles (D-132): it glides after the hero instead of snapping. x < 0 = unset.
var _view := Vector2(-1, -1)
static var _show_minimap := true
## The open dialog (D-146): its pages, the page shown, and how many characters are revealed.
var _dialog_speaker := ""
var _dialog_pages: PackedStringArray = []
var _dialog_page := 0
var _dialog_shown := 0.0
## Walk cycle phase (D-146): advances with the distance the view glides, so feet match the ground.
var _walk_phase := 0.0
## Markers on rows in front of the hero, drawn after the hero (D-149): [marker, rect] pairs.
var _front: Array = []


func _ready() -> void:
	Game.return_scene = scene_file_path
	var backdrop := ColorRect.new()  # black under everything, the terrain chunks included
	backdrop.color = Color.BLACK
	backdrop.show_behind_parent = true
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	move_child(backdrop, 0)
	_explorer = Explorer.new(Game.world, Game.hero)
	_explorer.sneaking = Game.sneaking
	_explorer.message.connect(_on_message)
	_explorer.fight_started.connect(_on_fight_started)
	_explorer.minigame_requested.connect(_on_minigame_requested)
	_explorer.construct_opened.connect(_on_construct_opened)
	_explorer.map_changed.connect(_on_map_changed)
	_explorer.stage_board_requested.connect(_on_stage_board)
	_explorer.logged.connect(Game.log_event)  # the play log (D-197)
	_explorer.trial_board_requested.connect(_on_trial_board)
	_explorer.stage_cleared.connect(_on_stage_cleared)
	_explorer.system_prompt.connect(Game.system_prompt)
	_explorer.system_prompt_alone.connect(Game.system_prompt_alone)
	_explorer.dialog.connect(_on_dialog)
	_log = Game.exploration_log
	var debug_stage := ""
	var debug_offer := ""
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
			elif arg.begins_with("--offer="):  # debug: the stage offering it cleared, its trial waiting (D-191)
				debug_offer = arg.trim_prefix("--offer=")
			elif arg.begins_with("--gold="):  # debug: gold, and every construct open (D-156)
				Game.world.gold = int(arg.trim_prefix("--gold="))
				Game.world.set_flag(Explorer.FLAG_TRAINING_OPEN)
				for id: StringName in ConstructUpgradeDef.all_ids():
					Game.world.set_flag(Explorer.CONSTRUCT_FLAG + String(id))
				Game.hero.open_mechanic(Hero.DODGE)
				Game.hero.open_mechanic(Hero.BLOCK)
	_explorer.start()
	if not Game.fight_result.is_empty() and not Game.pending_fight.is_empty():
		_explorer.resume_fight(Game.pending_fight)
		_explorer.resolve_fight(Game.fight_result["won"], Game.fight_result["gold"],
			float(Game.fight_result.get("enemy_hp_left", 0.0)), bool(Game.fight_result.get("fled", false)))
	Game.pending_fight = {}
	Game.fight_result = {}
	for st: StageDef in StageDef.load_all():
		if not debug_offer.is_empty() and debug_offer in st.clear_mechanics:
			_debug_clear_required(st)
			Game.world.set_flag("stage_cleared:%s" % st.id)
			Game.world.set_flag(Explorer.TRIAL_FLAG + debug_offer)
	if not debug_stage.is_empty() and StageDef.load_by_id(StringName(debug_stage)):
		var stage := StageDef.load_by_id(StringName(debug_stage))
		_debug_clear_required(stage)
		_explorer.enter_stage(stage)


func _process(delta: float) -> void:
	_clock += delta
	var target := Vector2(_explorer.world.pos)
	if _view.x < 0.0 or _view.distance_to(target) > 3.0:
		_view = target  # first frame, or a jump (map change, respawn)
	else:
		var glide := HUB_GLIDE if _explorer.map.id == Explorer.HUB_MAP else STAGE_GLIDE
		var before := _view
		_view = _view.lerp(target, 1.0 - exp(-delta * glide))
		_walk_phase += before.distance_to(_view) * PI  # one step per tile
	if _view.distance_to(target) < 0.03:
		_walk_phase = 0.0  # standing
	if _dialog_open():
		_dialog_shown += delta * DIALOG_CPS
		if not _autowalk.is_empty() and _autowalk[0] == "I" and _page_done() and _clock > _dialog_wait:
			_autowalk = _autowalk.substr(1)
			_advance_dialog()
		queue_redraw()
		return
	if not _overlay.is_empty():
		# Autowalk "I" on a construct's menu trains (D-156).
		if _overlay == "construct" and not _autowalk.is_empty() and _autowalk[0] == "I" and _clock > _dialog_wait:
			_autowalk = _autowalk.substr(1)
			_overlay = ""
			_explorer.start_training(_construct_id)
		elif _overlay in ["board", "trials"] and not _autowalk.is_empty():
			if _autowalk[0] == ".":
				_autowalk = _autowalk.substr(1)
			elif _autowalk[0] == "I" and _clock > _dialog_wait:
				_autowalk = _autowalk.substr(1)  # the list's first entry (D-191)
				_board_select()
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
			"I":
				_explorer.interact()
				_dialog_wait = _clock + 1.2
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
	if _dialog_open():
		if key.keycode in [KEY_SPACE, KEY_ENTER, KEY_E]:
			_advance_dialog()
		elif key.keycode == KEY_ESCAPE:
			_close_dialog()
		return
	if not _overlay.is_empty():
		_overlay_input(key)
		return
	if key.keycode in [KEY_SPACE, KEY_ENTER, KEY_E]:
		_explorer.interact()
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


# --- dialog (D-146) ---------------------------------------------------------------

func _dialog_open() -> bool:
	return not _dialog_pages.is_empty()


func _page_done() -> bool:
	return _dialog_shown >= _dialog_pages[_dialog_page].length()


## Autowalk recordings wait this long on each page.
var _dialog_wait := 0.0


func _on_dialog(speaker: String, text: String) -> void:
	_dialog_speaker = speaker
	_dialog_pages = []
	var font := get_theme_default_font()
	var width := _dialog_rect().size.x - 56
	for part: String in text.split(Explorer.PAGE_BREAK):
		var lines := _wrap(font, part.strip_edges(), width, DIALOG_FONT_SIZE)
		for i in range(0, lines.size(), DIALOG_LINES):
			_dialog_pages.append("\n".join(lines.slice(i, i + DIALOG_LINES)))
	_dialog_page = 0
	_dialog_shown = 0.0


## Space: finish revealing the page, else the next page, else close.
func _advance_dialog() -> void:
	if not _page_done():
		_dialog_shown = _dialog_pages[_dialog_page].length()
	elif _dialog_page + 1 < _dialog_pages.size():
		_dialog_page += 1
		_dialog_shown = 0.0
		_dialog_wait = _clock + 1.2
	else:
		_close_dialog()


func _close_dialog() -> void:
	_dialog_pages = []
	_explorer.end_dialog()


func _dialog_rect() -> Rect2:
	var w := minf(size.x - 80.0, 860.0)
	return Rect2((size.x - w) / 2.0, size.y - 176.0, w, 150.0)


func _draw_dialog(font: Font) -> void:
	var r := _dialog_rect()
	# The world's voice, not the System's (D-146): warm, plain edges.
	draw_rect(r, Color(0.07, 0.06, 0.08, 0.96))
	draw_rect(r, Color(HERO_TUNIC, 0.75), false, 2.0)
	draw_rect(r.grow(-5), Color(HERO_TUNIC, 0.2), false, 1.0)
	if not _dialog_speaker.is_empty():
		var tw := font.get_string_size(_dialog_speaker, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		var tab := Rect2(r.position + Vector2(20, -30), Vector2(tw + 28, 32))
		draw_rect(tab, Color(0.07, 0.06, 0.08, 0.96))
		draw_rect(tab, Color(HERO_TUNIC, 0.75), false, 2.0)
		draw_string(font, tab.position + Vector2(14, 23), _dialog_speaker, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, HERO_TUNIC)
	var page := _dialog_pages[_dialog_page]
	var shown := page.left(int(_dialog_shown))
	var lines := shown.split("\n")
	for i in lines.size():
		draw_string(font, r.position + Vector2(28, 42 + i * 32), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1,
			DIALOG_FONT_SIZE, Color(0.95, 0.92, 0.88))
	if _page_done():
		var last := _dialog_page + 1 >= _dialog_pages.size()
		var hint := "Space: Close" if last else "Space: Next"
		if _dialog_pages.size() > 1:
			hint = "%d/%d    %s" % [_dialog_page + 1, _dialog_pages.size(), hint]
		draw_string(font, Vector2(r.position.x, r.end.y - 14), hint, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 46,
			14, Color(0.8, 0.75, 0.7, 0.7))
		if not last:
			var a := 0.5 + 0.5 * sin(_clock * 6.0)
			var c := Vector2(r.end.x - 26, r.end.y - 20 + 2.0 * sin(_clock * 4.0))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-6, -4), c + Vector2(6, -4), c + Vector2(0, 4)]),
				Color(HERO_TUNIC, a))


## What the hero faces gets a key hint (D-146).
func _draw_interact_hint(center: Vector2, font: Font) -> void:
	if _dialog_open() or not _overlay.is_empty() or _explorer.is_fighting():
		return
	var m := _explorer.interactable_ahead()
	if m == null or (m.kind in ["chest", "shrine"] and _explorer.is_opened(m)):
		return
	var at := center + (Vector2(m.pos) - _view) * TILE
	SystemStyle.draw_lock(self, at, TILE * 0.62, Color(SystemStyle.EDGE, 0.55 + 0.25 * sin(_clock * 4.0)), 6.0, 1.5)
	var text := "Space: %s" % INTERACT_VERBS.get(m.kind, "Use")
	# A fight also shows the System's threat assessment (D-153).
	var threat_text := ""
	var threat_color := SystemStyle.TEXT
	var group := Explorer.fight_group(m)
	if not group.is_empty():
		var level: int = _explorer.threat(group)["level"]
		threat_text = "   Threat: %s" % Threat.name_of(level)
		threat_color = THREAT_COLORS[level]
	var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	var ttw := font.get_string_size(threat_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	var box := Rect2(at + Vector2(-(tw + ttw) / 2.0 - 9, -TILE * 0.62 - 30 + 2.0 * sin(_clock * 3.0)),
		Vector2(tw + ttw + 18, 22))
	draw_rect(box, Color(SystemStyle.BG, 0.92))
	draw_rect(box, Color(SystemStyle.EDGE, 0.7), false, 1.0)
	draw_string(font, box.position + Vector2(9, 16), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, SystemStyle.TEXT)
	if not threat_text.is_empty():
		draw_string(font, box.position + Vector2(9 + tw, 16), threat_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, threat_color)


# --- stages (D-114) -------------------------------------------------------------

func _on_stage_board() -> void:
	_overlay = "board"
	_board_cursor = clampi(_board_cursor, 0, maxi(_board_entries().size() - 1, 0))


## The proving ring's list (D-192): the cursor starts on the first trial not won.
func _on_trial_board() -> void:
	_overlay = "trials"
	var entries := _board_entries()
	_board_cursor = 0
	for i in entries.size():
		if not Game.hero.has_mechanic((entries[i] as TrialDef).id):
			_board_cursor = i
			break


## Starts the entry under the cursor: an open stage, or a trial not won yet.
func _board_select() -> void:
	var entries := _board_entries()
	if entries.is_empty():
		return
	var entry: Resource = entries[_board_cursor]
	if entry is TrialDef:
		if not Game.hero.has_mechanic((entry as TrialDef).id):
			_overlay = ""
			_explorer.start_trial(entry as TrialDef)
	elif _explorer.is_stage_open(entry as StageDef):
		_overlay = ""
		_explorer.enter_stage(entry as StageDef)


## The open list: the console's stages (D-114), or the proving ring's trials (D-192).
func _board_entries() -> Array[Resource]:
	var out: Array[Resource] = []
	if _overlay == "trials":
		out.append_array(_explorer.offered_trials())
	else:
		var stages := StageDef.load_all()
		var open_worlds := {1: true}
		for st: StageDef in stages:
			if _explorer.is_stage_open(st):
				open_worlds[st.world] = true
		for st: StageDef in stages:
			if open_worlds.has(st.world):
				out.append(st)
		out.sort_custom(func(a: Resource, b: Resource) -> bool:
			return [(a as StageDef).world, (a as StageDef).order] < [(b as StageDef).world, (b as StageDef).order])
	return out


func _on_construct_opened(minigame_id: String) -> void:
	_construct_id = minigame_id
	_construct_cursor = 0
	_overlay = "construct"


## Leaving with the Stage Clear window open must not keep the System quiet (D-221).
func _exit_tree() -> void:
	Game.prompts_held = false


func _on_stage_cleared(result: Dictionary) -> void:
	_clear_result = result
	_overlay = "clear"
	Game.prompts_held = true  # the clear's prompts wait for the window to close (D-221)


func _overlay_input(key: InputEventKey) -> void:
	match _overlay:
		"construct":
			if key.keycode in [KEY_UP, KEY_W, KEY_DOWN, KEY_S]:
				_construct_cursor = 1 - _construct_cursor
			elif key.keycode in [KEY_ESCAPE, KEY_BACKSPACE]:
				_overlay = ""
			elif key.keycode in [KEY_SPACE, KEY_ENTER, KEY_E]:
				if _construct_cursor == 0:
					_overlay = ""
					_explorer.start_training(_construct_id)
				elif _explorer.calibration_cost(_construct_id) > Game.world.gold:
					_on_message("Not enough gold.")
				else:
					_explorer.calibrate(_construct_id)
		"clear":
			if key.keycode in [KEY_SPACE, KEY_ENTER, KEY_ESCAPE]:
				_overlay = ""
				Game.prompts_held = false
		"board", "trials":
			var entries := _board_entries()
			if key.keycode in [KEY_UP, KEY_W]:
				_board_cursor = posmod(_board_cursor - 1, maxi(entries.size(), 1))
			elif key.keycode in [KEY_DOWN, KEY_S]:
				_board_cursor = posmod(_board_cursor + 1, maxi(entries.size(), 1))
			elif key.keycode in [KEY_ESCAPE, KEY_BACKSPACE]:
				_overlay = ""
			elif key.keycode in [KEY_SPACE, KEY_ENTER]:
				_board_select()


## "4:07"
static func _time_text(seconds: float) -> String:
	var s := int(seconds)
	return "%d:%02d" % [s / 60, s % 60]


# --- explorer signals -----------------------------------------------------------

func _on_message(text: String) -> void:
	Game.note(text)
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
	var center := size / 2.0
	var origin := center - (Vector2(_explorer.world.pos) + Vector2(0.5, 0.5)) * TILE
	var view_origin := center - (_view + Vector2(0.5, 0.5)) * TILE
	if map.id == Explorer.HUB_MAP:
		if not _chunks.is_empty():
			_clear_chunks()
		_draw_hub(map, view_origin, get_theme_default_font())
	else:
		_draw_world(map, view_origin, get_theme_default_font())
	var font := get_theme_default_font()
	_draw_hero(center)
	for pair: Array in _front:
		_draw_marker(pair[0], pair[1], font)
	_front.clear()
	if map.id != Explorer.HUB_MAP and map.fog:
		_draw_fog(map, view_origin)  # last, so nothing standing at the edge shows through it
	_draw_interact_hint(center, font)
	_draw_hud(font, map)
	if _dialog_open():
		_draw_dialog(font)
	if not _overlay.is_empty():
		_draw_overlay(font)


## The placeholder hero sprite (D-146): a small figure facing the way they last moved, with a
## walk cycle (legs and arms swing, a slight bob). Sneaking (D-104): crouched and dimmer.
func _draw_hero(center: Vector2) -> void:
	_draw_figure(center, _explorer.facing, sin(_walk_phase), Game.sneaking, HERO_PALETTE)


## A person drawn in code (D-146): the hero, or an NPC with its own palette
## ({skin, hair, tunic, legs, boots}). `swing` is the walk cycle (0 standing).
func _draw_figure(center: Vector2, f: Vector2i, swing: float, sneak: bool, pal: Dictionary) -> void:
	var skin: Color = pal["skin"]
	var hair: Color = pal["hair"]
	var tunic: Color = pal["tunic"]
	var legs: Color = pal["legs"]
	var boots: Color = pal["boots"]
	var bob := -absf(swing) * 1.5
	var alpha := 0.7 if sneak else 1.0
	var base := center + Vector2(0, 2)
	# Ground shadow.
	draw_set_transform(base + Vector2(0, 11), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 9.0, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO)
	var body_y := base.y + bob + (2.0 if sneak else 0.0)
	var side := f.x != 0
	var dir := float(f.x) if side else 1.0
	# Legs: sideways they stride forward and back; front and back they step up and down.
	for leg: float in [-1.0, 1.0]:
		var x := base.x + (dir * leg * swing * 3.5 if side else leg * 3.5)
		var lift := 0.0 if side else maxf(leg * swing, 0.0) * 2.5
		var top := body_y + 4.0
		var bottom := base.y + 10.0 - lift
		_hero_part(Rect2(x - 2.5, top, 5.0, bottom - top), legs, alpha)
		_hero_part(Rect2(x - 3.0 + (dir * 1.0 if side else 0.0), bottom - 2.5, 6.0, 3.5), boots, alpha)
	# Arms behind the body when seen from the side (the near one is drawn after the body).
	var arm_swing := -swing * 3.0
	if side:
		_hero_part(Rect2(base.x - dir * arm_swing - 2.0, body_y - 4.0, 4.0, 9.0), skin.darkened(0.25), alpha)
	else:
		for arm: float in [-1.0, 1.0]:
			var ay := body_y - 4.0 + arm * arm_swing * 0.6
			_hero_part(Rect2(base.x + arm * 7.5 - 2.0, ay, 4.0, 9.0), skin, alpha)
	# Tunic, with a belt.
	_hero_part(Rect2(base.x - 6.0, body_y - 6.0, 12.0, 11.0), tunic, alpha)
	draw_rect(Rect2(base.x - 6.0, body_y + 1.0, 12.0, 2.0), Color(boots, alpha))
	if side:
		_hero_part(Rect2(base.x + dir * arm_swing - 2.0, body_y - 4.0, 4.0, 9.0), skin, alpha)
	# Head: face toward the camera, hair from behind, a profile from the side.
	var head := Vector2(base.x, body_y - 12.0)
	draw_circle(head, 7.5, Color(HERO_LINE, alpha))
	draw_circle(head, 6.5, Color(skin, alpha))
	if f == Vector2i.UP:
		draw_circle(head + Vector2(0, -0.5), 6.5, Color(hair, alpha))
	elif side:
		draw_colored_polygon(PackedVector2Array([head + Vector2(-dir * 7, -1), head + Vector2(-dir * 4, -6.5),
			head + Vector2(dir * 3, -6.8), head + Vector2(dir * 6.5, -3), head + Vector2(-dir * 1, -3),
			head + Vector2(-dir * 2, 4)]), Color(hair, alpha))
		draw_rect(Rect2(head + Vector2(dir * 3.0 - 1.0, -1.0), Vector2(2.0, 2.5)), Color(HERO_LINE, alpha))
	else:
		draw_colored_polygon(PackedVector2Array([head + Vector2(-7, -1), head + Vector2(-5, -6.5),
			head + Vector2(0, -7.8), head + Vector2(5, -6.5), head + Vector2(7, -1), head + Vector2(3, -3.5),
			head + Vector2(-3, -3.5)]), Color(hair, alpha))
		for eye: float in [-2.5, 2.5]:
			draw_rect(Rect2(head + Vector2(eye - 1.0, -0.5), Vector2(2.0, 2.5)), Color(HERO_LINE, alpha))


## One outlined part of the hero sprite.
func _hero_part(r: Rect2, color: Color, alpha: float) -> void:
	draw_rect(r.grow(1.0), Color(HERO_LINE, alpha))
	draw_rect(r, Color(color, alpha))


# --- the world maps (D-135) -----------------------------------------------------
# Same tile data and walking, but no visible squares: terrain blends at its edges, detail is
# scattered, fog has a soft edge. Placeholder art (D-021).

## The terrain, cached (performance): ground, edges and detail drawn into 16×16-tile chunks
## behind the scene. Godot keeps a chunk's draw commands until it's told to redraw, so a chunk
## redraws only when a tile in it (or its one-tile margin) is revealed. Each draws its margin
## too, clipped to itself, so edges and canopies spilling over a border match a full redraw.
class TerrainChunk extends Control:
	var cell: Vector2i
	var paint: Callable

	func _draw() -> void:
		paint.call(self, cell)


const CHUNK := 16
var _chunks: Dictionary[Vector2i, TerrainChunk] = {}
var _chunk_map := ""
var _chunk_seen := PackedByteArray()


func _clear_chunks() -> void:
	for ch: TerrainChunk in _chunks.values():
		ch.queue_free()
	_chunks.clear()
	_chunk_map = ""


func _explored_bytes(map: MapData) -> PackedByteArray:
	if not map.fog or not _explorer.world.explored.has(map.id):
		return PackedByteArray()
	return _explorer.world.explored[map.id]


## Makes the map's chunks (on a new map), redraws those whose tiles were revealed, places them.
func _sync_chunks(map: MapData, origin: Vector2) -> void:
	if map.id != _chunk_map:
		_clear_chunks()
		_chunk_map = map.id
		for cy in ceili(map.height / float(CHUNK)):
			for cx in ceili(map.width / float(CHUNK)):
				var ch := TerrainChunk.new()
				ch.cell = Vector2i(cx, cy)
				ch.paint = _paint_chunk
				ch.size = Vector2(CHUNK, CHUNK) * TILE
				ch.clip_contents = true
				ch.show_behind_parent = true
				ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
				add_child(ch)
				move_child(ch, 1)  # after the backdrop
				_chunks[ch.cell] = ch
		_chunk_seen = _explored_bytes(map).duplicate()
	else:
		var now := _explored_bytes(map)
		if now != _chunk_seen:
			var dirty: Dictionary[Vector2i, bool] = {}
			for i in mini(now.size(), _chunk_seen.size()):
				if now[i] != _chunk_seen[i]:
					var p := Vector2i(i % map.width, i / map.width)
					for dy in [-1, 0, 1]:
						for dx in [-1, 0, 1]:
							var q := p + Vector2i(dx, dy)
							dirty[Vector2i(floori(q.x / float(CHUNK)), floori(q.y / float(CHUNK)))] = true
			for c: Vector2i in dirty:
				if _chunks.has(c):
					_chunks[c].queue_redraw()
			_chunk_seen = now.duplicate()
	for ch: TerrainChunk in _chunks.values():
		ch.position = origin + Vector2(ch.cell * CHUNK) * TILE


## One chunk's terrain, in its own coordinates: its tiles and a one-tile margin.
func _paint_chunk(ci: CanvasItem, cell: Vector2i) -> void:
	var map := _explorer.map
	var t := float(TILE)
	var origin := -Vector2(cell * CHUNK) * t
	var lo := Vector2i(maxi(cell.x * CHUNK - 1, 0), maxi(cell.y * CHUNK - 1, 0))
	var hi := Vector2i(mini((cell.x + 1) * CHUNK + 1, map.width), mini((cell.y + 1) * CHUNK + 1, map.height))
	# Ground: every explored tile filled (slightly overlapping, so no seams).
	for y in range(lo.y, hi.y):
		for x in range(lo.x, hi.x):
			var p := Vector2i(x, y)
			if _explorer.is_explored(p):
				ci.draw_rect(Rect2(origin + Vector2(p) * t, Vector2(t, t)).grow(0.5), TerrainPalette.color(map.terrain_at(p)))
	# Edges: layer by layer, each edge tile redrawn as an uneven disc that spills over its
	# neighbours, so borders between terrains wave instead of stepping.
	for layer: String in TERRAIN_LAYERS:
		var col := TerrainPalette.color(layer)
		for y in range(lo.y, hi.y):
			for x in range(lo.x, hi.x):
				var p := Vector2i(x, y)
				if map.terrain_at(p) != layer or not _explorer.is_explored(p) or not _is_terrain_edge(map, p):
					continue
				var h := hash(p * 17)
				var c := origin + (Vector2(p) + Vector2(0.5, 0.5)) * t + _jitter(p, 2.5)
				ci.draw_circle(c, t * (0.71 + float(h % 12) / 100.0), col)
	# Detail, row by row so lower things overlap upper ones (tree canopies).
	for y in range(lo.y, hi.y):
		for x in range(lo.x, hi.x):
			var p := Vector2i(x, y)
			if _explorer.is_explored(p):
				_draw_world_detail(ci, map.terrain_at(p), origin + (Vector2(p) + Vector2(0.5, 0.5)) * t, p)


func _draw_world(map: MapData, origin: Vector2, font: Font) -> void:
	var t := float(TILE)
	var first := Vector2i(floori(-origin.x / t) - 1, floori(-origin.y / t) - 1)
	var last := first + Vector2i(ceili(size.x / t) + 3, ceili(size.y / t) + 3)
	var lo := Vector2i(maxi(first.x, 0), maxi(first.y, 0))
	var hi := Vector2i(mini(last.x, map.width), mini(last.y, map.height))
	_sync_chunks(map, origin)  # ground, edges and detail: cached in chunks behind this
	for y in range(lo.y, hi.y):
		for x in range(lo.x, hi.x):
			var p := Vector2i(x, y)
			if map.terrain_at(p) == "~" and _explorer.is_explored(p):
				_draw_water_detail(origin + (Vector2(p) + Vector2(0.5, 0.5)) * t, p)
	# Markers and sensed secrets on top (the fog comes after everything, in _draw_fog).
	for y in range(lo.y, hi.y):
		for x in range(lo.x, hi.x):
			var p := Vector2i(x, y)
			if not _explorer.is_explored(p):
				continue
			var rect := Rect2(origin + Vector2(p) * t, Vector2(t, t))
			var marker := _explorer.visible_marker_at(p)
			if marker:
				_draw_marker_shadow(marker, rect)
				_draw_or_defer(marker, rect, font)
			else:
				_draw_sensed(p, rect, font)


## Fog: unexplored tiles next to explored ones get dark discs, softening the edge. Drawn after
## the markers, the hero and what stands in front of it: the discs spill over the edge tiles,
## and props there (fences, cottages) mustn't show on top of the dark.

func _draw_fog(map: MapData, origin: Vector2) -> void:
	var t := float(TILE)
	var first := Vector2i(floori(-origin.x / t) - 1, floori(-origin.y / t) - 1)
	var last := first + Vector2i(ceili(size.x / t) + 3, ceili(size.y / t) + 3)
	for y in range(maxi(first.y, 0), mini(last.y, map.height)):
		for x in range(maxi(first.x, 0), mini(last.x, map.width)):
			var p := Vector2i(x, y)
			if not _explorer.is_explored(p) and _borders_explored(map, p):
				draw_circle(origin + (Vector2(p) + Vector2(0.5, 0.5)) * t + _jitter(p, 4.0), t * 0.85, Color.BLACK)


func _is_terrain_edge(map: MapData, p: Vector2i) -> bool:
	var here := map.terrain_at(p)
	for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var q := p + d
		if map.in_bounds(q) and map.terrain_at(q) != here:
			return true
	return false


func _borders_explored(map: MapData, p: Vector2i) -> bool:
	for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var q := p + d
		if map.in_bounds(q) and _explorer.is_explored(q):
			return true
	return false


## Scattered detail for one tile, positioned freely (not on the tile's grid).
func _draw_world_detail(ci: CanvasItem, t: String, c: Vector2, p: Vector2i) -> void:
	var h := hash(p * 7 + Vector2i(3, 1))
	var base := TerrainPalette.color(t)
	match t:
		".":
			for k in 2:
				if (h >> k) % 3 == 0:
					continue
				var at := c + _jitter(p + Vector2i(k * 13, 0), 12.0)
				var g := base.lightened(0.18) if (h >> (k + 2)) % 2 else base.darkened(0.2)
				ci.draw_line(at, at + Vector2(-3, -5), g, 1.5)
				ci.draw_line(at, at + Vector2(1, -6), g, 1.5)
				ci.draw_line(at, at + Vector2(4, -4), g, 1.5)
			if h % 23 == 0:
				ci.draw_circle(c + _jitter(p + Vector2i(5, 5), 10.0), 2.0, Color(0.95, 0.9, 0.55))
		"\"":
			var at := c + _jitter(p, 5.0)
			ci.draw_circle(at + Vector2(2, 9), 12.0, Color(0, 0, 0, 0.18))  # shadow
			ci.draw_circle(at + Vector2(-5, 2), 10.0, base.darkened(0.25))
			ci.draw_circle(at + Vector2(6, -1), 11.0, base.darkened(0.15))
			ci.draw_circle(at + Vector2(0, -6), 10.0, base)
			ci.draw_circle(at + Vector2(-3, -9), 4.0, base.lightened(0.2))
		"^":
			var at := c + _jitter(p, 4.0)
			var w := 13.0 + float(h % 6)
			var top := at + Vector2(float(h % 7) - 3.0, -15.0)
			ci.draw_colored_polygon(PackedVector2Array([at + Vector2(-w, 11), top, at + Vector2(w, 11)]), base.darkened(0.15))
			ci.draw_colored_polygon(PackedVector2Array([at + Vector2(-w, 11), top, at + Vector2(-2, 11)]), base.lightened(0.12))
		"=":
			for k in 3:
				if (h >> k) % 2 == 0:
					ci.draw_circle(c + _jitter(p + Vector2i(k * 5, k), 12.0), 1.5, base.darkened(0.25))
		"#":
			var r := Rect2(c - Vector2(TILE, TILE) / 2.0, Vector2(TILE, TILE))
			var line := base.darkened(0.3)
			for row in 3:
				var y := r.position.y + (row + 1) * TILE / 3.0
				ci.draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), line, 1.0)
				var off := 0.0 if (row + p.x) % 2 == 0 else TILE / 2.0
				var x := r.position.x + off + TILE / 4.0
				ci.draw_line(Vector2(x, y - TILE / 3.0), Vector2(x, y), line, 1.0)
		"_":
			if h % 2 == 0:
				var y := c.y + float(h % 20) - 10.0
				ci.draw_line(Vector2(c.x - 14, y), Vector2(c.x + 14, y), base.darkened(0.15), 1.0)
		":":
			for k in 2:
				if (h >> k) % 2 == 0:
					var at := c + _jitter(p + Vector2i(k * 9, 2), 12.0)
					ci.draw_circle(at, 2.0 + k, base.darkened(0.2))
					ci.draw_circle(at + Vector2(-0.5, -0.5), 1.0 + k * 0.5, base.lightened(0.12))


## Water's ripples and glints move, so they're drawn every frame (the rest of the terrain is cached).
func _draw_water_detail(c: Vector2, p: Vector2i) -> void:
	var h := hash(p * 7 + Vector2i(3, 1))
	var base := TerrainPalette.color("~")
	for k in 2:
		var phase := _clock * 1.5 + float(h % 100) + k * 2.0
		var at := c + _jitter(p + Vector2i(0, k * 7), 9.0) + Vector2(sin(phase) * 3.0, 0)
		draw_arc(at, 5.0, PI * 1.15, PI * 1.85, 6, Color(base.lightened(0.35), 0.6), 1.5)
	if h % 9 == 0:
		var glint := 0.5 + 0.5 * sin(_clock * 3.0 + float(h % 50))
		draw_circle(c + _jitter(p + Vector2i(2, 2), 10.0), 1.5, Color(1, 1, 1, 0.6 * glint))


## A soft shadow under things standing on the map.
func _draw_marker_shadow(m: MapMarker, rect: Rect2) -> void:
	if m.kind in ["door", "spawn", "npc"] or (m.kind == "prop" and m.arg(0) in ["house", "house_wall", "fence", "fence_v"]):
		# people and houses draw their own shadow
		return
	var at := rect.get_center() + Vector2(0, TILE * 0.32)
	draw_set_transform(at, 0.0, Vector2(1.0, 0.32))
	draw_circle(Vector2.ZERO, TILE * 0.42, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)


# --- the hub (D-132) ------------------------------------------------------------
# The Threshold is drawn as one floating slab of stone, not tiles: same map data, same walking.

func _is_platform(map: MapData, p: Vector2i) -> bool:
	return map.in_bounds(p) and map.terrain_at(p) == "+"


## A platform tile with no platform beside it: a loose rock drifting near the edge.
func _is_fragment(map: MapData, p: Vector2i) -> bool:
	for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		if _is_platform(map, p + d):
			return false
	return true


func _draw_hub(map: MapData, origin: Vector2, font: Font) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), TERRAIN_COLORS["*"])
	_draw_hub_stars(origin)
	var main: Array[Vector2i] = []
	var rocks: Array[Vector2i] = []
	for y in map.height:
		for x in map.width:
			var p := Vector2i(x, y)
			if _is_platform(map, p):
				(rocks if _is_fragment(map, p) else main).append(p)
	var t := float(TILE)
	# Underside: rough rock hanging below every tile with open void beneath.
	for p: Vector2i in main:
		if not _is_platform(map, p + Vector2i.DOWN):
			var h := hash(p * 7)
			var top := origin + Vector2(p) * t + Vector2(0, t * 0.6)
			var depth := t * (0.7 + float(h % 100) / 100.0 * 0.9)
			draw_colored_polygon(PackedVector2Array([top, top + Vector2(t, 0),
				top + Vector2(t * 0.75, depth * 0.6), top + Vector2(t * 0.45, depth), top + Vector2(t * 0.15, depth * 0.55)]),
				STONE_DARK)
	# The stone: interior tiles filled solid (no seams), edge tiles as jagged rock shapes, so the
	# outline is angular stone. The rim's glow and edge light go underneath.
	for p: Vector2i in main:
		if _is_edge(map, p):
			var c := origin + (Vector2(p) + Vector2(0.5, 0.5)) * t
			draw_colored_polygon(_rock_shape(c, hash(p), t * 0.95, t * 1.05), Color(RIM, 0.05))
			draw_colored_polygon(_rock_shape(c, hash(p), t * 0.74, t * 0.86), Color(RIM, 0.5))
	for p: Vector2i in main:
		var c := origin + (Vector2(p) + Vector2(0.5, 0.5)) * t
		if _is_edge(map, p):
			draw_colored_polygon(_rock_shape(c, hash(p), t * 0.7, t * 0.82), STONE)
		else:
			draw_rect(Rect2(origin + Vector2(p) * t, Vector2(t, t)).grow(0.5), STONE)
	# Surface: cracks and pits that ignore the tile lines.
	for p: Vector2i in main:
		var h := hash(p)
		var c := origin + (Vector2(p) + Vector2(0.5, 0.5)) * t + _jitter(p, 10.0)
		if h % 4 == 0:
			var a := float(h % 628) / 100.0
			var d := Vector2(cos(a), sin(a)) * t * 0.35
			draw_polyline(PackedVector2Array([c - d, c + d.rotated(0.6) * 0.3, c + d]), STONE_DARK, 1.5)
		elif h % 7 == 1:
			draw_circle(c, 2.0, STONE_DARK)
	# The console's dais: a ring of paler stone with an engraved circle the pylons stand on.
	for p: Vector2i in main:
		var m := _explorer.visible_marker_at(p)
		if m and m.kind == "stages":
			var c := origin + (Vector2(p) + Vector2(0.5, 0.5)) * t
			draw_circle(c, t * 3.0, STONE.lightened(0.06))
			draw_arc(c, t * 3.0, 0, TAU, 64, STONE_DARK, 2.0)
			draw_arc(c, t * 3.6, 0, TAU, 72, Color(CONSOLE_COLOR, 0.25 + 0.1 * sin(_clock * 1.5)), 1.5)
			draw_arc(c, t * 1.6, 0, TAU, 48, Color(CONSOLE_COLOR, 0.18), 1.0)
		elif m and m.kind == "trials":
			# The proving ring (D-192, D-195): engraved stone, cold while no trial waits; ablaze when one does.
			var c := origin + (Vector2(p) + Vector2(0.5, 0.5)) * t
			var waiting := not _explorer.pending_trials().is_empty()
			draw_circle(c, t * 1.7, STONE.lightened(0.03))
			draw_arc(c, t * 1.7, 0, TAU, 48, STONE_DARK, 2.0)
			if not waiting:
				draw_arc(c, t * 1.45, 0, TAU, 48, STONE_DARK, 1.5)
				for k in 4:
					var a := TAU * k / 4.0 + PI / 4.0
					draw_circle(c + Vector2(cos(a), sin(a)) * t * 1.45, 3.0, STONE_DARK)
			else:
				var pulse := 0.5 + 0.5 * sin(_clock * 3.0)
				# A wide halo spilling over the platform.
				for k in 6:
					draw_circle(c, t * (2.8 - k * 0.3), Color(TRIAL_COLOR, 0.035 + 0.02 * pulse))
				# A ripple running outward.
				var rip := fmod(_clock, 1.6) / 1.6
				draw_arc(c, t * lerpf(1.5, 3.2, rip), 0, TAU, 64, Color(TRIAL_COLOR, 0.5 * (1.0 - rip)), 2.0)
				# The ring itself, bright, and runes turning along it.
				draw_arc(c, t * 1.45, 0, TAU, 64, Color(TRIAL_COLOR, 0.25), 7.0)
				draw_arc(c, t * 1.45, 0, TAU, 64, Color(TRIAL_COLOR.lightened(0.4), 0.75 + 0.25 * pulse), 2.5)
				for k in 8:
					var a0 := _clock * 0.6 + TAU * k / 8.0
					draw_arc(c, t * 1.2, a0, a0 + 0.35, 6, Color(TRIAL_COLOR, 0.6 + 0.3 * pulse), 2.0)
				for k in 4:
					var a := TAU * k / 4.0 + PI / 4.0
					var n := c + Vector2(cos(a), sin(a)) * t * 1.45
					draw_circle(n, 7.0, Color(TRIAL_COLOR, 0.2 + 0.15 * pulse))
					draw_circle(n, 3.5, Color(1, 1, 1, 0.9))
	# Loose rocks, bobbing slowly.
	for p: Vector2i in rocks:
		_draw_rock(origin + (Vector2(p) + Vector2(0.5, 0.5)) * t, hash(p))
	# Constructs and the console on top.
	for p: Vector2i in main:
		var marker := _explorer.visible_marker_at(p)
		if marker:
			_draw_or_defer(marker, Rect2(origin + Vector2(p) * t, Vector2(t, t)), font)


## Draw order by row (D-149): a marker on a row in front of (below) the hero is drawn after the
## hero, so tall things like pillars and constructs cover the hero standing behind them. The
## hero's row is where they are drawn (the gliding view), switching halfway through a step.
func _draw_or_defer(marker: MapMarker, rect: Rect2, font: Font) -> void:
	if float(marker.pos.y) > _view.y + 0.5:
		_front.append([marker, rect])
	else:
		_draw_marker(marker, rect, font)


## A platform tile with void on any side (diagonals included): part of the outline.
func _is_edge(map: MapData, p: Vector2i) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if not _is_platform(map, p + Vector2i(dx, dy)):
				return true
	return false


## An angular rock outline around `c`: 8 points at radii between r_min and r_max, fixed per tile.
func _rock_shape(c: Vector2, h: int, r_min: float, r_max: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 8:
		var a := TAU * k / 8.0 + PI / 8.0
		var r := lerpf(r_min, r_max, float((h >> (k * 3)) % 8) / 7.0)
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts


## Hub scenery (D-133), drawn larger than its tile, standing on it. Training equipment is
## System-made (dark, edged in the constructs' cyan); the pillars are old pale stone, older than
## the constructs; pylons hold a floating crystal.
func _draw_prop(type: String, c: Vector2) -> void:
	if type == "house_wall":
		return  # part of a house's footprint, drawn by the house
	if type == "house":
		_draw_house(c)
		return
	if type in ["well", "fence", "fence_v", "barrels"]:
		_draw_village_prop(type, c)  # D-203
		return
	if type == "rift":
		_draw_rift(c)
		return
	var base := c + Vector2(0, TILE * 0.38)
	draw_set_transform(base, 0.0, Vector2(1.0, 0.3))
	draw_circle(Vector2.ZERO, TILE * 0.45, Color(0, 0, 0, 0.35))  # shadow
	draw_set_transform(Vector2.ZERO)
	var glow := 0.3 + 0.2 * sin(_clock * 2.0 + c.x * 0.05)
	# Training equipment is a faint ghost until its construct opens (D-143, D-182).
	var a := 1.0 if type not in EQUIPMENT or _explorer.is_construct_open(EQUIPMENT_CONSTRUCT[type]) else 0.22
	match type:
		"dummy":
			SystemStyle.draw_construct_rect(self, Rect2(base + Vector2(-3, -34), Vector2(6, 34)), glow, a)
			SystemStyle.draw_construct_rect(self, Rect2(base + Vector2(-13, -26), Vector2(26, 5)), glow, a)
			SystemStyle.draw_construct_circle(self, base + Vector2(0, -38), 6.0, glow, a)
		"bag_frame":
			SystemStyle.draw_construct_rect(self, Rect2(base + Vector2(-15, -38), Vector2(4, 38)), glow, a)
			SystemStyle.draw_construct_rect(self, Rect2(base + Vector2(11, -38), Vector2(4, 38)), glow, a)
			SystemStyle.draw_construct_rect(self, Rect2(base + Vector2(-17, -41), Vector2(34, 4)), glow, a)
			var sway := sin(_clock * 1.6) * 4.0
			draw_line(base + Vector2(0, -37), base + Vector2(sway, -22), Color(CONSTRUCT_COLOR, 0.4 * a), 1.0)
			SystemStyle.draw_construct_rect(self, Rect2(base + Vector2(sway - 5, -22), Vector2(10, 14)), glow, a)
		"shield_rack":
			SystemStyle.draw_construct_rect(self, Rect2(base + Vector2(-14, -8), Vector2(28, 4)), glow, a)
			for dx: float in [-7.0, 7.0]:
				var s := base + Vector2(dx, -22)
				var shield := PackedVector2Array([s + Vector2(-6, -9), s + Vector2(6, -9), s + Vector2(6, 2),
					s + Vector2(0, 10), s + Vector2(-6, 2)])
				draw_colored_polygon(shield, Color(SystemStyle.CONSTRUCT_FILL, SystemStyle.CONSTRUCT_FILL.a * a))
				shield.append(shield[0])
				draw_polyline(shield, Color(CONSTRUCT_COLOR, (0.55 + 0.45 * glow) * a), 1.5)
		"pylon":
			var spire := PackedVector2Array([base + Vector2(-5, 0), base + Vector2(5, 0), base + Vector2(2, -30),
				base + Vector2(-2, -30)])
			draw_colored_polygon(spire, STONE_DARK)
			var bob := sin(_clock * 1.2 + c.x * 0.03) * 3.0
			var gem := base + Vector2(0, -42 + bob)
			draw_circle(gem, 12.0, Color(CONSOLE_COLOR, 0.12 + 0.08 * glow))
			draw_colored_polygon(PackedVector2Array([gem + Vector2(0, -8), gem + Vector2(5, 0), gem + Vector2(0, 8),
				gem + Vector2(-5, 0)]), Color(CONSOLE_COLOR, 0.7 + 0.3 * glow))
		"pillar", "broken_pillar":
			var pale := Color(0.42, 0.4, 0.46)
			var tall := 44.0 if type == "pillar" else 22.0
			draw_rect(Rect2(base + Vector2(-9, -5), Vector2(18, 5)), pale.darkened(0.2))  # plinth
			draw_rect(Rect2(base + Vector2(-6, -tall), Vector2(12, tall - 5)), pale)
			draw_line(base + Vector2(-2, -tall + 3), base + Vector2(-2, -8), pale.lightened(0.15), 1.0)
			draw_line(base + Vector2(3, -tall + 3), base + Vector2(3, -8), pale.darkened(0.2), 1.0)
			if type == "pillar":
				draw_rect(Rect2(base + Vector2(-9, -tall - 4), Vector2(18, 5)), pale.darkened(0.1))  # capital
			else:
				draw_colored_polygon(PackedVector2Array([base + Vector2(-6, -tall), base + Vector2(-1, -tall - 6),
					base + Vector2(2, -tall - 2), base + Vector2(6, -tall - 7), base + Vector2(6, -tall)]), pale)
				draw_rect(Rect2(base + Vector2(9, -6), Vector2(10, 6)), pale.darkened(0.15))  # a fallen piece


## A tear in the void over the console's dais (D-211): another world shows through it, a sky
## over green land, while its cyan edges shimmer. Arc 1's ending puts it on the Threshold.
func _draw_rift(c: Vector2) -> void:
	var top := c + Vector2(0, -TILE * 1.6)
	var bottom := c + Vector2(0, TILE * 0.45)
	var mid := (top + bottom) / 2.0
	var half_h := (bottom.y - top.y) / 2.0
	var breathe := 1.0 + 0.06 * sin(_clock * 1.3)
	var w := TILE * 0.55 * breathe
	for k in 5:  # a halo
		draw_circle(mid, half_h * (1.1 - k * 0.12), Color(CONSOLE_COLOR, 0.03))
	var lens := PackedVector2Array()
	var n := 28
	for i in n:
		var a := TAU * i / n
		lens.append(mid + Vector2(sin(a) * w * pow(absf(sin(a)), 0.4), -cos(a) * half_h))
	draw_colored_polygon(lens, Color(0.45, 0.68, 0.92))  # the other world's sky
	# Its land: green below a horizon, clipped to the lens by drawing only inside its width.
	var horizon := mid.y + half_h * 0.25
	for row in int(bottom.y - horizon):
		var y := horizon + row
		var t := (y - mid.y) / half_h
		var hw := w * pow(maxf(1.0 - t * t, 0.0), 0.7) * 0.98  # the lens's width at this height
		draw_line(Vector2(mid.x - hw, y), Vector2(mid.x + hw, y), Color(0.38, 0.62, 0.32).darkened(0.25 * float(row) / half_h), 1.0)
	draw_line(Vector2(mid.x - w * 0.8, horizon), Vector2(mid.x + w * 0.8, horizon), Color(0.7, 0.85, 0.6, 0.6), 1.0)
	var edge := lens.duplicate()
	edge.append(lens[0])
	draw_polyline(edge, Color(CONSOLE_COLOR, 0.75 + 0.25 * sin(_clock * 3.0)), 2.0)
	for k in 6:  # motes drifting off its edges
		var f := fmod(_clock * 0.4 + k / 6.0, 1.0)
		var side := -1.0 if k % 2 else 1.0
		var p := mid + Vector2(side * (w + f * 14.0), -half_h * 0.8 + (k * 0.33 - f * 0.2) * half_h)
		draw_circle(p, 1.6, Color(CONSOLE_COLOR, 0.8 * (1.0 - f)))


## A small fixed offset per tile, so the platform's edge isn't regular.
func _jitter(p: Vector2i, amount: float) -> Vector2:
	var h := hash(p * 31)
	return Vector2(float(h % 200) / 100.0 - 1.0, float((h / 200) % 200) / 100.0 - 1.0) * amount


func _draw_rock(c: Vector2, h: int) -> void:
	c.y += sin(_clock * 0.7 + float(h % 100)) * 4.0
	var pts := PackedVector2Array()
	for k in 7:
		var a := TAU * k / 7.0 + float(h % 50) / 50.0
		var r := TILE * (0.3 + float((h >> (k * 3)) % 8) / 8.0 * 0.2)
		pts.append(c + Vector2(cos(a), sin(a) * 0.8) * r)
	var under := PackedVector2Array()
	for v: Vector2 in pts:
		under.append(v + Vector2(0, 6))
	draw_colored_polygon(under, STONE_DARK)
	draw_colored_polygon(pts, STONE)
	pts.append(pts[0])
	draw_polyline(pts, Color(RIM, 0.35), 1.0)


## Stars scattered freely (not on tiles), drifting slower than the platform for depth.
func _draw_hub_stars(origin: Vector2) -> void:
	var field := Vector2(1600, 1000)
	var shift := origin * 0.3
	for i in 220:
		var h := hash(i * 104729)
		var p := Vector2(float(h % 1600), float((h / 1600) % 1000)) + shift
		p = Vector2(fposmod(p.x, field.x), fposmod(p.y, field.y)) - (field - size) / 2.0
		var a := 0.15 + 0.25 * (0.5 + 0.5 * sin(_clock * 0.6 + float(h % 100)))
		draw_circle(p, 0.9 if h % 4 else 1.6, Color(0.75, 0.7, 1.0, a))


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
			# A way through (D-135): a dark opening in a rim of stone.
			var arch := PackedVector2Array([c + Vector2(-12, 13), c + Vector2(-12, -2), c + Vector2(-7, -10),
				c + Vector2(0, -13), c + Vector2(7, -10), c + Vector2(12, -2), c + Vector2(12, 13)])
			draw_colored_polygon(arch, Color(0.4, 0.37, 0.35))
			var mouth := PackedVector2Array()
			for v: Vector2 in arch:
				mouth.append(c + (v - c) * 0.7 + Vector2(0, 4))
			draw_colored_polygon(mouth, Color(0.04, 0.03, 0.05))
			label = ""
		"enemy":
			color = Color(0.85, 0.2, 0.2)
			draw_circle(c, TILE * 0.38, color)
			SystemStyle.draw_lock(self, c, TILE * 0.5, Color(SystemStyle.EDGE, 0.5), 5.0, 1.5)  # the System sees it
			label = m.arg(0, "?").left(1).to_upper()
		"elite":
			color = Color(0.6, 0.1, 0.45)
			draw_circle(c, TILE * 0.42, Color(1, 0.8, 0.3))
			draw_circle(c, TILE * 0.36, color)
			SystemStyle.draw_lock(self, c, TILE * 0.55, Color(1, 0.8, 0.3, 0.8), 6.0, 2.0)
			label = m.arg(0, "?").left(1).to_upper()
		"guardian":
			color = Color(0.55, 0.05, 0.1)
			draw_circle(c, TILE * 0.48, color)
			draw_circle(c, TILE * 0.48, Color(1, 0.4, 0.35), false, 2.0)
			var pulse := 0.6 + 0.4 * sin(_clock * 3.0)
			SystemStyle.draw_lock(self, c, TILE * (0.68 + 0.05 * pulse), Color(1, 0.8, 0.3, pulse), 8.0, 2.5)
			label = "G"
		"trainer":
			# A training construct (D-121): a glowing obelisk. Dark until training opens (D-143).
			var glow := 0.5 + 0.3 * sin(_clock * 2.0 + c.x * 0.1)
			var lit := _explorer.is_construct_open(m.arg(0))
			if not lit:
				glow = 0.0
			draw_circle(c, TILE * 0.48, Color(CONSTRUCT_COLOR, 0.12 * glow))
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -15), c + Vector2(7, -4), c + Vector2(5, 13),
				c + Vector2(-5, 13), c + Vector2(-7, -4)]), Color(0.12, 0.2, 0.28))
			draw_polyline(PackedVector2Array([c + Vector2(0, -15), c + Vector2(7, -4), c + Vector2(5, 13),
				c + Vector2(-5, 13), c + Vector2(-7, -4), c + Vector2(0, -15)]),
				Color(CONSTRUCT_COLOR, 0.6 + 0.4 * glow) if lit else Color(0.35, 0.38, 0.45, 0.7), 1.5)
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
		"trials":
			# The proving ring's stone (D-192, D-195): dark and cold, or lit with a column of light.
			var waiting := not _explorer.pending_trials().is_empty()
			var pulse := 0.5 + 0.5 * sin(_clock * 3.0)
			if waiting:
				# A beam rising from the stone, and motes drifting up it.
				for k in 3:
					var w := 22.0 - k * 7.0
					draw_rect(Rect2(c.x - w / 2.0, c.y - TILE * 3.2, w, TILE * 3.2 - 6),
						Color(TRIAL_COLOR, 0.1 + 0.07 * pulse))
				for k in 6:
					var f := fmod(_clock * 0.5 + k / 6.0, 1.0)
					var mx := c.x + sin(_clock * 2.0 + k * 1.7) * 6.0
					draw_circle(Vector2(mx, c.y - f * TILE * 3.0), 2.0, Color(1, 1, 1, 0.8 * (1.0 - f)))
				draw_circle(c, TILE * 0.7, Color(TRIAL_COLOR, 0.18 + 0.12 * pulse))
			var stone := PackedVector2Array([c + Vector2(-8, 12), c + Vector2(-6, -12), c + Vector2(0, -17),
				c + Vector2(6, -12), c + Vector2(8, 12)])
			draw_colored_polygon(stone, Color(0.14, 0.17, 0.24) if waiting else Color(0.1, 0.1, 0.13))
			stone.append(stone[0])
			var glyph := Color(TRIAL_COLOR.lightened(0.3), 0.8 + 0.2 * pulse) if waiting else Color(0.22, 0.22, 0.27)
			draw_polyline(stone, Color(TRIAL_COLOR, 0.9) if waiting else Color(0.05, 0.05, 0.07), 1.5)
			draw_arc(c + Vector2(0, -3), 4.0, 0, TAU, 16, glyph, 1.5)
			draw_line(c + Vector2(0, -9), c + Vector2(0, 3), glyph, 1.5)
			label = ""
		"prop":
			_draw_prop(m.arg(0), c)
			label = ""
		"npc":
			# A person facing the camera, breathing (D-187: Maren looks like a person).
			_draw_figure(c + Vector2(0, -2), Vector2i.DOWN, 0.0, false, NPC_PALETTE)
			label = ""
		"inn":
			draw_circle(c, TILE * 0.38, Color(0.6, 0.35, 0.75))
			label = "Z"
		"chest":
			var opened := _explorer.is_opened(m)
			var wood := Color(0.42, 0.3, 0.2) if opened else Color(0.6, 0.4, 0.2)
			draw_rect(Rect2(c - Vector2(11, 6), Vector2(22, 14)), wood)  # box
			draw_rect(Rect2(c - Vector2(12, 10), Vector2(24, 6)), wood.lightened(0.1))  # lid
			var band := Color(0.5, 0.45, 0.4) if opened else Color(0.95, 0.8, 0.2)
			draw_rect(Rect2(c - Vector2(2, 10), Vector2(4, 18)), band)
			draw_rect(Rect2(c - Vector2(12, 10), Vector2(24, 18)), wood.darkened(0.4), false, 1.0)
			label = ""
		"shrine":
			color = Color(0.4, 0.5, 0.55) if _explorer.is_opened(m) else Color(0.3, 0.95, 0.95)
			if not _explorer.is_opened(m):
				draw_circle(c, TILE * 0.6, Color(color, 0.12 + 0.06 * sin(_clock * 2.0)))
			draw_rect(Rect2(c + Vector2(-9, 8), Vector2(18, 5)), Color(0.45, 0.43, 0.48))  # plinth
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -13), c + Vector2(12, 0), c + Vector2(0, 13), c + Vector2(-12, 0)]), color)
			label = ""
		"spring":
			# A place to recover (D-145): a clear pool ringed by stones.
			draw_circle(c, TILE * 0.44, Color(0.42, 0.4, 0.38))
			draw_circle(c, TILE * 0.36, Color(0.25, 0.55, 0.85))
			var shine := 0.35 + 0.2 * sin(_clock * 2.0 + c.y * 0.05)
			draw_arc(c + Vector2(-2, -1), TILE * 0.18, PI * 1.1, PI * 1.7, 8, Color(1, 1, 1, shine), 2.0)
			label = ""
		"campfire":
			_draw_campfire(c, not _explorer.is_unlit_campfire(m))
			label = ""
		"sign":
			draw_rect(Rect2(c - Vector2(10, 9), Vector2(20, 12)), Color(0.75, 0.6, 0.4))
			draw_line(c + Vector2(0, 3), c + Vector2(0, 13), Color(0.5, 0.38, 0.25), 3)
			label = ""
		_:
			return
	if not label.is_empty():
		draw_string(font, rect.position + Vector2(0, 22), label, HORIZONTAL_ALIGNMENT_CENTER, TILE, 18, Color.WHITE)


## A campfire (D-187): a warm glow, a ring of stones, crossed logs and a flickering flame.
## A village cottage (D-190), 3 tiles wide and 2 high, `c` its bottom-middle tile: plaster
## walls, a thatched roof, a door and two lit windows. Placeholder art.
func _draw_house(c: Vector2) -> void:
	var t := float(TILE)
	var floor_y := c.y + t * 0.45
	draw_set_transform(Vector2(c.x, floor_y), 0.0, Vector2(1.0, 0.25))
	draw_circle(Vector2.ZERO, t * 1.6, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
	var line := Color(0.12, 0.09, 0.08)
	var wall := Rect2(c.x - t * 1.3, floor_y - t * 0.95, t * 2.6, t * 0.95)
	draw_rect(wall.grow(1.5), line)
	draw_rect(wall, Color(0.86, 0.78, 0.62))
	for x: float in [wall.position.x + 3.0, wall.end.x - 7.0]:  # timber corners
		draw_rect(Rect2(x, wall.position.y, 4.0, wall.size.y), Color(0.45, 0.3, 0.18))
	var door := Rect2(c.x - 7.0, floor_y - 20.0, 14.0, 20.0)
	draw_rect(door.grow(1.0), line)
	draw_rect(door, Color(0.48, 0.3, 0.17))
	var warm := 0.8 + 0.1 * sin(_clock * 1.3 + c.x)
	for dx: float in [-t * 0.75, t * 0.75]:
		var win := Rect2(c.x + dx - 6.0, floor_y - 22.0, 12.0, 9.0)
		draw_rect(win.grow(1.0), line)
		draw_rect(win, Color(1.0, 0.82, 0.45, warm))
	var eave := floor_y - t * 0.95
	var roof := PackedVector2Array([Vector2(c.x - t * 1.5, eave + 2.0), Vector2(c.x - t * 1.05, eave - t * 0.95),
		Vector2(c.x + t * 1.05, eave - t * 0.95), Vector2(c.x + t * 1.5, eave + 2.0)])
	var outline := roof.duplicate()
	outline.append(roof[0])
	draw_colored_polygon(roof, Color(0.72, 0.56, 0.3))
	for i in 4:  # thatch lines
		var y := eave - t * 0.95 * (i + 1) / 5.0
		var half := t * 1.5 - (t * 0.45) * (i + 1) / 5.0
		draw_line(Vector2(c.x - half, y), Vector2(c.x + half, y), Color(0.58, 0.43, 0.22), 1.0)
	draw_polyline(outline, line, 1.5)


## Village scenery (D-203): a well, fences (across or along a column) and barrels. Placeholder
## art in the cottages' palette.
func _draw_village_prop(type: String, c: Vector2) -> void:
	var t := float(TILE)
	var line := Color(0.12, 0.09, 0.08)
	var wood := Color(0.55, 0.38, 0.22)
	var floor_y := c.y + t * 0.4
	match type:
		"well":
			var ring := Rect2(c.x - 12.0, floor_y - 14.0, 24.0, 14.0)
			draw_rect(ring.grow(1.5), line)
			draw_rect(ring, Color(0.55, 0.55, 0.58))
			for k in 3:  # stone courses
				draw_line(Vector2(ring.position.x, ring.position.y + 4.0 + k * 4.0),
					Vector2(ring.end.x, ring.position.y + 4.0 + k * 4.0), Color(0.4, 0.4, 0.44), 1.0)
			draw_rect(Rect2(ring.position.x + 2.0, ring.position.y - 2.0, ring.size.x - 4.0, 4.0), Color(0.12, 0.2, 0.3))
			for dx: float in [-11.0, 9.0]:
				draw_rect(Rect2(c.x + dx, floor_y - 30.0, 2.5, 16.0), wood)
			var roof := PackedVector2Array([Vector2(c.x - 15.0, floor_y - 28.0), Vector2(c.x, floor_y - 38.0),
				Vector2(c.x + 15.0, floor_y - 28.0)])
			draw_colored_polygon(roof, Color(0.72, 0.56, 0.3))
			roof.append(roof[0])
			draw_polyline(roof, line, 1.5)
		"fence":
			for dx: float in [-t * 0.4, t * 0.4]:
				draw_rect(Rect2(c.x + dx - 2.0, floor_y - 16.0, 4.0, 16.0), wood.darkened(0.15))
			for y: float in [floor_y - 12.0, floor_y - 6.0]:
				draw_rect(Rect2(c.x - t * 0.5, y, t, 2.5), wood)
		"fence_v":
			draw_rect(Rect2(c.x - 2.0, floor_y - 16.0, 4.0, 16.0), wood.darkened(0.15))
			for dx: float in [-1.5, 1.5]:
				draw_rect(Rect2(c.x + dx - 1.0, c.y - t * 0.5 - 4.0, 2.0, t), wood)
		"barrels":
			for at: Vector2 in [Vector2(-7, 0), Vector2(7, 0), Vector2(0, -9)]:
				var b := Rect2(c.x + at.x - 6.0, floor_y + at.y - 14.0, 12.0, 14.0)
				draw_rect(b.grow(1.0), line)
				draw_rect(b, Color(0.5, 0.34, 0.2))
				for y: float in [b.position.y + 3.0, b.end.y - 4.0]:
					draw_line(Vector2(b.position.x, y), Vector2(b.end.x, y), Color(0.3, 0.3, 0.32), 1.5)


## Debug (--stage, D-189): as if every stage it needs, and theirs, were cleared, with the
## mechanics and constructs they open. A sealed stage (D-211) then stays on the hub.
func _debug_clear_required(stage: StageDef) -> void:
	for id: StringName in stage.requires:
		var before := StageDef.load_by_id(id)
		_debug_clear_required(before)
		Game.world.set_flag("stage_cleared:%s" % id)
		for mech: String in before.clear_mechanics:
			Game.hero.open_mechanic(StringName(mech))
		for c: String in before.clear_constructs:
			Game.world.set_flag(Explorer.CONSTRUCT_FLAG + c)


## Unlit (D-189): only the stones and cold logs.
func _draw_campfire(c: Vector2, lit: bool = true) -> void:
	var t := _clock
	var flicker := 0.5 + 0.25 * sin(t * 7.0) + 0.15 * sin(t * 11.3 + 1.7)
	if lit:
		draw_circle(c, TILE * (0.62 + 0.04 * flicker), Color(1.0, 0.55, 0.2, 0.10 + 0.05 * flicker))
		draw_circle(c, TILE * 0.42, Color(1.0, 0.6, 0.25, 0.10))
	var base := c + Vector2(0, 6)
	# Stones around the fire.
	for i in 8:
		var ang := TAU * i / 8.0
		var p := base + Vector2(cos(ang) * 11.0, sin(ang) * 5.0)
		draw_circle(p, 3.2, Color(0.42, 0.4, 0.38))
		draw_circle(p + Vector2(-0.8, -0.8), 1.6, Color(0.55, 0.53, 0.5))
	# Crossed logs.
	var wood := Color(0.45, 0.28, 0.15)
	draw_line(base + Vector2(-9, 3), base + Vector2(9, -3), wood, 4.0)
	draw_line(base + Vector2(-9, -3), base + Vector2(9, 3), wood.darkened(0.2), 4.0)
	if not lit:
		draw_circle(base, 2.5, Color(0.2, 0.18, 0.17))  # ash
		return
	draw_circle(base, 3.0, Color(1.0, 0.45, 0.15, 0.9))  # embers
	# The flame: three tongues swaying out of step, outer red, then orange, then yellow.
	var layers: Array = [[Color(0.95, 0.3, 0.1, 0.9), 1.0], [Color(1.0, 0.6, 0.15, 0.95), 0.72], [Color(1.0, 0.92, 0.5), 0.42]]
	for layer: Array in layers:
		var col: Color = layer[0]
		var k: float = layer[1]
		for j in 3:
			var off := float(j - 1)
			var sway := sin(t * (5.0 + j) + j * 2.1) * 2.0 * k
			var h := (13.0 + 3.0 * sin(t * (8.0 + j * 1.3) + j)) * k * (1.0 if j == 1 else 0.75)
			var w := 5.0 * k
			var foot := base + Vector2(off * 4.0 * k, -1)
			draw_colored_polygon(PackedVector2Array([foot + Vector2(-w, 0), foot + Vector2(sway * 0.5 - w * 0.4, -h * 0.55),
				foot + Vector2(sway, -h), foot + Vector2(sway * 0.5 + w * 0.4, -h * 0.55), foot + Vector2(w, 0)]), col)
	# A spark now and then.
	var sp := fmod(t * 0.9, 1.0)
	draw_circle(base + Vector2(sin(t * 3.0) * 4.0, -12.0 - sp * 14.0), 1.2, Color(1.0, 0.8, 0.4, 1.0 - sp))


func _draw_hud(font: Font, map: MapData) -> void:
	SystemStyle.draw_frame(self, Rect2(6, 4, size.x - 12, HUD_HEIGHT))  # the System's readout (D-135)
	var hero := Game.hero
	var top := "%s    %s    Total Lv %d    HP %d/%d    Gold %d" % [
		hero.display_name, map.display_name, hero.total_level(), ceili(hero.hp), ceili(hero.max_hp()), Game.world.gold]
	if _explorer.in_stage():
		top += "    Time %s" % _time_text(Game.world.stage_time)
	draw_string(font, Vector2(18, 28), top, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, SystemStyle.TEXT)
	var keys := "Move: WASD / Arrows   Space: Interact   P: Potion (%d)   Tab: Status   C: Sneak %s" % [Game.hero.inventory.count(&"potion"), "On" if Game.sneaking else "Off"]
	if _explorer.in_stage():
		keys += "   R: Retreat   M: Map"
	draw_string(font, Vector2(18, 50), keys, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, SystemStyle.DIM_TEXT)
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
	SystemStyle.draw_frame(self, Rect2(6, size.y - log_h - 4, size.x - 12, log_h))
	for i in lines.size():
		draw_string(font, Vector2(18, size.y - log_h + 22 + i * 24), lines[i]["text"],
			HORIZONTAL_ALIGNMENT_LEFT, -1, LOG_FONT_SIZE, Color(SystemStyle.TEXT, float(lines[i]["alpha"])))



## The auto-map (D-114): explored tiles of the stage map, top right, with the hero, unopened
## chests and any guardian seen.
func _draw_minimap(map: MapData) -> void:
	var t := MINIMAP_TILE
	var area := Rect2(size.x - map.width * t - 22, HUD_HEIGHT + 48, map.width * t, map.height * t)
	SystemStyle.draw_window(self, get_theme_default_font(), Rect2(area.position - Vector2(8, 36),
		area.size + Vector2(16, 44)), "Map")
	# Redrawn only when something on it can change: a step reveals tiles, a flag opens a chest
	# or fells a guardian. Every tile every frame made big maps lag.
	var key := "%s|%s|%d" % [map.id, Game.world.pos, Game.world.flags.size()]
	if key != _minimap_key:
		_minimap_key = key
		var img := Image.create_empty(map.width, map.height, false, Image.FORMAT_RGBA8)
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
				img.set_pixel(x, y, c)
		img.resize(map.width * t, map.height * t, Image.INTERPOLATE_NEAREST)  # crisp tiles
		_minimap_tex = ImageTexture.create_from_image(img)
	draw_texture(_minimap_tex, area.position)
	var hero_at := area.position + (Vector2(Game.world.pos) + Vector2(0.5, 0.5)) * t
	draw_circle(hero_at, t * 0.9 + 1.5 * sin(_clock * 5.0), Color.WHITE)


## A training construct's menu (D-156): train, or calibrate it with gold.
func _draw_construct_menu(font: Font) -> void:
	var up := ConstructUpgradeDef.load_by_id(StringName(_construct_id))
	var panel := Rect2((size.x - 520) / 2.0, 150, 520, 300)
	SystemStyle.draw_window(self, font, panel, up.display_name if up else "Construct")
	var x := panel.position.x + 40
	var y := panel.position.y + 80
	var level := _explorer.calibration(_construct_id)
	var cost := _explorer.calibration_cost(_construct_id)
	var calib := "Calibrate   (fully calibrated)"
	var can := false
	if up and cost >= 0:
		calib = "Calibrate   %d gold" % cost
		can = Game.world.gold >= cost
	var rows: Array[String] = ["Train", calib]
	for i in rows.size():
		var row_y := y + i * 48
		if i == _construct_cursor:
			draw_rect(Rect2(x - 16, row_y - 26, panel.size.x - 48, 38), Color(SystemStyle.EDGE, 0.08))
			draw_rect(Rect2(x - 16, row_y - 26, panel.size.x - 48, 38), Color(SystemStyle.EDGE, 0.3), false, 1.0)
		var alpha := 1.0 if i == 0 or can else 0.45
		draw_string(font, Vector2(x, row_y), rows[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(SystemStyle.TEXT, alpha))
	if up:
		var skill := Game.hero.get_skill(up.skill_id)
		var info: Array[String] = [
			"Calibration %d / %d   Gold %d" % [level, up.costs.size(), Game.world.gold],
			"%s XP x%s now. Each calibration: x%s." % [skill.def.display_name if skill else String(up.skill_id),
				_fmt_mult(Game.hero.xp_multiplier(up.skill_id)), _fmt_mult(up.factor)],
		]
		for i in info.size():
			draw_string(font, Vector2(x, y + 116 + i * 26), info[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, SystemStyle.DIM_TEXT)
	draw_string(font, Vector2(panel.position.x, panel.end.y - 22), "W/S: Choose    Space: Select    Esc: Back",
		HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, 16, SystemStyle.DIM_TEXT)


## "1.25", "2" (no trailing zeros).
static func _fmt_mult(v: float) -> String:
	var s := "%.2f" % v
	return s.rstrip("0").rstrip(".")


## The stage board and the stage result (D-114), over the map.
func _draw_overlay(font: Font) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.55))
	if _overlay == "construct":
		_draw_construct_menu(font)
		return
	var panel := Rect2((size.x - 720) / 2.0, 90, 720, 460)
	var entries: Array[Resource] = []
	if _overlay != "clear":
		entries = _board_entries()
	var worlds := _board_worlds(entries)
	if worlds > 1:  # D-211: room for a heading per world
		panel = Rect2((size.x - 720) / 2.0, 30, 720, 72 + entries.size() * BOARD_ROW + worlds * BOARD_HEADING + 50)
	# The console's own window (D-133): the System lists the stages.
	SystemStyle.draw_window(self, font, panel,
		{"clear": "Stage Clear", "trials": "Technique Trials"}.get(_overlay, "Stages"))
	var x := panel.position.x + 32
	var y := panel.position.y + 62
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
		]  # no secret count: secrets stay a surprise (D-199)
		if r["first_clear"]:
			lines.append("First clear!")
		for i in lines.size():
			draw_string(font, Vector2(x + 140, y + 120 + i * 40), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 24)
		# A technique trial on offer (D-191): stays until the panel is closed.
		var trials: PackedStringArray = r.get("trials", PackedStringArray())
		for i in trials.size():
			var ty := y + 130 + lines.size() * 40 + i * 52
			draw_string(font, Vector2(panel.position.x, ty), "NEW TECHNIQUE: %s" % trials[i].to_upper(),
				HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, 24, Color(0.5, 0.85, 1.0))
			draw_string(font, Vector2(panel.position.x, ty + 24), "Its trial waits at the Threshold's proving ring.",
				HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, 16, SystemStyle.TEXT)
		draw_string(font, Vector2(panel.position.x, panel.end.y - 24), "Space: Back to the Hub",
			HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, 16, SystemStyle.DIM_TEXT)
		return
	var row_y := y + 10 - BOARD_ROW
	var last_world := 0
	for i in entries.size():
		row_y += BOARD_ROW
		if entries[i] is StageDef and worlds > 1 and (entries[i] as StageDef).world != last_world:
			last_world = (entries[i] as StageDef).world
			draw_string(font, Vector2(x, row_y - 4), "WORLD %d" % last_world, HORIZONTAL_ALIGNMENT_LEFT, -1, 14,
				SystemStyle.DIM_TEXT)
			draw_line(Vector2(x + 80, row_y - 9), Vector2(panel.end.x - 32, row_y - 9), Color(SystemStyle.EDGE, 0.25), 1.0)
			row_y += BOARD_HEADING
		if entries[i] is TrialDef:
			_draw_board_trial(font, entries[i] as TrialDef, x, row_y, panel, i == _board_cursor)
			continue
		var st := entries[i] as StageDef
		var open := _explorer.is_stage_open(st)
		var alpha := 1.0 if open else 0.4
		if i == _board_cursor:
			draw_rect(Rect2(x - 12, row_y - 24, panel.size.x - 40, 78), Color(SystemStyle.EDGE, 0.08))
			draw_rect(Rect2(x - 12, row_y - 24, panel.size.x - 40, 78), Color(SystemStyle.EDGE, 0.3), false, 1.0)
			draw_colored_polygon(PackedVector2Array([Vector2(x - 6, row_y - 12), Vector2(x + 4, row_y - 6),
				Vector2(x - 6, row_y)]), Color(1.0, 0.86, 0.35))
		var status := "Locked"
		if st.maps.is_empty():
			status = "Sealed"  # D-211: shown, not enterable
			alpha = 0.55
		elif open:  # no secret count (D-199)
			if Game.world.is_stage_cleared(st.id):
				status = "Cleared   Best %s" % _time_text(Game.world.stage_best_times.get(String(st.id), 0.0))
			else:
				status = "New"
		draw_string(font, Vector2(x + 14, row_y), st.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 22,
			Color(SystemStyle.TEXT, alpha))
		draw_string(font, Vector2(x + 14, row_y), status, HORIZONTAL_ALIGNMENT_RIGHT, panel.size.x - 80, 16,
			Color(1.0, 0.86, 0.35, alpha))
		var desc := _wrap(font, st.description, panel.size.x - 80, 15)
		for j in mini(desc.size(), 2):
			draw_string(font, Vector2(x + 14, row_y + 24 + j * 19), desc[j], HORIZONTAL_ALIGNMENT_LEFT, -1, 15,
				Color(SystemStyle.TEXT, 0.7 * alpha))
	draw_string(font, Vector2(panel.position.x, panel.end.y - 24), "W/S: Choose    Space / Enter: Go    Esc: Back",
		HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, 16, SystemStyle.DIM_TEXT)


## How many worlds the stage list shows (D-211): one heading each when more than one.
func _board_worlds(entries: Array) -> int:
	var seen := {}
	for e: Resource in entries:
		if e is StageDef:
			seen[(e as StageDef).world] = true
	return maxi(seen.size(), 1)


## A technique trial on the proving ring's list (D-191, D-192): dimmed once won.
func _draw_board_trial(font: Font, trial: TrialDef, x: float, row_y: float, panel: Rect2, selected: bool) -> void:
	var learned := Game.hero.has_mechanic(trial.id)
	var accent := Color(TRIAL_COLOR, 0.45 if learned else 1.0)
	if selected:
		draw_rect(Rect2(x - 12, row_y - 24, panel.size.x - 40, 78), Color(accent, 0.1))
		draw_rect(Rect2(x - 12, row_y - 24, panel.size.x - 40, 78), Color(accent, 0.4), false, 1.0)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 6, row_y - 12), Vector2(x + 4, row_y - 6),
			Vector2(x - 6, row_y)]), accent)
	draw_string(font, Vector2(x + 14, row_y), trial.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, accent)
	draw_string(font, Vector2(x + 14, row_y), "Learned" if learned else "New", HORIZONTAL_ALIGNMENT_RIGHT,
		panel.size.x - 80, 16, accent)
	var desc := "Technique learned: %s." % String(trial.id).capitalize() if learned \
		else "A guided fight. Win it to keep the technique; losing costs nothing."
	draw_string(font, Vector2(x + 14, row_y + 24), desc, HORIZONTAL_ALIGNMENT_LEFT, -1, 15,
		Color(SystemStyle.TEXT, 0.4 if learned else 0.7))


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
