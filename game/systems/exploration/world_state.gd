class_name WorldState
extends RefCounted
## Persistent exploration state: where the hero is, what's been explored, found,
## opened and defeated. (Save/load will serialize this.)

const NO_POS := Vector2i(-1, -1)

## A new game starts in the hub, the Threshold (D-120, D-121).
const START_MAP := "threshold"

var map_id: String = START_MAP
## NO_POS means "use the map's spawn marker".
var pos: Vector2i = NO_POS
## One-off facts, e.g. "opened:cave:12,4", "defeated:overworld:30,8", "found:cave:3,3".
var flags: Dictionary[String, bool] = {}
## map id → one byte per tile (1 = explored).
var explored: Dictionary[String, PackedByteArray] = {}
## Where the hero wakes after a defeat: the last inn rested at (D-030 proposal).
## Before any inn, the hub's spawn.
var inn_map_id: String = START_MAP
var inn_pos: Vector2i = NO_POS
## Placeholder currency until items/economy exist.
var gold: int = 0
## Fight key → the lowest share of enemy HP left in any try (D-051). Shown on defeat.
var best_tries: Dictionary[String, float] = {}
## The stage run in progress (D-114): its id ("" in the hub), gold when it started (a fall
## loses what was gained since), and seconds spent in it.
var stage_id: String = ""
var stage_gold_start: int = 0
var stage_time: float = 0.0
## Stage id → fastest clear in seconds.
var stage_best_times: Dictionary[String, float] = {}
## Stage id → runs started there: the stage's season (D-152). Time passes in a stage's world
## while the hero is away, one season a visit.
var stage_visits: Dictionary[String, int] = {}


func to_save() -> Dictionary:
	var explored_b64 := {}
	for id: String in explored:
		explored_b64[id] = Marshalls.raw_to_base64(explored[id])
	return {
		"map_id": map_id, "pos": [pos.x, pos.y], "flags": flags.keys(), "gold": gold,
		"inn_map_id": inn_map_id, "inn_pos": [inn_pos.x, inn_pos.y], "explored": explored_b64,
		"best_tries": best_tries.duplicate(),
		"stage_id": stage_id, "stage_gold_start": stage_gold_start, "stage_time": stage_time,
		"stage_best_times": stage_best_times.duplicate(), "stage_visits": stage_visits.duplicate(),
	}


static func from_save(data: Dictionary) -> WorldState:
	var w := WorldState.new()
	w.map_id = String(data.get("map_id", w.map_id))
	w.pos = _vec(data.get("pos", []), NO_POS)
	for key: String in data.get("flags", []):
		w.flags[key] = true
	w.gold = int(data.get("gold", 0))
	w.inn_map_id = String(data.get("inn_map_id", w.inn_map_id))
	w.inn_pos = _vec(data.get("inn_pos", []), NO_POS)
	var tries: Dictionary = data.get("best_tries", {})
	for key: String in tries:
		w.best_tries[key] = float(tries[key])
	w.stage_id = String(data.get("stage_id", ""))
	w.stage_gold_start = int(data.get("stage_gold_start", 0))
	w.stage_time = float(data.get("stage_time", 0.0))
	var bests: Dictionary = data.get("stage_best_times", {})
	for key: String in bests:
		w.stage_best_times[key] = float(bests[key])
	var visits: Dictionary = data.get("stage_visits", {})
	for key: String in visits:
		w.stage_visits[key] = int(visits[key])
	var explored_b64: Dictionary = data.get("explored", {})
	for id: String in explored_b64:
		w.explored[id] = Marshalls.base64_to_raw(String(explored_b64[id]))
	return w


static func _vec(a: Variant, fallback: Vector2i) -> Vector2i:
	var arr := a as Array
	return Vector2i(int(arr[0]), int(arr[1])) if arr != null and arr.size() == 2 else fallback


func is_stage_cleared(id: StringName) -> bool:
	return has_flag("stage_cleared:%s" % id)


func has_flag(key: String) -> bool:
	return flags.get(key, false)


func set_flag(key: String) -> void:
	flags[key] = true


## The lowest enemy HP share left in any try at this fight, or 1.0 if never tried.
func best_try(key: String) -> float:
	return best_tries.get(key, 1.0)


## Records a try at a fight. Returns true if it got closer than every earlier try.
func record_try(key: String, enemy_hp_left: float) -> bool:
	if key.is_empty():
		return false
	var improved := enemy_hp_left < best_try(key)
	if improved:
		best_tries[key] = enemy_hp_left
	return improved
