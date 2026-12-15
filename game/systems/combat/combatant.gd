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
## shelled, cracked, enraged, and the afflictions below (as -1). Turn counts tick down at the
## end of its own turns.
var statuses: Dictionary[StringName, int] = {}
## Lingering statuses from attacks (D-201, StatusDef): id → each stack's turns left.
var afflictions: Dictionary[StringName, PackedInt32Array] = {}
## The heavy attack it's winding up (with the winding_up status).
var winding_attack: AttackDef
## Enemies only (D-219): the phase it's in, an index into its def's `phases`; -1 = none yet.
var phase: int = -1
## Enemies only: how much its shell cuts damage (its def's, until a phase changes it).
var shell_reduction: float = 0.0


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
	c.shell_reduction = def.shell_reduction
	if def.shell_reduction > 0.0:
		c.statuses[&"shelled"] = -1
	return c


## Enemies only: the attacks it picks from now (D-219): the latest phase so far that names
## some, or its def's.
func attack_pool() -> Array[AttackDef]:
	for i in range(phase, -1, -1):
		if not enemy_def.phases[i].attacks.is_empty():
			return enemy_def.phases[i].attacks
	return enemy_def.attacks


func has_status(id: StringName) -> bool:
	return statuses.has(id)


## Stacks of an affliction (0 = none).
func stacks(id: StringName) -> int:
	return afflictions[id].size() if afflictions.has(id) else 0


## The most turns any stack of an affliction has left (0 = none).
func affliction_turns(id: StringName) -> int:
	var most := 0
	for t: int in afflictions.get(id, PackedInt32Array()):
		most = maxi(most, t)
	return most


## Adds an affliction: a new stack, or a refresh for one that doesn't stack.
func afflict(def: StatusDef) -> void:
	var timers: PackedInt32Array = afflictions.get(def.id, PackedInt32Array())
	if def.stacks or timers.is_empty():
		timers.append(def.turns)
	else:
		timers[0] = def.turns
	afflictions[def.id] = timers
	statuses[def.id] = -1


func cure(id: StringName) -> void:
	afflictions.erase(id)
	statuses.erase(id)


## Counts every stack down by a turn; spent stacks fall off. Returns ids now gone.
func tick_afflictions() -> Array[StringName]:
	var gone: Array[StringName] = []
	for id: StringName in afflictions.keys():
		var left := PackedInt32Array()
		for t: int in afflictions[id]:
			if t > 1:
				left.append(t - 1)
		if left.is_empty():
			cure(id)
			gone.append(id)
		else:
			afflictions[id] = left
	return gone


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
