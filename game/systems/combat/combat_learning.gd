class_name CombatLearning
extends RefCounted
## Learn by doing (D-031): turns combat events into chances of XP for combat-only
## skills (SkillDef.source == COMBAT). See docs/design/systems/combat.md.


## Rolls and applies XP for one event right away. Battle instead rolls during the fight
## and applies only on a victory (D-065).
## Returns one entry per skill that gained XP:
## {skill: StringName, name: String, xp: float, levels: int, discovered: bool, text: String}
static func on_event(hero: Hero, event: String, damage_type: StringName, significance: float,
		rng: RandomNumberGenerator, family: StringName = &"") -> Array[Dictionary]:
	return apply(hero, roll(hero, event, damage_type, significance, rng, family))


## Rolls every matching XP trigger on the hero's combat skills, without applying it.
## `significance` scales XP for triggers that use it (1.0 = an ordinary moment).
## Returns skill id → XP (only skills that gained some).
static func roll(hero: Hero, event: String, damage_type: StringName, significance: float,
		rng: RandomNumberGenerator, family: StringName = &"") -> Dictionary[StringName, float]:
	var out: Dictionary[StringName, float] = {}
	for id: StringName in hero.skill_ids():
		var skill := hero.get_skill(id)
		if skill.def.source != SkillDef.Source.COMBAT:
			continue
		var xp := 0.0
		for t: XpTrigger in skill.def.xp_triggers:
			if t.matches(event, damage_type, family) and rng.randf() < t.chance:
				xp += t.xp * (significance if t.scale_with_significance else 1.0)
		if xp > 0.0:
			out[id] = xp
	return out


## Gives the rolled XP: discovers skills, levels them up, describes what happened.
static func apply(hero: Hero, xp_by_skill: Dictionary[StringName, float]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: StringName in xp_by_skill:
		var skill := hero.get_skill(id)
		var xp := xp_by_skill[id]
		var discovered_now := not skill.discovered
		skill.discovered = true
		var levels := hero.train(id, xp)
		out.append({
			"skill": id, "name": skill.def.display_name, "xp": xp, "levels": levels,
			"discovered": discovered_now, "text": _describe(skill, discovered_now, levels),
		})
	return out


static func _describe(skill: Skill, discovered_now: bool, levels: int) -> String:
	var parts: PackedStringArray = []
	if discovered_now:
		var flavor := skill.def.discovery_text
		parts.append(("%s " % flavor if not flavor.is_empty() else "") + "%s discovered!" % skill.def.display_name)
	if levels > 0:
		parts.append("%s rose to Lv %d!" % [skill.def.display_name, skill.level])
	return " ".join(parts)
