class_name Battle
extends RefCounted
## One fight: the solo hero vs a group of enemies (D-013, D-028). Pure logic.
## - Speed timeline (D-027): each unit's next turn comes `cost / SPD` after its last.
## - Hero turns are turn-based (D-088): with manual_turns on, step() stops at a "hero_turn"
##   event and waits for hero_act / hero_use_item / hero_flee. Off (auto-battle), the hero
##   follows its default tactic. Focus is a resource spent on abilities on the hero's own
##   turn; it comes from focus_regen / focus_start / focus_max (D-060).
## - Reactions (D-081, D-083): every enemy attack on the hero is telegraphed. With
##   manual_reactions on, step() stops at an "incoming" attack; the scene starts its ring
##   (begin_incoming), forwards Dodge presses and the Block hold with explicit times, and
##   update(now) resolves the hit when the ring closes. Off (auto-battle, tests, the balance
##   script), a bot reacts with bot_reaction skill (0 = takes every hit). No passive chances.
## - Timed strikes (D-089): with manual_reactions on, a chosen attack waits for its ring
##   (begin_strike / press_strike / update). Great and Perfect presses multiply the damage;
##   a miss or no press is a normal hit. Swordplay widens the windows.
## - Riposte, elements and resistances, learn by doing (D-031).
## The scene calls step() once per turn (or run_to_end()) and shows the returned events.
## Event: {type: String, text: String, target: int (-1 = hero, else enemy index), ...}
## See docs/design/systems/combat.md.

const HERO := -1
## A hit taking this share of max HP counts as an ordinary (1.0) learning moment.
const ORDINARY_HIT := 0.1  # TODO(tuning)
## Damage rolls ±25%, so fights near a hero's limit go either way (D-051).
const DAMAGE_SPREAD := 0.25  # TODO(tuning)
## Fleeing (D-062): chance = FLEE_BASE × hero SPD / fastest enemy SPD, clamped.
## Equal SPD → 50%, twice as fast → 95%, half as fast → 25%.
const FLEE_BASE := 0.5  # TODO(tuning)
const FLEE_MIN := 0.1  # TODO(tuning)
const FLEE_MAX := 0.95  # TODO(tuning)
## Seconds the strike ring takes to close on the target: random per strike in this range,
## so a Perfect takes reading the ring, not counting a fixed beat (D-091).
const STRIKE_WINDUP_MIN := 0.55  # TODO(tuning)
const STRIKE_WINDUP_MAX := 1.05  # TODO(tuning)
## A hit at least this strong cracks a shell (D-081): Power Strike does, Attack doesn't.
const SHELL_BREAK_POWER := 2.0  # TODO(tuning)
## This many hits on a shell in one hero action crack it (D-200): Flurry's second does, so
## its last two land in full.
const SHELL_BREAK_HITS := 2  # TODO(tuning)
## The auto tactic finishes off an enemy it surely kills in this many goes before anything else
## but shells and windups (D-207).
const FINISH_WITHIN := 2  # TODO(tuning)
## Hits each enemy has taken in the hero's current action (for SHELL_BREAK_HITS).
var _action_hits: Dictionary[Combatant, int] = {}
## True while a Perfect strike's hits land: they crack shells too (D-142).
var _perfect_strike: bool = false

var hero: Hero
var hero_unit: Combatant
var enemies: Array[Combatant] = []
## Fractional: each hero turn adds the focus_regen stat (D-060). Actions cost whole points.
var focus: float = 0.0
var turn_count: int = 0
## Filled in when the battle is won: {gold: int, items: {name: count}}
var rewards: Dictionary = {}
## False for fights that can't be fled (guardians, D-062).
var allow_flee: bool = true
## The hero tries to flee on its next turn instead of acting (D-062).
var flee_pending: bool = false
## On: the hero's turns wait for the player's choice (the battle scene, D-088).
var manual_turns: bool = false
## On: enemy attacks wait for the player's reaction in real time (the battle scene).
var manual_reactions: bool = false
## Off-manual reactions: the chance a reaction is timed well (0 = never reacts). For the
## balance script's "player who reacts" model and recordings.
var bot_reaction: float = 0.0
## A technique trial's goal (D-191): reaching `goal_count` of these learning events
## ("dodged", "blocked", "parried") wins the fight. 0 = no goal.
var goal_events: PackedStringArray = []
var goal_count: int = 0
var goal_progress: int = 0
## A what-if fight (D-153, the System's threat assessment): no XP, loot, learning or rewards.
## The hero's HP still changes: the caller restores it.
## The share of the bot's well-timed strikes that are Perfect (balance sim only).
var bot_perfect_share: float = 0.3  # TODO(tuning)
var simulate: bool = false
## Dodge charges (Footwork, D-081): one per press. Fractional: each hero turn adds the
## stamina_regen stat (D-136), so they come back slowly. Presses need a whole point.
var stamina: float = 0.0
## Block charges (Shieldwork, D-081): one per blocked hit. Fractional like Stamina: each hero
## turn adds guard_regen (D-136).
var guard: float = 0.0
## The attack waiting for a reaction: {attacker, attack, impact (-1 until begun), dodge: "" |
## "ok" | "failed"}. Empty when none.
var incoming: Dictionary = {}

enum Reaction { NONE, DODGE, DODGE_FAILED, BLOCK, PERFECT_BLOCK }
enum Strike { NONE, GREAT, PERFECT }

## The hero's attack waiting for its timing press: {ability, target (Combatant or null),
## impact (-1 until begun), press (-1 until pressed)}. Empty when none.
var outgoing: Dictionary = {}

var _rng := RandomNumberGenerator.new()
var _over := false
var _won := false
var _fled := false
var _abilities: Dictionary[StringName, AbilityDef] = {}
var _statuses: Dictionary[StringName, StatusDef] = {}
## Learn-by-doing XP earned so far this fight. Given only on a victory (D-065).
var _pending_xp: Dictionary[StringName, float] = {}
## Discovery-condition counts held the same way (D-107): skill id → events.
var _pending_counts: Dictionary[StringName, int] = {}
## The hero's turn has come and waits for a choice (manual_turns).
var _awaiting_hero := false
## The Block key: held now, when it went down, when it came up (seconds, scene time).
var _block_held := false
var _block_down := -100.0
var _block_up := -100.0


## seed 0 = random.
func _init(p_hero: Hero, enemy_defs: Array[EnemyDef], p_seed: int = 0) -> void:
	hero = p_hero
	if p_seed == 0:
		_rng.randomize()
	else:
		_rng.seed = p_seed
	hero_unit = Combatant.for_hero(hero)
	var counts: Dictionary[StringName, int] = {}
	for def: EnemyDef in enemy_defs:
		counts[def.id] = counts.get(def.id, 0) + 1
	var seen: Dictionary[StringName, int] = {}
	for def: EnemyDef in enemy_defs:
		var label := def.display_name
		if counts[def.id] > 1:
			label += " " + "ABCDEFGHIJ"[seen.get(def.id, 0) % 10]
			seen[def.id] = seen.get(def.id, 0) + 1
		enemies.append(Combatant.for_enemy(def, label))
	for u: Combatant in _units():
		u.next_time = _turn_delay(u, 100.0)
	focus = minf(hero_unit.stat(&"focus_start"), max_focus())
	# Fights start partly filled (D-138): stamina_start / guard_start, up to the max.
	stamina = minf(hero_unit.stat(&"stamina_start"), max_stamina())
	guard = minf(hero_unit.stat(&"guard_start"), max_guard())


## Fractional points add up in steps like 1/3, so "a whole point" allows for rounding.
const _WHOLE := 0.999


## Whether a Dodge press is possible (the hero has Dodge, D-183, and a whole Stamina point).
func can_dodge() -> bool:
	return dodge_open() and stamina >= _WHOLE


