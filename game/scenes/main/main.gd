extends Control
## Status screen (Tab from exploration): every stat and skill, and where each number comes
## from: pick one on the left (arrows or mouse) and the panel breaks it down by source.
## Plus Save (world map only, D-033) and Quit to title. Rough (D-021).

const STRIKE_CALLS := "res://scenes/minigames/strike_calls/strike_calls.tscn"
const LIST_POS := Vector2(48, 112)
const ROW_SIZE := Vector2(370, 30)
const LIST_HEIGHT := 480.0
const PANEL := Rect2(450, 112, 782, 430)
const PAD := 24.0
const LINE := 26.0
## Stats in this order first, the rest after.
const STAT_ORDER: Array[StringName] = [&"hp", &"atk", &"def", &"matk", &"mdef", &"spd", &"stamina_max", &"stamina_start", &"stamina_regen", &"dodge_window", &"guard_max", &"guard_start", &"guard_regen", &"block_reduction", &"perfect_block_bonus", &"perfect_block_window", &"strike_window", &"perfect_strike_window", &"great_strike_bonus", &"perfect_strike_bonus", &"slash_resist", &"pierce_resist", &"blunt_resist", &"fire_resist", &"poison_resist", &"beast_slayer", &"plant_slayer", &"ooze_slayer", &"construct_slayer", &"item_heal_bonus", &"flee_bonus", &"focus_max", &"focus_start", &"focus_regen", &"notice_radius", &"sight_radius", &"encounter_rate", &"stealth", &"parry_focus", &"victory_heal"]
const COLOR_BASE := Color(0.6, 0.6, 0.65)
const COLOR_LEVEL := Color(1.0, 0.78, 0.3)
const COLOR_SKILL := Color(0.35, 0.75, 1.0)
const COLOR_OTHER := Color(0.8, 0.55, 1.0)
const DIM := Color(1, 1, 1, 0.45)

@onready var _label: Label = $Label
var _save_button: Button
var _status: Label
## What the panel explains: {kind: "stat" | "skill", id: StringName}.
var _selected: Dictionary = {}
var _first_row: Button


func _ready() -> void:
	theme = SystemStyle.make_theme()  # System buttons (D-134)
	_label.add_theme_font_size_override("font_size", 18)
	_label.position = Vector2(48, 44)
	_label.size = Vector2(1180, 70)
	_label.text = _header()
	_build_rows()
	var back := _add_button("Back to the World  (Tab / Esc)", Vector2(48, 620))
	back.pressed.connect(_go_back)
	_save_button = _add_button("Save (Slot %d)" % Game.current_slot, Vector2(420, 620))
	_save_button.pressed.connect(_save)
	var quit := _add_button("Quit to Title", Vector2(792, 620))
	quit.pressed.connect(func() -> void: get_tree().change_scene_to_file(Game.TITLE_SCENE))
	var train := _add_button("Debug: Train Swordplay", Vector2(792, 560))
	train.pressed.connect(func() -> void: get_tree().change_scene_to_file(STRIKE_CALLS))
	_status = Label.new()
	_status.position = Vector2(420, 580)
	add_child(_status)
	if not Game.can_save():
		_save_button.disabled = true
		_status.text = "No save slot (scene run directly)." if Game.current_slot == 0 \
			else "You can only save on the world map."
	_first_row.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.keycode in [KEY_TAB, KEY_ESCAPE]:
		_go_back()


func _go_back() -> void:
	get_tree().change_scene_to_file(Game.EXPLORATION_SCENE)


func _save() -> void:
	var err := Game.save_game()
	_status.text = "Saved to slot %d." % Game.current_slot if err == OK else "Save failed: %s" % error_string(err)


