extends TestCase


## Dodge and Block open, as from arc 1's second stage on (D-183); Focus closed.
func _hero() -> Hero:
	var hero := (load("res://data/hero/starting_hero.tres") as HeroDef).create_hero()
	hero.open_mechanic(Hero.DODGE)
	hero.open_mechanic(Hero.BLOCK)
	return hero


## A hero who has discovered every skill, so learning tests skip discovery conditions (D-107).
func _found_hero() -> Hero:
	var hero := _hero()
	for id: StringName in hero.skill_ids():
		hero.discover(id)
	return hero


func _enemy(id: StringName, stats: Dictionary, attacks: Array[AttackDef] = []) -> EnemyDef:
	var e := EnemyDef.new()
	e.id = id
	e.display_name = String(id).capitalize()
	for k: StringName in stats:
		e.stats[k] = float(stats[k])
	e.attacks = attacks if not attacks.is_empty() else ([AttackDef.make("Bite", AttackDef.Type.NATURAL)] as Array[AttackDef])
	e.xp = 10
	e.gold_min = 5
	e.gold_max = 5
	return e


func _dummy(stats: Dictionary = {}, attacks: Array[AttackDef] = []) -> EnemyDef:
	var s := {&"hp": 40, &"atk": 5, &"matk": 5, &"def": 0, &"spd": 10}
	s.merge(stats, true)
	return _enemy(&"dummy", s, attacks)


func _give(hero: Hero, stat: StringName, value: float) -> void:
	hero.stats.get_stat(stat).add_modifier(StatModifier.new(StatModifier.Type.FLAT, value, &"test"))


# --- timeline -----------------------------------------------------------------

func test_faster_units_act_more_often() -> void:
	var b := Battle.new(_hero(), [_dummy({&"spd": 20})] as Array[EnemyDef], 1)
	var order := b.preview(6)
	var enemy_turns := order.filter(func(u: Combatant) -> bool: return not u.is_hero).size()
	assert_eq(enemy_turns, 4, "SPD 20 vs 10: two enemy turns per hero turn")


func test_ties_go_to_the_hero() -> void:
	var b := Battle.new(_hero(), [_dummy({&"spd": 10})] as Array[EnemyDef], 1)
	assert_true(b.preview(1)[0].is_hero)


func test_names_disambiguate_groups() -> void:
	var b := Battle.new(_hero(), [_dummy(), _dummy()] as Array[EnemyDef], 1)
	assert_eq(b.enemies[0].display_name, "Dummy A")
	assert_eq(b.enemies[1].display_name, "Dummy B")


# --- damage ---------------------------------------------------------------------

func test_damage_formula() -> void:
	var b := Battle.new(_hero(), [_dummy()] as Array[EnemyDef], 1)
	for i in 20:
		var atk := b.hero_unit.stat(&"atk")  # vs DEF 0 → ATK ± DAMAGE_SPREAD
		var d := b._damage(b.hero_unit, b.enemies[0], 1.0, &"")
		assert_true(d >= floorf(atk * (1.0 - Battle.DAMAGE_SPREAD)) and d <= ceilf(atk * (1.0 + Battle.DAMAGE_SPREAD)),
			"got %s for ATK %s" % [d, atk])


func test_magic_uses_matk_and_mdef() -> void:
	var hero := _hero()
	var b := Battle.new(hero, [_dummy({&"atk": 100, &"matk": 0})] as Array[EnemyDef], 1)
	assert_true(b._damage(b.enemies[0], b.hero_unit, 1.0, &"", true) <= 1.0, "no MATK: magic does the minimum")
	assert_true(b._damage(b.enemies[0], b.hero_unit, 1.0, &"") > 10.0, "physical uses ATK")
	b.enemies[0].stats.get_stat(&"matk").base = 100.0
	var weak := b._damage(b.enemies[0], b.hero_unit, 1.0, &"", true)
	_give(hero, &"mdef", 1000.0)
	var strong := b._damage(b.enemies[0], b.hero_unit, 1.0, &"", true)
	assert_true(strong < weak * 0.2, "MDEF cuts magic: %s vs %s" % [strong, weak])
	var physical := b._damage(b.enemies[0], b.hero_unit, 1.0, &"")
	assert_true(physical > strong * 3.0, "MDEF doesn't touch physical damage")


func test_resistance_reduces_and_full_resist_blocks() -> void:
	var hero := _hero()
	_give(hero, &"fire_resist", 0.5)
	var b := Battle.new(hero, [_dummy({&"atk": 100})] as Array[EnemyDef], 1)
	var plain := b._damage(b.enemies[0], b.hero_unit, 1.0, &"")
	var fire := b._damage(b.enemies[0], b.hero_unit, 1.0, &"fire")
	assert_true(fire < plain * 0.6, "fire %s vs plain %s" % [fire, plain])
	_give(hero, &"fire_resist", 0.5)
	assert_eq(b._damage(b.enemies[0], b.hero_unit, 1.0, &"fire"), 0.0)


func test_there_are_no_crits() -> void:
	# D-100: timed strikes replace critical hits. Every plain hit lands within the damage spread.
	var b := Battle.new(_hero(), [_dummy({&"hp": 100000})] as Array[EnemyDef], 3)
	var atk := b.hero_unit.stat(&"atk")
	for i in 20:
		for e: Dictionary in b.step():
			if e["type"] == "hit" and e["target"] != Battle.HERO:
				assert_false(e.has("crit"))
				assert_true(float(e["damage"]) <= ceilf(atk * (1.0 + Battle.DAMAGE_SPREAD)))
				assert_false(String(e["text"]).begins_with("Critical"))


func test_enemy_hp_left() -> void:
	var b := Battle.new(_hero(), [_dummy({&"hp": 100}), _dummy({&"hp": 300})] as Array[EnemyDef], 1)
	assert_almost_eq(b.enemy_hp_left(), 1.0)
	b.enemies[1].hp = 100.0
	assert_almost_eq(b.enemy_hp_left(), 0.5, 0.0001, "200 of 400 HP left")
	b.enemies[0].hp = -5.0
	assert_almost_eq(b.enemy_hp_left(), 0.25, 0.0001, "overkill counts as 0")


# --- fights ---------------------------------------------------------------------

func test_hero_wins_and_gets_rewards() -> void:
	var hero := _hero()
	var b := Battle.new(hero, [_dummy()] as Array[EnemyDef], 1)
	var events := b.run_to_end()
	assert_true(b.is_over())
	assert_true(b.won())
	assert_eq(b.rewards["gold"], 5)
	assert_false(b.rewards.has("xp"), "no Battle Experience (D-185): the skills are the grinding")
	assert_true(hero.hp < hero.max_hp(), "HP carries the damage taken")
	assert_true(events.any(func(e: Dictionary) -> bool: return e["type"] == "victory"))


func test_hero_can_lose() -> void:
	var hero := _hero()
	hero.hp = 1.0
	var b := Battle.new(hero, [_dummy({&"atk": 50, &"spd": 50})] as Array[EnemyDef], 1)
	b.run_to_end()
	assert_true(b.is_over())
	assert_false(b.won())
	assert_eq(hero.hp, 0.0)


func test_cleave_used_against_groups() -> void:
	var hero := _hero()
	hero.open_mechanic(Hero.FOCUS)
	hero.train(&"swordplay", 1_000_000)  # level 10 → Cleave
	assert_true(hero.abilities.has(&"cleave"))
	var b := Battle.new(hero, [_dummy(), _dummy()] as Array[EnemyDef], 1)
	b.focus = 2.0  # the auto tactic Cleaves when it can pay for it (D-088)
	var events := b.step()
	var hits := events.filter(func(e: Dictionary) -> bool: return e["type"] == "hit")
	assert_eq(hits.size(), 2, "one turn hits both enemies")
	assert_almost_eq(b.focus, 0.5, 0.001, "2 spent, 0.5 regained")


func _focus_hero() -> Hero:
	var hero := _hero()
	hero.open_mechanic(Hero.FOCUS)
	hero.train(&"swordplay", 1_000_000)  # Flurry and Cleave (and Power Strike if it's past 500)
	return hero


func _caller(every: int, cap: int) -> EnemyDef:
	var d := _dummy({&"hp": 400})
	d.id = &"caller"
	d.summon_id = &"slime"
	d.summon_count = 1
	d.summon_every = every
	d.summon_cap = cap
	return d


func test_auto_tactic_flurries_a_shell() -> void:
	var shelled := _dummy({&"hp": 400})
	shelled.shell_reduction = 0.75
	var b := Battle.new(_focus_hero(), [_dummy(), shelled] as Array[EnemyDef], 1)
	assert_true(b.enemies[1].has_status(&"shelled"))
	b.focus = 2.0
	var events := b.step()
	assert_true(events.any(func(e: Dictionary) -> bool: return String(e["text"]).contains("Flurry")))
	assert_false(b.enemies[1].has_status(&"shelled"), "the shell cracked (D-190, D-200)")


func test_auto_tactic_hits_the_summoner_first() -> void:
	# The other one is weaker but not killed in one blow (that would come first, D-207).
	var b := Battle.new(_focus_hero(), [_dummy({&"hp": 300}), _caller(3, 3)] as Array[EnemyDef], 1)
	b.focus = 0.0  # a plain Attack
	b.step()
	assert_almost_eq(b.enemies[0].hp, 300.0, 0.001, "the weak one is left alone")
	assert_true(b.enemies[1].hp < 400.0)


func test_holding_block_before_it_opens_does_nothing() -> void:
	# D-183: before Block opens, Shift shows no guard and blocks nothing.
	var hero := _hero()
	hero.close_mechanic(Hero.BLOCK)
	var b := _incoming(hero)
	b.set_block(true, 0.5)
	assert_false(b.is_blocking(), "no guard shown")
	b.set_block(false, 0.6)
	hero.open_mechanic(Hero.BLOCK)
	b.set_block(true, 0.7)
	assert_true(b.is_blocking(), "once open, Shift blocks")

func test_a_trial_goal_ends_the_fight_as_a_win() -> void:
	# D-191: the Dodge trial ends after 3 dodges, whatever is left standing.
	var b := _incoming(_hero())
	b.goal_events = PackedStringArray(["dodged"])
	b.goal_count = 1
	b.press_dodge(1.0)
	b.update(1.1)
	assert_eq(b.goal_progress, 1)
	assert_true(b.is_over() and b.won(), "the goal won it")
	assert_true(b.enemies[0].is_alive())