## Whether a Block can absorb a hit (the hero has Block, D-183, and a whole Guard point).
func can_block() -> bool:
	return block_open() and guard >= block_cost() - (1.0 - _WHOLE)


## Guard a block costs: 1, plus what Sundered adds (D-202).
func block_cost() -> float:
	var cost := 1.0
	for id: StringName in hero_unit.afflictions.keys():
		var def := _status(id)
		var keep := 1.0 - (hero_unit.stat(def.tolerance) if not def.tolerance.is_empty() else 0.0)
		cost += def.block_cost * hero_unit.stacks(id) * keep  # past mastery, negative (D-209)
	return maxf(cost, 0.0)


## Blocking through a status that taxes blocks teaches its tolerance (D-209).
func _blocked_afflicted() -> Array[Dictionary]:
	for id: StringName in hero_unit.afflictions.keys():
		if _status(id).block_cost > 0.0:
			return _learn("blocked_sundered", &"", 1.0)
	return []


## Dodge opens with the Swinging Sandbags construct (D-183).
func dodge_open() -> bool:
	return hero.has_mechanic(Hero.DODGE)


## Block opens with the Brace Drill construct (D-183).
func block_open() -> bool:
	return hero.has_mechanic(Hero.BLOCK)


func max_stamina() -> int:
	return floori(hero_unit.stat(&"stamina_max") + 0.0001)


func max_guard() -> int:
	return floori(hero_unit.stat(&"guard_max") + 0.0001)


## Seconds either side of the impact that a Dodge press counts (Footwork widens it, D-083).
func dodge_window() -> float:
	return hero_unit.stat(&"dodge_window")


## Seconds either side of the impact that starting a Block counts as perfect (Parry widens it).
func perfect_block_window() -> float:
	return hero_unit.stat(&"perfect_block_window")


## Share of damage a block takes off.
func block_reduction() -> float:
	return clampf(hero_unit.stat(&"block_reduction"), 0.0, 0.95)


## A perfect block blocks more, not everything (D-139): the block reduction times
## (1 + perfect_block_bonus), capped so some damage always gets through.
const PERFECT_BLOCK_CAP := 0.9  # TODO(tuning)


func perfect_block_reduction() -> float:
	return clampf(block_reduction() * (1.0 + hero_unit.stat(&"perfect_block_bonus")), 0.0, PERFECT_BLOCK_CAP)


## Most Focus the hero can hold: the focus_max stat, whole points (D-060).
func max_focus() -> int:
	return floori(hero_unit.stat(&"focus_max") + 0.0001)


func is_over() -> bool:
	return _over


func won() -> bool:
	return _won


func fled() -> bool:
	return _fled


func can_flee() -> bool:
	return allow_flee and not _over


## Chance that a flee attempt works, from hero SPD vs the fastest enemy still standing.
func flee_chance() -> float:
	var fastest := 0.0
	for e: Combatant in _alive_enemies():
		fastest = maxf(fastest, e.stat(&"spd"))
	if fastest <= 0.0:
		return FLEE_MAX
	# Escape Artist (D-103) multiplies the chance before the cap.
	return clampf(FLEE_BASE * hero_unit.stat(&"spd") / fastest * (1.0 + hero_unit.stat(&"flee_bonus")), FLEE_MIN, FLEE_MAX)


## Asks the hero to try to flee on its next turn (or cancels the request).
func request_flee(on: bool = true) -> void:
	flee_pending = on and can_flee()


## Abilities the hero can use right now ("attack" plus any unlocked by skills).
func hero_abilities() -> Array[AbilityDef]:
	var out: Array[AbilityDef] = []
	var basic := _ability(&"attack")
	if basic:
		out.append(basic)
	for id: StringName in hero.abilities.ids():
		var a := _ability(id)
		if a and _usable(a):
			out.append(a)
	return out


## Focus abilities wait until the hero's Focus is open (D-178, arc 2).
func _usable(a: AbilityDef) -> bool:
	return a.focus_cost <= 0 or hero.has_mechanic(Hero.FOCUS)


## The hero has the ability and enough Focus for it.
func can_use(ability_id: StringName) -> bool:
	var a := _ability(ability_id)
	return not _over and a != null and focus >= a.focus_cost - 0.0001 and _usable(a) \
		and (ability_id == &"attack" or hero.abilities.has(ability_id))


func is_awaiting_hero() -> bool:
	return _awaiting_hero and not _over


## Units in turn order for the next `count` turns (the timeline preview).
func preview(count: int) -> Array[Combatant]:
	var times: Dictionary[Combatant, float] = {}
	for u: Combatant in _units():
		if u.is_alive():
			times[u] = u.next_time
	var out: Array[Combatant] = []
	while out.size() < count and not times.is_empty():
		var next := _earliest(times)
		out.append(next)
		times[next] += _turn_delay(next, _expected_cost(next))
	return out


## Runs one turn of whoever is next. Returns what happened. While an attack is incoming
## (manual reactions), nothing happens until update() resolves it.
func step() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if _over or has_incoming() or has_outgoing() or _awaiting_hero:
		return events
	var times: Dictionary[Combatant, float] = {}
	for u: Combatant in _units():
		if u.is_alive():
			times[u] = u.next_time
	var actor := _earliest(times)
	turn_count += 1
	var cost := 100.0
	# Statuses tick at the start of the unit's own turn (D-204); one that kills ends the turn there.
	events.append_array(_tick_afflictions(actor))
	if not actor.is_alive():
		actor.next_time += _turn_delay(actor, cost)
		events.append_array(_check_end())
		return events
	if actor.is_hero:
		focus = minf(focus + hero_unit.stat(&"focus_regen"), max_focus())
		stamina = minf(stamina + hero_unit.stat(&"stamina_regen"), max_stamina())
		guard = minf(guard + hero_unit.stat(&"guard_regen"), max_guard())
		if flee_pending:
			events.append_array(_try_flee())
		elif manual_turns:
			# Turn-based (D-088): wait for the player's choice.
			_awaiting_hero = true
			events.append(_event("hero_turn", "", HERO))
			return events
		elif _should_wait():
			events.append_array(_wait())
		else:
			var ability := _choose_hero_ability()
			cost = ability.cost
			events.append_array(_spend_focus(ability))
			var t := _auto_target(ability)
			_action_hits.clear()
			for i in maxi(ability.hits, 1):  # each hit timed on its own (D-200)
				if _alive_enemies().is_empty():
					break
				events.append_array(_hero_act(ability, t, strike_mult(_bot_strike())))
			_action_hits.clear()
	else:
		events.append_array(_enemy_act(actor))
		events.append_array(_end_enemy_turn(actor))
	actor.next_time += _turn_delay(actor, cost)
	events.append_array(_check_end())
	return events


## The hero's turn (manual_turns): uses an ability on the enemy at `target` (an index into
## enemies; -1 or a defeated one = the weakest). Focus is spent here (D-088).
func hero_act(ability_id: StringName, target: int = -1) -> Array[Dictionary]:
	if not is_awaiting_hero() or not can_use(ability_id):
		return []
	var ability := _ability(ability_id)
	var t: Combatant = enemies[target] if target >= 0 and target < enemies.size() else null
	var events := _spend_focus(ability)
	_action_hits.clear()
	if manual_reactions:
		# Timed strike (D-089): wait for the ring and the press. One ring per hit (D-200).
		_awaiting_hero = false
		events.append(_arm_strike(ability, t, maxi(ability.hits, 1) - 1))
		return events
	for i in maxi(ability.hits, 1):
		if _alive_enemies().is_empty():
			break
		events.append_array(_hero_act(ability, t))
	_action_hits.clear()
	events.append_array(_end_hero_turn(ability.cost))
	return events


