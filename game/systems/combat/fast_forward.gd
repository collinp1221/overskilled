class_name FastForward
extends RefCounted
## Fast-forward for easy fights (D-082): before a random encounter, a few trial runs on
## auto-battle (no reactions). If the hero wins every one and loses at most MAX_HP_LOSS of
## max HP in each, the real fight runs on auto in logic, learning included, and the map
## shows one line instead of the battle scene. Elites, guardians and marker fights never
## qualify (the caller checks the kind). See docs/design/systems/combat-rework.md.

const TRIALS := 5  # TODO(tuning)
const MAX_HP_LOSS := 0.05  # TODO(tuning)


## True if the hero vastly outclasses this group. Leaves the hero untouched.
static func qualifies(hero: Hero, defs: Array[EnemyDef], rng: RandomNumberGenerator) -> bool:
	if defs.is_empty():
		return false
	for i in TRIALS:
		var b := Battle.new(hero, defs, rng.randi() | 1)
		b.dry_run = true
		var start := b.hero_unit.hp
		b.run_to_end()
		if not b.won() or start - b.hero_unit.hp > b.hero_unit.max_hp() * MAX_HP_LOSS:
			return false
	return true


## Runs the real fight on auto. Returns {won, gold, enemy_hp_left, lines}: the map's
## one-line summary first, then loot, level-up and learning lines.
static func run(hero: Hero, defs: Array[EnemyDef], seed: int = 0) -> Dictionary:
	var b := Battle.new(hero, defs, seed)
	var events := b.run_to_end()
	var lines: PackedStringArray = []
	if b.won():
		lines.append("%s defeated in a flash. +%d XP, +%d gold." % [
			_group_name(b), int(b.rewards.get("xp", 0.0)), int(b.rewards.get("gold", 0))])
		for e: Dictionary in events:
			if e["type"] in ["loot", "level_up", "learn", "heal"]:
				lines.append(e["text"])
	return {"won": b.won(), "gold": int(b.rewards.get("gold", 0)), "enemy_hp_left": b.enemy_hp_left(),
		"lines": lines}


## "Wolf ×2, Bat".
static func _group_name(b: Battle) -> String:
	var counts: Dictionary[String, int] = {}
	for e: Combatant in b.enemies:
		var n := e.enemy_def.display_name
		counts[n] = counts.get(n, 0) + 1
	var parts: PackedStringArray = []
	for n: String in counts:
		parts.append("%s ×%d" % [n, counts[n]] if counts[n] > 1 else n)
	return ", ".join(parts)
