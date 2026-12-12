class_name EnemyKnowledge
extends RefCounted
## What the player knows about enemy weaknesses (D-112): a damage type's tier against an
## enemy is revealed by the first hit of that type on it, and saved in WorldState flags.
## Insight could later reveal it before the first hit.


static func _key(enemy_id: StringName, damage_type: StringName) -> String:
	return "known:%s:%s" % [enemy_id, damage_type]


## Remembers that `damage_type` has been tried on `enemy_id`. Returns true if it's new.
static func record(world: WorldState, enemy_id: StringName, damage_type: StringName) -> bool:
	if enemy_id.is_empty() or not DamageTypes.is_known(damage_type) or world.has_flag(_key(enemy_id, damage_type)):
		return false
	world.set_flag(_key(enemy_id, damage_type))
	return true


static func is_known(world: WorldState, enemy_id: StringName, damage_type: StringName) -> bool:
	return world.has_flag(_key(enemy_id, damage_type))


## Known tiers that aren't neutral: tier → damage types, in DamageTypes order.
static func known_tiers(world: WorldState, def: EnemyDef) -> Dictionary[StringName, Array]:
	var out: Dictionary[StringName, Array] = {}
	for t: StringName in DamageTypes.all():
		if not is_known(world, def.id, t):
			continue
		var tier := DamageTypes.tier_of(float(def.stats.get(DamageTypes.resist_stat(t), 0.0)))
		if not tier.is_empty():
			if not out.has(tier):
				out[tier] = []
			out[tier].append(t)
	return out


## "Weak: Fire   Resists: Blunt" ("" when nothing is known).
static func tag_text(world: WorldState, def: EnemyDef) -> String:
	var tiers := known_tiers(world, def)
	var parts: PackedStringArray = []
	for tier: StringName in [&"weak", &"resist", &"immune", &"absorb"]:
		if tiers.has(tier):
			var names: PackedStringArray = []
			for t: StringName in tiers[tier]:
				names.append(DamageTypes.display_name(t))
			var label: String = {&"weak": "Weak", &"resist": "Resists", &"immune": "Immune",
				&"absorb": "Absorbs"}[tier]
			parts.append("%s: %s" % [label, ", ".join(names)])
	return "   ".join(parts)