## Sets up the next timed strike of `ability` and returns its "striking" event.
func _arm_strike(ability: AbilityDef, t: Combatant, hits_left: int) -> Dictionary:
	outgoing = {"ability": ability, "target": t, "impact": -1.0, "press": -1.0, "hits_left": hits_left,
		"windup": _rng.randf_range(STRIKE_WINDUP_MIN, STRIKE_WINDUP_MAX) / maxf(ability.ring_speed, 0.1)}
	var e := _event("striking", "", HERO)
	e["target_index"] = enemies.find(t) if t and t.is_alive() else enemies.find(_weakest_enemy())
	return e


## Hits still to come after the waiting strike (a Flurry's rings, D-200).
func strike_hits_left() -> int:
	return int(outgoing.get("hits_left", 0))


## The hero's turn on its default tactic (auto-battle switched on mid-turn, recordings).
func hero_auto_turn() -> Array[Dictionary]:
	if not is_awaiting_hero():
		return []
	if _should_wait():
		return hero_wait()
	var ability := _choose_hero_ability()
	return hero_act(ability.id, enemies.find(_auto_target(ability)))


func can_use_item(item_id: StringName) -> bool:
	return not _over and hero.inventory.count(item_id) > 0


## The hero's turn: uses a consumable. It takes the turn and costs no Focus (D-088).
func hero_use_item(item_id: StringName) -> Array[Dictionary]:
	if not is_awaiting_hero() or not can_use_item(item_id):
		return []
	hero.hp = hero_unit.hp
	var healed := hero.inventory.use(item_id, hero)
	if healed < 0.0:
		return []
	hero_unit.hp = hero.hp
	var def := ItemDef.load_by_id(item_id)
	var e := _event("item", "%s uses a %s and recovers %d HP." % [hero_unit.display_name, def.display_name, int(healed)], HERO)
	e["heal"] = healed
	var events: Array[Dictionary] = [e]
	# Field Medicine (D-103): healing in a fight teaches it; a bigger heal teaches more.
	if healed > 0.0:
		events.append_array(_learn("healed", &"", _significance(healed, hero_unit)))
	events.append_array(_end_hero_turn(100.0))
	return events


## The hero's turn: Wait (D-109). Skips the turn and does nothing else.
func hero_wait() -> Array[Dictionary]:
	if not is_awaiting_hero():
		return []
	var events := _wait()
	events.append_array(_end_hero_turn(100.0))
	return events


## Waiting: puts out what a stop puts out (Burning, D-201), else just passes.
func _wait() -> Array[Dictionary]:
	for id: StringName in hero_unit.afflictions.keys():
		if _status(id).wait_clears:
			hero_unit.cure(id)
			return [_event("cured", "%s stops and puts out the flames." % hero_unit.display_name, HERO)]
	return [_event("wait", "%s waits." % hero_unit.display_name, HERO)]


## The default tactic waits to put out a burn with 2+ turns still to run, once below half
## HP (D-201): against enemies that burn every turn, waiting each time would never attack.
func _should_wait() -> bool:
	if hero_unit.hp > hero_unit.max_hp() * 0.5:  # TODO(tuning)
		return false
	for id: StringName in hero_unit.afflictions.keys():
		if _status(id).wait_clears and hero_unit.affliction_turns(id) >= 2:
			return true
	return false


## The hero's turn: a flee attempt (D-062). On a failure the turn is spent.
func hero_flee() -> Array[Dictionary]:
	if not is_awaiting_hero() or not can_flee():
		return []
	var events := _try_flee()
	events.append_array(_end_hero_turn(100.0))
	return events


func _end_hero_turn(cost: float) -> Array[Dictionary]:
	_awaiting_hero = false
	hero_unit.next_time += _turn_delay(hero_unit, cost)
	return _check_end()


func _spend_focus(ability: AbilityDef) -> Array[Dictionary]:
	if ability.focus_cost <= 0:
		return []
	focus -= ability.focus_cost
	return _learn("spent_focus", &"", ability.focus_cost)


## Steps until the fight ends (full auto). Returns all events.
## Share of the enemies' total HP still standing (1.0 = untouched, 0.0 = all defeated).
## The defeat screen shows it, and Explorer keeps the best try per fight (D-051).
func enemy_hp_left() -> float:
	var left := 0.0
	var total := 0.0
	for e: Combatant in enemies:
		left += maxf(e.hp, 0.0)
		total += e.max_hp()
	return left / total if total > 0.0 else 0.0


## Skipping to the end gives up reacting: a waiting attack lands, and the rest run on auto.
func run_to_end(max_turns: int = 2000) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	manual_reactions = false
	manual_turns = false
	if has_incoming():
		events.append_array(_land_incoming(Reaction.NONE))
	if is_awaiting_hero():
		events.append_array(hero_auto_turn())
	if has_outgoing():
		events.append_array(_land_strike(Strike.NONE))
	while not _over and max_turns > 0:
		events.append_array(step())
		max_turns -= 1
	return events


# --- timed strikes (D-089) -----------------------------------------------------

func has_outgoing() -> bool:
	return not outgoing.is_empty()


## The enemy the waiting strike will hit (index into enemies), or -1.
func strike_target_index() -> int:
	if not has_outgoing():
		return -1
	var t: Combatant = outgoing["target"]
	if t == null or not t.is_alive():
		t = _weakest_enemy()
	return enemies.find(t)


## Seconds either side of the impact for a Great / Perfect strike (Swordplay widens them).
func strike_window() -> float:
	return hero_unit.stat(&"strike_window")


func perfect_strike_window() -> float:
	return hero_unit.stat(&"perfect_strike_window")


## Starts the strike ring at scene time `now`.
func begin_strike(now: float) -> void:
	if has_outgoing() and float(outgoing["impact"]) < 0.0:
		outgoing["impact"] = now + strike_windup()


## This strike's ring time (0 if none waits).
func strike_windup() -> float:
	return float(outgoing.get("windup", 0.0))


func strike_progress(now: float) -> float:
	if not has_outgoing() or float(outgoing["impact"]) < 0.0:
		return 0.0
	return clampf(1.0 - (float(outgoing["impact"]) - now) / maxf(strike_windup(), 0.001), 0.0, 1.0)


## The strike key. Only the first press counts.
func press_strike(now: float) -> void:
	if has_outgoing() and float(outgoing["impact"]) >= 0.0 and float(outgoing["press"]) < 0.0:
		outgoing["press"] = now


## Damage multiplier for a strike graded `grade`: 1 + the hero's great_strike_bonus /
## perfect_strike_bonus stat (base +20% / +50%; Precision raises them, D-100).
func strike_mult(grade: Strike) -> float:
	match grade:
		Strike.PERFECT:
			return 1.0 + hero_unit.stat(&"perfect_strike_bonus")
		Strike.GREAT:
			return 1.0 + hero_unit.stat(&"great_strike_bonus")
	return 1.0


## How a press at `press` grades against an impact at `impact`.
func grade_strike(press: float, impact: float) -> Strike:
	if press < 0.0:
		return Strike.NONE
	var d := absf(press - impact)
	if d <= perfect_strike_window():
		return Strike.PERFECT
	if d <= strike_window():
		return Strike.GREAT
	return Strike.NONE


func _update_strike(now: float) -> Array[Dictionary]:
	var impact: float = outgoing["impact"]
	if impact < 0.0:
		return []
	var press: float = outgoing["press"]
	# A press strikes at once, graded against the impact (D-092). Without one, the hit lands
	# once the late-press window has passed.
	if press < 0.0 and now < impact + strike_window():
		return []
	return _land_strike(grade_strike(press, impact))


