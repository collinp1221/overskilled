extends Control
## Title screen: pick a save slot to continue, or start a new game in it (D-033).
## Rough placeholder UI (D-021).
## New Game asks for the hero's name first (D-122).
## Debug: --newgame (or any --autowalk=) skips the title with a new game in slot 1;
## --name=<name> names that hero, --intro plays the opening first, --nameprompt opens the name
## prompt for slot 1.

var _status: Label
var _name_panel: Control
var _name_edit: LineEdit
var _name_slot := 0


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if arg == "--newgame" or arg.begins_with("--autowalk="):
			_start_new(1, _arg_value("--name=", Hero.DEFAULT_NAME), "--intro" in OS.get_cmdline_user_args()
				+ OS.get_cmdline_args())
			return
	var title := Label.new()
	title.text = "Overskilled"
	title.position = Vector2(80, 70)
	title.add_theme_font_size_override("font_size", 48)
	add_child(title)
	var first_button: Button = null
	for slot in range(1, SaveStore.SLOT_COUNT + 1):
		var y := 200.0 + (slot - 1) * 110.0
		var info := Label.new()
		info.text = "Slot %d:  %s" % [slot, Game.saves.describe(slot)]
		info.position = Vector2(80, y)
		info.add_theme_font_size_override("font_size", 20)
		add_child(info)
		var cont := _button("Continue", Vector2(80, y + 36))
		cont.disabled = Game.saves.read(slot).is_empty()
		cont.pressed.connect(_continue.bind(slot))
		var fresh := _button("New Game", Vector2(300, y + 36))
		fresh.pressed.connect(_ask_name.bind(slot))
		if first_button == null:
			first_button = fresh if cont.disabled else cont
	_status = Label.new()
	_status.position = Vector2(80, 560)
	add_child(_status)
	var hint := Label.new()
	hint.text = "A new game only overwrites the slot when you save. Save in the Threshold (Tab → Save)."
	hint.position = Vector2(80, 620)
	hint.modulate = Color(1, 1, 1, 0.6)
	add_child(hint)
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
	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(500, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.09, 0.13)
	style.border_color = Color(0.55, 0.85, 1.0, 0.6)
	style.set_border_width_all(1)
	style.set_content_margin_all(24)
	box.add_theme_stylebox_override("panel", style)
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
	b.custom_minimum_size = Vector2(200, 44)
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
