class_name TrainingResult
extends Control
## The result panel at the end of a training minigame: the run summary on top, the
## animated XP bar of the trained skill, then the controls once the bar is done.
## The minigame forwards Space: skip() while animating, otherwise restart.

const PANEL := Rect2(240, 150, 800, 380)

var _title := ""
var _lines := ""
var _view: XpGainView


func _ready() -> void:
	position = PANEL.position
	size = PANEL.size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view = XpGainView.new()
	_view.position = Vector2(60, 190)
	_view.size = Vector2(PANEL.size.x - 120, XpGainView.ROW_HEIGHT)
	_view.milestone_lines = 2  # a lone bar, with room below it
	add_child(_view)
	hide()


## Shows the panel and starts the bar animation.
func show_result(title: String, lines: String, gain: XpGain) -> void:
	_title = title
	_lines = lines
	var scene := get_tree().current_scene
	Game.log_event("training", {"minigame": scene.scene_file_path.get_file().get_basename() if scene else "",
		"summary": lines.replace("\n", " | "), "skill": gain.label, "from": gain.from_level, "to": gain.to_level})
	var gains: Array[XpGain] = [gain]
	_view.play(gains)
	show()


func is_animating() -> bool:
	return visible and not _view.is_done()


func skip() -> void:
	_view.skip()


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	SystemStyle.draw_window(self, font, Rect2(Vector2.ZERO, size), "Training Complete")
	draw_string(font, Vector2(0, 68), _title, HORIZONTAL_ALIGNMENT_CENTER, size.x, 34, SystemStyle.TEXT)
	draw_multiline_string(font, Vector2(20, 112), _lines, HORIZONTAL_ALIGNMENT_CENTER, size.x - 40, 22,
		-1, Color(SystemStyle.TEXT, 0.85))
	var hint := "Space: Skip" if not _view.is_done() else "Space: Train Again    Esc: Back"
	draw_string(font, Vector2(0, size.y - 28), hint, HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, SystemStyle.DIM_TEXT)
