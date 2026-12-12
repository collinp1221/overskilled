class_name Skill
extends RefCounted
## Runtime state of one skill: level and XP toward the next level. No cap (D-047).
## What the skill grants comes from its def's effects, tagged with source "skill:<id>".
## See docs/design/systems/skills.md.

signal leveled_up(new_level: int)
signal xp_changed

var def: SkillDef
var level: int = 0
## XP toward the next level (not lifetime XP).
var xp: float = 0.0
## False for a hidden skill the player hasn't found yet.
var discovered: bool = true


func _init(p_def: SkillDef) -> void:
	def = p_def
	discovered = not p_def.starts_hidden


func get_source() -> StringName:
	return StringName("skill:%s" % def.id)


## Source of the rank bonus on skill_power:<id> (D-078).
func get_rank_source() -> StringName:
	return StringName("rank:%s" % def.id)


## How many rungs of the shared ladder this skill has reached (D-078).
func rank() -> int:
	return SkillRanks.get_default().rank_at(level)


## Adds XP and levels up as far as it reaches. Returns levels gained.
func add_xp(amount: float) -> int:
	assert(amount >= 0.0, "Negative XP")
	if amount <= 0.0:
		return 0
	xp += amount
	var gained := 0
	while xp >= def.xp_to_next(level):
		xp -= def.xp_to_next(level)
		level += 1
		gained += 1
	xp_changed.emit()
	if gained > 0:
		leveled_up.emit(level)
	return gained


## True while the skill waits on its discovery condition and so can't learn (D-107).
func is_locked() -> bool:
	return not discovered and def.has_discovery_condition()


## Discovery text: "<flavor> <Name> discovered!"
func discovery_line() -> String:
	var flavor := def.discovery_text
	return ("%s " % flavor if not flavor.is_empty() else "") + "%s discovered!" % def.display_name


## Sets saved progress directly (save/load). Re-apply with apply_to() afterwards.
func restore(p_level: int, p_xp: float, p_discovered: bool) -> void:
	level = maxi(p_level, 0)
	xp = maxf(p_xp, 0.0)
	discovered = p_discovered or not def.starts_hidden


## Replaces everything this skill grants on `hero` with what matches the current level.
func apply_to(hero: Hero) -> void:
	var source := get_source()
	hero.clear_source(source)
	# The rank bonus first: StatGrants read skill_power:<id> when they apply.
	hero.clear_source(get_rank_source())
	var r := rank()
	var power_stat := hero.stats.get_stat(Hero.skill_power_stat(def.id))
	if r > 0 and power_stat:
		power_stat.add_modifier(StatModifier.new(StatModifier.Type.PERCENT_MULT,
			SkillRanks.get_default().power(r) - 1.0, get_rank_source()))
	for effect: SkillEffect in def.effects:
		if effect.is_active(level):
			effect.apply(hero, level, source)
