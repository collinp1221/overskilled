class_name Bolt
extends RefCounted
## One bolt of light in Bolt Deflection (D-158 to D-160): fired by an emitter at a ward. The
## shield meets it at `intercept`, just in front of the ward, and a click deflects it.

enum Result { PENDING, DEFLECTED, PERFECT, HIT }

## Indexes into the game's emitters and wards.
var emitter: int
var ward: int
## Where it starts, and where the shield must be when it gets there (arena units).
var origin: Vector2
var intercept: Vector2
## When it appears, and when it reaches the intercept point (seconds since start).
var spawn_time: float
var impact_time: float
var result: Result = Result.PENDING
## Reached the intercept with the shield over it; waiting for a late click.
var covered: bool = false
## A click made for it just before impact (-1 = none).
var click_time: float = -1.0
## A click for it came too early or too late: it will get through.
var fumbled: bool = false


## 0 at spawn, 1 at impact.
func progress(now: float) -> float:
	return clampf((now - spawn_time) / maxf(impact_time - spawn_time, 0.001), 0.0, 1.0)


## Where it is now (on its way in).
func position(now: float) -> Vector2:
	return origin.lerp(intercept, progress(now))


func is_judged() -> bool:
	return result != Result.PENDING
