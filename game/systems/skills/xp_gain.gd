class_name XpGain
extends RefCounted
## One XP bar's change over a fight or training run: where it started and where it ended,
## plus what the levels in between grant. Result screens animate it (XpBarTimeline).
## Built by diffing a snapshot taken before against the hero after. See
## docs/design/systems/xp-gain-screen.md.

## Shown as the bar's name ("Hero" for the hero level, else the skill's display name).
var label: String = ""
## True for the hero level bar, false for a skill.
var is_hero: bool = false
var from_level: int = 0
## Bar fill at the start, 0..1.
var from_fill: float = 0.0
var to_level: int = 0
var to_fill: float = 0.0
## Numeric grants by level: {stat, per_level, flat, min_level, percent: bool}.
## Value at level L = flat + per_level * L while L >= min_level, else 0.
var grants: Array[Dictionary] = []
## Unlocks crossed on the way: {level: int, text: String, rank: int (0 = not a rank-up)},
## sorted by level. A rank-up (D-078) is a milestone with rank > 0 and gets a banner.
var milestones: Array[Dictionary] = []
## Skills scale per-level grants by their rank bonus (D-078). The hero level bar doesn't.
var ranked: bool = false
## Discovered during this fight or run (D-140): the result screen marks the bar as new, in
## place of a System Prompt.
var discovered: bool = false
## The skill's discovery flavour line ("You start to feel the blow coming..."), shown under a
## new skill's bar (D-141). Empty when there is none or the skill isn't new.
var discovery_text: String = ""


## Bar progress in "levels": level + fill. The animation moves between these two.
func start_progress() -> float:
	return from_level + from_fill


func end_progress() -> float:
	return to_level + to_fill


func levels_gained() -> int:
	return to_level - from_level


## Stat changes from from_level to `level`: {stat: StringName, delta: float, percent: bool}.
func stat_gains(level: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for g: Dictionary in grants:
		var delta := _grant_value(g, level) - _grant_value(g, from_level)
		if not is_zero_approx(delta):
			out.append({"stat": g["stat"], "delta": delta, "percent": g["percent"]})
	return out


## Rank reached at `level` (0 for the hero bar).
func rank_at(level: int) -> int:
	return SkillRanks.get_default().rank_at(level) if ranked else 0


func _grant_value(g: Dictionary, level: int) -> float:
	if level < int(g["min_level"]):
		return 0.0
	var power := SkillRanks.get_default().power(rank_at(level)) if ranked else 1.0
	return float(g["flat"]) + float(g["per_level"]) * level * power


## Everything an XpGain diff needs from the hero, taken before a fight or training run.
static func snapshot(hero: Hero) -> Dictionary:
	var skills := {}
	for id: StringName in hero.skill_ids():
		var s := hero.get_skill(id)
		skills[id] = {"level": s.level, "xp": s.xp, "discovered": s.discovered}
	return {"skills": skills}


## The bars that moved since `snap`, skills in hero order (Battle Experience first, D-117).
## Hidden (undiscovered) skills are left out.
static func since(hero: Hero, snap: Dictionary) -> Array[XpGain]:
	var out: Array[XpGain] = []
	var skills: Dictionary = snap["skills"]
	for id: StringName in hero.skill_ids():
		var s := hero.get_skill(id)
		if not s.discovered:
			continue
		var before: Dictionary = skills.get(id, {"level": 0, "xp": 0.0, "discovered": false})
		var lvl: int = before["level"]
		var xp: float = before["xp"]
		if s.level == lvl and is_equal_approx(s.xp, xp):
			continue
		var g := for_skill(s, lvl, xp, hero)
		g.discovered = not bool(before.get("discovered", false))
		if g.discovered:
			g.discovery_text = s.def.discovery_text
		out.append(g)
	return out


## The gain of `skill` from (level, xp) to where it is now.
## `hero` (optional) hides unlocks the hero can't use yet: Focus abilities before Focus opens.
static func for_skill(skill: Skill, level: int, xp: float, hero: Hero = null) -> XpGain:
	var g := XpGain.new()
	g.label = skill.def.display_name
	g.from_level = level
	g.from_fill = _fill(xp, skill.def.xp_to_next(level))
	g.to_level = skill.level
	g.to_fill = _fill(skill.xp, skill.def.xp_to_next(skill.level))
	g.ranked = true
	for effect: SkillEffect in skill.def.effects:
		var grant := effect as StatGrant
		if grant:
			g.grants.append({"stat": grant.stat, "per_level": grant.per_level, "flat": grant.flat,
				"min_level": grant.min_level, "percent": grant.type != StatModifier.Type.FLAT})
		var crossed := effect.min_level > level and effect.min_level <= skill.level \
			and not (hero and is_locked_ability(effect, hero))
		# Every unlock and named milestone shows, stat milestones included (D-078).
		if crossed and (grant == null or not effect.milestone_text.is_empty()):
			g.milestones.append({"level": effect.min_level, "text": _unlock_text(effect), "rank": 0})
	var ranks := SkillRanks.get_default()
	for r in range(ranks.rank_at(level) + 1, ranks.rank_at(skill.level) + 1):
		g.milestones.append({"level": ranks.rank_level(r), "rank": r,
			"text": "%s Rank! Effects x%s" % [ranks.rank_name(r), String.num(ranks.power(r), 2)]})
	g.milestones.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["level"]) < int(b["level"]))
	return g


## A Focus ability while the hero's Focus is closed (D-178): it's granted but not usable, so
## the result screen and status screen don't announce it.
static func is_locked_ability(effect: SkillEffect, hero: Hero) -> bool:
	var ability := effect as AbilityUnlock
	if ability == null or hero.has_mechanic(Hero.FOCUS):
		return false
	var def := AbilityDef.load_by_id(ability.ability_id)
	return def != null and def.focus_cost > 0


static func _unlock_text(effect: SkillEffect) -> String:
	if not effect.milestone_text.is_empty():
		return effect.milestone_text + "!"
	var ability := effect as AbilityUnlock
	if ability:
		var def := AbilityDef.load_by_id(ability.ability_id)
		return "New Ability: %s!" % (def.display_name if def else String(ability.ability_id))
	var t := effect as TraitUnlock
	if t:
		return "New Trait: %s!" % String(t.trait_id).capitalize()
	return "New Power!"


static func _fill(xp: float, needed: float) -> float:
	return clampf(xp / needed, 0.0, 1.0) if needed > 0.0 else 0.0