func _add_button(text: String, pos: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.custom_minimum_size = Vector2(340, 48)
	add_child(b)
	return b


func _header() -> String:
	var hero: Hero = Game.hero
	var traits: PackedStringArray = []
	for t: StringName in hero.traits.ids():
		traits.append(String(t).capitalize())
	var abilities: PackedStringArray = []
	for a: StringName in hero.abilities.ids():
		var def := AbilityDef.load_by_id(a)
		abilities.append(def.display_name if def else String(a).capitalize())
	return "%s    Total Level %d    HP %d / %d    Gold %d\nTraits: %s    Abilities: %s" % [
		hero.display_name, hero.total_level(), ceili(hero.hp), ceili(hero.max_hp()),
		Game.world.gold, ", ".join(traits) if not traits.is_empty() else "None",
		", ".join(abilities) if not abilities.is_empty() else "None"]


# --- the list on the left -----------------------------------------------------

func _build_rows() -> void:
	var hero: Hero = Game.hero
	# More rows than fit: a scroll area that follows the selected row, above the buttons.
	var scroll := ScrollContainer.new()
	scroll.position = LIST_POS
	scroll.size = Vector2(ROW_SIZE.x + 14, LIST_HEIGHT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 1)
	scroll.add_child(list)
	var techniques: PackedStringArray = ["Attack"]
	for m: StringName in hero.mechanics():
		techniques.append(String(m).capitalize())
	_add_row(list, "Techniques", ", ".join(techniques), {"kind": "techniques", "id": &""})
	for id: StringName in _stat_ids():
		var stat := hero.stats.get_stat(id)
		var shown := StatFormat.value(id, stat.get_value()) + ("  (max)" if stat.get_uncapped_value() > stat.ceiling else "")
		_add_row(list, StatFormat.stat_name(id), shown, {"kind": "stat", "id": id})
	_add_row(list, "Training XP", StatFormat.factor(hero.stats.get_value(Hero.TRAINING_XP)),
		{"kind": "stat", "id": Hero.TRAINING_XP})
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 10)
	list.add_child(gap)
	for id: StringName in hero.skill_ids():
		var s := hero.get_skill(id)
		if s.discovered:
			_add_row(list, s.def.display_name, _skill_value(s), {"kind": "skill", "id": id})


## "Lv 132  Adept  (Next: Expert at 200)" (D-078).
static func _skill_value(s: Skill) -> String:
	var ranks := SkillRanks.get_default()
	var text := "Lv %d" % s.level
	var rank_name := ranks.rank_name(s.rank())
	if not rank_name.is_empty():
		text += "  %s" % rank_name
	var next := ranks.next_level(s.level)
	if next > 0:
		text += "  (Next: %s at %d)" % [ranks.rank_name(s.rank() + 1), next]
	return text


## Stats that mean nothing until an ability costs Focus (D-150).
const FOCUS_STATS: Array[StringName] = [&"focus_max", &"focus_start", &"focus_regen", &"parry_focus"]


func _stat_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	var all: Array[StringName] = Game.hero.stats.ids()
	if not Game.hero.uses_focus():
		all = all.filter(func(id: StringName) -> bool: return not id in FOCUS_STATS)
	for id: StringName in STAT_ORDER:
		if id in all:
			out.append(id)
	for id: StringName in all:
		if not id in out and not String(id).begins_with(String(Hero.TRAINING_XP)) and not String(id).begins_with("skill_power:"):
			out.append(id)
	return out


func _add_row(list: VBoxContainer, title: String, value: String, selection: Dictionary) -> void:
	var b := Button.new()
	b.flat = true
	b.text = "  " + title
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = ROW_SIZE
	var v := Label.new()
	v.text = value
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_right = -12
	b.add_child(v)
	b.focus_entered.connect(_select.bind(selection))
	b.mouse_entered.connect(b.grab_focus)
	list.add_child(b)
	if _first_row == null:
		_first_row = b


func _select(selection: Dictionary) -> void:
	_selected = selection
	queue_redraw()


# --- the breakdown panel ------------------------------------------------------

func _draw() -> void:
	var font := get_theme_default_font()
	# The status screen is the System's own window (D-129).
	draw_rect(Rect2(Vector2.ZERO, size), SystemStyle.VOID)
	SystemStyle.draw_window(self, font, Rect2(20, 14, size.x - 40, size.y - 28), "Status")
	draw_rect(PANEL, Color(0.06, 0.09, 0.14, 0.8))
	draw_rect(PANEL, Color(SystemStyle.EDGE, 0.25), false, 1.0)
	SystemStyle.draw_corners(self, PANEL, Color(SystemStyle.EDGE, 0.7), 8.0, 1.5)
	if _selected.is_empty():
		return
	if _selected["kind"] == "techniques":
		_draw_techniques(font)
	elif _selected["kind"] == "stat":
		_draw_stat(font, _selected["id"])
	else:
		_draw_skill(font, _selected["id"])


## How each combat technique is used (D-191), for the status screen.
const TECHNIQUE_HELP := {
	&"attack": ["Attack", "Space as the ring closes on the enemy: a well-timed strike hits harder."],
	&"dodge": ["Dodge", "Space as the ring closes on you: the attack misses. 1 Stamina."],
	&"focus": ["Focus", "Builds every turn. Abilities spend it: Power Strike cracks shells, Cleave hits every enemy."],
	&"block": ["Block", "Hold Shift as the ring closes: half the hit, most of it if well timed. 1 Guard."],
}


