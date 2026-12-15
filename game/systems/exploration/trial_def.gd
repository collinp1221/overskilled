class_name TrialDef
extends Resource
## A technique trial (D-191): clearing a stage offers a combat mechanic; this guided fight at
## the Threshold's console opens it. The mechanic is open during the fight and stays open only
## if the hero wins (or meets the goal). Content: game/data/trials/<mechanic id>.tres.
## See docs/design/systems/stages.md.

const DIR := "res://data/trials"

## The mechanic it teaches (Hero.DODGE, Hero.FOCUS, Hero.BLOCK); also the file name.
@export var id: StringName
@export var display_name: String = ""
## The System constructs the hero faces.
@export var enemies: PackedStringArray = []
## Learning events that count toward the goal ("dodged", "blocked", "parried"); empty = win
## the fight. Reaching `goal_count` of them ends the fight as a win.
@export var goal_events: PackedStringArray = []
@export var goal_count: int = 0
## The goal and how to do it, shown in the fight (`%d / %d` = progress, when there's a goal).
@export_multiline var hint: String = ""


static func load_by_id(p_id: StringName) -> TrialDef:
	var path := DIR.path_join(String(p_id) + ".tres")
	return load(path) as TrialDef if ResourceLoader.exists(path) else null
