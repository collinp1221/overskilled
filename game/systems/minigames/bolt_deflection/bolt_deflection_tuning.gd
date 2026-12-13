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
@export var min_travel: float = 0.65
## The shield's radius (arena units): a bolt's intercept point within it is blocked.
@export var shield_radius: float = 46.0
## How far in front of its ward a bolt meets the shield.
@export var guard_distance: float = 64.0
## A click this long before impact, or this long after, deflects a blocked bolt (perfect).
@export var deflect_early: float = 0.13
@export var deflect_late: float = 0.08
## A click within this of a bolt's impact but outside the deflect window is early or late: that
## bolt can only be blocked now. Nothing else happens.
@export var click_reach: float = 0.35
## A click with no bolt within click_reach is a whiff: clicks don't count for this long (no spamming).
@export var whiff_lockout: float = 0.35
## Seconds a deflected bolt takes to fly back to its emitter.
@export var return_time: float = 0.35
## Deflects that crack an emitter. A cracked one mends a broken ward and goes dark this long.
@export var emitter_hp: int = 3
@export var rekindle_time: float = 5.0
@export var points_block: float = 5.0
@export var points_deflect: float = 10.0
@export var points_crack: float = 30.0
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
		last.emitters, last.min_volley, last.max_volley, last.volley_gap)


# TODO(tuning): every value here is a placeholder.
static func make_default() -> BoltDeflectionTuning:
	var t := BoltDeflectionTuning.new()
	t.rules = MinigameRules.new()
	# The three wards are the lives (D-159); only a cracked emitter mends one.
	t.rules.starting_lives = BoltDeflectionGame.WARD_COUNT
	t.rules.max_lives = BoltDeflectionGame.WARD_COUNT
	t.rules.tiers_per_life = 0
	t.rules.hits_per_tier = PackedInt32Array([8, 10, 12, 12, 14, 16])
	t.rules.xp_rate = 0.1
	# More emitters first (more directions to cover), then volleys, then speed.
	t.tiers = [
		BoltDeflectionTier.make(1.4, 1.3, 2),
		BoltDeflectionTier.make(1.3, 1.2, 3),
		BoltDeflectionTier.make(1.2, 1.1, 4),
		BoltDeflectionTier.make(1.4, 1.1, 4, 1, 2),        # pairs
		BoltDeflectionTier.make(1.2, 1.0, 5, 1, 2),
		BoltDeflectionTier.make(1.3, 1.0, 6, 2, 3, 0.35),  # triples
		BoltDeflectionTier.make(1.1, 0.9, 8, 2, 3, 0.32),
	] as Array[BoltDeflectionTier]
	return t
