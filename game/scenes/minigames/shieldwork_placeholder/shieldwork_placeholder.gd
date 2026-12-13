extends Control
## Placeholder for the Shieldwork (Parry) minigame (D-108): Space or the button gives
## Shieldwork levels. Rules live in PlaceholderTraining. Esc: back.

const SKILL := &"shieldwork"

var _label: Label
var _log: Label


func _ready() -> void:
	if Game.hero.discover(SKILL):  # entering a minigame reveals its skill (D-107)
		Game.system_prompt(Game.hero.get_skill(SKILL).discovery_line())
	theme = SystemStyle.make_theme()  # System buttons (D-134)
	var box := VBoxContainer.new()
	box.position = Vector2(110, 190)
	box.add_theme_constant_override("separation", 18)
	add_child(box)
	var title := Label.new()
	title.text = "Shieldwork Training (Placeholder)"
	title.add_theme_font_size_override("font_size", 32)
	box.add_child(title)
	var note := Label.new()
	note.text = "The real minigame isn't built yet. Each press gives %d Shieldwork levels." % PlaceholderTraining.LEVELS_PER_PRESS
	note.modulate = Color(1, 1, 1, 0.7)
	box.add_child(note)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 24)
	box.add_child(_label)
	var button := Button.new()
	button.text = "Train (+%d Levels)" % PlaceholderTraining.LEVELS_PER_PRESS
	button.custom_minimum_size = Vector2(260, 48)
	button.pressed.connect(_train)
	box.add_child(button)
	_log = Label.new()
	box.add_child(_log)
	var hint := Label.new()
	hint.text = "Space / Enter: Train    Esc: Back to the World"
	hint.modulate = Color(1, 1, 1, 0.6)
	box.add_child(hint)
	button.grab_focus()
	_refresh()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	SystemStyle.draw_construct_space(self, Rect2(Vector2.ZERO, size), 560.0, Time.get_ticks_msec() / 1000.0)
	SystemStyle.draw_window(self, font, Rect2(70, 140, 760, 400), "Training Construct")


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_SPACE:
		_train()
	elif key.keycode == KEY_ESCAPE:
		get_tree().change_scene_to_file(Game.return_scene)


func _train() -> void:
	var gained := PlaceholderTraining.grant_levels(Game.hero, SKILL)
	_log.text = "+%d levels." % gained
	_refresh()


func _refresh() -> void:
	_label.text = "Shieldwork: Lv %d" % Game.hero.get_skill(SKILL).level
