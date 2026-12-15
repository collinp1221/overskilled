class_name Hero
extends RefCounted
## The player character (solo hero, D-013). Pure logic, no nodes.
## Holds stats, skills, and the traits/abilities that skills (and later items) grant.
## Everything granted is tagged with a source, so it can be cleared and re-applied.

## The hero's name from Earth, entered on a new save (D-122).
var display_name: String = DEFAULT_NAME
const DEFAULT_NAME := "Hero"
## Longest name the new-game prompt accepts.
const MAX_NAME_LENGTH := 16

var stats := StatBlock.new()
## Passive combat behaviors, e.g. &"parry". See docs/design/systems/skills.md.
var traits := GrantedSet.new()
## Active combat abilities, e.g. &"cleave".
var abilities := GrantedSet.new()
## Combat mechanics open one by one (D-182, D-183): Dodge with the Swinging Sandbags construct,
## Block with Brace Drill, Focus in arc 2 (D-178). Until Focus opens, skills still grant Focus
## abilities, but fights don't offer them. Saved.
const DODGE := &"dodge"
const BLOCK := &"block"
const FOCUS := &"focus"
var _mechanics: Dictionary[StringName, bool] = {}
## Consumables (D-118: gear was removed).
var inventory := Inventory.new()
## The fixed sword's damage type (D-118), from HeroDef.
var attack_damage_type: StringName = &"slash"

## Current HP. Carries over between fights; inns restore it.
var hp: float = 0.0
## Multiplies XP for every skill. Guardians raise it (D-047; every skill since D-185).
const TRAINING_XP := &"training_xp"

var _skills: Dictionary[StringName, Skill] = {}
## Permanent XP bonuses, source → {stat, factor}. Saved, re-applied on load.
var _xp_bonuses: Dictionary[StringName, Dictionary] = {}
## Progress toward hidden skills' discovery conditions (D-107): skill id → events counted.
var _discovery_progress: Dictionary[StringName, int] = {}


func _init() -> void:
	stats.add_stat(TRAINING_XP, 1.0)


## The stat that multiplies one skill's XP (shrines raise it).
static func skill_xp_stat(skill_id: StringName) -> StringName:
	return StringName("training_xp:%s" % skill_id)


## The stat that multiplies one skill's per-level effects (its rank raises it, D-078).
static func skill_power_stat(skill_id: StringName) -> StringName:
	return StringName("skill_power:%s" % skill_id)


func add_skill(def: SkillDef) -> Skill:
	assert(not _skills.has(def.id), "Duplicate skill: %s" % def.id)
	var skill := Skill.new(def)
	_skills[def.id] = skill
	if not stats.has_stat(skill_xp_stat(def.id)):
		stats.add_stat(skill_xp_stat(def.id), 1.0)
	if not stats.has_stat(skill_power_stat(def.id)):
		stats.add_stat(skill_power_stat(def.id), 1.0)
	# Bind the id, not the skill: binding/capturing the skill would form a reference cycle.
	skill.leveled_up.connect(_on_skill_leveled_up.bind(def.id))
	skill.apply_to(self)
	return skill


func has_skill(id: StringName) -> bool:
	return _skills.has(id)


## Focus means something once an ability costs it (D-150): until then fights and the status
## screen hide it.
func uses_focus() -> bool:
	if not has_mechanic(FOCUS):
		return false
	for id: StringName in abilities.ids():
		var a := AbilityDef.load_by_id(id)
		if a and a.focus_cost > 0:
			return true
	return false


func has_mechanic(id: StringName) -> bool:
	return _mechanics.has(id)


## The combat mechanics open, in the order they opened.
func mechanics() -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(_mechanics.keys())
	return out


## Closes a combat mechanic again (a technique trial lost or fled, D-191).
func close_mechanic(id: StringName) -> void:
	_mechanics.erase(id)


## Opens a combat mechanic. False if it was already open.
func open_mechanic(id: StringName) -> bool:
	if _mechanics.has(id):
		return false
	_mechanics[id] = true
	return true


## Returns null if the hero doesn't have the skill.
func get_skill(id: StringName) -> Skill:
	return _skills.get(id, null)


## 0 if the hero doesn't have the skill. Used for field-use checks (D-012).
func get_skill_level(id: StringName) -> int:
	var skill := get_skill(id)
	return skill.level if skill else 0


func skill_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(_skills.keys())
	return out


## Gives XP to a skill, times its XP multiplier. Returns levels gained.
## Reveals a hidden skill. Returns true if it was hidden until now (D-107).
func discover(skill_id: StringName) -> bool:
	var skill := get_skill(skill_id)
	if skill == null or skill.discovered:
		return false
	skill.discovered = true
	_discovery_progress.erase(skill_id)
	return true


## Counts `n` events toward a skill's discovery condition. Returns true if that discovers it.
func count_discovery(skill_id: StringName, n: int = 1) -> bool:
	var skill := get_skill(skill_id)
	if skill == null or not skill.is_locked():
		return false
	_discovery_progress[skill_id] = _discovery_progress.get(skill_id, 0) + n
	if _discovery_progress[skill_id] >= skill.def.discovery_count:
		return discover(skill_id)
	return false


func discovery_progress(skill_id: StringName) -> int:
	return _discovery_progress.get(skill_id, 0)


func train(skill_id: StringName, xp: float) -> int:
	var skill := get_skill(skill_id)
	assert(skill != null, "Unknown skill: %s" % skill_id)
	return skill.add_xp(xp * xp_multiplier(skill_id)) if skill else 0