func _land_strike(grade: Strike) -> Array[Dictionary]:
	var ability: AbilityDef = outgoing["ability"]
	var target: Combatant = outgoing["target"]
	var pressed := float(outgoing["press"]) >= 0.0
	var hits_left := int(outgoing.get("hits_left", 0))
	outgoing = {}
	var events := _strike_events(ability, target, grade)
	# A mistimed press still teaches Precision a little (D-101); no press teaches nothing.
	if pressed and grade == Strike.NONE:
		events.append_array(_learn("struck_missed", &"", 1.0))
	if hits_left > 0 and not _alive_enemies().is_empty():
		# A Flurry's next ring (D-200): the same target while it stands, else the weakest.
		events.append(_arm_strike(ability, target if target and target.is_alive() else null, hits_left - 1))
	else:
		_action_hits.clear()
		events.append_array(_end_hero_turn(ability.cost))
	return events


func _strike_events(ability: AbilityDef, target: Combatant, grade: Strike) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	match grade:
		Strike.PERFECT:
			events.append(_event("strike_perfect", "Perfect strike!", HERO))
		Strike.GREAT:
			events.append(_event("strike_great", "Great strike!", HERO))
	_perfect_strike = grade == Strike.PERFECT
	events.append_array(_hero_act(ability, target, strike_mult(grade)))
	_perfect_strike = false
	# Learning rolls after the hit, so a graded strike doesn't shift the damage roll.
	if grade != Strike.NONE:
		events.append_array(_learn("struck_perfect" if grade == Strike.PERFECT else "struck_great", &"", 1.0))
	return events


## Off-manual strikes: the reaction bot times a strike well with chance bot_reaction;
## bot_perfect_share of those are Perfect (by default the same split as its blocks).
func _bot_strike() -> Strike:
	if bot_reaction <= 0.0 or _rng.randf() >= bot_reaction:
		return Strike.NONE
	return Strike.PERFECT if _rng.randf() < bot_perfect_share else Strike.GREAT


# --- reactions (D-081, D-083) -------------------------------------------------

func has_incoming() -> bool:
	return not incoming.is_empty()


## Starts the waiting attack's ring at scene time `now`. The hit lands at now + windup.
func begin_incoming(now: float) -> void:
	if has_incoming() and float(incoming["impact"]) < 0.0:
		incoming["impact"] = now + (incoming["attack"] as AttackDef).windup


## The ring's progress, 0 when it starts to 1 at the impact.
func incoming_progress(now: float) -> float:
	if not has_incoming() or float(incoming["impact"]) < 0.0:
		return 0.0
	var windup := (incoming["attack"] as AttackDef).windup
	return clampf(1.0 - (float(incoming["impact"]) - now) / maxf(windup, 0.001), 0.0, 1.0)


## The Dodge key. Costs 1 Stamina, timed or not. In the window around the impact the
## attack misses; outside it the dodge fails and the hit lands in full (no second try).
## " (Magic)" after a magic attack's name in the log (D-215): it can't be dodged, so block.
static func _magic_tag(attack: AttackDef) -> String:
	return " (Magic)" if attack.type == AttackDef.Type.MAGIC else ""


## Whether the attack on its way is magic (D-215): Dodge can't touch it.
func incoming_is_magic() -> bool:
	return has_incoming() and (incoming["attack"] as AttackDef).type == AttackDef.Type.MAGIC


func press_dodge(now: float) -> Array[Dictionary]:
	if not has_incoming() or float(incoming["impact"]) < 0.0 or incoming["dodge"] != "" or not dodge_open():
		return []
	if not can_dodge():
		return [_event("no_stamina", "Out of Stamina!", HERO)]
	if (incoming["attack"] as AttackDef).type == AttackDef.Type.MAGIC:
		return [_event("no_stamina", "Magic can't be dodged!", HERO)]
	stamina -= 1.0
	incoming["dodge"] = "ok" if absf(now - float(incoming["impact"])) <= dodge_window() else "failed"
	return []


## The Block key, held or released at scene time `now`.
func set_block(held: bool, now: float) -> void:
	if held and not block_open():
		return  # no Block yet (D-183): the key does nothing, and nothing shows a guard
	if held == _block_held:
		return
	_block_held = held
	if held:
		_block_down = now
	else:
		_block_up = now


## True while the Block key is held.
func is_blocking() -> bool:
	return _block_held


## Resolves the waiting attack once its ring has closed (plus the late-press grace).
func update(now: float) -> Array[Dictionary]:
	if has_outgoing():
		return _update_strike(now)
	if not has_incoming() or float(incoming["impact"]) < 0.0:
		return []
	var impact: float = incoming["impact"]
	var grace := 0.0 if incoming["dodge"] != "" else maxf(dodge_window(), perfect_block_window())
	if now < impact + grace:
		return []
	return _land_incoming(_judge(impact))


## What the player's input amounts to for an attack landing at `impact`.
func _judge(impact: float) -> Reaction:
	match String(incoming["dodge"]):
		"ok":
			return Reaction.DODGE
		"failed":
			return Reaction.DODGE_FAILED
	if not can_block():
		return Reaction.NONE
	var started_near := absf(_block_down - impact) <= perfect_block_window()
	var held_at_impact := _block_down <= impact and (_block_held or _block_up > impact)
	if started_near and (held_at_impact or _block_down > impact):
		return Reaction.PERFECT_BLOCK  # magic too (D-218), without the Riposte
	if held_at_impact:
		return Reaction.BLOCK
	return Reaction.NONE


func _land_incoming(reaction: Reaction) -> Array[Dictionary]:
	var attacker: Combatant = incoming["attacker"]
	var attack: AttackDef = incoming["attack"]
	var combo: AttackDef = incoming.get("combo", attack)
	var hit_index: int = incoming.get("hit", 0)
	var hits_left: int = incoming.get("hits_left", 0)
	var impact: float = incoming["impact"]
	incoming = {}
	var events := _resolve_attack(attacker, attack, reaction)
	events.append_array(_check_end())
	if hits_left > 0 and not _over and attacker.is_alive():
		var next := combo.hit(hit_index + 1)
		if manual_reactions:
			# A combo's next hit: its ring starts as the last one closes. A mixed combo (D-219)
			# names each hit; a plain one says "again".
			incoming = {"attacker": attacker, "attack": next, "combo": combo, "hit": hit_index + 1,
				"impact": maxf(impact, 0.0) + next.windup, "dodge": "", "hits_left": hits_left - 1}
			var text := "%s's %s!%s" if not combo.sequence.is_empty() else "%s's %s again!%s"
			var e := _event("incoming", text % [attacker.display_name, next.display_name, _magic_tag(next)], _index_of(attacker))
			e["windup"] = next.windup
			events.append(e)
		else:
			for i in hits_left:
				if _over:
					break
				var later := combo.hit(hit_index + 1 + i)
				events.append_array(_resolve_attack(attacker, later, _bot_reaction(later)))
				events.append_array(_check_end())
	return events


## Off-manual reactions: the bot dodges while it has Stamina, then blocks with Guard. Each
## reaction is well timed with chance bot_reaction; a well-timed block is perfect 30% of the time.
func _bot_reaction(attack: AttackDef) -> Reaction:
	if bot_reaction <= 0.0:
		return Reaction.NONE
	# Stage 4's lessons (D-202, D-209): block while a dodge would cost HP (bleeding), but dodge
	# an attack that would tax every block after it (sundering).
	var bleeding := false
	for id: StringName in hero_unit.afflictions.keys():
		bleeding = bleeding or _status(id).dodge_share > 0.0
	var sunders := not attack.inflicts.is_empty() and _status(attack.inflicts).block_cost > 0.0
	if bleeding and not sunders and can_block():
		var sure := _rng.randf() < bot_reaction
		return Reaction.PERFECT_BLOCK if sure and _rng.randf() < 0.3 \
			else (Reaction.BLOCK if sure else Reaction.NONE)
	if can_dodge() and attack.type != AttackDef.Type.MAGIC:
		stamina -= 1.0
		return Reaction.DODGE if _rng.randf() < bot_reaction else Reaction.DODGE_FAILED
	if can_block():
		var good := _rng.randf() < bot_reaction
		return Reaction.PERFECT_BLOCK if good and _rng.randf() < 0.3 \
			else (Reaction.BLOCK if good else Reaction.NONE)
	return Reaction.NONE


