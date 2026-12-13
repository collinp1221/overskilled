class_name MinigameRun
extends RefCounted
## Shared core of every training minigame (D-018): lives, score, streak multiplier,
## difficulty tiers. The minigame reports hits and misses, and this does the bookkeeping.
## See docs/design/systems/training-minigames.md.

signal scored(points: float)
signal life_lost(lives_left: int)
signal life_gained(lives: int)
signal multiplier_changed(multiplier: int)
signal tier_changed(tier: int)
signal ended(final_score: float)

var rules: MinigameRules
var score: float = 0.0
var lives: int
var streak: int = 0
var hits: int = 0
## Hits made in the current tier.
var tier_hits: int = 0
var misses: int = 0
var tier: int = 1
var is_over: bool = false


func _init(p_rules: MinigameRules) -> void:
	rules = p_rules
	lives = rules.starting_lives


func get_multiplier() -> int:
	return rules.multiplier_for_streak(streak)


func get_tier_value() -> float:
	return 1.0 + rules.tier_value_step * (tier - 1)


## Records a success worth `base_points` before tier value and the current multiplier.
## A perfect one counts rules.perfect_weight times toward the streak and the tier.
## Returns the points awarded.
func record_hit(base_points: float, perfect: bool = false) -> float:
	if is_over:
		return 0.0
	var weight := rules.perfect_weight if perfect else 1
	var old_multiplier := get_multiplier()
	var points := base_points * get_tier_value() * old_multiplier
	score += points
	streak += weight
	hits += 1
	tier_hits += weight
	scored.emit(points)
	if get_multiplier() != old_multiplier:
		multiplier_changed.emit(get_multiplier())
	var needed := rules.hits_for_tier(tier)
	if needed > 0 and tier_hits >= needed:
		tier += 1
		tier_hits -= needed  # a perfect that overshoots carries over
		tier_changed.emit(tier)
		if rules.regains_life_at(tier) and lives < rules.max_lives:
			lives += 1
			life_gained.emit(lives)
	return points


func record_miss() -> void:
	if is_over:
		return
	var old_multiplier := get_multiplier()
	streak = rules.streak_after_miss(streak)
	misses += 1
	lives -= 1
	life_lost.emit(lives)
	if get_multiplier() != old_multiplier:
		multiplier_changed.emit(get_multiplier())
	if lives <= 0:
		end()


## Points outside the streak (a bonus, e.g. Bolt Deflection's cracked emitter): scaled by the
## tier and the multiplier, but they don't count toward the streak or the tier. Returns them.
func add_bonus(base_points: float) -> float:
	if is_over:
		return 0.0
	var points := base_points * get_tier_value() * get_multiplier()
	score += points
	scored.emit(points)
	return points


## Gives a lost life back, up to max_lives (e.g. a mended ward). Returns whether it did.
func regain_life() -> bool:
	if is_over or lives >= rules.max_lives:
		return false
	lives += 1
	life_gained.emit(lives)
	return true


## Ends the run (out of lives, or the player quit).
func end() -> void:
	if is_over:
		return
	is_over = true
	ended.emit(score)


func get_xp() -> float:
	return score * rules.xp_rate