func test_a_summoner_calls_on_a_schedule_up_to_its_cap() -> void:
	var b := Battle.new(_hero(), [_caller(2, 2)] as Array[EnemyDef], 1)
	var caller := b.enemies[0]
	var counts: Array[int] = []
	for i in 6:
		b._enemy_act(caller)
		counts.append(b.enemies.size())
	# Turns 1 and 3 summon; turn 5 doesn't: two slimes already stand (the cap).
	assert_eq(counts, [2, 2, 3, 3, 3, 3] as Array[int])


# --- traits -----------------------------------------------------------------------

# --- reactions (D-081, D-083) --------------------------------------------------

## A manual battle against one fast dummy, stopped at its first incoming attack with the
## ring started at t = 0 (so the hit lands at t = 1.0, the default windup).
func _incoming(hero: Hero, attack: AttackDef = null, seed: int = 1) -> Battle:
	var attacks: Array[AttackDef] = []
	if attack:
		attacks.append(attack)
	var b := Battle.new(hero, [_dummy({&"spd": 20, &"hp": 400}, attacks)] as Array[EnemyDef], seed)
	# Reaction tests start with full pools (fights normally start partly filled, D-138).
	b.stamina = float(b.max_stamina())
	b.guard = float(b.max_guard())
	b.manual_reactions = true
	for i in 5:
		if b.has_incoming():
			break
		b.step()
	assert_true(b.has_incoming(), "the dummy attacks first")
	b.begin_incoming(0.0)
	return b


func _types(events: Array[Dictionary]) -> Array:
	return events.map(func(x: Dictionary) -> String: return x["type"])


func _damage_to_hero(events: Array[Dictionary]) -> float:
	var total := 0.0
	for e: Dictionary in events:
		if e["target"] == Battle.HERO and e.has("damage"):
			total += float(e["damage"])
	return total


func test_manual_attacks_wait_for_the_ring() -> void:
	var b := _incoming(_hero())
	var hp := b.hero_unit.hp
	assert_true(b.step().is_empty(), "nothing happens while an attack is incoming")
	assert_almost_eq(b.incoming_progress(0.5), 0.5)
	assert_true(b.update(0.99).is_empty())
	assert_true(b.update(1.0 + b.dodge_window() - 0.01).is_empty(), "late presses still count")
	var e := b.update(1.2)
	assert_true("hit" in _types(e))
	assert_true(b.hero_unit.hp < hp)
	assert_false(b.has_incoming())


func test_timed_dodge_avoids_the_hit() -> void:
	var b := _incoming(_hero())
	var hp := b.hero_unit.hp
	b.press_dodge(1.05)
	var e := b.update(1.05)
	assert_eq(_types(e), ["dodge"])
	assert_almost_eq(b.hero_unit.hp, hp)
	assert_almost_eq(b.stamina, float(b.max_stamina() - 1))


func test_mistimed_dodge_takes_the_full_hit() -> void:
	var b := _incoming(_hero())
	b.press_dodge(0.7)
	b.press_dodge(1.0)  # no second try
	assert_true(b.update(0.99).is_empty())
	var e := b.update(1.0)
	assert_eq(_types(e).slice(0, 2), ["dodge_failed", "hit"])
	assert_almost_eq(b.stamina, float(b.max_stamina() - 1))


func test_dodge_needs_stamina_and_misses_magic() -> void:
	var b := _incoming(_hero())
	b.stamina = 0
	assert_eq(_types(b.press_dodge(1.0)), ["no_stamina"])
	assert_true("hit" in _types(b.update(1.5)))
	var m := _incoming(_hero(), AttackDef.make("Spell", AttackDef.Type.MAGIC))
	m.press_dodge(1.0)
	assert_almost_eq(m.stamina, float(m.max_stamina()), 0.0001, "no Stamina spent on an undodgeable attack")
	assert_true("hit" in _types(m.update(1.5)))



func test_a_magic_attack_says_so() -> void:
	var spell := AttackDef.make("Spell", AttackDef.Type.MAGIC)
	assert_true(_incoming(_hero(), spell).incoming_is_magic(), "D-215: the scene draws it differently")
	assert_false(_incoming(_hero()).incoming_is_magic())
	assert_eq(Battle._magic_tag(spell), " (Magic)", "the log names it")
	assert_eq(Battle._magic_tag(AttackDef.make("Bite", AttackDef.Type.NATURAL)), "")


func test_held_block_halves_damage_and_spends_guard() -> void:
	var plain := _incoming(_hero(), null, 7)
	var full := _damage_to_hero(plain.update(2.0))
	var b := _incoming(_hero(), null, 7)
	b.set_block(true, 0.3)
	var e := b.update(2.0)
	assert_true("block" in _types(e))
	assert_true(_damage_to_hero(e) <= ceilf(full * 0.5) + 1.0, "%s vs %s" % [_damage_to_hero(e), full])
	assert_almost_eq(b.guard, float(b.max_guard() - 1))


func test_block_released_early_does_nothing() -> void:
	var b := _incoming(_hero())
	b.set_block(true, 0.3)
	b.set_block(false, 0.6)
	assert_true("hit" in _types(b.update(2.0)))
	assert_almost_eq(b.guard, float(b.max_guard()))


func test_no_guard_no_block() -> void:
	var b := _incoming(_hero())
	b.guard = 0
	b.set_block(true, 0.3)
	assert_true("hit" in _types(b.update(2.0)))


func test_perfect_block_parries_any_physical_attack_and_ripostes() -> void:
	var hero := _hero()
	hero.get_skill(&"shieldwork").restore(250, 0.0, true)
	hero.get_skill(&"shieldwork").apply_to(hero)
	for down: float in [0.97, 1.03]:
		var b := _incoming(hero)  # a bite: natural attacks can be parried too
		var hp := b.hero_unit.hp
		b.set_block(true, down)
		var e := b.update(2.0)
		var types := _types(e)
		assert_true("parry" in types, "block started at %s" % down)
		assert_true("riposte" in types)
		assert_true(b.hero_unit.hp < hp, "a perfect block still lets a little through (D-139)")
		assert_true(b.enemies[0].hp < b.enemies[0].max_hp(), "riposte dealt damage")


func test_perfect_block_stops_more_than_a_block() -> void:
	# D-139: block reduction x (1 + perfect_block_bonus), capped.
	var smash := AttackDef.make("Smash", AttackDef.Type.NATURAL, 20.0)  # big enough to compare
	var plain := _incoming(_hero(), smash, 7)
	var full := _damage_to_hero(plain.update(2.0))
	var blocked := _incoming(_hero(), smash, 7)
	blocked.set_block(true, 0.3)
	var block_dmg := _damage_to_hero(blocked.update(2.0))
	var perfect := _incoming(_hero(), smash, 7)
	perfect.set_block(true, 1.0)
	var perfect_dmg := _damage_to_hero(perfect.update(2.0))
	assert_true(perfect_dmg > 0.0 and perfect_dmg < block_dmg and block_dmg < full, "full %s, block %s, perfect %s" % [full, block_dmg, perfect_dmg])
	assert_almost_eq(perfect.perfect_block_reduction(), minf(perfect.block_reduction() * 1.5, Battle.PERFECT_BLOCK_CAP))
	_give(perfect.hero, &"perfect_block_bonus", 10.0)
	assert_almost_eq(perfect.perfect_block_reduction(), Battle.PERFECT_BLOCK_CAP, 0.0001, "capped")


func test_perfect_block_on_magic_stops_more_and_steadies_but_never_ripostes() -> void:
	# D-218: everything a perfect block gives, except the counter.
	var hero := _hero()
	hero.get_skill(&"shieldwork").restore(250, 0.0, true)  # Riposte and Steady Guard
	hero.get_skill(&"shieldwork").apply_to(hero)
	var spell := AttackDef.make("Spell", AttackDef.Type.MAGIC, 20.0)
	var plain := _incoming(hero, spell, 7)
	plain.set_block(true, 0.3)
	var block_dmg := _damage_to_hero(plain.update(2.0))
	var b := _incoming(hero, spell, 7)
	b.focus = 0.0
	b.set_block(true, 1.0)
	var e := b.update(2.0)
	assert_true("parry" in _types(e), "a perfect block")
	assert_false("riposte" in _types(e), "no counter to a spell")
	assert_true(_damage_to_hero(e) < block_dmg, "stops more than a plain block")
	assert_eq(b.enemies[0].hp, b.enemies[0].max_hp(), "the caster isn't hit")
	if hero.stats.get_value(&"parry_focus") > 0.0:
		assert_true(b.focus > 0.0, "Steady Guard still gives Focus")



# --- mixed combos and phases (D-219) -------------------------------------------------

func test_a_mixed_combo_names_each_hit_and_each_has_its_own_type() -> void:
	var sword := AttackDef.make("Verdict: Sword", AttackDef.Type.NATURAL)
	var shard := AttackDef.make("Verdict: Shard", AttackDef.Type.MAGIC)
	var verdict := AttackDef.make("Verdict", AttackDef.Type.NATURAL)
	verdict.sequence = [sword, shard, sword] as Array[Resource]
	assert_eq(verdict.hit_count(), 3)
	var b := _incoming(_hero(), verdict)
	assert_eq(b.incoming["attack"], sword, "the first hit is the sword")
	assert_false(b.incoming_is_magic())
	var e := b.update(1.5)
	assert_true(e.any(func(x: Dictionary) -> bool: return x["type"] == "incoming" and String(x["text"]).contains("Verdict: Shard!")),
		"the next hit is named, not \"again\"")
	assert_true(b.incoming_is_magic(), "the shard is magic: Dodge can't touch it")
	b.update(2.5)
	assert_eq(b.incoming["attack"], sword, "then the sword again")
	b.update(3.5)
	assert_false(b.has_incoming(), "three hits, then done")


func _phased() -> EnemyDef:
	var def := _dummy({&"hp": 100, &"spd": 1})
	var crack := EnemyPhase.new()
	crack.at = 0.66
	crack.text = "The pillar cracks!"
	crack.attacks = [AttackDef.make("Slam", AttackDef.Type.NATURAL)] as Array[AttackDef]
	crack.shell_reduction = 0.75
	crack.summon_id = &"splinter"
	crack.summon_count = 2
	crack.spd_bonus = 0.5
	var last := EnemyPhase.new()
	last.at = 0.33
	last.shell_reduction = 0.0
	def.phases = [crack, last] as Array[EnemyPhase]
	return def


