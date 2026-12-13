class_name DialogueDef
extends Resource
## What an NPC says over time (D-152): a speaker and their lines, each with conditions.
## Maps point at one with `npc @<id>`. Content: game/data/dialogue/*.tres (file name = id).

const DIR := "res://data/dialogue"

@export var id: StringName
@export var speaker: String = ""
## In order: the last line whose conditions hold is said.
@export var lines: Array[DialogueLine] = []


static func load_by_id(p_id: StringName) -> DialogueDef:
	var path := DIR.path_join(String(p_id) + ".tres")
	return load(path) as DialogueDef if ResourceLoader.exists(path) else null


## The line to say now, or null if none fits.
func pick(world: WorldState, season: int, total_level: int) -> DialogueLine:
	var chosen: DialogueLine = null
	for line: DialogueLine in lines:
		if season < line.min_season or total_level < line.min_total_level:
			continue
		if not line.flag.is_empty() and not world.has_flag(line.flag):
			continue
		chosen = line
	return chosen
