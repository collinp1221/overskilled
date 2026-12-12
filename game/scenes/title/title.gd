extends Control
## Title screen: pick a save slot to continue, or start a new game in it (D-033).
## Rough placeholder UI (D-021).
## Debug: --newgame (or any --autowalk=) skips the title with a new game in slot 1.

var _status: Label


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if arg == "--newgame" or arg.begins_with("--autowalk="):
			_start_new(1)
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
		fresh.pressed.connect(_start_new.bind(slot))
		if first_button == null:
			first_button = fresh if cont.disabled else cont
	_status = Label.new()
	_status.position = Vector2(80, 560)
	add_child(_status)
	var hint := Label.new()
	hint.text = "A new game only overwrites the slot when you save. Save on the world map (Tab → Save)."
	hint.position = Vector2(80, 620)
	hint.modulate = Color(1, 1, 1, 0.6)
	add_child(hint)
	first_button.grab_focus()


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


func _start_new(slot: int) -> void:
	Game.new_game(slot)
	get_tree().change_scene_to_file.call_deferred(Game.EXPLORATION_SCENE)