func test_a_phase_changes_attacks_shell_summons_and_speed() -> void:
	var b := Battle.new(_hero(), [_phased()] as Array[EnemyDef], 1)
	var u := b.enemies[0]
	var spd := u.stat(&"spd")
	assert_eq(b._check_phases(u).size(), 0, "full HP: no phase yet")
	u.hp = 60.0
	var e := b._check_phases(u)
	assert_eq(u.phase, 0)
	assert_true(e.any(func(x: Dictionary) -> bool: return x["type"] == "phase" and x["text"] == "The pillar cracks!"))
	assert_eq(u.attack_pool()[0].display_name, "Slam", "its new attacks")
	assert_true(u.has_status(&"shelled"))
	assert_almost_eq(u.shell_reduction, 0.75)
	assert_eq(b.enemies.size(), 3, "two allies called in")
	assert_almost_eq(u.stat(&"spd"), spd * 1.5)
	assert_eq(b._check_phases(u).size(), 0, "each phase once")
	u.hp = 20.0
	b._check_phases(u)
	assert_eq(u.phase, 1)
	assert_false(u.has_status(&"shelled"), "the last phase shatters the shell")
	assert_eq(u.attack_pool()[0].display_name, "Slam", "a phase without attacks keeps the last ones")


func test_one_big_hit_can_pass_several_phases() -> void:
	var b := Battle.new(_hero(), [_phased()] as Array[EnemyDef], 1)
	var u := b.enemies[0]
	u.hp = 10.0
	var e := b._check_phases(u)
	assert_eq(u.phase, 1)
	assert_eq(_types(e).count("phase"), 2, "both announced, in order")
	assert_false(u.has_status(&"shelled"))

func test_hero_turns_refill_stamina_and_guard_slowly() -> void:
	var hero := _hero()
	var b := Battle.new(hero, [_dummy({&"spd": 1})] as Array[EnemyDef], 1)
	b.stamina = 0.0
	b.guard = 0.0
	b.step()  # the hero's turn: a fraction back (D-136)
	assert_almost_eq(b.stamina, hero.stats.get_value(&"stamina_regen"))
	assert_almost_eq(b.guard, hero.stats.get_value(&"guard_regen"))
	assert_true(b.stamina < 1.0 and b.guard < 1.0, "less than a whole point per turn")
	assert_false(b.can_dodge())
	assert_false(b.can_block())


func test_fights_start_with_starting_stamina_and_guard() -> void:
	# D-138: the start stats, capped by the max. Stamina starts full since D-189; Guard doesn't.
	var hero := _hero()
	var b := Battle.new(hero, [_dummy({&"spd": 1})] as Array[EnemyDef], 1)
	assert_almost_eq(b.stamina, hero.stats.get_value(&"stamina_start"))
	assert_almost_eq(b.guard, hero.stats.get_value(&"guard_start"))
	assert_almost_eq(b.stamina, float(b.max_stamina()), 0.0001, "Stamina starts full (D-189)")
	assert_true(b.guard < b.max_guard(), "Guard isn't full at the start")
	_give(hero, &"stamina_start", 10.0)
	var capped := Battle.new(hero, [_dummy({&"spd": 1})] as Array[EnemyDef], 1)
	assert_almost_eq(capped.stamina, float(capped.max_stamina()), 0.0001, "capped by the max")


func test_fractional_stamina_adds_up_to_a_dodge() -> void:
	var b := Battle.new(_hero(), [_dummy({&"spd": 1})] as Array[EnemyDef], 1)
	b.stamina = 0.0
	for i in 3:
		b.stamina = minf(b.stamina + 1.0 / 3.0, b.max_stamina())
	assert_true(b.can_dodge(), "three thirds make a whole point")


func test_auto_battle_takes_every_hit() -> void:
	var b := Battle.new(_hero(), [_dummy({&"atk": 1, &"hp": 200})] as Array[EnemyDef], 3)
	var types := _types(b.run_to_end())
	assert_false("dodge" in types or "parry" in types or "block" in types)


func test_bot_reactions_dodge_and_block() -> void:
	var b := Battle.new(_hero(), [_dummy({&"atk": 1, &"hp": 400, &"spd": 30})] as Array[EnemyDef], 3)
	b.bot_reaction = 1.0
	var types := _types(b.run_to_end())
	assert_true("dodge" in types)
	assert_true("block" in types or "parry" in types)
	assert_false("dodge_failed" in types)


func test_skipping_lands_the_waiting_attack() -> void:
	var b := _incoming(_hero())
	b.press_dodge(0.2)
	b.run_to_end()
	assert_true(b.is_over())
	assert_false(b.manual_reactions)


func test_footwork_and_shieldwork_bring_charges_and_windows() -> void:
	# D-185: Evasion folded into Footwork and Bulwark into Shieldwork; Swordplay adds no windows.
	var hero := _hero()
	var base := Battle.new(hero, [_dummy()] as Array[EnemyDef], 1)
	var before := [base.dodge_window(), base.perfect_block_window(), base.block_reduction(),
		base.max_stamina(), base.max_guard(), base.strike_window(), base.perfect_strike_window()]
	for id: StringName in [&"footwork", &"shieldwork", &"swordplay"]:
		hero.get_skill(id).restore(1000, 0.0, true)
		hero.get_skill(id).apply_to(hero)
	var b := Battle.new(hero, [_dummy()] as Array[EnemyDef], 1)
	assert_true(b.dodge_window() > float(before[0]))
	assert_true(b.perfect_block_window() > float(before[1]))
	assert_almost_eq(b.strike_window(), float(before[5]))
	assert_almost_eq(b.perfect_strike_window(), float(before[6]))
	assert_true(b.block_reduction() > float(before[2]))
	assert_eq(b.max_stamina(), int(before[3]) + 2)
	assert_eq(b.max_guard(), int(before[4]) + 2)


func test_combat_skills_widen_the_windows() -> void:
	var hero := _hero()
	var b := Battle.new(hero, [_dummy()] as Array[EnemyDef], 1)
	var before := [b.dodge_window(), b.perfect_block_window(), b.strike_window(), b.perfect_strike_window()]
	assert_almost_eq(float(before[0]), 0.13)
	assert_almost_eq(float(before[1]), 0.078)
	assert_almost_eq(float(before[2]), 0.048)
	assert_almost_eq(float(before[3]), 0.022)
	for id: StringName in [&"footwork", &"shieldwork", &"precision"]:
		assert_true(hero.get_skill(id).def.starts_hidden, "%s is found by doing" % id)
		hero.get_skill(id).restore(250, 0.0, true)
		hero.get_skill(id).apply_to(hero)
	assert_true(b.dodge_window() > float(before[0]))
	assert_true(b.perfect_block_window() > float(before[1]))
	assert_true(b.strike_window() > float(before[2]))
	assert_true(b.perfect_strike_window() > float(before[3]))


func test_reactions_teach_footwork_and_shieldwork() -> void:
	# D-101: every attempt teaches a little, a success teaches more.
	var xp := {}
	for r: Battle.Reaction in [Battle.Reaction.DODGE, Battle.Reaction.DODGE_FAILED, Battle.Reaction.BLOCK, Battle.Reaction.PERFECT_BLOCK]:
		var b := Battle.new(_hero(), [_dummy({&"hp": 1000})] as Array[EnemyDef], 2)
		b._resolve_attack(b.enemies[0], b.enemies[0].enemy_def.attacks[0], r)
		xp[r] = [float(b._pending_xp.get(&"footwork", 0.0)), float(b._pending_xp.get(&"shieldwork", 0.0))]
	assert_true(xp[Battle.Reaction.DODGE][0] > xp[Battle.Reaction.DODGE_FAILED][0])
	assert_true(xp[Battle.Reaction.DODGE_FAILED][0] > 0.0)
	assert_true(xp[Battle.Reaction.PERFECT_BLOCK][1] > xp[Battle.Reaction.BLOCK][1])
	assert_true(xp[Battle.Reaction.BLOCK][1] > 0.0)


func test_a_mistimed_strike_teaches_a_little() -> void:
	var b := _striking()
	b.press_strike(0.1)
	b.update(0.1)
	var missed := float(b._pending_xp.get(&"precision", 0.0))
	assert_true(missed > 0.0)
	var p := _striking()
	p.press_strike(p.strike_windup())
	p.update(p.strike_windup())
	assert_true(float(p._pending_xp.get(&"precision", 0.0)) > missed)


# --- attack patterns and statuses (D-081, step 2) ---------------------------

## Steps until the first enemy turn has happened; returns that turn's events.
func _first_enemy_turn(b: Battle) -> Array[Dictionary]:
	for i in 10:
		var hero_turns := b.turn_count
		var e := b.step()
		for x: Dictionary in e:
			if x["type"] in ["hit", "winding_up", "incoming", "block", "dodge", "parry"] and x["target"] == Battle.HERO \
					or x["type"] == "winding_up":
				return e
		assert_true(b.turn_count > hero_turns)
	return []


func test_heavy_attacks_wind_up_first() -> void:
	var slam := AttackDef.make("Slam", AttackDef.Type.NATURAL, 2.0)
	slam.heavy = true
	var b := Battle.new(_hero(), [_dummy({&"spd": 30, &"hp": 400}, [slam] as Array[AttackDef])] as Array[EnemyDef], 1)
	var hp := b.hero_unit.hp
	var e := _first_enemy_turn(b)
	assert_eq(_types(e), ["winding_up"])
	assert_almost_eq(b.hero_unit.hp, hp, 0.01, "no damage on the windup turn")
	assert_true(b.enemies[0].has_status(&"winding_up"))
	assert_true(b.preview(1)[0].winding_attack == slam, "the turn order knows it's coming")
	e = b.step()
	assert_true("hit" in _types(e))
	assert_false(b.enemies[0].has_status(&"winding_up"))
	assert_true(b.enemies[0].winding_attack == null)