## What XP for this skill is multiplied by: its def's own rate, its shrine bonuses, and
## the global multiplier from guardians (every skill since D-185).
func xp_multiplier(skill_id: StringName) -> float:
	var skill := get_skill(skill_id)
	if skill == null:
		return 1.0
	var m := skill.def.xp_multiplier * stats.get_value(skill_xp_stat(skill_id))
	return m * stats.get_value(TRAINING_XP)


## Grants a permanent XP bonus once per source (e.g. &"guardian:overworld:5,3"): the stat
## (TRAINING_XP or skill_xp_stat(id)) is multiplied by `factor`. Returns false if already had.
func grant_xp_bonus(source: StringName, stat_id: StringName, factor: float) -> bool:
	if _xp_bonuses.has(source) or not stats.has_stat(stat_id):
		return false
	_xp_bonuses[source] = {"stat": String(stat_id), "factor": factor}
	stats.get_stat(stat_id).add_modifier(StatModifier.new(StatModifier.Type.PERCENT_MULT, factor - 1.0, source))
	return true


func has_xp_bonus(source: StringName) -> bool:
	return _xp_bonuses.has(source)


## A player-facing name for a modifier source, for stat breakdowns:
## "Swordplay Lv 46", "Guardian (overworld)", ...
func describe_source(source: StringName) -> String:
	var text := String(source)
	var parts := text.split(":")
	match parts[0]:
		"skill":
			var skill := get_skill(StringName(text.trim_prefix("skill:")))
			if skill == null:
				return text
			var rank := SkillRanks.get_default().rank_name(skill.rank())
			return "%s Lv %d%s" % [skill.def.display_name, skill.level, " (%s)" % rank if not rank.is_empty() else ""]
		"rank":
			var ranked := get_skill(StringName(text.trim_prefix("rank:")))
			return "%s Rank (%s)" % [ranked.def.display_name, SkillRanks.get_default().rank_name(ranked.rank())] if ranked else text
		"calibration":
			var up := ConstructUpgradeDef.load_by_id(StringName(parts[1])) if parts.size() > 2 else null
			return "Calibration %s (%s)" % [parts[2], up.display_name] if up else text
		"guardian", "shrine":
			var where := " (%s)" % parts[1].capitalize() if parts.size() > 2 else ""
			return parts[0].capitalize() + where
	return text


func max_hp() -> float:
	return stats.get_value(&"hp")


func heal_full() -> void:
	hp = max_hp()


func is_alive() -> bool:
	return hp > 0.0


## A name as the game uses it: trimmed, inner whitespace collapsed, at most MAX_NAME_LENGTH
## characters. Empty → DEFAULT_NAME.
static func clean_name(raw: String) -> String:
	var parts: PackedStringArray = []
	for word: String in raw.strip_edges().split(" ", false):
		parts.append(word.strip_edges())
	var n := " ".join(parts).left(MAX_NAME_LENGTH).strip_edges()
	return n if not n.is_empty() else DEFAULT_NAME


## The overall level (D-117): every discovered skill's level, summed. A readout of all your
## growth; it grants nothing itself.
func total_level() -> int:
	var total := 0
	for id: StringName in _skills:
		var s := _skills[id]
		if s.discovered:
			total += s.level
	return total


## Progress for save files. Static data (defs, base stats) is not saved: it comes from HeroDef.
func to_save() -> Dictionary:
	var skills := {}
	for id: StringName in _skills:
		var s := _skills[id]
		skills[String(id)] = {"level": s.level, "xp": s.xp, "discovered": s.discovered}
	var bonuses := {}
	for source: StringName in _xp_bonuses:
		bonuses[String(source)] = _xp_bonuses[source].duplicate()
	var progress := {}
	for id: StringName in _discovery_progress:
		progress[String(id)] = _discovery_progress[id]
	return {"name": display_name, "hp": hp, "skills": skills, "mechanics": _mechanics.keys().map(func(m: StringName) -> String: return String(m)),
		"xp_bonuses": bonuses, "discovery": progress, "inventory": inventory.to_save()}


## Applies saved progress to a fresh hero (from HeroDef.create_hero()). Skills in the
## save that no longer exist are skipped. Skills added since keep their defaults.
func load_save(data: Dictionary) -> void:
	display_name = clean_name(String(data.get("name", DEFAULT_NAME)))
	if data.has("mechanics"):
		for m: String in data["mechanics"]:
			open_mechanic(StringName(m))
	else:  # a save from before D-183 already dodged and blocked
		open_mechanic(DODGE)
		open_mechanic(BLOCK)
	var skills: Dictionary = data.get("skills", {})
	for key: String in skills:
		var skill := get_skill(StringName(key))
		if skill == null:
			push_warning("Save has unknown skill %s, skipped" % key)
			continue
		var s: Dictionary = skills[key]
		skill.restore(int(s.get("level", 0)), float(s.get("xp", 0.0)), bool(s.get("discovered", true)))
		skill.apply_to(self)
	var progress: Dictionary = data.get("discovery", {})
	for key: String in progress:
		_discovery_progress[StringName(key)] = int(progress[key])
	var bonuses: Dictionary = data.get("xp_bonuses", {})
	for source: String in bonuses:
		var b: Dictionary = bonuses[source]
		grant_xp_bonus(StringName(source), StringName(str(b.get("stat", ""))), float(b.get("factor", 1.0)))
	if data.has("inventory"):
		inventory.load_save(data["inventory"])
	hp = clampf(float(data.get("hp", max_hp())), 1.0, max_hp())


## Removes everything granted by `source`: stat modifiers, traits, abilities.
func clear_source(source: StringName) -> void:
	stats.remove_modifiers_from(source)
	traits.remove_source(source)
	abilities.remove_source(source)


func _on_skill_leveled_up(_level: int, skill_id: StringName) -> void:
	get_skill(skill_id).apply_to(self)
