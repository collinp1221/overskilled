class_name BoltDeflectionTier
extends Resource
## Parameters for one difficulty tier of Bolt Deflection (D-158).

## Seconds between volleys (from the last impact of one to the first of the next).
@export var interval: float = 1.4
## Seconds a bolt flies: its warning time.
@export var travel_time: float = 1.2
## Largest turn from one volley's direction to the next (degrees; 180 = anywhere).
@export_range(0.0, 180.0) var max_turn: float = 90.0
## Bolts per volley are rolled in this range.
@export_range(1, 6) var min_volley: int = 1
@export_range(1, 6) var max_volley: int = 1
## Seconds between bolts inside a volley, and their largest turn (degrees).
@export var volley_gap: float = 0.35
@export_range(0.0, 180.0) var volley_turn: float = 70.0


static func make(p_interval: float, p_travel: float, p_turn: float, p_min: int = 1, p_max: int = 1,
		p_gap: float = 0.35, p_volley_turn: float = 70.0) -> BoltDeflectionTier:
	var t := BoltDeflectionTier.new()
	t.interval = p_interval
	t.travel_time = p_travel
	t.max_turn = p_turn
	t.min_volley = p_min
	t.max_volley = p_max
	t.volley_gap = p_gap
	t.volley_turn = p_volley_turn
	return t