func test_combo_hits_need_a_reaction_each() -> void:
	var claw := AttackDef.make("Claw", AttackDef.Type.NATURAL, 0.5)
	claw.hits = 3
	claw.windup = 0.5
	var auto := Battle.new(_hero(), [_dummy({&"spd": 30, &"hp": 400}, [claw] as Array[AttackDef])] as Array[EnemyDef], 1)
	assert_eq(_types(_first_enemy_turn(auto)).count("hit"), 3)
	var b := _incoming(_hero(), claw)
	var impact := 0.5
	for hit in 2:
		assert_true(b.has_incoming(), "hit %d waits" % hit)
		b.press_dodge(impact)
		assert_eq(_types(b.update(impact)).count("dodge"), 1)
		impact += 0.5
	assert_almost_eq(b.stamina, 0.0, 0.0001, "two dodges drain the Stamina")
	assert_eq(_types(b.press_dodge(impact)), ["no_stamina"])
	assert_true("hit" in _types(b.update(impact + 0.5)), "the third hit lands")
	assert_false(b.has_incoming())


func test_shell_cuts_damage_until_a_strong_hit_cracks_it() -> void:
	var def := _dummy({&"hp": 1000, &"def": 0})
	def.shell_reduction = 0.75
	def.shell_crack_turns = 2
	var plain := Battle.new(_hero(), [_dummy({&"hp": 1000, &"def": 0})] as Array[EnemyDef], 5)
	var full := _damage_dealt(plain._hit(plain.hero_unit, plain.enemies[0], 1.0, AttackDef.Type.WEAPON, &"", "Attack"))
	var b := Battle.new(_hero(), [def] as Array[EnemyDef], 5)
	var shell := b.enemies[0]
	assert_true(shell.has_status(&"shelled"))
	var cut := _damage_dealt(b._hit(b.hero_unit, shell, 1.0, AttackDef.Type.WEAPON, &"", "Attack"))
	assert_true(cut <= ceilf(full * 0.25) + 1.0, "%s vs %s" % [cut, full])
	b._hit(b.hero_unit, shell, 2.0, AttackDef.Type.WEAPON, &"", "Power Strike")
	assert_false(shell.has_status(&"shelled"))
	assert_eq(shell.statuses.get(&"cracked", 0), 2)
	b._end_enemy_turn(shell)
	assert_true(shell.has_status(&"cracked"))
	b._end_enemy_turn(shell)
	assert_true(shell.has_status(&"shelled"), "the shell grows back")


func test_a_perfect_strike_cracks_a_shell() -> void:
	# D-142: timing cracks a shell, not only Power Strike.
	for grade: Battle.Strike in [Battle.Strike.GREAT, Battle.Strike.PERFECT]:
		var def := _dummy({&"hp": 1000, &"def": 0, &"spd": 1})
		def.shell_reduction = 0.75
		var b := Battle.new(_found_hero(), [def] as Array[EnemyDef], 4)
		_to_hero_turn(b)
		b._strike_events(AbilityDef.load_by_id(&"attack"), b.enemies[0], grade)
		assert_eq(b.enemies[0].has_status(&"shelled"), grade != Battle.Strike.PERFECT, "grade %d" % grade)


func _damage_dealt(events: Array[Dictionary]) -> float:
	var total := 0.0
	for e: Dictionary in events:
		if e["type"] == "hit":
			total += float(e["damage"])
	return total


func test_enemies_enrage_below_their_hp_share() -> void:
	var def := _dummy({&"hp": 100, &"def": 0, &"spd": 10})
	def.enrage_at = 0.5
	var b := Battle.new(_hero(), [def] as Array[EnemyDef], 1)
	var e := b.enemies[0]
	b._hit(b.hero_unit, e, 0.1, AttackDef.Type.WEAPON, &"", "Poke")
	assert_false(e.has_status(&"enraged"))
	e.hp = 51.0
	assert_true("enraged" in _types(b._hit(b.hero_unit, e, 0.1, AttackDef.Type.WEAPON, &"", "Poke")))
	assert_almost_eq(e.stat(&"spd"), 15.0)
	assert_false("enraged" in _types(b._hit(b.hero_unit, e, 0.1, AttackDef.Type.WEAPON, &"", "Poke")), "once")


## A hero with Swordplay at `level`, Focus open.
func _sword_hero(level: int) -> Hero:
	var hero := _hero()
	hero.open_mechanic(Hero.FOCUS)
	hero.get_skill(&"swordplay").restore(level, 0.0, true)
	hero.get_skill(&"swordplay").apply_to(hero)
	return hero


func test_power_strike_interrupts_a_windup_and_nothing_else() -> void:
	# D-200: no more stagger; it breaks off a heavy attack being wound up.
	var b := Battle.new(_sword_hero(500), [_dummy({&"hp": 100000})] as Array[EnemyDef], 1)
	_to_hero_turn(b)
	b.focus = 4.0
	var before := b.enemies[0].next_time
	var e := b.hero_act(&"power_strike", 0)
	assert_false("interrupted" in _types(e), "nothing to interrupt")
	assert_almost_eq(b.enemies[0].next_time, before, 0.001, "no delay")
	_to_hero_turn(b)
	b.enemies[0].winding_attack = AttackDef.make("Slam", AttackDef.Type.NATURAL)
	b.enemies[0].statuses[&"winding_up"] = -1
	e = b.hero_act(&"power_strike", 0)
	assert_true("interrupted" in _types(e))
	assert_true(b.enemies[0].winding_attack == null)
	assert_false(b.enemies[0].has_status(&"winding_up"))


func test_flurry_strikes_three_times_with_a_ring_each() -> void:
	var b := Battle.new(_sword_hero(1), [_dummy({&"hp": 100000})] as Array[EnemyDef], 1)
	b.manual_reactions = true
	_to_hero_turn(b)
	b.focus = 2.0
	b.hero_act(&"flurry", 0)
	var hp := b.enemies[0].hp
	var rings := 0
	var now := 0.0
	var uses := 0
	while b.has_outgoing():
		rings += 1
		assert_eq(b.strike_hits_left(), 3 - rings)
		assert_true(b.strike_windup() < Battle.STRIKE_WINDUP_MAX / 1.5, "faster rings")
		b.begin_strike(now)
		now += b.strike_windup() + 1.0
		uses += _types(b.update(now)).count("ability")
	assert_eq(rings, 3)
	assert_eq(uses, 1, "announced once")
	assert_true(b.enemies[0].hp < hp)
	assert_false(b.is_awaiting_hero(), "the turn ends after the third")


func test_two_hits_in_one_action_crack_a_shell() -> void:
	var def := _dummy({&"hp": 100000})
	def.shell_reduction = 0.75
	var b := Battle.new(_sword_hero(1), [def] as Array[EnemyDef], 1)
	_to_hero_turn(b)
	b.focus = 4.0
	b.hero_act(&"attack", 0)
	assert_true(b.enemies[0].has_status(&"shelled"), "one hit doesn't")
	_to_hero_turn(b)
	var e := b.hero_act(&"flurry", 0)
	assert_true(b.enemies[0].has_status(&"cracked"), "Flurry's second hit does")
	assert_eq(_types(e).count("status"), 1)


# --- focus ------------------------------------------------------------------------

## Turns on manual hero turns and steps until the hero's turn waits for a choice.
func _to_hero_turn(b: Battle) -> void:
	b.manual_turns = true
	for i in 20:
		if b.is_awaiting_hero():
			return
		b.step()
	assert_true(b.is_awaiting_hero(), "reached the hero's turn")


func test_hero_turns_wait_for_a_choice() -> void:
	var b := Battle.new(_hero(), [_dummy({&"hp": 1000, &"spd": 1})] as Array[EnemyDef], 1)
	_to_hero_turn(b)
	var turns := b.turn_count
	assert_true(b.step().is_empty(), "nothing moves while the hero decides")
	assert_eq(b.turn_count, turns)
	var hp := b.enemies[0].hp
	b.hero_act(&"attack", 0)
	assert_false(b.is_awaiting_hero())
	assert_true(b.enemies[0].hp < hp)
	assert_true(b.hero_act(&"attack", 0).is_empty(), "one action per turn")


func test_hero_picks_the_target() -> void:
	var b := Battle.new(_hero(), [_dummy({&"hp": 500, &"spd": 1}), _dummy({&"hp": 50, &"spd": 1})] as Array[EnemyDef], 1)
	_to_hero_turn(b)
	b.hero_act(&"attack", 0)
	assert_true(b.enemies[0].hp < 500.0, "not the weakest: the one targeted")
	assert_almost_eq(b.enemies[1].hp, 50.0)


func test_abilities_cost_focus_on_the_hero_turn() -> void:
	var hero := _hero()
	hero.open_mechanic(Hero.FOCUS)
	hero.train(&"swordplay", 1_000_000)
	var b := Battle.new(hero, [_dummy({&"hp": 1000, &"spd": 1})] as Array[EnemyDef], 1)
	_to_hero_turn(b)
	b.focus = 1.0
	assert_false(b.can_use(&"cleave"), "Cleave needs 2 Focus")
	assert_true(b.can_use(&"attack"), "Attack is free")
	assert_true(b.hero_act(&"cleave").is_empty())
	b.focus = 2.0
	var hp := b.enemies[0].hp
	b.hero_act(&"cleave")
	assert_true(b.enemies[0].hp < hp)
	assert_almost_eq(b.focus, 0.0)


func test_focus_needs_the_ability() -> void:
	var b := Battle.new(_hero(), [_dummy()] as Array[EnemyDef], 1)
	b.focus = 3
	assert_false(b.can_use(&"cleave"))
	assert_true(b.can_use(&"attack"))


func test_auto_tactic_without_focus_only_attacks() -> void:
	var hero := _hero()
	hero.close_mechanic(Hero.FOCUS)
	hero.train(&"swordplay", 1_000_000)
	var b := Battle.new(hero, [_dummy({&"hp": 100000, &"spd": 1})] as Array[EnemyDef], 1)
	var types: Array = []
	for i in 12:
		types.append_array(_types(b.step()))
	assert_false("ability" in types, "no abilities before Focus opens (D-178)")


func test_focus_comes_from_stats_not_hits() -> void:
	var hero := _hero()
	var b := Battle.new(hero, [_dummy({&"hp": 100000, &"spd": 40})] as Array[EnemyDef], 1)
	assert_almost_eq(b.focus, 0.0, 0.0001, "starting Focus is 0")
	assert_eq(b.max_focus(), 3)
	var hero_turns := 0
	while hero_turns < 2:
		if b.preview(1)[0].is_hero:
			hero_turns += 1
		b.step()
	assert_almost_eq(b.focus, 1.0, 0.0001, "0.5 per hero turn; the many hits taken add nothing")


