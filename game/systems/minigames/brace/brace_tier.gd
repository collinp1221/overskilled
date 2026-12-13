class_name BraceTier
extends Resource
## Parameters for one difficulty tier of Brace Drill (D-161).

## Seconds from one combo's last strike (or hold's end) to the next combo.
@export var interval: float = 1.4
## Seconds a strike is shown before it lands (its approach ring).
@export var warning: float = 1.1
## How far apart consecutive strikes land (pixels).
@export var min_jump: float = 160.0
@export var max_jump: float = 320.0
## Strikes per combo, and seconds between them.
@export_range(1, 6) var min_combo: int = 1
@export_range(1, 6) var max_combo: int = 1
@export var combo_gap: float = 0.4
## Chance a strike is a heavy (held) one, and of a held one being a sweep.
@export_range(0.0, 1.0) var hold_chance: float = 0.0
@export_range(0.0, 1.0) var sweep_chance: float = 0.0
## Seconds a heavy strike or sweep must be held.
@export var hold_time: float = 0.6


static func make(p_interval: float, p_warning: float, p_min_combo: int = 1, p_max_combo: int = 1,
		p_hold: float = 0.0, p_sweep: float = 0.0, p_gap: float = 0.4) -> BraceTier:
	var t := BraceTier.new()
	t.interval = p_interval
	t.warning = p_warning
	t.min_combo = p_min_combo
	t.max_combo = p_max_combo
	t.hold_chance = p_hold
	t.sweep_chance = p_sweep
	t.combo_gap = p_gap
	return t
