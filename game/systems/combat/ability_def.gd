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
## Hits per use (D-200): each is its own timed strike, the next ring starting as the last
## closes. Power is per hit.
@export var hits: int = 1
## Its strike rings close this many times faster than Attack's (D-200).
@export var ring_speed: float = 1.0
## Knocks an enemy winding up a heavy attack out of it: the heavy attack is lost (D-200,
## replaces D-081's stagger).
@export var interrupts: bool = false
## Attack type and damage_type come from the hero's fixed sword (D-118): WEAPON, slash.


static func load_by_id(p_id: StringName) -> AbilityDef:
	var path := DIR.path_join(String(p_id) + ".tres")
	return load(path) as AbilityDef if ResourceLoader.exists(path) else null