## An enemy attack on the hero, after the reaction is known.
func _resolve_attack(attacker: Combatant, attack: AttackDef, reaction: Reaction) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var what := "%s's %s" % [attacker.display_name, attack.display_name]
	match reaction:
		Reaction.DODGE:
			events.append(_event("dodge", "%s dodges %s!" % [hero_unit.display_name, what], HERO))
			events.append_array(_learn("dodged", attack.damage_type, 1.0))
			events.append_array(_dodge_costs())
			return events
		Reaction.PERFECT_BLOCK:
			events.append_array(_blocked_afflicted())
			guard = maxf(guard - block_cost(), 0.0)
			# Most of the hit is stopped, not all of it (D-139).
			var parried := _hit(attacker, hero_unit, attack.power * (1.0 - perfect_block_reduction()), attack.type,
				attack.damage_type, attack.display_name)
			for e: Dictionary in parried:
				if e["type"] == "hit":
					e["type"] = "parry"
					e["text"] = "Perfect block! " + String(e["text"])
			events.append_array(parried)
			events.append_array(_inflict(hero_unit, attack))
			events.append_array(_learn("parried", attack.damage_type, 1.0))
			# Steady Guard (Parry 50, D-079): a parry steadies you, giving Focus.
			var steady := hero_unit.stat(&"parry_focus")
			if steady > 0.0:
				focus = minf(focus + steady, max_focus())
			# No counter to a spell (D-218): Riposte answers physical attacks only.
			if hero.traits.has(&"riposte") and attacker.is_alive() and attack.type != AttackDef.Type.MAGIC:
				events.append(_event("riposte", "Riposte!", HERO))
				events.append_array(_hit(hero_unit, attacker, 1.0, AttackDef.Type.WEAPON,
					hero.attack_damage_type, "riposte"))
			return events
		Reaction.BLOCK:
			guard = maxf(guard - block_cost(), 0.0)
			var blocked := _hit(attacker, hero_unit, attack.power * (1.0 - block_reduction()), attack.type,
				attack.damage_type, attack.display_name)
			for e: Dictionary in blocked:
				if e["type"] == "hit":
					e["type"] = "block"
					e["text"] = "Blocked! " + String(e["text"])
			events.append_array(blocked)
			events.append_array(_inflict(hero_unit, attack))
			events.append_array(_learn("blocked", attack.damage_type, 1.0))
			events.append_array(_blocked_afflicted())
			return events
		Reaction.DODGE_FAILED:
			events.append(_event("dodge_failed", "Mistimed!", HERO))
			# Every attempt teaches Evasion a little (D-101). Rolled after the hit below.
			var after := _hit(attacker, hero_unit, attack.power, attack.type, attack.damage_type, attack.display_name)
			after.append_array(_inflict(hero_unit, attack))
			after.append_array(_learn("dodge_failed", attack.damage_type, 1.0))
			after.append_array(_dodge_costs())
			events.append_array(after)
			return events
	events.append_array(_hit(attacker, hero_unit, attack.power, attack.type, attack.damage_type, attack.display_name))
	events.append_array(_inflict(hero_unit, attack))
	return events


# --- lingering statuses (D-201) ----------------------------------------------

## The status `attack` leaves on `target`, if any (it must still stand).
func _inflict(target: Combatant, attack: AttackDef) -> Array[Dictionary]:
	if attack.inflicts.is_empty() or not target.is_alive():
		return []
	var def := _status(attack.inflicts)
	if def == null:
		return []
	target.afflict(def)
	var n := target.stacks(def.id)
	var text := "%s is %s!" % [target.display_name, def.display_name.to_lower()]
	if n > 1:
		text += " (%d)" % n
	var e := _event("afflicted", text, _index_of(target))
	e["status"] = def.id
	return [e]


## Start of `u`'s own turn (D-204): each affliction ticks (damage per stack, typed), then counts down.
func _tick_afflictions(u: Combatant) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	for id: StringName in u.afflictions.keys():
		var def := _status(id)
		if def.tick_share > 0.0 and u.is_alive():
			events.append_array(_status_damage(u, def, def.tick_share * u.stacks(id)))
	u.tick_afflictions()
	if not u.is_alive():
		events.append(_event("defeated", "%s is defeated!" % u.display_name, _index_of(u)))
	return events


## Bleeding (D-201): each dodge attempt opens the wounds.
func _dodge_costs() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	for id: StringName in hero_unit.afflictions.keys():
		var def := _status(id)
		if def.dodge_share > 0.0 and hero_unit.is_alive():
			events.append_array(_status_damage(hero_unit, def, def.dodge_share * hero_unit.stacks(id)))
	return events


## A status's damage: `share` of max HP, less the resistance to its type (D-102). Past 100%
## an element heals instead (D-038). Taking it trains that resistance like any hit.
func _status_damage(u: Combatant, def: StatusDef, share: float) -> Array[Dictionary]:
	var resist := u.stat(DamageTypes.resist_stat(def.damage_type))
	if DamageTypes.is_physical(def.damage_type):
		resist = minf(resist, 1.0)
	var amount := u.max_hp() * share * (1.0 - resist)
	var ui := _index_of(u)
	if amount < 0.0:
		var healed := minf(maxf(roundf(-amount), 1.0), u.max_hp() - u.hp)
		u.hp += healed
		var h := _event("status_heal", "%s: %s recovers %d HP." % [def.display_name, u.display_name, int(healed)], ui)
		h["heal"] = healed
		h["status"] = def.id
		return [h]
	if resist >= 1.0:
		return []
	var damage := maxf(roundf(amount), 1.0)
	u.hp = maxf(u.hp - damage, 0.0)
	var e := _event("status_tick", "%s: %s takes %d damage." % [def.display_name, u.display_name, int(damage)], ui)
	e["damage"] = damage
	e["status"] = def.id
	e["damage_type"] = def.damage_type
	var events: Array[Dictionary] = [e]
	if u.is_hero:
		events.append_array(_learn("took_damage", def.damage_type, _significance(damage, u)))
	return events


func _status(id: StringName) -> StatusDef:
	if not _statuses.has(id):
		_statuses[id] = StatusDef.load_by_id(id)
	return _statuses[id]


# --- turns ------------------------------------------------------------------

## The hero's turn is a flee attempt (D-062). On a failure the turn is spent.
func _try_flee() -> Array[Dictionary]:
	flee_pending = false
	var chance := flee_chance()
	if _rng.randf() < chance:
		_over = true
		_fled = true
		var events: Array[Dictionary] = [_event("fled", "%s escapes!" % hero_unit.display_name, HERO)]
		# Escape Artist (D-103), and a fled fight teaches like a won one; only losses don't.
		events.append_array(_learn("fled", &"", 1.0))
		events.append_array(_apply_learning())
		return events
	var failed: Array[Dictionary] = [_event("flee_failed", "%s tries to flee, but can't get away!" % hero_unit.display_name, HERO)]
	failed.append_array(_learn("flee_failed", &"", 1.0))
	return failed


## Default tactic (auto-battle, until the tactics editor; D-190, D-200), as Focus allows:
## Flurry a shelled enemy (else Power Strike it), interrupt a windup with Power Strike, Cleave
## 2+ enemies, then Power Strike or Flurry a lone one, else Attack.
func _choose_hero_ability() -> AbilityDef:
	if _shelled_enemy():
		for id: StringName in [&"flurry", &"power_strike"]:
			if can_use(id):
				return _ability(id)
	if _winding_enemy() and can_use(&"power_strike"):
		return _ability(&"power_strike")
	if _alive_enemies().size() >= 2 and can_use(&"cleave"):
		return _ability(&"cleave")
	for id: StringName in [&"power_strike", &"flurry"]:
		if can_use(id):
			return _ability(id)
	return _ability(&"attack")


