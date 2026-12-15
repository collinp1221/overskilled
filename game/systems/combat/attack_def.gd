class_name AttackDef
extends Resource
## One attack an enemy can use. Against the hero every attack is telegraphed: a ring closes
## over `windup` seconds and the hit lands when it closes (D-081). Dodge works on non-magic
## attacks; a perfect block parries any physical attack (D-083).

enum Type { WEAPON, NATURAL, MAGIC }

@export var display_name: String = "Attack"
@export var type: Type = Type.NATURAL
## &"" = no damage_type. Otherwise e.g. &"fire": reduced by the target's "fire_resist" stat.
@export var damage_type: StringName = &""
@export var power: float = 1.0
## Seconds the telegraph ring takes to close on the hero (D-081). A long windup is a
## "delayed" attack, made to catch early presses. For a combo, the time per hit.
@export var windup: float = 1.0  # TODO(tuning)
## Heavy (elites and guardians): the enemy spends a turn winding up (a red ! in the turn
## order), and its next turn is this attack.
@export var heavy: bool = false
## Combo: this many hits in a row, each with its own ring and reaction. Power is per hit.
@export var hits: int = 1
## A status (data/statuses/<id>.tres) each hit leaves on the hero unless dodged: a block
## lessens the hit, not the status (D-201). &"" = none.
@export var inflicts: StringName = &""
## A mixed combo (D-219): one hit per entry, in order, each with its own type, power, status
## and windup (e.g. sword, shard, shard, sword). Empty = `hits` repeats of this attack.
## Each entry is an AttackDef; typed Resource because a script naming its own class in a typed
## array is a reference cycle Godot leaks at exit.
@export var sequence: Array[Resource] = []


## How many hits it lands: one per sequence entry, or `hits`.
func hit_count() -> int:
	return sequence.size() if not sequence.is_empty() else maxi(hits, 1)


## The attack its hit number `i` (from 0) is: a sequence entry, or itself.
func hit(i: int) -> AttackDef:
	return sequence[clampi(i, 0, sequence.size() - 1)] as AttackDef if not sequence.is_empty() else self


static func make(p_name: String, p_type: Type, p_power: float = 1.0, p_damage_type: StringName = &"") -> AttackDef:
	var a := AttackDef.new()
	a.display_name = p_name
	a.type = p_type
	a.power = p_power
	a.damage_type = p_damage_type
	return a
