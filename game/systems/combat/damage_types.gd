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


# --- enemy tiers (D-112) ---------------------------------------------------------------
## Enemies resist in named tiers, set as their "<type>_resist" stat: Weak takes ×1.5,
## Resist ×0.5, Immune nothing, Absorb heals (elements only). The hero's resistances stay
## continuous skill values.
const WEAK := -0.5  # TODO(tuning)
const RESIST := 0.5  # TODO(tuning)
const IMMUNE := 1.0
const ABSORB := 1.5  # heals half the damage  # TODO(tuning)
const TIER_VALUES: Array[float] = [WEAK, RESIST, IMMUNE, ABSORB]


## The tier a resist value falls in: &"weak", &"resist", &"immune", &"absorb", or &"" (neutral).
static func tier_of(resist: float) -> StringName:
	if resist < -0.0001:
		return &"weak"
	if resist <= 0.0001:
		return &""
	if resist < 0.9999:
		return &"resist"
	if resist <= 1.0001:
		return &"immune"
	return &"absorb"


## "Fire", "Slash", ...
static func display_name(damage_type: StringName) -> String:
	return String(damage_type).capitalize()