## A living enemy winding up a heavy attack, or null.
func _winding_enemy() -> Combatant:
	for e: Combatant in _alive_enemies():
		if e.winding_attack:
			return e
	return null


## The default tactic's target (D-190): Power Strike goes to a shell; otherwise a summoner
## first, then the weakest enemy without a shell, then the weakest.
func _auto_target(ability: AbilityDef) -> Combatant:
	if ability.id in [&"flurry", &"power_strike"] and _shelled_enemy():
		return _shelled_enemy()
	if ability.interrupts and _winding_enemy():
		return _winding_enemy()
	# Finish off an enemy this action surely kills within two goes (D-207): the fewest goes, then
	# the most dangerous. One fewer attacker beats chipping at a summoner (a Rot Wisp beside a
	# Rotcaller).
	var quick: Combatant = null
	var quick_goes := FINISH_WITHIN + 1
	for e: Combatant in _alive_enemies():
		var goes := _goes_to_kill(ability, e)
		if goes < quick_goes or (goes == quick_goes and quick and e.stat(&"atk") > quick.stat(&"atk")):
			quick = e
			quick_goes = goes
	if quick:
		return quick
	var open: Array[Combatant] = []
	for e: Combatant in _alive_enemies():
		if e.enemy_def.is_summoner():
			return e
		if not e.has_status(&"shelled"):
			open.append(e)
	var best: Combatant = null
	for e: Combatant in open:
		if best == null or e.hp < best.hp:
			best = e
	return best if best else _weakest_enemy()


## How many uses of `ability` surely kill `e`, at the low end of the damage spread (a shell
## counted): FINISH_WITHIN + 1 or more means "not soon".
func _goes_to_kill(ability: AbilityDef, e: Combatant) -> int:
	var per_hit := _damage_base(hero_unit, e, ability.power, hero.attack_damage_type) * (1.0 - DAMAGE_SPREAD)
	if e.has_status(&"shelled"):
		per_hit *= 1.0 - e.shell_reduction
	var per_go := per_hit * maxi(ability.hits, 1)
	if per_go <= 0.0:
		return FINISH_WITHIN + 1
	return ceili(e.hp / per_go)


## A living enemy with its shell up (a summoner first), or null.
func _shelled_enemy() -> Combatant:
	var found: Combatant = null
	for e: Combatant in _alive_enemies():
		if e.has_status(&"shelled") and (found == null or e.enemy_def.is_summoner()):
			found = e
	return found


func _hero_act(ability: AbilityDef, target: Combatant = null, mult: float = 1.0) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var targets: Array[Combatant] = []
	if ability.target == AbilityDef.Target.ALL:
		targets = _alive_enemies()
	elif target and target.is_alive():
		targets.append(target)
	else:
		var weakest := _weakest_enemy()
		if weakest:
			targets.append(weakest)
	if ability.id != &"attack" and _action_hits.is_empty():  # once, not per Flurry hit
		events.append(_event("ability", "%s uses %s!" % [hero_unit.display_name, ability.display_name], HERO))
	# The hero's fixed sword (D-118): weapon attacks of its damage type.
	var type := AttackDef.Type.WEAPON
	var damage_type := hero.attack_damage_type
	for t: Combatant in targets:
		_action_hits[t] = _action_hits.get(t, 0) + 1
		var winding := t.winding_attack
		events.append_array(_hit(hero_unit, t, ability.power * mult, type, damage_type, ability.display_name))
		if ability.interrupts and winding and t.is_alive():
			# Interrupted (D-200): the heavy attack it was winding up is lost.
			t.winding_attack = null
			t.statuses.erase(&"winding_up")
			events.append(_event("interrupted", "%s's %s is broken off!" % [t.display_name, winding.display_name],
				_index_of(t)))
	return events


func _enemy_act(actor: Combatant) -> Array[Dictionary]:
	actor.turns_taken += 1
	if _should_summon(actor):
		actor.summons_done += 1
		return _summon(actor)
	if _should_summon_again(actor):
		return _summon(actor)
	var attack: AttackDef
	if actor.winding_attack:
		# The heavy attack it wound up last turn.
		attack = actor.winding_attack
		actor.winding_attack = null
		actor.statuses.erase(&"winding_up")
	else:
		var attacks := actor.attack_pool()
		attack = attacks[_rng.randi_range(0, attacks.size() - 1)] if not attacks.is_empty() \
				else AttackDef.make("Attack", AttackDef.Type.NATURAL)
		if attack.heavy:
			# Heavy (D-081): this turn is the windup, next turn the hit.
			actor.winding_attack = attack
			actor.statuses[&"winding_up"] = -1
			return [_event("winding_up", "%s gathers itself for %s!" % [actor.display_name, attack.display_name],
				_index_of(actor))]
	var hits_left := attack.hit_count() - 1
	var first := attack.hit(0)
	if manual_reactions:
		# Telegraphed (D-081): wait for the scene to run the ring and the player to react.
		# "attack" is the hit on its way (a mixed combo's own entry, D-219); "combo" the whole.
		incoming = {"attacker": actor, "attack": first, "combo": attack, "hit": 0, "impact": -1.0, "dodge": "",
			"hits_left": hits_left}
		var e := _event("incoming", "%s's %s!%s" % [actor.display_name, first.display_name, _magic_tag(first)], _index_of(actor))
		e["windup"] = first.windup
		return [e]
	var events := _resolve_attack(actor, first, _bot_reaction(first))
	for i in hits_left:
		if not hero_unit.is_alive():
			break
		var next := attack.hit(i + 1)
		events.append_array(_resolve_attack(actor, next, _bot_reaction(next)))
	return events


## End of an enemy's turn: timed statuses count down. A cracked shell grows back.
func _end_enemy_turn(actor: Combatant) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	for id: StringName in actor.tick_statuses():
		if id == &"cracked" and actor.shell_reduction > 0.0:
			actor.statuses[&"shelled"] = -1
			events.append(_event("status", "%s's shell hardens again." % actor.display_name, _index_of(actor)))
	return events


func _should_summon(actor: Combatant) -> bool:
	var def := actor.enemy_def
	if def.summon_id.is_empty() or actor.summons_done >= def.summon_at.size():
		return false
	return actor.hp <= actor.max_hp() * def.summon_at[actor.summons_done]


## A summoner (D-190): on its first turn and every `summon_every` turns after, while fewer
## than `summon_cap` of its summons stand.
func _should_summon_again(actor: Combatant) -> bool:
	var def := actor.enemy_def
	if def.summon_every <= 0 or def.summon_id.is_empty() or (actor.turns_taken - 1) % def.summon_every != 0:
		return false
	var standing := 0
	for e: Combatant in _alive_enemies():
		if e.enemy_def.id == def.summon_id:
			standing += 1
	return standing < def.summon_cap


## The actor's turn calls in allies (D-058). They join the timeline a normal turn later.
## A phase (D-219) names its own summon and count.
func _summon(actor: Combatant, summon_id: StringName = &"", count: int = -1) -> Array[Dictionary]:
	if summon_id.is_empty():
		summon_id = actor.enemy_def.summon_id
	if count < 0:
		count = actor.enemy_def.summon_count
	var def := EnemyDef.load_by_id(summon_id)
	if def == null:
		push_error("Unknown summon: %s" % summon_id)
		return []
	var same := 0
	for e: Combatant in enemies:
		if e.enemy_def.id == def.id:
			same += 1
	var names: PackedStringArray = []
	for i in count:
		var label := def.display_name
		if same + count > 1:
			label += " " + "ABCDEFGHIJKLMNOPQRSTUVWXYZ"[(same + i) % 26]
		var u := Combatant.for_enemy(def, label)
		u.next_time = actor.next_time + _turn_delay(u, 100.0)
		enemies.append(u)
		names.append(label)
	return [_event("summon", "%s calls in %s!" % [actor.display_name, ", ".join(names)], _index_of(actor))]


