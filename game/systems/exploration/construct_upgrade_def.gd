class_name ConstructUpgradeDef
extends Resource
## Calibrating a training construct with gold (D-156): each level multiplies its skill's XP.
## Content: game/data/upgrades/*.tres (file name = the minigame id). See
## docs/design/systems/stages.md (the Threshold).

const DIR := "res://data/upgrades"

## The construct's minigame (as in `trainer <minigame id>`).
@export var minigame_id: StringName
## The construct's name, shown on its menu.
@export var display_name: String = ""
## The skill whose XP the calibration multiplies.
@export var skill_id: StringName
## Gold for each level, in order. Their count is the number of levels.
@export var costs: Array[int] = []
## XP multiplier each level adds (they stack: ×factor per level).
@export var factor: float = 1.25
## Minigame ids this construct ran before (D-167): levels bought under them still count, so a
## save that calibrated the old minigame can't buy the same bonus again.
@export var former_ids: Array[StringName] = []


## Every construct's minigame id (the file names).
static func all_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for f: String in DirAccess.get_files_at(DIR):
		var file := f.trim_suffix(".remap")  # exported builds list "x.tres.remap"
		if file.ends_with(".tres"):
			out.append(StringName(file.get_basename()))
	return out


static func load_by_id(p_id: StringName) -> ConstructUpgradeDef:
	var path := DIR.path_join(String(p_id) + ".tres")
	return load(path) as ConstructUpgradeDef if ResourceLoader.exists(path) else null


## The bonus source of a level (1-based), kept by the hero like a shrine's.
func source(level: int) -> StringName:
	return StringName("calibration:%s:%d" % [minigame_id, level])


## Every source a level may have been bought under: its own, then its former ids'.
func sources(level: int) -> Array[StringName]:
	var out: Array[StringName] = [source(level)]
	for id in former_ids:
		out.append(StringName("calibration:%s:%d" % [id, level]))
	return out
