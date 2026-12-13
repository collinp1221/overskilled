class_name Bolt
extends RefCounted
## One bolt of light in Bolt Deflection (D-158), flying at the hero from `angle`.

enum Result { PENDING, BLOCKED, DEFLECTED, HIT }

## Where it strikes the shield ring: radians, 0 = right, clockwise on screen (y down).
var angle: float
## When it appears at the edge, and when it reaches the shield ring (seconds since start).
var spawn_time: float
var impact_time: float
var result: Result = Result.PENDING
## Reached the ring with the shield over it; waiting out the late click window.
var covered: bool = false
## A click made for it just before impact (-1 = none).
var click_time: float = -1.0


## 0 at spawn, 1 at impact.
func progress(now: float) -> float:
	return clampf((now - spawn_time) / maxf(impact_time - spawn_time, 0.001), 0.0, 1.0)


func is_judged() -> bool:
	return result != Result.PENDING
