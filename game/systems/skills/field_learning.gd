class_name FieldLearning
extends RefCounted
## Learn-by-doing for field skills (D-077, D-106): skills with source EXPLORATION get XP from
## their triggers for an event. Used by exploration (Perception, Stealth) and trading
## (Bartering). Returns the log lines for any level-ups.


## Trains every field skill with a trigger for `event`: its xp × `count`, plus `bonus`.
## A hidden skill is discovered by its first XP, or waits on its discovery condition (D-107).
static func learn(hero: Hero, event: String, count: float = 1.0, bonus: float = 0.0) -> Array[String]:
	var lines: Array[String] = []
	if count <= 0.0:
		return lines
	for id: StringName in hero.skill_ids():
		var skill := hero.get_skill(id)
		if skill.def.source != SkillDef.Source.EXPLORATION:
			continue
		if skill.is_locked():
			if skill.def.counts_for_discovery(event, &"", &"") and hero.count_discovery(id):
				lines.append(skill.discovery_line())
			continue
		for t: XpTrigger in skill.def.xp_triggers:
			if t.matches(event, &""):
				if hero.discover(id):
					lines.append(skill.discovery_line())
				var before := skill.level
				hero.train(id, t.xp * count + bonus)
				if skill.level > before:
					lines.append_array(level_lines(skill, before))
	return lines


## Level-up lines: the new level, a rank reached (D-078) and milestones crossed.
static func level_lines(skill: Skill, before: int) -> Array[String]:
	var lines: Array[String] = []
	var ranks := SkillRanks.get_default()
	var name := skill.def.display_name
	if skill.rank() > ranks.rank_at(before):
		lines.append("%s reaches %s rank (Lv %d)! Its effects grow stronger." % [
			name, ranks.rank_name(skill.rank()), skill.level])
	else:
		lines.append("%s rises to %d." % [name, skill.level])
	for e: SkillEffect in skill.def.effects:
		if e.min_level > before and e.min_level <= skill.level and not e.milestone_text.is_empty():
			lines.append("%s: %s!" % [name, e.milestone_text])
	return lines