func test_focus_stats_raise_start_cap_and_regen() -> void:
	var hero := _hero()
	_give(hero, &"focus_start", 2.0)
	_give(hero, &"focus_max", 1.0)
	_give(hero, &"focus_regen", 0.5)
	var b := Battle.new(hero, [_dummy({&"hp": 100000})] as Array[EnemyDef], 1)
	assert_almost_eq(b.focus, 2.0)
	assert_eq(b.max_focus(), 4)
	for i in 20:
		b.step()
	assert_almost_eq(b.focus, 4.0, 0.0001, "capped at 4")


func test_spending_focus_trains_composure() -> void:
	var hero := _hero()
	hero.open_mechanic(Hero.FOCUS)
	var b := Battle.new(hero, [_dummy({&"hp": 100000})] as Array[EnemyDef], 1)
	hero.train(&"swordplay", hero.get_skill(&"swordplay").def.xp_to_next(0))
	_to_hero_turn(b)
	b.focus = 3.0
	b.hero_act(&"power_strike", 0)
	assert_false(hero.get_skill(&"composure").discovered, "held until the fight is won (D-065)")
	b.enemies[0].hp = 1.0
	var events := b.run_to_end()
	assert_true(b.won())
	assert_true(hero.get_skill(&"composure").discovered)
	assert_true(events.any(func(e: Dictionary) -> bool: return e["type"] == "learn"))
	assert_true(hero.get_skill(&"composure").level > 0)


func test_lost_fights_teach_nothing() -> void:
	var hero := _hero()
	var b := Battle.new(hero, [_dummy({&"hp": 100000, &"atk": 60, &"spd": 30})] as Array[EnemyDef], 1)
	b.run_to_end()
	assert_false(b.won())
	assert_false(hero.get_skill(&"endurance").discovered, "took plenty of hits, learned nothing")
	assert_eq(hero.get_skill(&"endurance").level, 0)


func test_fleeing_keeps_what_the_fight_taught() -> void:
	# D-103 (changing D-065): an escape keeps the skill XP the fight taught; only losses don't.
	var hero := _hero()
	var b := Battle.new(hero, [_dummy({&"hp": 100000, &"spd": 1})] as Array[EnemyDef], 3)
	b.hero_unit.hp = 50.0
	b._learn("took_damage", &"", 5.0)
	b.request_flee()
	while not b.is_over():
		b.step()
		if not b.flee_pending and not b.is_over():
			b.request_flee()
	assert_true(b.fled())
	assert_true(hero.get_skill(&"endurance").discovered)


func test_composure_milestones() -> void:
	var hero := _hero()
	var c := hero.get_skill(&"composure")
	var start := hero.stats.get_value(&"focus_start")
	hero.train(&"composure", 1_000_000)
	assert_true(c.level >= 300)
	assert_almost_eq(hero.stats.get_value(&"focus_max"), 5.0, 0.0001, "+1 at 100 and 300")
	assert_almost_eq(hero.stats.get_value(&"focus_start"), start + 1.0, 0.0001, "+1 at 50")
	assert_true(hero.stats.get_value(&"focus_regen") > 0.5)


# --- learning by doing ----------------------------------------------------------------

func test_combat_skills_start_hidden() -> void:
	var hero := _hero()
	assert_false(hero.get_skill(&"endurance").discovered)
	assert_false(hero.get_skill(&"fire_resistance").discovered)
	assert_false(hero.get_skill(&"swordplay").discovered, "trained skills wait for their minigame (D-107)")


func test_fire_damage_teaches_fire_resistance() -> void:
	var hero := _hero()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var results: Array[Dictionary] = []
	for i in 30:
		results.append_array(CombatLearning.on_event(hero, "took_damage", &"fire", 1.0, rng))
	var fire := results.filter(func(r: Dictionary) -> bool: return r["skill"] == &"fire_resistance")
	assert_true(fire.size() > 0)
	assert_true(fire[0]["discovered"], "first gain discovers the skill")
	assert_true(String(fire[0]["text"]).contains("discovered"))
	assert_true(hero.get_skill(&"fire_resistance").discovered)
	assert_true(hero.get_skill(&"fire_resistance").level > 0)
	assert_true(hero.stats.get_value(&"fire_resist") > 0.0)


func test_plain_damage_never_teaches_fire_resistance() -> void:
	var hero := _hero()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 50:
		CombatLearning.on_event(hero, "took_damage", &"", 1.0, rng)
	assert_false(hero.get_skill(&"fire_resistance").discovered)
	assert_true(hero.get_skill(&"endurance").discovered, "but Endurance learns from any hit")


func test_magic_hits_teach_warding() -> void:
	var m := _incoming(_hero(), AttackDef.make("Spell", AttackDef.Type.MAGIC))
	m.update(1.5)
	assert_eq(m._pending_counts.get(&"warding", 0), 1, "D-216: a magic hit counts toward discovery")
	var plain := _incoming(_hero())
	plain.update(1.5)
	assert_eq(plain._pending_counts.get(&"warding", 0), 0, "a physical hit doesn't")
	var hero := _hero()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var before := hero.stats.get_value(&"mdef")
	for i in 30:
		CombatLearning.on_event(hero, "took_magic", &"pierce", 1.0, rng)
	assert_true(hero.get_skill(&"warding").level > 0)
	assert_true(hero.stats.get_value(&"mdef") > before, "it grows magic defence")

func test_bigger_hits_teach_more() -> void:
	var b := Battle.new(_hero(), [_dummy()] as Array[EnemyDef], 1)
	assert_true(b._significance(40.0, b.hero_unit) > b._significance(5.0, b.hero_unit))


# --- summons (D-058) ------------------------------------------------------------

func _summoner() -> EnemyDef:
	var e := _dummy({&"hp": 100, &"spd": 1000})
	e.summon_id = &"sporeling"
	e.summon_count = 2
	e.summon_at.assign([0.6, 0.3])
	return e


func test_summons_at_each_threshold_once() -> void:
	var b := Battle.new(_hero(), [_summoner()] as Array[EnemyDef], 1)
	b.step()  # the summoner is much faster: its turn, at full HP, is an attack
	assert_eq(b.enemies.size(), 1, "no summon above 60% HP")
	b.enemies[0].hp = 60.0
	var events := b.step()
	assert_eq(b.enemies.size(), 3, "two sporelings join at 60%")
	assert_eq(events[0]["type"], "summon")
	assert_eq(b.enemies[1].display_name, "Sporeling A")
	assert_eq(b.enemies[2].display_name, "Sporeling B")
	b.enemies[0].hp = 50.0
	b.step()
	assert_eq(b.enemies.size(), 3, "the 60% threshold is used up")
	b.enemies[0].hp = 30.0
	b.step()
	assert_eq(b.enemies.size(), 5, "two more at 30%")
	assert_eq(b.enemies[4].display_name, "Sporeling D")


func test_summoned_enemies_count_for_victory() -> void:
	var b := Battle.new(_hero(), [_summoner()] as Array[EnemyDef], 1)
	b.enemies[0].hp = 50.0
	b.step()
	b.enemies[0].hp = 0.0
	assert_false(b.is_over())
	b.run_to_end()
	assert_true(b.enemies.size() >= 3, "the sporelings were summoned")
	if b.won():
		for e: Combatant in b.enemies:
			assert_false(e.is_alive(), "victory needs the summons down too")



# --- fleeing (D-062) ------------------------------------------------------------

func test_flee_chance_follows_speed() -> void:
	var b := Battle.new(_hero(), [_dummy({&"spd": 10}), _dummy({&"spd": 5})] as Array[EnemyDef], 1)
	assert_almost_eq(b.flee_chance(), 0.5, 0.0001, "same SPD as the fastest enemy")
	var fast := Battle.new(_hero(), [_dummy({&"spd": 80})] as Array[EnemyDef], 1)
	assert_almost_eq(fast.flee_chance(), Battle.FLEE_MIN, 0.0001, "much faster enemy: the floor")
	var slow := Battle.new(_hero(), [_dummy({&"spd": 2})] as Array[EnemyDef], 1)
	assert_almost_eq(slow.flee_chance(), Battle.FLEE_MAX, 0.0001, "much slower enemy: the ceiling")


func test_flee_uses_the_hero_turn() -> void:
	var escaped := 0
	for seed in range(1, 41):
		var b := Battle.new(_hero(), [_dummy({&"hp": 100000, &"spd": 1})] as Array[EnemyDef], seed)
		b.request_flee()
		while not b.preview(1)[0].is_hero:
			b.step()
		var hp := b.enemies[0].hp
		var events := b.step()
		assert_eq(b.enemies[0].hp, hp, "no attack on a flee turn")
		assert_false(b.flee_pending)
		if b.fled():
			escaped += 1
			assert_true(b.is_over())
			assert_false(b.won())
			assert_eq(events[0]["type"], "fled")
		else:
			assert_eq(events[0]["type"], "flee_failed")
	assert_true(escaped >= 30, "95%% chance: escaped %d of 40" % escaped)


func test_some_fights_cannot_be_fled() -> void:
	var b := Battle.new(_hero(), [_dummy()] as Array[EnemyDef], 1)
	b.allow_flee = false
	b.request_flee()
	assert_false(b.flee_pending)


# --- rank unlocks (D-079) -----------------------------------------------------

func test_steady_guard_gives_focus_on_a_parry() -> void:
	var hero := _hero()
	hero.get_skill(&"shieldwork").restore(50, 0.0, true)
	hero.get_skill(&"shieldwork").apply_to(hero)
	var b := _incoming(hero)
	b.focus = 0.0
	b.set_block(true, 1.0)
	b.update(2.0)
	assert_almost_eq(b.focus, 0.25)


func test_recovery_heals_after_a_won_fight() -> void:
	var hero := _hero()
	hero.get_skill(&"endurance").restore(50, 0.0, true)
	hero.get_skill(&"endurance").apply_to(hero)
	var b := Battle.new(hero, [_dummy({&"hp": 1, &"atk": 0})] as Array[EnemyDef], 1)
	b.hero_unit.hp = 50.0
	var events := b.run_to_end()
	assert_true(b.won())
	var types: Array = events.map(func(x: Dictionary) -> String: return x["type"])
	assert_true("heal" in types)
	assert_almost_eq(hero.hp, 50.0 + 0.05 * hero.max_hp(), 0.01)


