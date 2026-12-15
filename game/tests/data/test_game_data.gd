extends TestCase
## Validates content under res://data, so a broken .tres fails the suite
## instead of failing at runtime.

const STARTING_HERO := "res://data/hero/starting_hero.tres"
const SKILLS_DIR := "res://data/skills"


func _hero_def() -> HeroDef:
	return load(STARTING_HERO) as HeroDef


func _all_skill_defs() -> Array[SkillDef]:
	var out: Array[SkillDef] = []
	for file: String in DirAccess.get_files_at(SKILLS_DIR):
		if file.ends_with(".tres"):
			out.append(load(SKILLS_DIR.path_join(file)) as SkillDef)
	return out


func test_starting_hero_loads_and_builds() -> void:
	var def := _hero_def()
	assert_true(def != null, "starting_hero.tres should load as HeroDef")
	if def == null:
		return
	var hero := def.create_hero()
	assert_eq(hero.skill_ids().size(), def.skills.size())
	assert_almost_eq(hero.stats.get_value(&"hp"), def.base_stats[&"hp"])


func test_every_skill_file_is_valid() -> void:
	var known_stats := _hero_def().base_stats
	var seen_ids: Dictionary[StringName, bool] = {}
	var skills := _all_skill_defs()
	assert_true(skills.size() > 0, "no skill files found")
	for def: SkillDef in skills:
		assert_true(def != null, "skill file failed to load as SkillDef")
		if def == null:
			continue
		assert_false(String(def.id).is_empty(), "skill with empty id")
		assert_false(seen_ids.has(def.id), "duplicate skill id %s" % def.id)
		seen_ids[def.id] = true
		assert_true(def.xp_base > 0.0 and def.xp_growth >= 1.0, "%s: bad XP curve" % def.id)
		assert_true(def.xp_multiplier > 0.0, "%s: xp_multiplier must be > 0" % def.id)
		assert_true(def.effects.size() > 0, "%s: has no effects" % def.id)
		for effect: SkillEffect in def.effects:
			assert_true(effect != null, "%s: null effect" % def.id)
			var grant := effect as StatGrant
			if grant:
				assert_true(known_stats.has(grant.stat),
					"%s grants unknown stat %s (add it to starting_hero base_stats)" % [def.id, grant.stat])


func test_stat_ceilings_name_known_stats() -> void:
	var hero_def := _hero_def()
	for id: StringName in hero_def.stat_ceilings:
		assert_true(hero_def.base_stats.has(id), "ceiling on unknown stat %s" % id)
	var hero := hero_def.create_hero()
	assert_almost_eq(hero.stats.get_stat(&"dodge_window").ceiling, 0.19)


func test_starting_hero_has_all_skills() -> void:
	var hero := _hero_def().create_hero()
	for def: SkillDef in _all_skill_defs():
		assert_true(hero.has_skill(def.id), "starting hero lacks skill %s" % def.id)


const MAPS_DIR := "res://data/maps"
const KNOWN_MINIGAMES: PackedStringArray = ["strike_calls", "swinging_sandbags", "brace_drill"]


func test_every_construct_can_be_calibrated() -> void:
	var hero := (load("res://data/hero/starting_hero.tres") as HeroDef).create_hero()
	for id: String in KNOWN_MINIGAMES:
		var up := ConstructUpgradeDef.load_by_id(StringName(id))
		assert_true(up != null, "%s: no calibration data" % id)
		if up:
			assert_true(hero.has_skill(up.skill_id), "%s: unknown skill" % id)
			assert_false(up.costs.is_empty())


func _all_maps() -> Dictionary[String, MapData]:
	var out: Dictionary[String, MapData] = {}
	for file: String in DirAccess.get_files_at(MAPS_DIR):
		if file.ends_with(".map"):
			var id := file.get_basename()
			out[id] = Explorer.load_map_file(id)
	return out


func test_maps_parse_cleanly() -> void:
	var maps := _all_maps()
	assert_true(maps.has(Explorer.HUB_MAP), "the hub's map exists")
	assert_true(maps.has(WorldState.START_MAP), "the starting map exists")
	for id: String in maps:
		var m := maps[id]
		assert_eq(m.errors.size(), 0, "%s: %s" % [id, ", ".join(m.errors)])
		assert_true(m.find_symbol("@") != null, "%s has no @ spawn" % id)


