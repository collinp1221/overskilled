class_name Threat
extends RefCounted
## The System's threat assessment (D-153): how a fight would likely go, from a batch of
## simulated fights (Battle.simulate) at full HP with a typical player's reactions. Shown on
## the map's fight hint; a Negligible fight resolves without the battle screen (D-154).

enum Level { NEGLIGIBLE, LOW, MODERATE, HIGH, SEVERE }

const NAMES: Array[String] = ["Negligible", "Low", "Moderate", "High", "Severe"]
## Simulated fights per assessment.
const SIMS := 12  # TODO(tuning)
## The reaction model of a typical player (D-083): the chance each dodge/block is well timed.
const REACTION := 0.5  # TODO(tuning)
## Negligible: every simulated fight won, never dropping below this share of HP.
const NEGLIGIBLE_HP := 0.85  # TODO(tuning)
## Win rates for Low / Moderate / High; below the last is Severe.
const LOW_WINS := 0.95  # TODO(tuning)
const MODERATE_WINS := 0.6  # TODO(tuning)
const HIGH_WINS := 0.2  # TODO(tuning)


## {level: Level, wins: float (share won), hp_left: float (worst HP share left in a win)}.
## The hero is left as it was.
static func assess(hero: Hero, enemy_ids: Array[String]) -> Dictionary:
	var defs: Array[EnemyDef] = []
	for id: String in enemy_ids:
		var d := EnemyDef.load_by_id(StringName(id))
		if d:
			defs.append(d)
	var hp := hero.hp
	var wins := 0
	var worst := 1.0
	for i in SIMS:
		hero.hp = hero.max_hp()
		var b := Battle.new(hero, defs, i + 1)
		b.simulate = true
		b.bot_reaction = REACTION
		b.run_to_end()
		if b.won():
			wins += 1
			worst = minf(worst, hero.hp / maxf(hero.max_hp(), 1.0))
	hero.hp = hp
	var share := float(wins) / SIMS
	return {"level": level_for(share, worst if wins > 0 else 0.0), "wins": share, "hp_left": worst if wins > 0 else 0.0}


static func level_for(wins: float, worst_hp: float) -> Level:
	if wins >= 1.0 and worst_hp >= NEGLIGIBLE_HP:
		return Level.NEGLIGIBLE
	if wins >= LOW_WINS:
		return Level.LOW
	if wins >= MODERATE_WINS:
		return Level.MODERATE
	if wins >= HIGH_WINS:
		return Level.HIGH
	return Level.SEVERE


static func name_of(level: Level) -> String:
	return NAMES[level]