## One attack from `attacker` on `target`: dodge, then parry (+ riposte), then damage.
func _hit(attacker: Combatant, target: Combatant, power: float, type: AttackDef.Type,
		damage_type: StringName, attack_name: String) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var what := "%s's %s" % [attacker.display_name, attack_name]
	var ti := _index_of(target)
	if type != AttackDef.Type.MAGIC and _has_defense(target, &"dodge") \
			and _rng.randf() < target.stat(&"dodge_chance"):
		events.append(_event("dodge", "%s dodges %s!" % [target.display_name, what], ti))
		if target.is_hero:
			events.append_array(_learn("dodged", damage_type, 1.0))
		return events
	if type == AttackDef.Type.WEAPON and _has_defense(target, &"parry") \
			and _rng.randf() < target.stat(&"parry_chance"):
		events.append(_event("parry", "%s parries %s!" % [target.display_name, what], ti))
		if target.is_hero:
			events.append_array(_learn("parried", damage_type, 1.0))
			# Steady Guard (Parry 50, D-079): a parry steadies you, giving Focus.
			var steady := hero_unit.stat(&"parry_focus")
			if steady > 0.0:
				focus = minf(focus + steady, max_focus())
			if hero.traits.has(&"riposte") and attacker.is_alive():
				events.append(_event("riposte", "Riposte!", HERO))
				events.append_array(_hit(hero_unit, attacker, 1.0, AttackDef.Type.WEAPON,
					hero.attack_damage_type, "riposte"))
		return events
	var damage := _damage(attacker, target, power, damage_type, type == AttackDef.Type.MAGIC)
	if target.has_status(&"shelled"):
		if power >= SHELL_BREAK_POWER - 0.0001 or (attacker.is_hero and _perfect_strike) \
				or (attacker.is_hero and _action_hits.get(target, 0) >= SHELL_BREAK_HITS):
			# The cracking hit lands in full.
			target.statuses.erase(&"shelled")
			target.statuses[&"cracked"] = target.enemy_def.shell_crack_turns
			events.append(_event("status", "%s's shell cracks!" % target.display_name, ti))
		elif damage > 0.0:
			damage = maxf(roundf(damage * (1.0 - target.shell_reduction)), 1.0)
	# Enemy weakness tiers (D-112): the hero's typed hits on enemies carry the tier, which
	# also reveals it (the scene records it as known).
	var tier := &""
	var reveals := attacker.is_hero and not target.is_hero and target.enemy_def != null \
		and DamageTypes.is_known(damage_type)
	if reveals:
		var r := target.stat(DamageTypes.resist_stat(damage_type))
		tier = DamageTypes.tier_of(minf(r, 1.0) if DamageTypes.is_physical(damage_type) else r)
	if damage < 0.0:
		# Resistance above 100%: the element heals instead (D-038).
		var healed := minf(-damage, target.max_hp() - target.hp)
		target.hp += healed
		var absorb := _event("absorb", "%s absorbs %s's %s and recovers %d HP!" % [
			target.display_name, attacker.display_name, damage_type, int(healed)], ti)
		absorb["heal"] = healed
		absorb["damage_type"] = damage_type
		absorb["tier"] = tier
		absorb["reveals"] = reveals
		events.append(absorb)
		return events
	target.hp = maxf(target.hp - damage, 0.0)
	var hit_text := "%s hits %s for %d." % [what, target.display_name, int(damage)]
	if not damage_type.is_empty() and not DamageTypes.is_physical(damage_type):
		# Elements are named in the log; physical types would only clutter it.
		hit_text = "%s hits %s for %d %s damage." % [what, target.display_name, int(damage), damage_type]
	match tier:
		&"weak": hit_text = hit_text.trim_suffix(".") + ". It's weak to %s!" % DamageTypes.display_name(damage_type).to_lower()
		&"resist": hit_text = hit_text.trim_suffix(".") + " (resisted)."
		&"immune": hit_text = "%s has no effect on %s." % [what, target.display_name]
	var hit := _event("hit", hit_text, ti)
	hit["damage"] = damage
	hit["damage_type"] = damage_type
	hit["tier"] = tier
	hit["reveals"] = reveals
	events.append(hit)
	if target.is_hero:
		events.append_array(_learn("took_damage", damage_type, _significance(damage, target)))
		if type == AttackDef.Type.MAGIC:  # Warding learns from these (D-216)
			events.append_array(_learn("took_magic", damage_type, _significance(damage, target)))
	elif attacker.is_hero:
		# Measured against the hero's own max HP, like a hit taken (D-185): a share of a small
		# enemy's HP would make every early hit look huge.
		events.append_array(_learn("dealt_damage", damage_type, _significance(damage, attacker)))
		# Keeping up (D-185): landing a hit on a faster enemy trains speed (Footwork).
		if target.stat(&"spd") > attacker.stat(&"spd"):
			events.append_array(_learn("kept_up", &"", 1.0))
	if not target.is_alive():
		events.append(_event("defeated", "%s is defeated!" % target.display_name, ti))
		if not target.is_hero and target.enemy_def:
			# Slayer skills (D-103): bigger enemies (elites, guardians) teach more.
			var size := clampf(target.max_hp() / maxf(hero_unit.max_hp(), 1.0), 0.5, 5.0)  # TODO(tuning)
			events.append_array(_learn("defeated", &"", size, target.enemy_def.family))
	elif not target.is_hero:
		events.append_array(_check_enrage(target))
		events.append_array(_check_phases(target))
	return events


## Phases (D-219): each threshold the enemy's HP has reached, in order, changes how it fights.
func _check_phases(u: Combatant) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var phases := u.enemy_def.phases
	while u.phase + 1 < phases.size() and u.hp <= u.max_hp() * phases[u.phase + 1].at:
		u.phase += 1
		var ph := phases[u.phase]
		var ui := _index_of(u)
		var e := _event("phase", ph.text if not ph.text.is_empty() else "%s changes!" % u.display_name, ui)
		e["phase"] = u.phase
		events.append(e)
		# A wound-up heavy attack of the old phase is dropped: the new phase starts clean.
		u.winding_attack = null
		u.statuses.erase(&"winding_up")
		if ph.shell_reduction > 0.0:
			u.shell_reduction = ph.shell_reduction
			u.statuses.erase(&"cracked")
			u.statuses[&"shelled"] = -1
			events.append(_event("status", "%s is shelled!" % u.display_name, ui))
		elif ph.shell_reduction == 0.0:
			u.shell_reduction = 0.0
			if u.statuses.erase(&"shelled") or u.statuses.erase(&"cracked"):
				events.append(_event("status", "%s's shell shatters!" % u.display_name, ui))
		if ph.spd_bonus != 0.0:
			u.stats.get_stat(&"spd").add_modifier(StatModifier.new(StatModifier.Type.PERCENT_ADD, ph.spd_bonus,
				StringName("phase:%d" % u.phase)))
		if not ph.summon_id.is_empty() and ph.summon_count > 0:
			events.append_array(_summon(u, ph.summon_id, ph.summon_count))
	return events


## Enraged (D-081): below its HP share, an enemy speeds up, as a status:enraged modifier.
func _check_enrage(u: Combatant) -> Array[Dictionary]:
	var def := u.enemy_def
	if def.enrage_at <= 0.0 or u.has_status(&"enraged") or u.hp > u.max_hp() * def.enrage_at:
		return []
	u.statuses[&"enraged"] = -1
	u.stats.get_stat(&"spd").add_modifier(StatModifier.new(StatModifier.Type.PERCENT_ADD, def.enrage_spd, &"status:enraged"))
	return [_event("enraged", "%s is enraged!" % u.display_name, _index_of(u))]


