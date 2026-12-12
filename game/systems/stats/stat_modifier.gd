class_name StatModifier
extends RefCounted
## A single contribution to a Stat, from some source (item, level, training, buff, ...).
## See docs/design/systems/stats.md for how modifier types combine.

enum Type {
	FLAT,          ## Added to base.
	PERCENT_ADD,   ## Summed with other PERCENT_ADD, applied once. 0.5 = +50%.
	PERCENT_MULT,  ## Each multiplies separately (compounds). 0.5 = x1.5.
}

var type: Type
var value: float
## Who applied this modifier, e.g. &"skill:swordplay". Used for removal and breakdowns.
var source: StringName


func _init(p_type: Type, p_value: float, p_source: StringName = &"") -> void:
	type = p_type
	value = p_value
	source = p_source
