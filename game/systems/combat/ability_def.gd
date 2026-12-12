class_name AbilityDef
extends Resource
## A hero combat action. "attack" is always available; others come from
## hero.abilities (unlocked by skills, D-016). Data: game/data/abilities/<id>.tres.

enum Target { SINGLE, ALL }

const DIR := "res://data/abilities"

@export var id: StringName
@export var display_name: String
@export var power: float = 1.0
## Timeline cost: delay added = cost / SPD. A basic attack costs 100.
@export var cost: float = 100.0
@export var target: Target = Target.SINGLE
## Focus spent to trigger it manually (D-029).
@export var focus_cost: int = 1
## Staggers each target hit: pushes its next turn back by this share of a turn (D-081).
@export var stagger: float = 0.0
## Attack type and damage_type come from the equipped weapon (D-034); unarmed is NATURAL.


static func load_by_id(p_id: StringName) -> AbilityDef:
	var path := DIR.path_join(String(p_id) + ".tres")
	return load(path) as AbilityDef if ResourceLoader.exists(path) else null
