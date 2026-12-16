class_name StageDef
extends Resource
## A stage (D-114): a self-contained dungeon picked from the hub's stage board. A run starts
## at the first map's spawn and ends by clearing it (defeating a guardian on one of its
## maps), retreating (keeping loot and XP) or falling (losing the run's gold).
## Content: game/data/stages/*.tres. See docs/design/systems/stages.md.

const DIR := "res://data/stages"

@export var id: StringName
@export var display_name: String
@export_multiline var description: String = ""
## The stage's maps; the first is where a run starts. Doors link the rest.
@export var maps: PackedStringArray = []
## Stages that must be cleared before this one opens.
@export var requires: Array[StringName] = []
## Order on the stage board.
@export var order: int = 0
## System Prompts the first time the stage is entered (its trial framing, D-145). `%s` = the hero's name.
@export var intro_prompts: PackedStringArray = []
## System Prompts on the first clear (D-145).
@export var clear_prompts: PackedStringArray = []
## A line the System says alone on the first clear, after every other prompt has gone and a
## pause (D-221): the line the player must not miss ("Excellent growth."). "" = none.
@export var clear_last_word: String = ""
## Combat mechanics its clear opens (D-183): "dodge", "block".
@export var clear_mechanics: PackedStringArray = []
## Training constructs its first clear opens (D-211), by minigame id.
@export var clear_constructs: PackedStringArray = []
## The world it's in (D-211): the console lists each world under its own heading.
@export var world: int = 1
## A world's stages are listed only once one of them is open (D-211), so a new world
## appears at the right moment. A stage with no maps is listed but sealed: it can't be entered.


static func load_by_id(p_id: StringName) -> StageDef:
	var path := DIR.path_join(String(p_id) + ".tres")
	return load(path) as StageDef if ResourceLoader.exists(path) else null


## Every stage, in board order.
static func load_all() -> Array[StageDef]:
	var out: Array[StageDef] = []
	for f: String in DirAccess.get_files_at(DIR):
		var file := f.trim_suffix(".remap")  # exported builds list "x.tres.remap"
		if file.ends_with(".tres"):
			var s := load(DIR.path_join(file)) as StageDef
			if s:
				out.append(s)
	out.sort_custom(func(a: StageDef, b: StageDef) -> bool: return a.order < b.order)
	return out