func test_map_markers_reference_real_things() -> void:
	var maps := _all_maps()
	var hero := _hero_def().create_hero()
	for id: String in maps:
		for mk: MapMarker in maps[id].markers:
			var where := "%s %s at %s" % [id, mk.kind, mk.pos]
			match mk.kind:
				"door":
					assert_true(maps.has(mk.arg(0)), "%s: unknown map '%s'" % [where, mk.arg(0)])
					if maps.has(mk.arg(0)):
						assert_true(maps[mk.arg(0)].find_symbol(mk.arg(1, "@")) != null,
							"%s: target map has no '%s'" % [where, mk.arg(1, "@")])
				"shrine":
					assert_true(hero.has_skill(StringName(mk.arg(0))), "%s: unknown skill" % where)
				"trainer":
					assert_true(mk.arg(0) in KNOWN_MINIGAMES, "%s: unknown minigame" % where)
				"enemy", "elite":
					for enemy_id: String in mk.args:
						assert_true(EnemyDef.load_by_id(StringName(enemy_id)) != null, "%s: unknown enemy '%s'" % [where, enemy_id])
				"guardian":
					assert_true(EnemyDef.load_by_id(StringName(mk.arg(0))) != null, "%s: unknown enemy" % where)
				"chest":
					if mk.arg(0) == "item":
						assert_true(ItemDef.load_by_id(StringName(mk.arg(1))) != null, "%s: unknown item '%s'" % [where, mk.arg(1)])
					else:
						assert_eq(mk.arg(0), "gold", "%s: chest is 'gold <n>' or 'item <id> [n]'" % where)
				"prop":
					assert_true(mk.arg(0) in MapMarker.PROP_TYPES, "%s: unknown prop type '%s'" % [where, mk.arg(0)])
				"npc":
					if mk.text().begins_with("@"):
						assert_true(DialogueDef.load_by_id(StringName(mk.text().trim_prefix("@"))) != null,
							"%s: unknown dialogue '%s'" % [where, mk.text()])
				"spawn", "sign", "inn", "stages", "trials", "spring", "campfire":
					pass
				_:
					assert_true(false, "%s: unknown marker kind" % where)


func test_map_encounters_exist() -> void:
	var maps := _all_maps()
	for id: String in maps:
		for enemy_id: String in maps[id].encounter_enemy_ids():
			assert_true(EnemyDef.load_by_id(StringName(enemy_id)) != null, "%s: unknown encounter '%s'" % [id, enemy_id])


func test_enemies_are_valid() -> void:
	var files := DirAccess.get_files_at(EnemyDef.DIR)
	assert_true(files.size() > 0, "no enemies")
	for file: String in files:
		if not file.ends_with(".tres"):
			continue
		var e := load(EnemyDef.DIR.path_join(file)) as EnemyDef
		assert_true(e != null, "%s failed to load" % file)
		if e == null:
			continue
		assert_eq(String(e.id), file.get_basename(), "%s: id must match the file name" % file)
		for stat: StringName in EnemyDef.REQUIRED_STATS:
			assert_true(e.stats.get(stat, 0.0) > 0.0, "%s: needs %s > 0" % [e.id, stat])
		assert_true(e.attacks.size() > 0, "%s: no attacks" % e.id)
		assert_true(e.gold_max >= e.gold_min, "%s: gold range" % e.id)
		if not e.summon_id.is_empty():
			assert_true(EnemyDef.load_by_id(e.summon_id) != null, "%s: unknown summon %s" % [e.id, e.summon_id])
			assert_true(e.summon_count > 0 and (not e.summon_at.is_empty() or e.summon_every > 0),
				"%s: summon needs a count, and thresholds or a schedule" % e.id)
			assert_true(e.summon_every <= 0 or e.summon_cap > 0, "%s: a summon schedule needs a cap" % e.id)


func test_abilities_exist_for_every_unlock() -> void:
	assert_true(AbilityDef.load_by_id(&"attack") != null, "data/abilities/attack.tres is required")
	for def: SkillDef in _all_skill_defs():
		for effect: SkillEffect in def.effects:
			var unlock := effect as AbilityUnlock
			if unlock:
				var a := AbilityDef.load_by_id(unlock.ability_id)
				assert_true(a != null, "%s unlocks missing ability %s" % [def.id, unlock.ability_id])
				if a:
					assert_eq(a.id, unlock.ability_id, "ability id must match its file name")


