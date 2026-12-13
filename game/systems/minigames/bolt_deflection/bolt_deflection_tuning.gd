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
## Every bolt needs a click (D-160): within this of its impact (before or after) it's deflected;
## within perfect_window, a perfect deflect.
@export var good_window: float = 0.12
@export var perfect_window: float = 0.05
## A click within this of a bolt's impact but outside good_window fumbles it: it gets through.
@export var click_reach: float = 0.35
## A click with no bolt within click_reach is a whiff: clicks don't count for this long (no mashing).
@export var whiff_lockout: float = 0.3
## Seconds a deflected bolt takes to fly back to its emitter.
@export var return_time: float = 0.35
## Deflects that crack an emitter. A cracked one goes dark this long (a quieter moment).
@export var emitter_hp: int = 5
@export var rekindle_time: float = 5.0
@export var points_good: float = 5.0
@export var points_perfect: float = 10.0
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
	# One life (D-073, D-160): any broken ward ends the run.
	t.rules.starting_lives = 1
	t.rules.max_lives = 1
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
