class_name DamageTypes
extends RefCounted
## The damage types an attack can deal (D-102). Every attack has exactly one, separate from
## how it is delivered (AttackDef.Type: weapon, natural, magic). Each type is resisted by the
## target's "<type>_resist" stat, and the hero learns a resistance skill for each.
## Physical resistances are deliberately weaker: hero ceiling 50%, diminishing growth, slower
## learning, and they never absorb (heal). Elements can go past 100% and absorb (D-038).
## More elements (frost, lightning, arcane, shadow, radiant) come with later regions.

const PHYSICAL: Array[StringName] = [&"slash", &"pierce", &"blunt"]
const ELEMENTS: Array[StringName] = [&"fire", &"poison"]


static func all() -> Array[StringName]:
	var out: Array[StringName] = []
	out.append_array(PHYSICAL)
	out.append_array(ELEMENTS)
	return out


static func is_physical(damage_type: StringName) -> bool:
	return damage_type in PHYSICAL


static func is_known(damage_type: StringName) -> bool:
	return damage_type in PHYSICAL or damage_type in ELEMENTS


static func resist_stat(damage_type: StringName) -> StringName:
	return StringName("%s_resist" % damage_type)
