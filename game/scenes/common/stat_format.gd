class_name StatFormat
extends RefCounted
## Player-facing stat names and numbers, shared by the status screen and result screens.
## Chances and resistances are fractions (0.6 = 60%) and show as percentages.
## Timing windows (*_window) are seconds: "0.12 s".

const NAMES := {
	&"hp": "HP", &"atk": "ATK", &"def": "DEF", &"matk": "MATK", &"mdef": "MDEF", &"spd": "SPD",
	&"great_strike_bonus": "Great Strike Bonus", &"perfect_strike_bonus": "Perfect Strike Bonus", &"dodge_chance": "Dodge Chance", &"parry_chance": "Parry Chance", &"fire_resist": "Fire Resist", &"poison_resist": "Poison Resist", &"slash_resist": "Slash Resist", &"pierce_resist": "Pierce Resist", &"blunt_resist": "Blunt Resist", &"beast_slayer": "Damage to Beasts", &"plant_slayer": "Damage to Plants", &"ooze_slayer": "Damage to Oozes", &"construct_slayer": "Damage to Constructs", &"sundered_tolerance": "Sunder Tolerance", &"item_heal_bonus": "Item Healing", &"flee_bonus": "Flee Bonus", &"stealth": "Stealth",
	&"training_xp": "Training XP", &"focus_max": "Max Focus", &"focus_start": "Starting Focus",
	&"focus_regen": "Focus per Turn",
	&"notice_radius": "Notice Range",
	&"sight_radius": "Sight Range",
	&"encounter_rate": "Encounter Rate",
	&"parry_focus": "Focus per Parry",
	&"victory_heal": "Heal after Victory",
	&"stamina_max": "Max Stamina", &"guard_max": "Max Guard",
	&"stamina_regen": "Stamina per Turn", &"guard_regen": "Guard per Turn",
	&"stamina_start": "Starting Stamina", &"guard_start": "Starting Guard",
	&"dodge_window": "Dodge Window", &"perfect_block_window": "Perfect Block Window",
	&"block_reduction": "Block Reduction", &"perfect_block_bonus": "Perfect Block Bonus",
	&"strike_window": "Strike Window", &"perfect_strike_window": "Perfect Strike Window",
}


static func stat_name(id: StringName) -> String:
	return NAMES.get(id, String(id).replace("_", " ").capitalize())


static func is_percent(id: StringName) -> bool:
	var s := String(id)
	return s.ends_with("_chance") or s.ends_with("_resist") or s.ends_with("_slayer") or s.ends_with("_tolerance") or id in [&"stealth", &"item_heal_bonus", &"flee_bonus", &"great_strike_bonus", &"perfect_strike_bonus", &"encounter_rate", &"victory_heal", &"block_reduction", &"perfect_block_bonus"]


## A stat's value: "27.6", "12.04%".
static func value(id: StringName, v: float) -> String:
	if is_percent(id):
		return "%s%%" % num(v * 100.0)
	if String(id).ends_with("_window"):
		return "%s s" % num(v)
	return num(v)


## A FLAT contribution: "+4.6", "-1", "+0.40%".
static func delta(id: StringName, v: float) -> String:
	return ("+" if v >= 0.0 else "") + value(id, v)


## A multiplier: "x1.5".
static func factor(f: float) -> String:
	return "x%s" % num(f)


## Up to two decimals (more for tiny numbers, so 0.025 stays 0.025), no trailing zeros.
static func num(v: float) -> String:
	var a := absf(v)
	var decimals := 2 if a >= 0.1 or a == 0.0 else (3 if a >= 0.01 else 4)
	var s := ("%." + str(decimals) + "f") % v
	if s.contains("."):
		s = s.rstrip("0").rstrip(".")
	return "0" if s == "-0" else s
