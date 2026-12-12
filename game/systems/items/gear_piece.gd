class_name GearPiece
extends RefCounted
## One owned piece of gear. Unlike stackable items, each piece has its own upgrade level (D-036).

var def: ItemDef
## +0, +1, ... No cap.
var upgrade: int = 0


func _init(p_def: ItemDef, p_upgrade: int = 0) -> void:
	def = p_def
	upgrade = p_upgrade


func display_name() -> String:
	return def.display_name if upgrade == 0 else "%s +%d" % [def.display_name, upgrade]


## Human-readable effects at the current upgrade level, e.g. ["ATK +4", "Grants Riposte"].
func describe_effects() -> PackedStringArray:
	var out: PackedStringArray = []
	if def.kind == ItemDef.Kind.WEAPON and not def.damage_type.is_empty():
		out.append("Attacks deal %s damage" % def.damage_type)
	for effect: SkillEffect in def.effects:
		if not effect.is_active(upgrade):
			continue
		var grant := effect as StatGrant
		var trait_unlock := effect as TraitUnlock
		var ability := effect as AbilityUnlock
		if grant:
			var v := grant.get_value(upgrade)
			var is_fraction := String(grant.stat).ends_with("_chance") or String(grant.stat).ends_with("_resist")
			var shown := "%+d%%" % roundi(v * 100.0) if is_fraction else "%+d" % roundi(v)
			out.append("%s %s" % [String(grant.stat).replace("_", " ").capitalize(), shown])
		elif trait_unlock:
			out.append("Grants %s" % String(trait_unlock.trait_id).capitalize())
		elif ability:
			out.append("Unlocks %s" % String(ability.ability_id).capitalize())
	return out


## Applies this piece's effects to `hero`, tagged with `source`.
func apply_to(hero: Hero, source: StringName) -> void:
	for effect: SkillEffect in def.effects:
		if effect.is_active(upgrade):
			effect.apply(hero, upgrade, source)
