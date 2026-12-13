class_name BraceTuning
extends Resource
## All tuning for Brace Drill (an experiment, D-161). Live values: game/data/minigames/brace.tres.
## make_default() holds the placeholder values the .tres was generated from.
## See docs/design/minigames/brace-drill.md.

@export var rules: MinigameRules
@export var tiers: Array[BraceTier] = []
## Beyond the last tier: this many BPM faster per tier, up to max_bpm.
@export var bpm_step_after_last: float = 6.0
@export var max_bpm: float = 170.0
## The approach ring never takes less than this (seconds), however fast the tempo.
@export var min_warning: float = 0.55
## Blows still on screen are never closer than this (pixels, D-164), so rings stay readable.
@export var min_separation: float = 100.0
## Stomps before the first phrase (the count-in), and again whenever the tempo changes (D-163),
## so the new beat is heard before it's played.
@export var count_in_beats: int = 4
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
	var extra := tier - tiers.size()
	var t := BraceTier.make(minf(last.bpm + bpm_step_after_last * extra, max_bpm), Array(last.phrases),
		Array(last.shapes), last.rest_beats, last.spacing)
	t.phrase_jump = last.phrase_jump
	t.warning_beats = last.warning_beats
	return t


# TODO(tuning): every value here is a placeholder (D-162).
static func make_default() -> BraceTuning:
	var t := BraceTuning.new()
	t.rules = MinigameRules.new()
	t.rules.starting_lives = 1  # one failure (D-073)
	t.rules.max_lives = 1
	t.rules.tiers_per_life = 0
	t.rules.hits_per_tier = PackedInt32Array([8, 10, 12, 12, 14, 16])
	t.rules.xp_rate = 0.1
	# One character per half-beat, one bar (4 beats) per phrase (D-164). A hold ends at least a
	# beat before the next blow, the next phrase's first included (D-166). Quarter notes first,
	# then eighth-note pairs on the beat, heavy blows, sweeps, longer runs, then off-beats.
	var shapes: Array[String] = ["line", "jump", "triangle"]
	t.tiers = [
		BraceTier.make(90.0, ["x...x...", "x.x.x..."], ["jump"]),
		BraceTier.make(90.0, ["x.x.x.x.", "x.x.x...", "x...x.x."], ["line", "jump"]),
		BraceTier.make(100.0, ["x.x.xx..", "xx..x...", "x.xxx..."], shapes),
		BraceTier.make(100.0, ["x.x.xx..", "h--.x...", "x.h---..", "xx..x..."], shapes),
		BraceTier.make(110.0, ["s--.x...", "x.s---..", "h--.x.x.", "x.xxx..."], shapes),
		BraceTier.make(110.0, ["x.xxx.x.", "xxx.x...", "s--.x.x.", "x.h--.x."], shapes, 0, 140.0),
		BraceTier.make(120.0, [".x.xx.x.", "xx.xx...", "h-..s--.", "xxx.s--."], shapes, 0, 140.0),
	] as Array[BraceTier]
	return t
