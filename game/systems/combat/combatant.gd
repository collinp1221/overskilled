class_name Combatant
extends RefCounted
## One side of a fight: the hero or one enemy. Battle owns these.

var display_name: String
var is_hero: bool
## The hero's own StatBlock (shared), or a fresh one built from the EnemyDef.
var stats: StatBlock
var hp: float
## Enemies only.
var enemy_def: EnemyDef
## Timeline: the time of this unit's next turn (D-027).
var next_time: float = 0.0
## Enemies only: how many of its summon thresholds it has already used (D-058).
var summons_done: int = 0
## Its own turns so far (D-190: summoners count them).
var turns_taken: int = 0
## Statuses (D-081): id → turns left, -1 = until something removes it. Ids: winding_up,
## staggered, shelled, cracked, enraged. Turn counts tick down at the end of its own turns.
var statuses: Dictionary[StringName, int] = {}
## The heavy attack it's winding up (with the winding_up status).
var winding_attack: AttackDef


static func for_hero(hero: Hero) -> Combatant:
	var c := Combatant.new()
	c.display_name = hero.display_name
	c.is_hero = true
	c.stats = hero.stats
	c.hp = hero.hp
	return c


static func for_enemy(def: EnemyDef, p_name: String = "") -> Combatant:
	var c := Combatant.new()
	c.display_name = p_name if not p_name.is_empty() else def.display_name
	c.is_hero = false
	c.enemy_def = def
	c.stats = StatBlock.new()
	for id: StringName in def.stats:
		c.stats.add_stat(id, def.stats[id])
	c.hp = c.max_hp()
	if def.shell_reduction > 0.0:
		c.statuses[&"shelled"] = -1
	return c


func has_status(id: StringName) -> bool:
	return statuses.has(id)


## Ends this unit's own turn: counts down timed statuses. Returns ids that ran out.
func tick_statuses() -> Array[StringName]:
	var ended: Array[StringName] = []
	for id: StringName in statuses.keys():
		if statuses[id] > 0:
			statuses[id] -= 1
			if statuses[id] == 0:
				statuses.erase(id)
				ended.append(id)
	return ended


func max_hp() -> float:
	return stats.get_value(&"hp")


func is_alive() -> bool:
	return hp > 0.0


## 0 for stats this unit doesn't have (e.g. an enemy without dodge_chance).
func stat(id: StringName) -> float:
	return stats.get_value(id) if stats.has_stat(id) else 0.0
