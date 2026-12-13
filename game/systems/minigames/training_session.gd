class_name TrainingSession
extends RefCounted
## A continuous training session (D-072, after Swords & Souls): losing every life doesn't
## end training. The run restarts at tier 1 with a fresh streak and full lives, and the XP
## of every run is banked. The skill gets it all at once when the player leaves, so the
## result screen shows the whole session's growth. See docs/design/systems/training-minigames.md.

var runs: int = 0
var total_score: float = 0.0
## Raw XP before the skill's multiplier (Hero.train applies that).
var total_xp: float = 0.0
var best_tier: int = 0
var best_score: float = 0.0


## Banks a finished run (out of lives, or ended by the player).
func add_run(run: MinigameRun) -> void:
	runs += 1
	total_score += run.score
	total_xp += run.get_xp()
	best_tier = maxi(best_tier, run.tier)
	best_score = maxf(best_score, run.score)


## Banked XP plus the run in progress, before multipliers (for the HUD).
func xp_so_far(current: MinigameRun) -> float:
	return total_xp + (current.get_xp() if current and not current.is_over else 0.0)


## Gives the banked XP to the skill. Returns the bar animation for the result screen.
func finish(hero: Hero, skill_id: StringName) -> XpGain:
	var skill := hero.get_skill(skill_id)
	var level_before := skill.level
	var xp_before := skill.xp
	hero.train(skill_id, total_xp)
	return XpGain.for_skill(skill, level_before, xp_before, hero)