## The techniques the hero has (D-191): Attack, then each opened by a technique trial.
func _draw_techniques(font: Font) -> void:
	var ids: Array[StringName] = [&"attack"]
	ids.append_array(Game.hero.mechanics())
	var y := _title(font, "Techniques", "%d" % ids.size(), Color.WHITE)
	for id: StringName in ids:
		var help: Array = TECHNIQUE_HELP.get(id, [String(id).capitalize(), ""])
		draw_string(font, Vector2(PANEL.position.x + PAD, y), String(help[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20,
			Color(0.5, 0.85, 1.0))
		draw_string(font, Vector2(PANEL.position.x + PAD, y + 24), String(help[1]), HORIZONTAL_ALIGNMENT_LEFT,
			PANEL.size.x - PAD * 2, 16, Color.WHITE)
		y += 62
	draw_string(font, Vector2(PANEL.position.x + PAD, PANEL.end.y - 14),
		"New techniques come from technique trials at the Threshold's proving ring, after a stage clear.",
		HORIZONTAL_ALIGNMENT_LEFT, PANEL.size.x - PAD * 2, 14, DIM)


func _draw_stat(font: Font, id: StringName) -> void:
	var hero: Hero = Game.hero
	var b := StatBreakdown.of(hero.stats.get_stat(id))
	var is_factor := String(id).begins_with(String(Hero.TRAINING_XP))
	var fmt := func(v: float) -> String: return StatFormat.factor(v) if is_factor else StatFormat.value(id, v)
	var y := _title(font, StatFormat.stat_name(id), fmt.call(b.value), COLOR_LEVEL if b.is_capped() else Color.WHITE)
	# A stacked bar: how much of base + flat bonuses each source gives.
	var parts: Array[Dictionary] = [{"value": b.base, "color": COLOR_BASE}]
	for e: Dictionary in b.flat:
		parts.append({"value": e["value"], "color": _source_color(e["source"])})
	y = _stack_bar(y, parts) if not b.flat.is_empty() else y + 8
	_row(font, y, "Base", fmt.call(b.base), COLOR_BASE)
	y += LINE
	for e: Dictionary in b.flat:
		_row(font, y, hero.describe_source(e["source"]), StatFormat.delta(id, e["value"]), _source_color(e["source"]))
		y += LINE
	if not b.percent_add.is_empty():
		y = _rule(y)
		for e: Dictionary in b.percent_add:
			_row(font, y, hero.describe_source(e["source"]), "%s%%" % _signed(float(e["value"]) * 100.0),
				_source_color(e["source"]))
			y += LINE
	if not b.percent_mult.is_empty():
		y = _rule(y)
		for e: Dictionary in b.percent_mult:
			_row(font, y, hero.describe_source(e["source"]), StatFormat.factor(1.0 + float(e["value"])),
				_source_color(e["source"]))
			y += LINE
	if b.ceiling < INF:
		y = _rule(y)
		var note := "Ceiling" + ("  (reached: %s before it)" % fmt.call(b.uncapped) if b.is_capped() else "")
		_row(font, y, note, fmt.call(b.ceiling), COLOR_LEVEL if b.is_capped() else DIM)
		y += LINE
	y = _rule(y)
	_row(font, y, "Total", fmt.call(b.value), Color.WHITE, 20)
	draw_string(font, Vector2(PANEL.position.x + PAD, PANEL.end.y - 14),
		"Total = (base + bonuses) x (1 + % bonuses) x multipliers, up to any ceiling.",
		HORIZONTAL_ALIGNMENT_LEFT, PANEL.size.x - PAD * 2, 14, DIM)


func _draw_skill(font: Font, id: StringName) -> void:
	var hero: Hero = Game.hero
	var s := hero.get_skill(id)
	var y := _title(font, s.def.display_name, "Lv %d" % s.level, Color.WHITE)
	# Progress to the next level.
	var need := s.def.xp_to_next(s.level)
	var bar := Rect2(PANEL.position.x + PAD, y - 6, PANEL.size.x - PAD * 2, 14)
	draw_rect(bar, Color(0.06, 0.09, 0.14))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(s.xp / need, 0.0, 1.0), bar.size.y)), COLOR_SKILL)
	draw_rect(bar, Color(SystemStyle.EDGE, 0.35), false, 1.0)
	draw_string(font, Vector2(bar.position.x, y + 26), "%s / %s XP to Lv %d" % [StatFormat.num(s.xp),
		StatFormat.num(need), s.level + 1], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, DIM)
	y += 64
	_row(font, y, "Grants", "", Color.WHITE)
	y += LINE
	for effect: SkillEffect in s.def.effects:
		var grant := effect as StatGrant
		var active := effect.is_active(s.level)
		var text := ""
		var value := ""
		if grant:
			text = StatFormat.stat_name(grant.stat)
			var per := "  (%s per level)" % StatFormat.delta(grant.stat, grant.per_level) if grant.per_level != 0.0 else ""
			value = (StatFormat.delta(grant.stat, grant.get_value(s.level)) if active else "From Lv %d" % effect.min_level) + per
			if grant.type != StatModifier.Type.FLAT:
				value = "%s%%" % _signed(grant.get_value(s.level) * 100.0)
		elif XpGain.is_locked_ability(effect, hero):
			continue  # a Focus ability stays out of sight until Focus opens (D-178)
		else:
			text = _unlock_name(effect)
			value = "Unlocked" if active else "At Lv %d" % effect.min_level
		_row(font, y, "   " + text, value, COLOR_SKILL if active else DIM)
		y += LINE
	y += 8
	_row(font, y, "XP Multiplier", StatFormat.factor(hero.xp_multiplier(id)), Color.WHITE)
	y += LINE
	var any := false
	if not is_equal_approx(s.def.xp_multiplier, 1.0):
		_row(font, y, "   This Skill's Own Rate", StatFormat.factor(s.def.xp_multiplier), COLOR_OTHER)
		y += LINE
		any = true
	var stats: Array[StringName] = [Hero.skill_xp_stat(id), Hero.TRAINING_XP]  # guardians: every skill (D-185)
	for stat_id: StringName in stats:
		for e: Dictionary in StatBreakdown.of(hero.stats.get_stat(stat_id)).percent_mult:
			var scope := "All Skills" if stat_id == Hero.TRAINING_XP else "This Skill"
			_row(font, y, "   %s  ·  %s" % [hero.describe_source(e["source"]), scope],
				StatFormat.factor(1.0 + float(e["value"])), _source_color(e["source"]))
			y += LINE
			any = true
	if not any:
		_row(font, y, "   No bonuses yet: guardians and shrines raise it.", "", DIM)
		y += LINE