# --- timed strikes (D-089) ----------------------------------------------------------

## A manual battle (turns and reactions) at the hero's first turn, attack chosen on enemy 0
## and its ring started at t = 0 (impact at b.strike_windup()).
func _striking(seed: int = 4) -> Battle:
	var b := Battle.new(_found_hero(), [_dummy({&"hp": 1000, &"def": 0, &"spd": 1})] as Array[EnemyDef], seed)
	b.manual_reactions = true
	_to_hero_turn(b)
	b.hero_act(&"attack", 0)
	assert_true(b.has_outgoing(), "the attack waits for its timing")
	b.begin_strike(0.0)
	return b


func test_strikes_wait_for_their_ring() -> void:
	var b := _striking()
	assert_false(b.is_awaiting_hero())
	assert_true(b.step().is_empty(), "nothing moves during the strike")
	var w := b.strike_windup()
	assert_true(w >= Battle.STRIKE_WINDUP_MIN and w <= Battle.STRIKE_WINDUP_MAX)
	assert_almost_eq(b.strike_progress(w / 2.0), 0.5)
	assert_true(b.update(w - 0.01).is_empty())
	assert_true(b.update(w + b.strike_window() - 0.01).is_empty(), "late presses still count")
	var e := b.update(w + b.strike_window())
	assert_true("hit" in _types(e))
	assert_false("strike_great" in _types(e) or "strike_perfect" in _types(e), "no press, no bonus")
	assert_false(b.has_outgoing())


func test_strike_grades() -> void:
	var b := _striking()
	var impact := b.strike_windup()
	assert_eq(b.grade_strike(impact + 0.01, impact), Battle.Strike.PERFECT)
	assert_eq(b.grade_strike(impact - 0.03, impact), Battle.Strike.GREAT)
	assert_eq(b.grade_strike(impact + 0.05, impact), Battle.Strike.NONE)
	assert_eq(b.grade_strike(impact + 0.05, impact), Battle.Strike.NONE, "a clear miss is not a Great (D-094)")
	assert_eq(b.grade_strike(impact - 0.1, impact), Battle.Strike.NONE)
	assert_eq(b.grade_strike(impact - 0.3, impact), Battle.Strike.NONE)
	assert_eq(b.grade_strike(-1.0, impact), Battle.Strike.NONE)


func test_timed_strikes_multiply_damage() -> void:
	var plain := _striking()
	var base := _damage_dealt(plain.update(5.0))
	var great := _striking()
	great.press_strike(great.strike_windup() - 0.025)
	var g := great.update(great.strike_windup() - 0.025)
	assert_true("strike_great" in _types(g))
	assert_almost_eq(_damage_dealt(g), base * great.strike_mult(Battle.Strike.GREAT), 1.0)
	var perfect := _striking()
	perfect.press_strike(perfect.strike_windup())
	var p := perfect.update(perfect.strike_windup())
	assert_true("strike_perfect" in _types(p))
	assert_almost_eq(_damage_dealt(p), base * perfect.strike_mult(Battle.Strike.PERFECT), 1.0)


func test_a_mistimed_strike_is_a_normal_hit() -> void:
	var b := _striking()
	b.press_strike(0.2)
	b.press_strike(b.strike_windup())  # only the first press counts
	var e := b.update(0.2)
	assert_false(b.has_outgoing(), "a press strikes at once (D-092)")
	assert_true("hit" in _types(e))
	assert_false("strike_great" in _types(e) or "strike_perfect" in _types(e))


func test_skipping_lands_a_waiting_strike() -> void:
	var b := _striking()
	b.run_to_end()
	assert_true(b.is_over())


func test_strike_rings_vary_in_length() -> void:
	var lengths := {}
	for seed in range(1, 9):
		lengths[snappedf(_striking(seed).strike_windup(), 0.01)] = true
	assert_true(lengths.size() >= 4, "not a fixed beat: %s" % [lengths.keys()])


func test_swordplay_barely_moves_strike_windows() -> void:
	# D-096: Perfects never get easy. Even far past region 1, the windows stay near the base.
	var hero := _hero()
	var b := Battle.new(hero, [_dummy()] as Array[EnemyDef], 1)
	hero.get_skill(&"swordplay").restore(100000, 0.0, true)
	hero.get_skill(&"swordplay").apply_to(hero)
	assert_true(b.perfect_strike_window() <= 0.03 + 0.0001, "Perfect is capped")
	assert_true(b.strike_window() <= 0.06 + 0.0001, "Great is capped")


func test_strike_bonuses_are_stats() -> void:
	var hero := _hero()
	var b := Battle.new(hero, [_dummy()] as Array[EnemyDef], 1)
	assert_almost_eq(b.strike_mult(Battle.Strike.NONE), 1.0)
	assert_almost_eq(b.strike_mult(Battle.Strike.GREAT), 1.2)
	assert_almost_eq(b.strike_mult(Battle.Strike.PERFECT), 1.5)
	_give(hero, &"perfect_strike_bonus", 1.0)
	assert_almost_eq(b.strike_mult(Battle.Strike.PERFECT), 2.5)


func test_timed_strikes_teach_precision() -> void:
	var b := _striking()
	b.press_strike(b.strike_windup())
	b.update(b.strike_windup())
	assert_true(b._pending_xp.get(&"precision", 0.0) > 0.0, "a Perfect strike teaches Precision")
	var plain := _striking()
	plain.update(5.0)
	assert_eq(plain._pending_xp.get(&"precision", 0.0), 0.0, "an untimed strike teaches nothing")


func test_precision_raises_perfect_faster_than_great() -> void:
	var hero := _hero()
	var b := Battle.new(hero, [_dummy()] as Array[EnemyDef], 1)
	var p := hero.get_skill(&"precision")
	assert_true(p.def.starts_hidden, "Precision is found by doing")
	p.restore(250, 0.0, true)
	p.apply_to(hero)
	var great := b.strike_mult(Battle.Strike.GREAT) - 1.2
	var perfect := b.strike_mult(Battle.Strike.PERFECT) - 1.5
	assert_true(great > 0.0)
	assert_almost_eq(perfect / great, 2.5, 0.01)


# --- damage types (D-102) -------------------------------------------------------------

func test_physical_damage_never_heals() -> void:
	var b := Battle.new(_hero(), [_dummy({&"hp": 1000, &"blunt_resist": 2.0, &"fire_resist": 2.0})] as Array[EnemyDef], 1)
	assert_eq(b._damage(b.hero_unit, b.enemies[0], 1.0, &"blunt"), 0.0, "immune at most")
	assert_true(b._damage(b.hero_unit, b.enemies[0], 1.0, &"fire") < 0.0, "elements absorb")


func test_resistances_cut_their_damage_type() -> void:
	var hero := _hero()
	_give(hero, &"pierce_resist", 0.5)
	var b := Battle.new(hero, [_dummy({&"atk": 50})] as Array[EnemyDef], 1)
	var pierce := 0.0
	var slash := 0.0
	for i in 40:
		pierce += b._damage(b.enemies[0], b.hero_unit, 1.0, &"pierce")
		slash += b._damage(b.enemies[0], b.hero_unit, 1.0, &"slash")
	assert_almost_eq(pierce / slash, 0.5, 0.08)


func test_taking_a_damage_type_teaches_its_resistance() -> void:
	var b := Battle.new(_found_hero(), [_dummy({&"atk": 30}, [AttackDef.make("Claw", AttackDef.Type.NATURAL, 1.0, &"slash")] as Array[AttackDef])] as Array[EnemyDef], 5)
	for i in 40:
		b._resolve_attack(b.enemies[0], b.enemies[0].enemy_def.attacks[0], Battle.Reaction.NONE)
		b.hero_unit.hp = b.hero_unit.max_hp()
	assert_true(float(b._pending_xp.get(&"slash_resistance", 0.0)) > 0.0)
	assert_eq(float(b._pending_xp.get(&"pierce_resistance", 0.0)), 0.0)


func test_the_fixed_sword_hits_slash_and_physical_types_stay_out_of_the_log() -> void:
	var hero := _hero()
	var b := Battle.new(hero, [_dummy({&"hp": 1000})] as Array[EnemyDef], 1)
	var hits := b._hero_act(b._ability(&"attack"), b.enemies[0])
	var hit: Dictionary = hits.filter(func(e: Dictionary) -> bool: return e["type"] == "hit")[0]
	assert_eq(hit["damage_type"], &"slash", "the hero's sword (D-118)")
	assert_false(String(hit["damage_type"]) in String(hit["text"]))


# --- Slayer, Field Medicine, Escape Artist (D-103) ------------------------------------------

func _family(f: StringName, stats: Dictionary = {}) -> EnemyDef:
	var d := _dummy(stats)
	d.family = f
	return d


func test_defeating_a_family_teaches_its_slayer_skill() -> void:
	var b := Battle.new(_found_hero(), [_family(&"beast", {&"hp": 1})] as Array[EnemyDef], 1)
	b._hit(b.hero_unit, b.enemies[0], 1.0, AttackDef.Type.WEAPON, &"slash", "Attack")
	assert_false(b.enemies[0].is_alive())
	assert_true(float(b._pending_xp.get(&"beast_slayer", 0.0)) > 0.0)
	assert_eq(float(b._pending_xp.get(&"plant_slayer", 0.0)), 0.0)


func test_slayer_raises_damage_against_its_family_only() -> void:
	var hero := _hero()
	_give(hero, &"beast_slayer", 1.0)
	var b := Battle.new(hero, [_family(&"beast", {&"hp": 100000}), _family(&"plant", {&"hp": 100000})] as Array[EnemyDef], 1)
	var beast := 0.0
	var plant := 0.0
	for i in 40:
		beast += b._damage(b.hero_unit, b.enemies[0], 1.0, &"slash")
		plant += b._damage(b.hero_unit, b.enemies[1], 1.0, &"slash")
	assert_almost_eq(beast / plant, 2.0, 0.15)


func test_field_medicine_boosts_healing_everywhere() -> void:
	var hero := _hero()
	hero.inventory.add(ItemDef.load_by_id(&"potion"), 2)
	hero.hp = 1.0
	var plain := hero.inventory.use(&"potion", hero)
	_give(hero, &"item_heal_bonus", 0.5)
	hero.hp = 1.0
	assert_almost_eq(hero.inventory.use(&"potion", hero), plain * 1.5, 0.01, "out of combat too")