## Ratio damage: ATK × power × ATK/(ATK+DEF) × ±DAMAGE_SPREAD, then × (1 − resist) for the
## damage type (D-102). Physical resist never goes past 100% (no absorbing).
## Magic attacks use MATK and MDEF instead of ATK and DEF (D-053).
## Works the same at any scale (Disgaea-style numbers). TODO(tuning)
## resist < 0 = weakness (more damage), 1 = immune, > 1 = absorbs: returns a negative
## number, the HP the target heals (D-038).
## A hit's damage before the random spread and rounding: ATK, DEF, resistance, slayer skills.
func _damage_base(attacker: Combatant, target: Combatant, power: float, damage_type: StringName,
		magic: bool = false) -> float:
	var atk := attacker.stat(&"matk" if magic else &"atk")
	var def := target.stat(&"mdef" if magic else &"def")
	var dmg := atk * power * atk / maxf(atk + def, 0.001) * (1.0 - _resist(target, damage_type))
	# Slayer skills (D-103): the hero deals more damage to an enemy family.
	if attacker.is_hero and target.enemy_def and not target.enemy_def.family.is_empty():
		dmg *= 1.0 + attacker.stat(StringName("%s_slayer" % target.enemy_def.family))
	return dmg


func _resist(target: Combatant, damage_type: StringName) -> float:
	if damage_type.is_empty():
		return 0.0
	var resist := target.stat(DamageTypes.resist_stat(damage_type))
	return minf(resist, 1.0) if DamageTypes.is_physical(damage_type) else resist


func _damage(attacker: Combatant, target: Combatant, power: float, damage_type: StringName,
		magic: bool = false) -> float:
	var dmg := _damage_base(attacker, target, power, damage_type, magic) \
		* _rng.randf_range(1.0 - DAMAGE_SPREAD, 1.0 + DAMAGE_SPREAD)
	var resist := _resist(target, damage_type)
	if resist > 1.0:
		return -maxf(roundf(-dmg), 1.0)
	if resist == 1.0:
		return 0.0
	return maxf(roundf(dmg), 1.0)


func _check_end() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	hero.hp = hero_unit.hp
	if _over:
		return events
	if not hero_unit.is_alive():
		_over = true
		events.append(_event("defeat", "%s falls..." % hero_unit.display_name, HERO))
	elif _alive_enemies().is_empty():
		_over = true
		_won = true
		events.append_array(_give_rewards())
	elif goal_met():
		# A technique trial's goal (D-191): done, whatever is left standing.
		_over = true
		_won = true
		events.append(_event("victory", "Trial complete!", HERO))
		rewards = {"gold": 0, "items": {}}
	return events


## A goal (D-191): `goal_count` of the learning events in `goal_events` end the fight as a win.
func goal_met() -> bool:
	return goal_count > 0 and goal_progress >= goal_count


func _give_rewards() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if simulate:
		rewards = {"gold": 0, "items": {}}
		return events
	var gold := 0
	var enemy_hp := 0.0
	for e: Combatant in enemies:
		gold += _rng.randi_range(e.enemy_def.gold_min, maxi(e.enemy_def.gold_min, e.enemy_def.gold_max))
		enemy_hp += e.max_hp()
	var items: Dictionary[String, int] = {}
	for e: Combatant in enemies:
		for drop: DropDef in e.enemy_def.drops:
			var def := ItemDef.load_by_id(drop.item_id)
			if def and _rng.randf() < drop.chance:
				hero.inventory.add(def, drop.count)
				items[def.display_name] = items.get(def.display_name, 0) + drop.count
	rewards = {"gold": gold, "items": items}
	events.append(_event("victory", "Victory! +%d gold." % gold, HERO))
	if not items.is_empty():
		var parts: PackedStringArray = []
		for item_name: String in items:
			parts.append("%s ×%d" % [item_name, items[item_name]] if items[item_name] > 1 else item_name)
		events.append(_event("loot", "Found: %s." % ", ".join(parts), HERO))
	var fight_size := clampf(enemy_hp / maxf(hero.max_hp(), 1.0), 0.5, 3.0)  # TODO(tuning)
	events.append_array(_learn("won_fight", &"", fight_size))
	events.append_array(_apply_learning())
	# Recovery (Endurance 50, D-079): heal a share of max HP after a won fight.
	var heal := minf(hero_unit.stat(&"victory_heal") * hero_unit.max_hp(), hero_unit.max_hp() - hero_unit.hp)
	if heal >= 1.0:
		hero_unit.hp += heal
		hero.hp = hero_unit.hp
		events.append(_event("heal", "Recovery: +%d HP." % int(heal), HERO))
	return events


# --- helpers ------------------------------------------------------------------

## Rolls learn-by-doing XP and holds it until the fight is won (D-065). No events yet.
func _learn(event: String, damage_type: StringName, significance: float,
		family: StringName = &"") -> Array[Dictionary]:
	if event in goal_events:
		goal_progress += 1
	if simulate:
		return []
	var rolled := CombatLearning.roll(hero, event, damage_type, significance, _rng, family)
	for id: StringName in rolled:
		_pending_xp[id] = _pending_xp.get(id, 0.0) + rolled[id]
	var counted := CombatLearning.count(hero, event, damage_type, family)
	for id: StringName in counted:
		_pending_counts[id] = _pending_counts.get(id, 0) + counted[id]
	return []


## On a victory: gives the held skill XP and reports discoveries and level-ups.
func _apply_learning() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var results := CombatLearning.apply(hero, _pending_xp, _pending_counts)
	_pending_xp = {}
	_pending_counts = {}
	hero_unit.hp = hero.hp  # Endurance levels raise current HP too
	for r: Dictionary in results:
		if not String(r["text"]).is_empty():
			var e := _event("learn", r["text"], HERO)
			e["skill"] = r["skill"]
			events.append(e)
	return events


## How big a moment a hit was, for learning: 1.0 = a hit of ORDINARY_HIT of max HP.
func _significance(damage: float, target: Combatant) -> float:
	return clampf(damage / maxf(target.max_hp(), 1.0) / ORDINARY_HIT, 0.2, 5.0)  # TODO(tuning)


## Passive dodge/parry chances are enemy-only: the hero reacts instead (D-083).
func _has_defense(target: Combatant, _trait_id: StringName) -> bool:
	return not target.is_hero


func _turn_delay(u: Combatant, cost: float) -> float:
	return cost / maxf(u.stat(&"spd"), 1.0)


func _expected_cost(u: Combatant) -> float:
	return _choose_hero_ability().cost if u.is_hero else 100.0


## Earliest next turn. Ties go to the hero, then to the earlier enemy.
func _earliest(times: Dictionary[Combatant, float]) -> Combatant:
	var best: Combatant = null
	for u: Combatant in times:
		if best == null or times[u] < times[best] - 0.000001:
			best = u
	return best


func _units() -> Array[Combatant]:
	var out: Array[Combatant] = [hero_unit]
	out.append_array(enemies)
	return out


func _alive_enemies() -> Array[Combatant]:
	var out: Array[Combatant] = []
	for e: Combatant in enemies:
		if e.is_alive():
			out.append(e)
	return out


func _weakest_enemy() -> Combatant:
	var best: Combatant = null
	for e: Combatant in _alive_enemies():
		if best == null or e.hp < best.hp:
			best = e
	return best


func _index_of(u: Combatant) -> int:
	return HERO if u.is_hero else enemies.find(u)


func _ability(id: StringName) -> AbilityDef:
	if not _abilities.has(id):
		_abilities[id] = AbilityDef.load_by_id(id)
	return _abilities[id]


func _event(type: String, text: String, target: int) -> Dictionary:
	return {"type": type, "text": text, "target": target}
