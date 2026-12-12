class_name PlaceholderTraining
extends RefCounted
## Stand-in for a minigame that isn't built yet (D-108): a button gives a skill a fixed
## number of levels. Ignores XP multipliers. Remove once the real minigame lands.

## Levels one press gives.
const LEVELS_PER_PRESS := 10  # TODO(tuning)


## Gives `skill_id` exactly `levels` levels, keeping its XP toward the next. Returns levels gained.
static func grant_levels(hero: Hero, skill_id: StringName, levels: int = LEVELS_PER_PRESS) -> int:
	var skill := hero.get_skill(skill_id)
	if skill == null or levels <= 0:
		return 0
	var target := skill.level + levels
	var carry := skill.xp
	skill.restore(target, carry, true)
	skill.apply_to(hero)
	skill.leveled_up.emit(skill.level)
	return levels
