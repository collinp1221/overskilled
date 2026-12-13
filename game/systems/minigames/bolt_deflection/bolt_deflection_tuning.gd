class_name BoltDeflectionTuning
extends Resource
## All tuning for Bolt Deflection. Live values: game/data/minigames/bolt_deflection.tres.
## make_default() holds the placeholder values the .tres was generated from.
## See docs/design/minigames/bolt-deflection.md.

@export var rules: MinigameRules
@export var tiers: Array[BoltDeflectionTier] = []
## Beyond the last tier, interval and travel time shrink by this factor per tier...
@export var scale_after_last: float = 0.95
## ...but never below these.
@export var min_interval: float = 0.55
@export var min_travel: float = 0.6
## Half the shield's arc (degrees): a bolt within this of the aim is blocked.
@export var shield_half_arc: float = 28.0
## A click this long before impact, or this long after, deflects a blocked bolt (perfect).
@export var deflect_early: float = 0.09
@export var deflect_late: float = 0.05
## A click with no bolt in its window is a whiff: clicks don't count for this long (no spamming).
@export var whiff_lockout: float = 0.35
@export var points_block: float = 5.0
@export var points_deflect: float = 10.0
## Seconds before the first bolt appears.
@export var start_delay: float = 1.5


## Tier N's parameters (1-based). Beyond the list, the last tier, faster.
func tier_params(tier: int) -> BoltDeflectionTier:
	assert(not tiers.is_empty(), "BoltDeflectionTuning has no tiers")
	if tier <= tiers.size():
		return tiers[tier - 1]
	var last := tiers[-1]
	var f := pow(scale_after_last, tier - tiers.size())
	return BoltDeflectionTier.make(maxf(last.interval * f, min_interval), maxf(last.travel_time * f, min_travel),
		last.max_turn, last.min_volley, last.max_volley, last.volley_gap, last.volley_turn)


# TODO(tuning): every value here is a placeholder.
static func make_default() -> BoltDeflectionTuning:
	var t := BoltDeflectionTuning.new()
	t.rules = MinigameRules.new()
	t.rules.starting_lives = 1  # one life (D-073)
	t.rules.max_lives = 1
	t.rules.tiers_per_life = 0
	t.rules.hits_per_tier = PackedInt32Array([8, 10, 12, 12, 14, 16])
	t.rules.xp_rate = 0.1
	# Wider turns first, then volleys, then speed (D-158).
	t.tiers = [
		BoltDeflectionTier.make(1.4, 1.2, 90.0),
		BoltDeflectionTier.make(1.2, 1.1, 135.0),
		BoltDeflectionTier.make(1.1, 1.0, 180.0),             # anywhere: flick across
		BoltDeflectionTier.make(1.3, 1.0, 180.0, 1, 2),       # pairs
		BoltDeflectionTier.make(1.1, 0.9, 180.0, 1, 2),
		BoltDeflectionTier.make(1.2, 0.9, 180.0, 2, 3, 0.3),  # triples
		BoltDeflectionTier.make(1.0, 0.8, 180.0, 2, 3, 0.28, 90.0),
	] as Array[BoltDeflectionTier]
	return t