func test_healing_in_a_fight_teaches_field_medicine() -> void:
	var hero := _found_hero()
	hero.inventory.add(ItemDef.load_by_id(&"potion"), 1)
	hero.hp = 10.0
	var b := Battle.new(hero, [_dummy({&"hp": 1000, &"spd": 1})] as Array[EnemyDef], 1)
	_to_hero_turn(b)
	b.hero_use_item(&"potion")
	assert_true(float(b._pending_xp.get(&"field_medicine", 0.0)) > 0.0)


func test_escape_artist_raises_flee_chance() -> void:
	var hero := _hero()
	var b := Battle.new(hero, [_dummy({&"spd": 40})] as Array[EnemyDef], 1)
	var before := b.flee_chance()
	_give(hero, &"flee_bonus", 0.5)
	assert_true(b.flee_chance() > before)


func test_fled_fights_teach_but_lost_ones_do_not() -> void:
	# D-103: an escape keeps what the fight taught (and teaches Escape Artist).
	var hero := _hero()
	var b := Battle.new(hero, [_dummy({&"spd": 1, &"hp": 1000})] as Array[EnemyDef], 1)
	_give(hero, &"flee_bonus", 100.0)
	b._pending_xp[&"endurance"] = 50.0
	var events := b._try_flee()
	assert_true(b.fled())
	assert_eq(hero.discovery_progress(&"escape_artist"), 1, "the escape counts toward Escape Artist")
	assert_true(hero.get_skill(&"endurance").xp > 0.0 or hero.get_skill(&"endurance").level > 0, "the fight's XP is kept")
	assert_true(events.any(func(e: Dictionary) -> bool: return e["type"] == "learn"))


# --- skill discovery (D-107) -----------------------------------------------------------

func test_a_locked_skill_learns_nothing_until_its_condition_is_met() -> void:
	var hero := _hero()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var fm := hero.get_skill(&"field_medicine")
	assert_true(fm.is_locked())
	for i in fm.def.discovery_count - 1:
		var r := CombatLearning.on_event(hero, "healed", &"", 1.0, rng)
		assert_true(r.is_empty(), "no XP and no discovery yet")
	assert_false(fm.discovered)
	assert_eq(fm.xp, 0.0)
	var found := CombatLearning.on_event(hero, "healed", &"", 1.0, rng)
	assert_true(fm.discovered)
	assert_eq(found.size(), 1)
	assert_true(String(found[0]["text"]).ends_with("Field Medicine discovered!"))
	assert_eq(fm.xp, 0.0, "the discovering event teaches nothing yet")
	CombatLearning.on_event(hero, "healed", &"", 1.0, rng)
	assert_true(fm.xp > 0.0 or fm.level > 0, "learning starts after discovery")


func test_conditions_respect_their_filters() -> void:
	var hero := _hero()
	var rng := RandomNumberGenerator.new()
	CombatLearning.on_event(hero, "took_damage", &"pierce", 1.0, rng)
	CombatLearning.on_event(hero, "defeated", &"", 1.0, rng, &"plant")
	assert_eq(hero.discovery_progress(&"pierce_resistance"), 1)
	assert_eq(hero.discovery_progress(&"slash_resistance"), 0)
	assert_eq(hero.discovery_progress(&"plant_slayer"), 1)
	assert_eq(hero.discovery_progress(&"beast_slayer"), 0)


func test_first_xp_skills_appear_with_their_first_xp() -> void:
	var hero := _hero()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	assert_false(hero.get_skill(&"footwork").is_locked(), "no condition")
	var r := CombatLearning.on_event(hero, "dodged", &"", 1.0, rng)
	assert_true(hero.get_skill(&"footwork").discovered)
	assert_true(r.any(func(e: Dictionary) -> bool: return e["discovered"]))


func test_lost_fights_count_nothing_toward_discovery() -> void:
	var hero := _hero()
	var b := Battle.new(hero, [_dummy({&"hp": 1000})] as Array[EnemyDef], 1)
	b._learn("healed", &"", 1.0)
	assert_eq(hero.discovery_progress(&"field_medicine"), 0, "held until the fight is won or fled")
	b._apply_learning()
	assert_eq(hero.discovery_progress(&"field_medicine"), 1)


func test_discovery_progress_is_saved() -> void:
	var hero := _hero()
	hero.count_discovery(&"beast_slayer", 7)
	hero.discover(&"swordplay")
	var loaded := _hero()
	loaded.load_save(hero.to_save())
	assert_eq(loaded.discovery_progress(&"beast_slayer"), 7)
	assert_true(loaded.get_skill(&"swordplay").discovered)
	assert_false(loaded.get_skill(&"footwork").discovered)


# --- command menu (D-109) --------------------------------------------------------------

func test_wait_skips_the_turn() -> void:
	var b := Battle.new(_hero(), [_dummy({&"hp": 1000, &"spd": 1})] as Array[EnemyDef], 1)
	_to_hero_turn(b)
	var hp := b.enemies[0].hp
	var focus := b.focus
	var events := b.hero_wait()
	assert_eq(events[0]["type"], "wait")
	assert_false(b.is_awaiting_hero(), "the turn is over")
	assert_almost_eq(b.enemies[0].hp, hp)
	assert_almost_eq(b.focus, focus)
	assert_true(b.hero_wait().is_empty(), "only on the hero's turn")


# --- weakness tiers (D-112) --------------------------------------------------------------

func test_tiers_scale_damage() -> void:
	var hits := {}
	for v: float in [0.0, DamageTypes.WEAK, DamageTypes.RESIST, DamageTypes.IMMUNE]:
		var b := Battle.new(_hero(), [_dummy({&"hp": 100000, &"def": 0, &"slash_resist": v})] as Array[EnemyDef], 3)
		var e := b._hit(b.hero_unit, b.enemies[0], 1.0, AttackDef.Type.WEAPON, &"slash", "Attack")
		hits[v] = e[0]
	assert_almost_eq(float(hits[DamageTypes.WEAK]["damage"]) / float(hits[0.0]["damage"]), 1.5, 0.05)
	assert_almost_eq(float(hits[DamageTypes.RESIST]["damage"]) / float(hits[0.0]["damage"]), 0.5, 0.05)
	assert_eq(float(hits[DamageTypes.IMMUNE]["damage"]), 0.0)
	assert_eq(hits[DamageTypes.WEAK]["tier"], &"weak")
	assert_eq(hits[DamageTypes.RESIST]["tier"], &"resist")
	assert_eq(hits[0.0]["tier"], &"")
	assert_true(hits[0.0]["reveals"], "even a neutral hit reveals")
	assert_true(String(hits[DamageTypes.WEAK]["text"]).contains("weak to slash"))


func test_enemy_hits_on_the_hero_reveal_nothing() -> void:
	var b := Battle.new(_hero(), [_dummy()] as Array[EnemyDef], 3)
	var e := b._hit(b.enemies[0], b.hero_unit, 1.0, AttackDef.Type.NATURAL, &"slash", "Bite")
	assert_false(e[0]["reveals"])


func test_first_hit_reveals_and_is_saved() -> void:
	var world := WorldState.new()
	var slime := EnemyDef.load_by_id(&"slime")
	assert_eq(EnemyKnowledge.tag_text(world, slime), "")
	assert_true(EnemyKnowledge.record(world, &"slime", &"slash"))
	assert_eq(EnemyKnowledge.tag_text(world, slime), "", "slash is neutral on a slime")
	EnemyKnowledge.record(world, &"slime", &"fire")
	EnemyKnowledge.record(world, &"slime", &"blunt")
	assert_false(EnemyKnowledge.record(world, &"slime", &"fire"), "already known")
	assert_eq(EnemyKnowledge.tag_text(world, slime), "Weak: Fire   Resists: Blunt")
	var loaded := WorldState.from_save(world.to_save())
	assert_eq(EnemyKnowledge.tag_text(loaded, slime), "Weak: Fire   Resists: Blunt")


func test_focus_abilities_wait_for_arc_2() -> void:
	# D-178: skills still grant them, but fights don't offer them until Focus is open.
	var hero := _hero()
	hero.train(&"swordplay", 1_000_000)
	assert_true(hero.abilities.has(&"cleave"))
	var b := Battle.new(hero, [_dummy(), _dummy()] as Array[EnemyDef], 1)
	b.focus = 5.0
	assert_false(b.can_use(&"cleave"))
	assert_false(b.can_use(&"power_strike"))
	var ids: Array[StringName] = []
	for a: AbilityDef in b.hero_abilities():
		ids.append(a.id)
	assert_eq(ids, [&"attack"] as Array[StringName], "only Attack")
	assert_eq(b._choose_hero_ability().id, &"attack", "auto-battle doesn't Cleave")


func test_dodge_and_block_wait_for_their_constructs() -> void:
	# D-183: a new hero only attacks; enemy hits land unanswered.
	var hero := (load("res://data/hero/starting_hero.tres") as HeroDef).create_hero()
	var b := Battle.new(hero, [_dummy({&"hp": 1000})] as Array[EnemyDef], 1)
	assert_false(b.can_dodge())
	assert_false(b.can_block())
	b.bot_reaction = 1.0
	assert_eq(b._bot_reaction(AttackDef.new()), Battle.Reaction.NONE, "the bot can't either")
	hero.open_mechanic(Hero.DODGE)
	assert_true(b.can_dodge())
	assert_false(b.can_block())


func test_fights_train_swordplay_and_keeping_up_trains_footwork() -> void:
	# D-185: growing by grinding. Hitting trains Swordplay; hitting a faster foe, Footwork.
	var hero := _hero()
	var b := Battle.new(hero, [_dummy({&"hp": 100000, &"spd": 50})] as Array[EnemyDef], 3)
	for i in 40:
		b._hit(b.hero_unit, b.enemies[0], 10.0, AttackDef.Type.WEAPON, &"slash", "Attack")
	assert_true(float(b._pending_xp.get(&"swordplay", 0.0)) > 0.0, "Swordplay from dealing damage")
	assert_true(float(b._pending_xp.get(&"footwork", 0.0)) > 0.0, "Footwork from keeping up")
	var slow := Battle.new(_hero(), [_dummy({&"hp": 100000, &"spd": 1})] as Array[EnemyDef], 3)
	for i in 40:
		slow._hit(slow.hero_unit, slow.enemies[0], 10.0, AttackDef.Type.WEAPON, &"slash", "Attack")
	assert_eq(float(slow._pending_xp.get(&"footwork", 0.0)), 0.0, "a slower foe teaches no speed")