func test_combat_skills_have_valid_triggers() -> void:
	for def: SkillDef in _all_skill_defs():
		if def.source != SkillDef.Source.TRAINING:
			assert_true(def.xp_triggers.size() > 0, "%s: learn-by-doing skill with no XP triggers" % def.id)
		else:
			assert_eq(def.xp_triggers.size(), 0, "%s: training skills get no combat XP (D-030)" % def.id)
		for t: XpTrigger in def.xp_triggers:
			assert_true(t.event in XpTrigger.EVENTS, "%s: unknown event %s" % [def.id, t.event])


func test_items_are_valid() -> void:
	var files := DirAccess.get_files_at(ItemDef.DIR)
	assert_true(files.size() > 0, "no items")
	for file: String in files:
		if not file.ends_with(".tres"):
			continue
		var it := load(ItemDef.DIR.path_join(file)) as ItemDef
		assert_true(it != null, "%s failed to load" % file)
		if it:
			assert_eq(String(it.id), file.get_basename(), "%s: id must match the file name" % file)
			assert_true(it.heal > 0.0, "%s: consumable does nothing" % it.id)


func test_drops_reference_items() -> void:
	for file: String in DirAccess.get_files_at(EnemyDef.DIR):
		if file.ends_with(".tres"):
			var e := load(EnemyDef.DIR.path_join(file)) as EnemyDef
			for d: DropDef in e.drops:
				assert_true(ItemDef.load_by_id(d.item_id) != null, "%s drops unknown %s" % [e.id, d.item_id])


func test_hero_has_no_passive_dodge_or_parry() -> void:
	# D-083: reactions are active only.
	var hero := _hero_def().create_hero()
	assert_false(hero.stats.has_stat(&"dodge_chance"))
	assert_false(hero.stats.has_stat(&"parry_chance"))
	for id: StringName in [&"footwork", &"shieldwork"]:
		hero.get_skill(id).restore(1000, 0.0, true)
		hero.get_skill(id).apply_to(hero)
	assert_false(hero.traits.has(&"dodge") or hero.traits.has(&"parry"))


func test_footwork_and_shieldwork_ranks_raise_regen() -> void:
	# D-137: +0.05 per turn at each rank (50, 100, 250, 500, 1000).
	var hero := _hero_def().create_hero()
	var stamina := hero.stats.get_value(&"stamina_regen")
	var guard := hero.stats.get_value(&"guard_regen")
	hero.get_skill(&"footwork").restore(150, 0.0, true)
	hero.get_skill(&"footwork").apply_to(hero)
	hero.get_skill(&"shieldwork").restore(49, 0.0, true)
	hero.get_skill(&"shieldwork").apply_to(hero)
	assert_almost_eq(hero.stats.get_value(&"stamina_regen"), stamina + 0.1, 0.0001, "two ranks at Footwork 150")
	assert_almost_eq(hero.stats.get_value(&"guard_regen"), guard, 0.0001, "no rank yet at 49")
	hero.get_skill(&"shieldwork").restore(1000, 0.0, true)
	hero.get_skill(&"shieldwork").apply_to(hero)
	assert_almost_eq(hero.stats.get_value(&"guard_regen"), guard + 0.25, 0.0001, "five ranks at 1000")


func test_enemy_attacks_are_valid() -> void:
	for file: String in DirAccess.get_files_at(EnemyDef.DIR):
		if not file.ends_with(".tres"):
			continue
		var def := load(EnemyDef.DIR.path_join(file)) as EnemyDef
		var all: Array[AttackDef] = []
		all.append_array(def.attacks)
		var last_at := 1.0
		for ph: EnemyPhase in def.phases:  # D-219
			assert_true(ph.at > 0.0 and ph.at < last_at, "%s: phases need falling thresholds" % def.id)
			last_at = ph.at
			assert_false(ph.text.is_empty(), "%s: a phase announces itself" % def.id)
			assert_true(ph.shell_reduction < 1.0, "%s: phase shell" % def.id)
			if not ph.summon_id.is_empty():
				assert_true(EnemyDef.load_by_id(ph.summon_id) != null and ph.summon_count > 0, "%s: phase summon" % def.id)
			all.append_array(ph.attacks)
		for a: AttackDef in all.duplicate():
			for entry: Resource in a.sequence:
				assert_true(entry is AttackDef, "%s: %s's sequence holds attacks" % [def.id, a.display_name])
				if entry is AttackDef:
					all.append(entry as AttackDef)
		for a: AttackDef in all:
			assert_true(a.windup >= 0.3, "%s: %s windup too short" % [def.id, a.display_name])
			assert_true(a.hits >= 1, "%s: %s hits" % [def.id, a.display_name])
			assert_true(DamageTypes.is_known(a.damage_type), "%s: %s needs a damage type, has '%s'" % [def.id, a.display_name, a.damage_type])
			if not a.inflicts.is_empty():
				assert_true(StatusDef.load_by_id(a.inflicts) != null, "%s: %s inflicts unknown '%s'" % [def.id, a.display_name, a.inflicts])
		assert_true(def.family in EnemyDef.FAMILIES, "%s needs a family, has '%s'" % [def.id, def.family])
		assert_true(def.shell_reduction >= 0.0 and def.shell_reduction < 1.0, "%s shell" % def.id)
		assert_true(def.enrage_at >= 0.0 and def.enrage_at < 1.0, "%s enrage" % def.id)


