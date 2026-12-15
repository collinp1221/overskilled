extends Control
## Title screen: pick a save slot to continue, or start a new game in it (D-033).
## The System's look (D-134): the void, the logo, each slot a System window, the Threshold
## adrift in the distance. Placeholder art (D-021).
## New Game asks for the hero's name first (D-122).
## Debug: --newgame (or any --autowalk=) skips the title with a new game in slot 1;
## --name=<name> names that hero, --intro plays the opening first, --nameprompt opens the name
## prompt for slot 1.

var _status: Label
var _name_panel: Control
var _name_edit: LineEdit
var _name_slot := 0
var _clock := 0.0

const SLOT_POS := Vector2(80, 190)
const SLOT_SIZE := Vector2(580, 124)
const SLOT_GAP := 136.0


func _ready() -> void:
	var snap := _arg_value("--snapshot=", "")
	if not snap.is_empty():  # debug: load a bug snapshot (D-197), with no save slot
		var scene := Game.load_snapshot(snap)
		if not scene.is_empty():
			get_tree().change_scene_to_file.call_deferred(scene)
			return
		push_error("No bug snapshot '%s'." % snap)
	var slot_arg := _arg_value("--continue=", "")
	if not slot_arg.is_empty():  # debug: load a slot straight away (before --autowalk's new game)
		if Game.load_game(int(slot_arg)):
			get_tree().change_scene_to_file.call_deferred(Game.EXPLORATION_SCENE)
			return
		push_error("Couldn't load slot %s." % slot_arg)
	for arg: String in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if arg == "--newgame" or arg.begins_with("--autowalk="):
			_start_new(1, _arg_value("--name=", Hero.DEFAULT_NAME), "--intro" in OS.get_cmdline_user_args()
				+ OS.get_cmdline_args())
			return
	theme = SystemStyle.make_theme()
	var first_button: Button = null
	for slot in range(1, SaveStore.SLOT_COUNT + 1):
		var y := SLOT_POS.y + (slot - 1) * SLOT_GAP
		var cont := _button("Continue", Vector2(SLOT_POS.x + 18, y + 70))
		cont.disabled = Game.saves.read(slot).is_empty()
		cont.pressed.connect(_continue.bind(slot))
		var fresh := _button("New Game", Vector2(SLOT_POS.x + 236, y + 70))
		fresh.pressed.connect(_ask_name.bind(slot))
		if first_button == null:
			first_button = fresh if cont.disabled else cont
	_status = Label.new()
	_status.position = Vector2(80, 606)
	add_child(_status)
	first_button.grab_focus()
	_build_name_panel()
	if "--nameprompt" in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		_ask_name(1)


static func _arg_value(prefix: String, fallback: String) -> String:
	for arg: String in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if arg.begins_with(prefix):
			return arg.trim_prefix(prefix)
	return fallback


## The name prompt (D-122): a dim overlay with one field. Enter starts, Esc cancels.
func _build_name_panel() -> void:
	_name_panel = Control.new()
	_name_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_name_panel.visible = false
	add_child(_name_panel)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.75)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_name_panel.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_name_panel.add_child(center)
	var box := PanelContainer.new()  # styled by the System theme
	box.custom_minimum_size = Vector2(500, 0)
	center.add_child(box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	box.add_child(col)
	var ask := Label.new()
	ask.text = "What is your name?"
	ask.add_theme_font_size_override("font_size", 26)
	col.add_child(ask)
	_name_edit = LineEdit.new()
	_name_edit.max_length = Hero.MAX_NAME_LENGTH
	_name_edit.placeholder_text = "Your name"
	_name_edit.add_theme_font_size_override("font_size", 22)
	_name_edit.text_submitted.connect(func(_t: String) -> void: _confirm_name())
	col.add_child(_name_edit)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)
	var begin := Button.new()
	begin.text = "Begin  (Enter)"
	begin.custom_minimum_size = Vector2(200, 40)
	begin.pressed.connect(_confirm_name)
	row.add_child(begin)
	var cancel := Button.new()
	cancel.text = "Cancel  (Esc)"
	cancel.custom_minimum_size = Vector2(200, 40)
	cancel.pressed.connect(_close_name_panel)
	row.add_child(cancel)


func _ask_name(slot: int) -> void:
	_name_slot = slot
	_name_edit.text = ""
	_name_panel.visible = true
	_name_edit.grab_focus()


func _confirm_name() -> void:
	if _name_edit.text.strip_edges().is_empty():
		_name_edit.placeholder_text = "Please enter a name"
		return
	_start_new(_name_slot, _name_edit.text, true)


func _close_name_panel() -> void:
	_name_panel.visible = false


func _input(event: InputEvent) -> void:
	# _input, not _unhandled_input: the name field would take Esc first.
	var key := event as InputEventKey
	if key and key.pressed and key.keycode == KEY_ESCAPE and _name_panel and _name_panel.visible:
		_close_name_panel()
		get_viewport().set_input_as_handled()


