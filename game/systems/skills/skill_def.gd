class_name SkillDef
extends Resource
## Static definition of a skill (data). Runtime progress lives in Skill.
## Content lives in game/data/skills/*.tres. See docs/design/systems/skills.md.

enum Source { TRAINING, COMBAT, EXPLORATION }

@export var id: StringName
@export var display_name: String
## What the skill grants: StatGrant, TraitUnlock, AbilityUnlock, ... (D-016).
@export var effects: Array[SkillEffect] = []
## TRAINING skills get XP from minigames. COMBAT skills only from combat events (D-030, D-031).
## EXPLORATION skills (Perception, D-077) from exploration events. Only TRAINING skills get
## the guardians' training XP multiplier.
@export var source: Source = Source.TRAINING
## Hidden from the player until discovered (D-031, D-107): training skills on entering their
## minigame, other skills on their first XP, or when their discovery condition is met.
@export var starts_hidden: bool = false
## Discovery condition (D-107): events matching any of these (event + damage type / family
## filter; chance and xp are ignored) count toward discovery. Empty = discovered on first XP.
## Until the count is reached the skill gains no XP at all.
@export var discovery: Array[XpTrigger] = []
@export var discovery_count: int = 0  # TODO(tuning)
## Events that may give this skill XP (COMBAT and EXPLORATION skills).
@export var xp_triggers: Array[XpTrigger] = []
## Shown when a hidden skill is discovered.
@export_multiline var discovery_text: String = ""
## XP needed to go from level L to L+1 = xp_base * xp_growth ^ L. No cap (D-047): each level
## costs ~1% more, so returns diminish (a soft cap) until training multipliers catch up.
@export var xp_base: float = 5.0  # TODO(tuning)
@export var xp_growth: float = 1.01  # TODO(tuning)
## > 0: a power curve instead, xp_base * (L + 1) ^ xp_power. Battle Experience keeps the old
## hero-level curve this way (D-117).
@export var xp_power: float = 0.0
## Multiplies all XP this skill gets. Rare skills can level fast once found (open question).
@export var xp_multiplier: float = 1.0


## True if the skill is found by a counted condition rather than by its first XP.
func has_discovery_condition() -> bool:
	return discovery_count > 0 and not discovery.is_empty()


## True if `event` counts toward this skill's discovery condition.
func counts_for_discovery(event: String, damage_type: StringName, family: StringName) -> bool:
	for t: XpTrigger in discovery:
		if t.matches(event, damage_type, family):
			return true
	return false


func xp_to_next(level: int) -> float:
	if xp_power > 0.0:
		return maxf(xp_base, 0.001) * pow(level + 1.0, xp_power)
	# Guarded: a growth below 1 or a zero base would make levels free (an endless level-up loop).
	return maxf(xp_base, 0.001) * pow(maxf(xp_growth, 1.0), level)