func test_swordplay_abilities() -> void:
	var hero := _hero_def().create_hero()
	var s := hero.get_skill(&"swordplay")
	s.restore(1, 0.0, true)
	s.apply_to(hero)
	assert_true(hero.abilities.has(&"flurry"), "Flurry first (D-200)")
	assert_false(hero.abilities.has(&"power_strike"))
	s.restore(100, 0.0, true)
	s.apply_to(hero)
	assert_true(hero.abilities.has(&"cleave"), "Cleave at Apprentice (D-083)")
	assert_false(hero.abilities.has(&"power_strike"), "Power Strike comes late (D-200)")
	s.restore(500, 0.0, true)
	s.apply_to(hero)
	assert_true(hero.abilities.has(&"power_strike"))
	assert_true(AbilityDef.load_by_id(&"power_strike").interrupts)
	assert_eq(AbilityDef.load_by_id(&"flurry").hits, 3)


func test_unlocks_sit_on_rank_rungs() -> void:
	# D-078: authored unlocks and milestones sit on the shared ladder (or start at level 1).
	var ranks := SkillRanks.get_default()
	for def: SkillDef in _all_skill_defs():
		for e: SkillEffect in def.effects:
			var g := e as StatGrant
			if g and g.per_level != 0.0 and g.min_level <= 1:
				continue
			assert_true(e.min_level <= 1 or ranks.is_rung(e.min_level),
				"%s: effect at level %d is not on a rank rung" % [def.id, e.min_level])


func test_every_damage_type_has_a_resistance_skill() -> void:
	# D-102: each damage type is resisted by a stat, and the hero can learn a skill for it.
	var hero := _hero_def().create_hero()
	for t: StringName in DamageTypes.all():
		assert_true(hero.stats.has_stat(DamageTypes.resist_stat(t)), "%s_resist stat" % t)
		var skill := hero.get_skill(StringName("%s_resistance" % t))
		assert_true(skill != null, "%s resistance skill" % t)
		assert_true(skill.def.starts_hidden and skill.def.source == SkillDef.Source.COMBAT)


func test_physical_resistances_are_weaker() -> void:
	# D-102: physical resistances cap at 50% and grow with diminishing returns; elements don't.
	var hero := _hero_def().create_hero()
	for t: StringName in DamageTypes.PHYSICAL:
		var skill := hero.get_skill(StringName("%s_resistance" % t))
		skill.restore(100000, 0.0, true)
		skill.apply_to(hero)
		var v := hero.stats.get_value(DamageTypes.resist_stat(t))
		assert_true(v > 0.45 and v <= 0.5, "%s resist near but under its cap: %s" % [t, v])
	var slash := _hero_def().create_hero()
	var s := slash.get_skill(&"slash_resistance")
	var at := func(level: int) -> float:
		s.restore(level, 0.0, true)
		s.apply_to(slash)
		return slash.stats.get_value(&"slash_resist")
	var gain_early: float = at.call(100) - at.call(0)
	var gain_late: float = at.call(1100) - at.call(1000)
	assert_true(gain_early > gain_late * 2.0, "diminishing: %s vs %s" % [gain_early, gain_late])
	var fire := _hero_def().create_hero()
	var f := fire.get_skill(&"fire_resistance")
	f.restore(2000, 0.0, true)
	f.apply_to(fire)
	assert_true(fire.stats.get_value(&"fire_resist") > 1.0, "elements can pass 100% and absorb")