static func _unlock_name(effect: SkillEffect) -> String:
	var ability := effect as AbilityUnlock
	if ability:
		var def := AbilityDef.load_by_id(ability.ability_id)
		return "Ability: %s" % (def.display_name if def else String(ability.ability_id))
	var t := effect as TraitUnlock
	if t:
		return "Trait: %s" % String(t.trait_id).capitalize()
	return "Power"


# --- drawing helpers ----------------------------------------------------------

## Title line; returns the y below it.
func _title(font: Font, text: String, value: String, value_color: Color) -> float:
	var y := PANEL.position.y + 42
	draw_string(font, Vector2(PANEL.position.x + PAD, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 28)
	draw_string(font, Vector2(PANEL.position.x + PAD, y), value, HORIZONTAL_ALIGNMENT_RIGHT,
		PANEL.size.x - PAD * 2, 28, value_color)
	return y + 34


## One label/value line, with a colored dot for its source.
func _row(font: Font, y: float, text: String, value: String, color: Color, font_size: int = 17) -> void:
	var x := PANEL.position.x + PAD
	if color != Color.WHITE and color != DIM:
		draw_circle(Vector2(x + 5, y - 6), 5, color)
	var text_color := DIM if color == DIM else Color.WHITE
	draw_string(font, Vector2(x + 18, y), text, HORIZONTAL_ALIGNMENT_LEFT, PANEL.size.x - PAD * 2 - 220, font_size, text_color)
	draw_string(font, Vector2(x, y), value, HORIZONTAL_ALIGNMENT_RIGHT, PANEL.size.x - PAD * 2, font_size, text_color)


func _rule(y: float) -> float:
	draw_line(Vector2(PANEL.position.x + PAD, y - 14), Vector2(PANEL.end.x - PAD, y - 14), Color(1, 1, 1, 0.15))
	return y + 6


## Draws the stacked bar of positive parts; returns the y below it.
func _stack_bar(y: float, parts: Array[Dictionary]) -> float:
	var total := 0.0
	for p: Dictionary in parts:
		total += maxf(float(p["value"]), 0.0)
	if total <= 0.0:
		return y + 8
	var x := PANEL.position.x + PAD
	var width := PANEL.size.x - PAD * 2
	for p: Dictionary in parts:
		var w := width * maxf(float(p["value"]), 0.0) / total
		draw_rect(Rect2(x, y - 8, w, 14), p["color"])
		x += w
	return y + 34


static func _source_color(source: StringName) -> Color:
	var s := String(source)
	if s.begins_with("skill:"):
		return COLOR_SKILL
	return COLOR_OTHER


static func _signed(v: float) -> String:
	return ("+" if v >= 0.0 else "") + StatFormat.num(v)
