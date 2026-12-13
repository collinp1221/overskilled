class_name BraceTuning
extends Resource
## All tuning for Brace Drill (an experiment, D-161). Live values: game/data/minigames/brace.tres.
## make_default() holds the placeholder values the .tres was generated from.
## See docs/design/minigames/brace-drill.md.

@export var rules: MinigameRules
@export var tiers: Array[BraceTier] = []
@export var scale_after_last: float = 0.95
@export var min_interval: float = 0.5
@export var min_warning: float = 0.55
## Strikes land inside this screen area.
@export var area: Rect2 = Rect2(300, 190, 680, 380)
## The shield's radius: a strike landing within it is braced against. Following a sweep allows
## a little more (follow_slack ×).
@export var shield_radius: float = 64.0
@export var follow_slack: float = 1.35
## A brace within good_window of impact is Good, within perfect_window Perfect.
@export var good_window: float = 0.12
@export var perfect_window: float = 0.05
## A brace within click_reach of a strike but off time fumbles it.
@export var click_reach: float = 0.35
## A brace with no strike near locks bracing this long (no mashing).
@export var whiff_lockout: float = 0.3
## Letting go of a held strike this close to its end still counts.
@export var release_grace: float = 0.08
@export var points_good: float = 5.0
@export var points_perfect: float = 10.0
## Extra for holding a heavy strike or sweep to the end.
@export var points_hold: float = 5.0
@export var start_delay: float = 1.5


func tier_params(tier: int) -> BraceTier:
	assert(not tiers.is_empty(), "BraceTuning has no tiers")
	if tier <= tiers.size():
		return tiers[tier - 1]
	var last := tiers[-1]
	var f := pow(scale_after_last, tier - tiers.size())
	var t := BraceTier.make(maxf(last.interval * f, min_interval), maxf(last.warning * f, min_warning),
		last.min_combo, last.max_combo, last.hold_chance, last.sweep_chance, last.combo_gap)
	t.min_jump = last.min_jump
	t.max_jump = last.max_jump
	t.hold_time = last.hold_time
	return t


# TODO(tuning): every value here is a placeholder.
static func make_default() -> BraceTuning:
	var t := BraceTuning.new()
	t.rules = MinigameRules.new()
	t.rules.starting_lives = 1  # one failure (D-073)
	t.rules.max_lives = 1
	t.rules.tiers_per_life = 0
	t.rules.hits_per_tier = PackedInt32Array([8, 10, 12, 12, 14, 16])
	t.rules.xp_rate = 0.1
	t.tiers = [
		BraceTier.make(1.4, 1.1),
		BraceTier.make(1.2, 1.0),
		BraceTier.make(1.3, 1.0, 1, 2),             # combos
		BraceTier.make(1.3, 1.0, 1, 2, 0.3),        # heavy strikes: hold
		BraceTier.make(1.3, 0.95, 1, 2, 0.35, 0.6), # sweeps: follow them
		BraceTier.make(1.2, 0.9, 2, 3, 0.35, 0.6, 0.35),
		BraceTier.make(1.0, 0.8, 2, 3, 0.4, 0.6, 0.32),
	] as Array[BraceTier]
	return t