# --- lingering statuses (D-201) -------------------------------------------------

func _afflicting(status: StringName, damage_type: StringName = &"") -> AttackDef:
	var a := AttackDef.make("Sting", AttackDef.Type.NATURAL, 1.0, damage_type)
	a.inflicts = status
	return a


func test_a_landed_or_blocked_hit_afflicts_a_dodged_one_doesnt() -> void:
	var b := Battle.new(_hero(), [_dummy()] as Array[EnemyDef], 1)
	var sting := _afflicting(&"poisoned")
	b._resolve_attack(b.enemies[0], sting, Battle.Reaction.DODGE)
	assert_eq(b.hero_unit.stacks(&"poisoned"), 0, "a dodge avoids it")
	b.guard = 2.0
	var e := b._resolve_attack(b.enemies[0], sting, Battle.Reaction.BLOCK)
	assert_true("afflicted" in _types(e), "a block lessens the hit, not the status")
	b._resolve_attack(b.enemies[0], sting, Battle.Reaction.NONE)
	assert_eq(b.hero_unit.stacks(&"poisoned"), 2, "poison stacks")
	assert_true(b.hero_unit.has_status(&"poisoned"))


## Steps to the hero's turn, returning the events of the step that brought it.
func _step_to_hero_turn(b: Battle) -> Array[Dictionary]:
	b.manual_turns = true
	for i in 20:
		var e := b.step()
		if b.is_awaiting_hero() or b.is_over():
			return e
	assert_true(false, "reached the hero's turn")
	return []


func test_poison_ticks_per_stack_at_the_start_of_the_hero_s_turn_and_fades() -> void:
	var b := Battle.new(_hero(), [_dummy({&"hp": 100000, &"atk": 0})] as Array[EnemyDef], 1)
	var poison := StatusDef.load_by_id(&"poisoned")
	b.hero_unit.afflict(poison)
	b.hero_unit.afflict(poison)
	var hp := b.hero_unit.hp
	var max_hp := b.hero_unit.max_hp()
	var e := _step_to_hero_turn(b)
	var types := _types(e)
	assert_true("status_tick" in types and "hero_turn" in types, "it ticks as the hero's turn begins (D-204)")
	assert_true(types.find("status_tick") < types.find("hero_turn"), "before the hero chooses")
	assert_almost_eq(hp - b.hero_unit.hp, roundf(max_hp * poison.tick_share * 2), 0.001)
	assert_false("status_tick" in _types(b.hero_wait()), "the hero's action doesn't tick")
	for i in poison.turns:
		_step_to_hero_turn(b)
		b.hero_wait()
	assert_false(b.hero_unit.has_status(&"poisoned"), "it wears off")


func test_a_tick_that_kills_ends_the_fight_before_the_hero_acts() -> void:
	var b := Battle.new(_hero(), [_dummy({&"hp": 100000, &"atk": 0})] as Array[EnemyDef], 1)
	b.hero_unit.afflict(StatusDef.load_by_id(&"burning"))
	b.hero_unit.hp = 1.0
	var types := _types(_step_to_hero_turn(b))
	assert_true(b.is_over())
	assert_true("defeat" in types)
	assert_false("hero_turn" in types, "no menu for a fallen hero")


func test_resistance_lessens_a_status_and_past_100_percent_heals() -> void:
	var hero := _hero()
	var b := Battle.new(hero, [_dummy()] as Array[EnemyDef], 1)
	var poison := StatusDef.load_by_id(&"poisoned")
	_give(hero, &"poison_resist", 0.5)
	var e := b._status_damage(b.hero_unit, poison, 0.1)
	assert_almost_eq(float(e[0]["damage"]), roundf(b.hero_unit.max_hp() * 0.05), 0.001)
	_give(hero, &"poison_resist", 1.0)
	b.hero_unit.hp = 10.0
	e = b._status_damage(b.hero_unit, poison, 0.1)
	assert_eq(String(e[0]["type"]), "status_heal", "150%: the poison heals (D-038)")
	assert_true(b.hero_unit.hp > 10.0)


func test_status_damage_trains_its_resistance() -> void:
	var hero := _found_hero()
	var b := Battle.new(hero, [_dummy({&"hp": 1})] as Array[EnemyDef], 1)
	var poison := StatusDef.load_by_id(&"poisoned")
	for i in 40:
		b._status_damage(b.hero_unit, poison, 0.05)
	assert_true(b._pending_xp.get(&"poison_resistance", 0.0) > 0.0)


func test_burning_refreshes_and_wait_puts_it_out() -> void:
	var b := Battle.new(_hero(), [_dummy({&"hp": 100000, &"atk": 0})] as Array[EnemyDef], 1)
	b.manual_turns = true
	var burn := _afflicting(&"burning", &"fire")
	b._resolve_attack(b.enemies[0], burn, Battle.Reaction.NONE)
	b._resolve_attack(b.enemies[0], burn, Battle.Reaction.NONE)
	assert_eq(b.hero_unit.stacks(&"burning"), 1, "burning doesn't stack")
	_to_hero_turn(b)
	var hp := b.hero_unit.hp
	var e := b.hero_wait()
	assert_true("cured" in _types(e))
	assert_false("status_tick" in _types(e), "put out before it ticks")
	assert_almost_eq(b.hero_unit.hp, hp)


func test_auto_tactic_waits_out_a_fresh_burn() -> void:
	var b := Battle.new(_hero(), [_dummy({&"hp": 100000, &"atk": 0})] as Array[EnemyDef], 1)
	b.hero_unit.afflict(StatusDef.load_by_id(&"burning"))
	b.hero_unit.hp = b.hero_unit.max_hp() * 0.4
	var types: Array = []
	while b.hero_unit.has_status(&"burning") and types.size() < 50:
		types.append_array(_types(b.step()))
	assert_true("cured" in types)


func test_bleeding_costs_hp_per_dodge() -> void:
	var b := Battle.new(_hero(), [_dummy({&"atk": 0})] as Array[EnemyDef], 1)
	var swipe := AttackDef.make("Swipe", AttackDef.Type.NATURAL, 1.0, &"slash")
	b.hero_unit.afflict(StatusDef.load_by_id(&"bleeding"))
	var hp := b.hero_unit.hp
	var e := b._resolve_attack(b.enemies[0], swipe, Battle.Reaction.DODGE)
	assert_true("status_tick" in _types(e))
	assert_true(b.hero_unit.hp < hp)
	hp = b.hero_unit.hp
	b.guard = 1.0
	b._resolve_attack(b.enemies[0], AttackDef.make("Tap", AttackDef.Type.NATURAL, 0.0), Battle.Reaction.BLOCK)
	assert_true(b.hero_unit.hp >= hp - 1.0, "blocking doesn't open the wounds")


func test_statuses_end_with_the_fight() -> void:
	var hero := _hero()
	var b := Battle.new(hero, [_dummy()] as Array[EnemyDef], 1)
	b.hero_unit.afflict(StatusDef.load_by_id(&"poisoned"))
	var next := Battle.new(hero, [_dummy()] as Array[EnemyDef], 2)
	assert_false(next.hero_unit.has_status(&"poisoned"))


func test_sundered_makes_each_block_cost_more_guard() -> void:
	var b := Battle.new(_hero(), [_dummy()] as Array[EnemyDef], 1)
	var tap := AttackDef.make("Tap", AttackDef.Type.NATURAL, 0.1)
	b.guard = 2.0
	b._resolve_attack(b.enemies[0], tap, Battle.Reaction.BLOCK)
	assert_almost_eq(b.guard, 1.0, 0.001, "a block costs 1 Guard")
	b.hero_unit.afflict(StatusDef.load_by_id(&"sundered"))
	assert_almost_eq(b.block_cost(), 2.0, 0.001)
	assert_false(b.can_block(), "1 Guard isn't enough while sundered")
	b.guard = 2.0
	assert_true(b.can_block())
	b._resolve_attack(b.enemies[0], tap, Battle.Reaction.BLOCK)
	assert_almost_eq(b.guard, 0.0, 0.001)


func test_a_dodge_avoids_being_sundered() -> void:
	var b := Battle.new(_hero(), [_dummy()] as Array[EnemyDef], 1)
	var cleave := _afflicting(&"sundered", &"slash")
	b._resolve_attack(b.enemies[0], cleave, Battle.Reaction.DODGE)
	assert_false(b.hero_unit.has_status(&"sundered"))
	b._resolve_attack(b.enemies[0], cleave, Battle.Reaction.NONE)
	assert_true(b.hero_unit.has_status(&"sundered"))


func test_auto_finishes_off_a_fragile_enemy_before_the_summoner() -> void:
	# D-207: a fragile enemy dies first, even beside a summoner.
	var b := Battle.new(_hero(), [load("res://data/enemies/rotcaller.tres"),
		load("res://data/enemies/rot_wisp.tres")] as Array[EnemyDef], 1)
	var attack := b._ability(&"attack")
	var wisp := b.enemies[1]
	wisp.hp = 2.0
	assert_true(b._goes_to_kill(attack, wisp) <= Battle.FINISH_WITHIN)
	assert_eq(b._auto_target(attack), wisp, "falls in a go or two: it goes first")
	wisp.hp = wisp.max_hp() * 100.0
	assert_eq(b._auto_target(attack), b.enemies[0], "too tough to finish: the summoner first")


func test_sunder_tolerance_lessens_the_extra_guard_cost_and_past_mastery_inverts_it() -> void:
	# D-209: Unyielding's stat cuts Sundered's tax on blocks; past 100% a block costs less.
	var hero := _hero()
	var b := Battle.new(hero, [_dummy()] as Array[EnemyDef], 1)
	b.hero_unit.afflict(StatusDef.load_by_id(&"sundered"))
	assert_almost_eq(b.block_cost(), 2.0, 0.001)
	_give(hero, &"sundered_tolerance", 0.5)
	assert_almost_eq(b.block_cost(), 1.5, 0.001)
	_give(hero, &"sundered_tolerance", 1.0)
	assert_almost_eq(b.block_cost(), 0.5, 0.001, "150%: a sundered block costs half a plain one")
