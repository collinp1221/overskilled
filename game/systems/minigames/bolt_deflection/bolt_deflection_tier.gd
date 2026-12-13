class_name BoltDeflectionTier
extends Resource
## Parameters for one difficulty tier of Bolt Deflection (D-158, D-159).

## Seconds between volleys (from the last impact of one to the first of the next).
@export var interval: float = 1.4
## Seconds a bolt flies to its intercept point: its warning time.
@export var travel_time: float = 1.3
## Emitters firing (of BoltDeflectionGame.EMITTER_SLOTS, spread out in a fixed order).
@export_range(1, 8) var emitters: int = 2
## Bolts per volley are rolled in this range.
@export_range(1, 6) var min_volley: int = 1
@export_range(1, 6) var max_volley: int = 1
## Seconds between bolts inside a volley.
@export var volley_gap: float = 0.4


static func make(p_interval: float, p_travel: float, p_emitters: int, p_min: int = 1, p_max: int = 1,
		p_gap: float = 0.4) -> BoltDeflectionTier:
	var t := BoltDeflectionTier.new()
	t.interval = p_interval
	t.travel_time = p_travel
	t.emitters = p_emitters
	t.min_volley = p_min
	t.max_volley = p_max
	t.volley_gap = p_gap
	return t
