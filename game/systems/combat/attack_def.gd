class_name AttackDef
extends Resource
## One attack an enemy can use. Against the hero every attack is telegraphed: a ring closes
## over `windup` seconds and the hit lands when it closes (D-081). Dodge works on non-magic
## attacks; a perfect block parries any physical attack (D-083).

enum Type { WEAPON, NATURAL, MAGIC }

@export var display_name: String = "Attack"
@export var type: Type = Type.NATURAL
## &"" = no element. Otherwise e.g. &"fire": reduced by the target's "fire_resist" stat.
@export var element: StringName = &""
@export var power: float = 1.0
## Seconds the telegraph ring takes to close on the hero (D-081).
@export var windup: float = 1.0  # TODO(tuning)


static func make(p_name: String, p_type: Type, p_power: float = 1.0, p_element: StringName = &"") -> AttackDef:
	var a := AttackDef.new()
	a.display_name = p_name
	a.type = p_type
	a.power = p_power
	a.element = p_element
	return a
