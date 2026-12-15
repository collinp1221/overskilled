class_name XpTrigger
extends Resource
## Learn by doing (D-031): a combat event that may give XP to a combat-only skill, or an
## exploration event for an exploration skill (D-077: revealed_tile, noticed, sensed).
## See docs/design/systems/combat.md.

const EVENTS: PackedStringArray = ["took_damage", "dealt_damage", "dodged", "parried", "won_fight", "spent_focus", "blocked", "blocked_sundered", "took_magic", "struck_great", "struck_perfect", "struck_missed", "dodge_failed", "defeated", "healed", "fled", "flee_failed", "sneaked", "kept_up",
	"revealed_tile", "noticed", "sensed"]

## One of EVENTS.
@export var event: String = "took_damage"
## Only count events with this damage_type (&"" = any).
@export var damage_type: StringName = &""
## Only count events about this enemy family (&"" = any). Used by Slayer skills (D-103).
@export var family: StringName = &""
@export_range(0.0, 1.0) var chance: float = 0.3
@export var xp: float = 20.0
## Scale XP by how big the moment was (e.g. damage as a share of max HP).
@export var scale_with_significance: bool = true


static func make(p_event: String, p_chance: float, p_xp: float, p_damage_type: StringName = &"") -> XpTrigger:
	var t := XpTrigger.new()
	t.event = p_event
	t.chance = p_chance
	t.xp = p_xp
	t.damage_type = p_damage_type
	return t


func matches(p_event: String, p_damage_type: StringName, p_family: StringName = &"") -> bool:
	return event == p_event and (damage_type == &"" or damage_type == p_damage_type) \
		and (family == &"" or family == p_family)