func _button(text: String, pos: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.custom_minimum_size = Vector2(200, 38)
	add_child(b)
	return b


func _continue(slot: int) -> void:
	if Game.load_game(slot):
		get_tree().change_scene_to_file(Game.EXPLORATION_SCENE)
	else:
		_status.text = "Couldn't load slot %d." % slot


## `intro`: play the opening on Earth first (D-127). Debug starts skip it unless --intro.
func _start_new(slot: int, hero_name: String, intro: bool = false) -> void:
	Game.new_game(slot, hero_name)
	get_tree().change_scene_to_file.call_deferred(Game.INTRO_SCENE if intro else Game.EXPLORATION_SCENE)


func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	draw_rect(Rect2(Vector2.ZERO, size), SystemStyle.VOID)
	for i in 240:
		var h := hash(i * 104729)
		var p := Vector2(float(h % 1280) / 1280.0 * size.x, float((h / 1280) % 720) / 720.0 * size.y)
		var a := 0.12 + 0.25 * (0.5 + 0.5 * sin(_clock * 0.6 + float(h % 100)))
		draw_circle(p, 0.9 if h % 4 else 1.6, Color(0.75, 0.7, 1.0, a))
	_draw_distant_threshold(Vector2(size.x * 0.78, size.y * 0.5 + sin(_clock * 0.5) * 6.0))
	# The logo: spaced capitals with a soft glow.
	var logo := SystemStyle.spaced("Overskilled")
	for k in 8:  # a soft glow: the same text nudged around a small circle
		draw_string(font, Vector2(80, 118) + Vector2(2.5, 0).rotated(TAU * k / 8.0), logo, HORIZONTAL_ALIGNMENT_LEFT,
			-1, 50, Color(SystemStyle.EDGE, 0.07))
	draw_string(font, Vector2(80, 118), logo, HORIZONTAL_ALIGNMENT_LEFT, -1, 50, SystemStyle.TEXT)
	draw_line(Vector2(80, 138), Vector2(660, 138), Color(SystemStyle.EDGE, 0.5), 1.0)
	for slot in range(1, SaveStore.SLOT_COUNT + 1):
		var r := Rect2(SLOT_POS + Vector2(0, (slot - 1) * SLOT_GAP), SLOT_SIZE)
		var y := SystemStyle.draw_window(self, font, r, "Slot %d" % slot)
		var empty := Game.saves.read(slot).is_empty()
		draw_string(font, Vector2(r.position.x + 18, y + 18), Game.saves.describe(slot), HORIZONTAL_ALIGNMENT_LEFT,
			r.size.x - 36, 18, SystemStyle.DIM_TEXT if empty else SystemStyle.TEXT)
	draw_string(font, Vector2(80, size.y - 36), "A new game only overwrites the slot when you save (Tab → Save).",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 15, SystemStyle.DIM_TEXT)


## The Threshold, small and far off: a floating island, a stone top with rock tapering beneath,
## a violet rim, its pylons and constructs glinting.
func _draw_distant_threshold(c: Vector2) -> void:
	for k in 10:  # a soft glow: many faint discs, so no ring edges show
		draw_circle(c, 120.0 + k * 16.0, Color(0.62, 0.55, 1.0, 0.005))
	var rx := 170.0
	var ry := 40.0
	# Underside: deepest in the middle, jagged.
	var under := PackedVector2Array([c + Vector2(-rx, 0)])
	for k in 17:
		var x := -rx + (k + 0.5) * 2.0 * rx / 17.0
		var f := 1.0 - pow(x / rx, 2.0)
		var depth := 150.0 * pow(f, 1.4) * (0.75 + float(hash(k * 7) % 50) / 100.0)
		under.append(c + Vector2(x, ry * 0.4 + depth))
	under.append(c + Vector2(rx, 0))
	draw_colored_polygon(under, Color(0.11, 0.1, 0.15))
	# The top surface, seen from a little above.
	var top := PackedVector2Array()
	for k in 24:
		var a := TAU * k / 24.0
		var j := 0.94 + float(hash(k * 13) % 12) / 100.0
		top.append(c + Vector2(cos(a) * rx * j, sin(a) * ry * j))
	draw_colored_polygon(top, Color(0.22, 0.21, 0.29))
	var front := PackedVector2Array()
	for k in 13:
		front.append(top[k])  # the near half of the rim
	draw_polyline(front, Color(0.62, 0.55, 1.0, 0.5), 1.5)
	for k in 4:  # pylons
		var p := c + Vector2(-48 + k * 32, -4 + (6 if k in [1, 2] else 0))
		var glow := 0.5 + 0.5 * sin(_clock * 1.2 + k)
		draw_line(p, p + Vector2(0, -14), Color(0.13, 0.12, 0.17), 3.0)
		draw_circle(p + Vector2(0, -19), 2.5, Color(0.75, 0.55, 1.0, 0.5 + 0.5 * glow))
	for k in 3:  # constructs at the far edge
		var p := c + Vector2(-70 + k * 70, -22)
		draw_rect(Rect2(p - Vector2(3, 12), Vector2(6, 12)), Color(0.45, 0.85, 1.0, 0.55))
