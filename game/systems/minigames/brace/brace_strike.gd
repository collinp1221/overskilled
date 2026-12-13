class_name BraceStrike
extends RefCounted
## One strike in Brace Drill (D-161): it lands at `start` at `impact_time`. A tap needs a brace
## (click) on time with the shield there. A heavy strike (duration > 0, start == end) needs the
## brace held to its end; a sweep (start != end) also needs the shield to follow it to `end`.

enum Result { PENDING, PERFECT, GOOD, HIT }

var start: Vector2
var end: Vector2
var impact_time: float
## When it appears (its approach ring starts closing).
var show_time: float
## Seconds the brace must be held after impact (0 = a tap).
var duration: float = 0.0
var result: Result = Result.PENDING
## Braced for: when (-1 = not yet).
var press_time: float = -1.0
## A brace near it but off time: it will get through.
var fumbled: bool = false
## A hold in progress (braced at impact, button still down).
var holding: bool = false
## The blow just before it in its phrase, when this one lands half a beat after it: a pair,
## drawn linked (D-165). Null otherwise.
var follows: BraceStrike = null


func is_hold() -> bool:
	return duration > 0.0


func is_sweep() -> bool:
	return is_hold() and start != end


## Where it is pressing now: its start until impact, then along its path.
func point(now: float) -> Vector2:
	if not is_hold() or now <= impact_time:
		return start
	return start.lerp(end, clampf((now - impact_time) / duration, 0.0, 1.0))


## 0 when it appears, 1 at impact.
func approach(now: float) -> float:
	return clampf((now - show_time) / maxf(impact_time - show_time, 0.001), 0.0, 1.0)


func is_judged() -> bool:
	return result != Result.PENDING