func test_every_family_has_a_slayer_skill() -> void:
	var hero := _hero_def().create_hero()
	for f: StringName in EnemyDef.FAMILIES:
		var skill := hero.get_skill(StringName("%s_slayer" % f))
		assert_true(skill != null and skill.def.starts_hidden and skill.def.source == SkillDef.Source.COMBAT, "%s slayer" % f)
		assert_true(hero.stats.has_stat(StringName("%s_slayer" % f)))


func test_enemy_resistances_use_named_tiers() -> void:
	# D-112: enemies resist in tiers; only elements can absorb.
	for file: String in DirAccess.get_files_at(EnemyDef.DIR):
		if not file.ends_with(".tres"):
			continue
		var def := load(EnemyDef.DIR.path_join(file)) as EnemyDef
		for t: StringName in DamageTypes.all():
			var stat := DamageTypes.resist_stat(t)
			if not def.stats.has(stat) or is_zero_approx(def.stats[stat]):
				continue
			var v: float = def.stats[stat]
			assert_true(DamageTypes.TIER_VALUES.any(func(x: float) -> bool: return is_equal_approx(x, v)),
				"%s %s: %s isn't a tier" % [def.id, t, v])
			if DamageTypes.is_physical(t):
				assert_true(v <= DamageTypes.IMMUNE + 0.0001, "%s: physical can't absorb" % def.id)



func test_every_offered_technique_has_a_valid_trial() -> void:
	# D-191: a stage clear offers its mechanics through technique trials.
	for st: StageDef in StageDef.load_all():
		for m: String in st.clear_mechanics:
			var trial := TrialDef.load_by_id(StringName(m))
			assert_true(trial != null, "%s: no trial for %s" % [st.id, m])
			if trial == null:
				continue
			assert_eq(trial.id, StringName(m), "%s: trial id matches its file" % m)
			assert_false(trial.enemies.is_empty(), "%s: trial needs enemies" % m)
			for e: String in trial.enemies:
				assert_true(EnemyDef.load_by_id(StringName(e)) != null, "%s: unknown enemy %s" % [m, e])
			for ev: String in trial.goal_events:
				assert_true(ev in XpTrigger.EVENTS, "%s: unknown goal event %s" % [m, ev])
			assert_eq(trial.goal_count > 0, not trial.goal_events.is_empty(), "%s: a goal needs events and a count" % m)
			assert_false(trial.hint.is_empty(), "%s: trial needs a hint" % m)


func test_stages_reference_real_maps() -> void:
	var stages := StageDef.load_all()
	assert_true(not stages.is_empty(), "at least one stage")
	var ids: Dictionary = {}
	for st: StageDef in stages:
		assert_false(ids.has(st.id), "duplicate stage id %s" % st.id)
		ids[st.id] = true
		for c: String in st.clear_constructs:
			assert_true(ConstructUpgradeDef.load_by_id(StringName(c)) != null, "%s opens unknown construct %s" % [st.id, c])
		if st.maps.is_empty():  # sealed (D-211): listed, not enterable; a later world's stage
			assert_true(st.world > 1 and not st.requires.is_empty(), "%s: a sealed stage waits for a clear" % st.id)
			continue
		var guardians := 0
		for map_id: String in st.maps:
			var m := Explorer.load_map_file(map_id)
			assert_true(m != null and m.errors.is_empty(), "%s: map %s loads cleanly" % [st.id, map_id])
			if m:
				for mk: MapMarker in m.markers:
					if mk.kind == "guardian":
						guardians += 1
		assert_true(guardians > 0, "%s has a guardian to clear it" % st.id)
	for st: StageDef in stages:
		for req: StringName in st.requires:
			assert_true(ids.has(req), "%s requires unknown stage %s" % [st.id, req])
		for m: String in st.clear_mechanics:
			assert_true(m in [String(Hero.DODGE), String(Hero.BLOCK), String(Hero.FOCUS)], "%s opens unknown mechanic %s" % [st.id, m])


func test_statuses_are_valid() -> void:
	for f: String in DirAccess.get_files_at(StatusDef.DIR):
		if not f.ends_with(".tres"):
			continue
		var d := load(StatusDef.DIR.path_join(f)) as StatusDef
		assert_eq(String(d.id), f.get_basename(), "file name = id")
		var deals_damage := d.tick_share > 0.0 or d.dodge_share > 0.0
		if deals_damage:
			assert_true(DamageTypes.is_known(d.damage_type), "%s: its damage needs a type" % d.id)
		assert_true(d.turns > 0 and (deals_damage or d.block_cost > 0.0), "%s does something" % d.id)
