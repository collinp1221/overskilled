class_name EnemyPhase
extends Resource
## A phase of a guardian's fight (D-219): when its HP first drops to `at`, it announces the
## change and fights differently from then on. Phases run in order; a big hit can pass
## several at once. See docs/design/systems/combat.md.

## HP share that starts it (0.66 = at two thirds).
@export_range(0.0, 1.0) var at: float = 0.5
## What the log and the System say as it begins: "The Stone Warden's pillar cracks!".
@export var text: String = ""
## The attacks it picks from in this phase. Empty = keep the ones it had.
@export var attacks: Array[AttackDef] = []
## Shell from now on: 0.75 = takes 25% (shelled, cracked by Power Strike or Flurry, D-081);
## 0 = the shell is gone; negative = keep whatever it had.
@export var shell_reduction: float = -1.0
## Allies it calls in at once.
@export var summon_id: StringName = &""
@export var summon_count: int = 0
## SPD × (1 + this) from now on, on top of earlier phases.
@export var spd_bonus: float = 0.0
