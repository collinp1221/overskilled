class_name StatusDef
extends Resource
## A lingering status an attack can leave on its target (D-201): Poisoned, Burning, Bleeding.
## Every status is a lesson (D-202 ground rules: one new status per stage, each with an answer
## and a skill; mastery inverts it). Damage statuses are typed, so taking it trains that resistance, and a
## resistance past 100% turns poison or fire into healing (D-038). Statuses end with the fight.
## Data: game/data/statuses/<id>.tres.

const DIR := "res://data/statuses"

@export var id: StringName
@export var display_name: String
## The damage type of its ticks: reduced by that resistance, and trains it. &"" for a
## status that deals no damage (Sundered).
@export var damage_type: StringName
## A share of the target's max HP dealt at the end of each of its own turns, per stack.
@export var tick_share: float = 0.0
## A share of max HP lost on every dodge attempt while it lasts, per stack (Bleeding).
@export var dodge_share: float = 0.0
## Extra Guard every block costs while it lasts, per stack (Sundered, D-202).
@export var block_cost: float = 0.0
## A hero stat that lessens this status's effect, as a share (D-209): 0.5 = half the extra cost;
## past 1.0 it inverts (a sundered block costs less than a plain one). &"" = none.
@export var tolerance: StringName = &""
## Turns it lasts (the target's own turns). With stacks, each stack has its own count.
@export var turns: int = 3
## True: every inflicting hit adds a stack, uncapped. False: a new hit refreshes it.
@export var stacks: bool = false
## Waiting (the Wait command) clears it (Burning: you stop to put it out).
@export var wait_clears: bool = false


static func load_by_id(p_id: StringName) -> StatusDef:
	var path := DIR.path_join(String(p_id) + ".tres")
	return load(path) as StatusDef if ResourceLoader.exists(path) else null
