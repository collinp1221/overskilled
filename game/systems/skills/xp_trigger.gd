class_name XpTrigger
extends Resource
## Learn by doing (D-031): a combat event that may give XP to a combat-only skill, or an
## exploration event for an exploration skill (D-077: revealed_tile, noticed, sensed).
## See docs/design/systems/combat.md.

const EVENTS: PackedStringArray = ["took_damage", "dealt_damage", "dodged", "parried", "won_fight", "spent_focus", "blocked", "struck_great", "struck_perfect", "struck_missed", "dodge_failed",
	"revealed_tile", "noticed", "sensed"]

## One of EVENTS.
@export var event: String = "took_damage"
## Only count events with this element (&"" = any).
@export var element: StringName = &""
@export_range(0.0, 1.0) var chance: float = 0.3
@export var xp: float = 20.0
## Scale XP by how big the moment was (e.g. damage as a share of max HP).
@export var scale_with_significance: bool = true


static func make(p_event: String, p_chance: float, p_xp: float, p_element: StringName = &"") -> XpTrigger:
	var t := XpTrigger.new()
	t.event = p_event
	t.chance = p_chance
	t.xp = p_xp
	t.element = p_element
	return t


func matches(p_event: String, p_element: StringName) -> bool:
	return event == p_event and (element == &"" or element == p_element)
