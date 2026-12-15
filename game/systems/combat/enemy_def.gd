class_name EnemyDef
extends Resource
## An enemy type. Data: game/data/enemies/<id>.tres. See docs/design/systems/combat.md.

const DIR := "res://data/enemies"
const REQUIRED_STATS: Array[StringName] = [&"hp", &"atk", &"def", &"spd"]

@export var id: StringName
@export var display_name: String
## Enemy family (D-103): beast, plant, ooze, construct. Slayer skills are learned by defeating
## a family and deal more damage to it.
@export var family: StringName = &""

## Every family, for data checks (more come with later regions).
const FAMILIES: Array[StringName] = [&"beast", &"plant", &"ooze", &"construct"]
## Stat id → value. Needs hp, atk, def, spd. Optional: dodge_chance, fire_resist, ...
@export var stats: Dictionary[StringName, float] = {}
@export var attacks: Array[AttackDef] = []
## Hero combat XP on defeat.
@export var xp: float = 10.0
@export var gold_min: int = 0
@export var gold_max: int = 0
## Rolled on victory, each independently (D-035).
@export var drops: Array[DropDef] = []
## Calls in allies mid-fight (D-058): when its HP first drops to each share in `summon_at`,
## its next turn summons `summon_count` of `summon_id` instead of attacking.
@export var summon_id: StringName = &""
@export var summon_count: int = 2
@export var summon_at: Array[float] = []
## A summoner (D-190): also summons on its first turn and every this many of its turns after,
## while fewer than `summon_cap` of `summon_id` stand. 0 = only `summon_at`.
@export var summon_every: int = 0
@export var summon_cap: int = 3
## Shelled (D-081): damage taken is cut by this share (0.75 = takes 25%) until a hit of
## power ≥ SHELL_BREAK_POWER cracks the shell for `shell_crack_turns` of its turns.
@export var shell_reduction: float = 0.0
@export var shell_crack_turns: int = 2
## Enraged (D-081): when HP first drops to this share, SPD × (1 + enrage_spd). 0 = never.
@export var enrage_at: float = 0.0
@export var enrage_spd: float = 0.5
## Phases (D-219): HP thresholds where it changes how it fights (attacks, shell, summons,
## speed), highest `at` first.
@export var phases: Array[EnemyPhase] = []


## Calls in allies on a schedule (D-190): the auto tactic targets it first.
func is_summoner() -> bool:
	return summon_every > 0 and not summon_id.is_empty()


static func load_by_id(p_id: StringName) -> EnemyDef:
	var path := DIR.path_join(String(p_id) + ".tres")
	return load(path) as EnemyDef if ResourceLoader.exists(path) else null
