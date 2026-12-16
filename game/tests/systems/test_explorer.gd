extends TestCase

const MAP_A := """[map]
name = A
ground = .
fog = true

[markers]
@ = spawn
D = door b @
e = enemy slime bat
G = guardian boss 2
$ = chest gold 10
h = chest gold 99 hidden
S = shrine swordplay 2 hidden
N = npc Tess: Hello there. // Bye. | Scan: Someone. | Swordplay 3
L = elite wolf

[grid]
@.D....
e.....L
$.h....
^G^^^^^
.S....N
"""

const MAP_B := """[map]
name = B
ground = .

[encounters]
* * 1.0 = bat | bat+slime

[markers]
@ = spawn
X = door a D
I = inn
P = prop pillar
W = spring
F = campfire unlit A fire pit. You rest by it.
R = sign Read me: nothing here.

[grid]
@X..I
W...P
FR...
"""

var _messages: PackedStringArray = []
var _fights: Array[Dictionary] = []
var _dialogs: Array = []


func _explorer() -> Explorer:
	var maps := {"a": MAP_A, "b": MAP_B, Explorer.HUB_MAP: MAP_B}
	var loader := func(id: String) -> MapData: return MapData.parse(id, maps[id])
	var hero := (load("res://data/hero/starting_hero.tres") as HeroDef).create_hero()
	var world := WorldState.new()
	world.map_id = "a"
	var ex := Explorer.new(world, hero, loader, 1)
	ex.message.connect(func(t: String) -> void: _messages.append(t))
	ex.fight_started.connect(func(f: Dictionary) -> void: _fights.append(f))
	ex.start()
	return ex


# --- parsing -----------------------------------------------------------------

func test_parse_map() -> void:
	var m := MapData.parse("a", MAP_A)
	assert_eq(m.errors.size(), 0, "errors: %s" % ", ".join(m.errors))
	assert_eq(m.width, 7)
	assert_eq(m.height, 5)
	assert_eq(m.display_name, "A")
	assert_true(m.fog)
	assert_eq(m.markers.size(), 9)
	assert_eq(m.terrain_at(Vector2i(0, 0)), ".", "marker tiles get the ground terrain")
	assert_false(m.is_walkable(Vector2i(0, 3)))
	var shrine := m.find_symbol("S")
	assert_true(shrine.hidden)
	assert_eq(shrine.args, PackedStringArray(["swordplay", "2"]))


func test_parse_errors() -> void:
	var m := MapData.parse("bad", "[map]\nground = .\n[grid]\n...\n..\n.?.\n")
	assert_eq(m.errors.size(), 2, "row length + unknown char: %s" % ", ".join(m.errors))


# --- movement & doors --------------------------------------------------------------

func test_starts_at_spawn() -> void:
	var ex := _explorer()
	assert_eq(ex.world.pos, Vector2i(0, 0))


func test_blocked_by_terrain() -> void:
	var ex := _explorer()
	ex.world.pos = Vector2i(2, 2)
	ex.try_move(Vector2i.DOWN)  # mountain
	assert_eq(ex.world.pos, Vector2i(2, 2))


func test_doors_move_between_maps() -> void:
	var ex := _explorer()
	ex.try_move(Vector2i.RIGHT)
	ex.try_move(Vector2i.RIGHT)  # onto door D
	assert_eq(ex.map.id, "b")
	assert_eq(ex.world.pos, Vector2i(0, 0), "arrive at b's spawn")
	ex.try_move(Vector2i.RIGHT)  # onto door X → back to a, arriving on D
	assert_eq(ex.map.id, "a")
	assert_eq(ex.world.pos, Vector2i(2, 0))


func test_random_encounter_and_fight_blocks_movement() -> void:
	var ex := _explorer()
	ex._enter_map("b", Vector2i(2, 1), "@")
	# Rate 1.0, but the first steps on a map are grace steps.
	for i in Explorer.ENCOUNTER_GRACE_STEPS:
		ex.try_move(Vector2i.RIGHT if i % 2 == 0 else Vector2i.LEFT)
	assert_eq(_fights.size(), 0, "no encounters during the grace steps")
	ex.try_move(Vector2i.LEFT)
	assert_eq(_fights.size(), 1)
	assert_eq(_fights[0]["enemy"], "bat")
	assert_eq(_fights[0]["kind"], "random")
	assert_eq(_fights[0]["terrain"], ex.map.terrain_at(ex.world.pos), "fought on the hero's tile")
	assert_true((_fights[0]["enemies"] as Array) in [["bat"], ["bat", "slime"]], "a group from the table")
	assert_true(ex.is_fighting())
	var pos := ex.world.pos
	ex.try_move(Vector2i.RIGHT)
	assert_eq(ex.world.pos, pos, "no moving mid-fight")
	ex.resolve_fight(true)
	assert_false(ex.is_fighting())


const ZONED := """[map]
ground = .
encounter_rate = 0.05

[encounters]
a . = slime
a \" 0.1 = wolf | bat+bat
b * = bat
* * 0.2 = ember_bat

[zones]
aab-
aab-

[grid]
.\".=
.\"..
"""


func test_encounter_tables_by_zone_and_terrain() -> void:
	var m := MapData.parse("z", ZONED)
	assert_eq(m.errors.size(), 0, ", ".join(m.errors))
	var grass := m.encounter_at(Vector2i(0, 0))
	assert_almost_eq(float(grass["rate"]), 0.05, 0.0001, "default rate")
	assert_eq((grass["groups"] as Array).size(), 1)
	var forest := m.encounter_at(Vector2i(1, 0))
	assert_almost_eq(float(forest["rate"]), 0.1)
	assert_eq(forest["groups"][1], PackedStringArray(["bat", "bat"]))
	assert_eq(m.encounter_at(Vector2i(2, 1))["groups"][0], PackedStringArray(["bat"]), "zone b, any terrain")
	assert_almost_eq(float(m.encounter_at(Vector2i(3, 1))["rate"]), 0.2, 0.0001, "no zone: the * * line")
	assert_eq(m.zone_at(Vector2i(3, 0)), "-")
	assert_true("ember_bat" in m.encounter_enemy_ids())


func test_no_table_means_no_encounters() -> void:
	var m := MapData.parse("z", ZONED.replace("\r", "").replace("* * 0.2 = ember_bat\n", ""))
	assert_true(m.encounter_at(Vector2i(3, 0)).is_empty(), "the road in no zone is safe")


func test_bad_encounter_lines_are_errors() -> void:
	for bad: String in ["q . = slime", "a x = slime", "a . zz = slime", "a . ="]:
		var m := MapData.parse("z", ZONED.replace("\r", "").replace("b * = bat", bad))
		assert_true(m.errors.size() > 0, "should reject '%s'" % bad)
	var short := MapData.parse("z", ZONED.replace("\r", "").replace("aab-\naab-", "aab-"))
	assert_true(short.errors.size() > 0, "zones must match the grid")


# --- interactions --------------------------------------------------------------

func test_enemy_fight_on_interact_then_gone() -> void:
	var ex := _explorer()
	_use(ex, Vector2i.DOWN)  # bump enemy at 0,1
	assert_eq(ex.world.pos, Vector2i(0, 0))
	assert_eq(_fights.size(), 1)
	assert_eq(_fights[0]["enemies"], ["slime", "bat"] as Array[String], "markers can hold a group")
	ex.resolve_fight(true, 7)
	assert_eq(ex.world.gold, 7, "battle gold is added")
	assert_eq(ex.visible_marker_at(Vector2i(0, 1)), null)
	_use(ex, Vector2i.DOWN)
	assert_eq(ex.world.pos, Vector2i(0, 1))


func test_fleeing_leaves_the_enemy_and_the_hero_in_place() -> void:
	var ex := _explorer()
	ex.world.gold = 50
	ex.hero.hp = 40.0
	ex.try_move(Vector2i.DOWN)  # bump enemy at 0,1
	ex.resolve_fight(false, 0, 0.3, true)
	assert_false(ex.is_fighting())
	assert_eq(ex.world.map_id, "a", "no trip to the inn")
	assert_eq(ex.world.pos, Vector2i(0, 0))
	assert_eq(ex.world.gold, 50, "no gold lost")
	assert_almost_eq(ex.hero.hp, 40.0, 0.0001, "no free heal")
	assert_true(ex.visible_marker_at(Vector2i(0, 1)) != null, "the enemy is still there")


func test_guardian_multiplies_training_xp() -> void:
	var ex := _explorer()
	ex.world.pos = Vector2i(1, 2)
	_use(ex, Vector2i.DOWN)
	assert_eq(_fights[0]["kind"], "guardian")
	ex.resolve_fight(true)
	assert_almost_eq(ex.hero.stats.get_value(Hero.TRAINING_XP), 2.0)
	assert_almost_eq(ex.hero.xp_multiplier(&"swordplay"), 2.0)


func test_chest_opens_once() -> void:
	var ex := _explorer()
	ex.world.pos = Vector2i(0, 1)
	ex.world.set_flag("defeated:a:0,1")
	_use(ex, Vector2i.DOWN)
	assert_eq(ex.world.gold, 10)
	_use(ex, Vector2i.DOWN)
	assert_eq(ex.world.gold, 10)


func test_hidden_chest_is_noticed_by_walking_near() -> void:
	var ex := _explorer()
	var chest := ex.map.find_symbol("h")
	assert_true(ex.visible_marker_at(chest.pos) == null, "unseen at first")
	ex.world.pos = Vector2i(2, 0)
	ex.try_move(Vector2i.DOWN)  # (2, 1): next to it
	assert_true(ex.visible_marker_at(chest.pos) != null)
	assert_true(_messages.has("You notice a chest tucked out of sight!"))
	_use(ex, Vector2i.DOWN)  # visible now, so it blocks: open it
	assert_eq(ex.world.gold, 99)


func test_hidden_shrine_multiplies_one_skill_once() -> void:
	var ex := _explorer()
	ex.world.pos = Vector2i(3, 4)
	ex.try_move(Vector2i.LEFT)  # next to the shrine: noticed
	_use(ex, Vector2i.LEFT)
	assert_almost_eq(ex.hero.xp_multiplier(&"swordplay"), 2.0)
	_use(ex, Vector2i.LEFT)
	assert_almost_eq(ex.hero.xp_multiplier(&"swordplay"), 2.0, 0.0001, "only once")
	assert_almost_eq(ex.hero.xp_multiplier(&"footwork"), 1.0, 0.0001, "other skills unchanged")


func test_noticing_gives_perception_xp() -> void:
	var ex := _explorer()
	var lvl_before := ex.hero.get_skill_level(&"perception")
	ex.world.pos = Vector2i(2, 0)
	ex.try_move(Vector2i.DOWN)
	assert_true(ex.hero.get_skill_level(&"perception") > lvl_before, "10 XP from noticing is at least a level at the start")


func test_a_secret_above_your_perception_is_only_sensed() -> void:
	var map := MapData.parse("t", """[map]
name = T
ground = .
fog = true

[markers]
@ = spawn
s = chest gold 5 hidden 20

[grid]
@....
..s..
""")
	var hero := (load("res://data/hero/starting_hero.tres") as HeroDef).create_hero()
	var world := WorldState.new()
	world.map_id = "t"
	var ex := Explorer.new(world, hero, func(_id: String) -> MapData: return map, 1)
	ex.message.connect(func(t: String) -> void: _messages.append(t))
	ex.start()
	var chest := map.find_symbol("s")
	ex.try_move(Vector2i.RIGHT)  # (1, 0): next to it
	assert_true(ex.is_sensed(chest))
	assert_true(ex.visible_marker_at(chest.pos) == null, "still hidden")
	assert_eq(_messages.count("Something's here, but you can't make it out."), 1)
	ex.try_move(Vector2i.RIGHT)
	assert_eq(_messages.count("Something's here, but you can't make it out."), 1, "only the first time")
	hero.get_skill(&"perception").restore(20, 0.0, true)
	ex.try_move(Vector2i.RIGHT)
	assert_true(ex.visible_marker_at(chest.pos) != null, "noticed once Perception reaches its level")
	assert_false(ex.is_sensed(chest))


func test_revealing_fog_trains_perception() -> void:
	var ex := _explorer()
	var p := ex.hero.get_skill(&"perception")
	var progress := p.level * 1000.0 + p.xp
	ex.try_move(Vector2i.RIGHT)
	ex.try_move(Vector2i.RIGHT)
	assert_true(p.level * 1000.0 + p.xp > progress)


func test_perception_milestones_widen_notice_range() -> void:
	var ex := _explorer()
	assert_eq(ex.notice_radius(), 1)
	var p := ex.hero.get_skill(&"perception")
	p.restore(50, 0.0, true)
	p.apply_to(ex.hero)
	assert_eq(ex.notice_radius(), 2)
	assert_almost_eq(ex.sight_radius(), 4.5)
	p.restore(250, 0.0, true)
	p.apply_to(ex.hero)
	assert_eq(ex.notice_radius(), 3)
	assert_almost_eq(ex.sight_radius(), 5.5, 0.0001, "sight +1 at 100 (D-080)")


## Face a direction and press the interact key (D-146).
func _use(ex: Explorer, dir: Vector2i) -> void:
	ex.try_move(dir)
	ex.interact()


func test_npc_talks_in_a_dialog() -> void:
	var ex := _explorer()
	ex.system_prompt.connect(func(t: String) -> void: _prompts.append(t))
	ex.dialog.connect(func(who: String, t: String) -> void: _dialogs.append([who, t]))
	ex.world.pos = Vector2i(5, 4)
	ex.try_move(Vector2i.RIGHT)
	assert_eq(_dialogs.size(), 0, "walking into an NPC only turns to face them (D-146)")
	assert_true(ex.interactable_ahead() != null)
	ex.interact()
	assert_eq(_dialogs, [["Tess", "Hello there. // Bye."]])
	assert_eq(_prompts.size(), 0, "the scan waits for the dialog to close")
	ex.end_dialog()
	assert_eq(_prompts, ["Scan: Someone.", "Swordplay 3"] as Array[String], "the System's scan (D-145)")


func test_walking_into_things_only_faces_them() -> void:
	var ex := _explorer()
	ex.world.pos = Vector2i(0, 1)
	ex.world.set_flag("defeated:a:0,1")
	ex.try_move(Vector2i.DOWN)  # the chest
	assert_eq(ex.world.gold, 0)
	assert_eq(ex.facing, Vector2i.DOWN)
	assert_eq(ex.interactable_ahead().kind, "chest")
	ex.try_move(Vector2i.RIGHT)
	assert_eq(ex.facing, Vector2i.RIGHT)
	assert_true(ex.interactable_ahead() == null, "nothing there")


func test_walking_into_an_enemy_does_not_fight_it() -> void:
	var ex := _explorer()
	ex.try_move(Vector2i.DOWN)  # the slime and bat
	assert_eq(_fights.size(), 0, "D-148: fights need the interact key too")
	assert_eq(ex.interactable_ahead().kind, "enemy")
	ex.interact()
	assert_eq(_fights.size(), 1)


func test_a_sign_reads_without_a_speaker() -> void:
	var ex := _explorer()
	ex.dialog.connect(func(who: String, t: String) -> void: _dialogs.append([who, t]))
	ex._enter_map("b", Vector2i(1, 1), "@")
	_use(ex, Vector2i.DOWN)  # the sign
	assert_eq(_dialogs, [["", "Read me: nothing here."]])



# --- markers that change with the story (D-211) ----------------------------------------

const MAP_FLAGS := """[map]
name = F
ground = .

[markers]
@ = spawn
Q = prop pylon if:arc_end
U = sign Still here. unless:arc_end
P = prop pillar Old marks. | Scan: [no data].
B = prop pillar

[grid]
@Q.
U..
PB.
"""


func _flag_explorer() -> Explorer:
	var maps := {"f": MAP_FLAGS, Explorer.HUB_MAP: MAP_B}
	var loader := func(id: String) -> MapData: return MapData.parse(id, maps[id])
	var hero := (load("res://data/hero/starting_hero.tres") as HeroDef).create_hero()
	var world := WorldState.new()
	world.map_id = "f"
	var ex := Explorer.new(world, hero, loader, 1)
	ex.start()
	ex._enter_map("f", Vector2i(0, 0), "@")
	return ex


func test_a_marker_can_wait_for_a_flag_or_go_with_it() -> void:
	var m := MapData.parse("f", MAP_FLAGS)
	assert_eq(m.find_symbol("Q").condition, "arc_end")
	assert_eq(m.find_symbol("U").text(), "Still here.", "the condition isn't part of its text")
	var ex := _flag_explorer()
	assert_eq(ex.visible_marker_at(Vector2i(1, 0)), null, "not there before the flag")
	assert_eq(ex.visible_marker_at(Vector2i(0, 1)).kind, "sign")
	ex.try_move(Vector2i.RIGHT)
	assert_eq(ex.world.pos, Vector2i(1, 0), "an absent prop doesn't block")
	ex.world.pos = Vector2i(0, 0)
	ex.world.set_flag("arc_end")
	assert_eq(ex.visible_marker_at(Vector2i(1, 0)).kind, "prop")
	assert_eq(ex.visible_marker_at(Vector2i(0, 1)), null, "unless: gone once the flag is set")
	ex.try_move(Vector2i.RIGHT)
	assert_eq(ex.world.pos, Vector2i(0, 0), "now it blocks")


func test_a_prop_with_words_can_be_examined() -> void:
	var ex := _flag_explorer()
	ex.dialog.connect(func(who: String, t: String) -> void: _dialogs.append([who, t]))
	ex.system_prompt.connect(func(t: String) -> void: _prompts.append(t))
	ex.world.pos = Vector2i(0, 1)
	ex.world.set_flag("arc_end")  # clears the sign out of the way
	ex.try_move(Vector2i.DOWN)
	ex.interact()
	assert_eq(_dialogs, [["", "Old marks."]])
	ex.end_dialog()
	assert_true(_prompts.has("Scan: [no data]."), "its scan follows")
	ex.world.pos = Vector2i(1, 1)
	ex.facing = Vector2i.DOWN
	assert_eq(ex.interactable_ahead(), null, "a bare prop is only scenery")


func test_a_spring_heals_every_time_you_walk_over_it() -> void:
	var ex := _explorer()
	ex._enter_map("b", Vector2i(0, 0), "@")
	for i in 2:
		ex.hero.hp = 1.0
		ex.try_move(Vector2i.DOWN)  # onto the spring
		assert_eq(ex.world.pos, Vector2i(0, 1))
		assert_almost_eq(ex.hero.hp, ex.hero.max_hp())
		ex.resolve_fight(true)  # in case the step off rolled a fight
		ex.try_move(Vector2i.UP)
		ex.resolve_fight(true)


func test_a_cold_fire_pit_lights_once_then_heals_like_a_campfire() -> void:
	var ex := _explorer()
	ex._enter_map("b", Vector2i(0, 0), "@")
	var pit := ex.map.find_symbol("F")
	assert_true(ex.is_unlit_campfire(pit))
	ex.try_move(Vector2i.DOWN)  # the spring
	ex.hero.hp = 1.0
	ex.try_move(Vector2i.DOWN)  # the pit: lit, and a full heal
	assert_false(ex.is_unlit_campfire(pit))
	assert_almost_eq(ex.hero.hp, ex.hero.max_hp())
	assert_eq(_messages[-1], Explorer.FIRE_LIT)
	ex.try_move(Vector2i.UP)
	ex.hero.hp = 1.0
	ex.try_move(Vector2i.DOWN)
	assert_almost_eq(ex.hero.hp, ex.hero.max_hp())
	assert_eq(_messages[-1], "A fire pit. You rest by it.", "the word unlit isn't shown")


func test_fog_reveals_around_hero() -> void:
	var ex := _explorer()
	assert_true(ex.is_explored(Vector2i(1, 1)))
	assert_false(ex.is_explored(Vector2i(6, 4)))


# --- inns & defeat ------------------------------------------------------------------

func test_inn_heals_and_sets_respawn() -> void:
	var ex := _explorer()
	ex._enter_map("b", Vector2i(3, 0), "@")
	ex.hero.hp = 1.0
	_use(ex, Vector2i.RIGHT)  # bump the inn
	assert_almost_eq(ex.hero.hp, ex.hero.max_hp())
	assert_eq(ex.world.inn_map_id, "b")
	assert_eq(ex.world.inn_pos, Vector2i(3, 0))


func test_defeat_wakes_at_last_inn_and_costs_gold() -> void:
	var ex := _explorer()
	ex.world.inn_map_id = "b"
	ex.world.inn_pos = Vector2i(3, 0)
	ex.world.gold = 100
	_use(ex, Vector2i.DOWN)  # bump the enemy
	ex.hero.hp = 0.0
	ex.resolve_fight(false)
	assert_eq(ex.map.id, "b")
	assert_eq(ex.world.pos, Vector2i(3, 0))
	assert_eq(ex.world.gold, 90)
	assert_almost_eq(ex.hero.hp, ex.hero.max_hp())


func test_best_try_is_kept_per_fight() -> void:
	var ex := _explorer()
	ex.world.inn_map_id = "a"  # a defeat wakes the hero here, next to the enemy again
	ex.world.inn_pos = Vector2i(0, 0)
	_use(ex, Vector2i.DOWN)
	var key: String = _fights[0]["key"]
	assert_almost_eq(ex.world.best_try(key), 1.0, 0.0001, "never tried")
	ex.resolve_fight(false, 0, 0.6)
	assert_almost_eq(ex.world.best_try(key), 0.6)
	_use(ex, Vector2i.DOWN)
	ex.resolve_fight(false, 0, 0.8)
	assert_almost_eq(ex.world.best_try(key), 0.6, 0.0001, "a worse try doesn't replace the best")
	assert_true(ex.world.record_try(key, 0.3), "closer than before")
	assert_false(ex.world.record_try("", 0.1), "random encounters have no key")


func test_best_tries_are_saved() -> void:
	var w := WorldState.new()
	w.record_try("overworld:5,3", 0.42)
	var back := WorldState.from_save(JSON.parse_string(JSON.stringify(w.to_save())))
	assert_almost_eq(back.best_try("overworld:5,3"), 0.42)


func test_resume_fight_after_scene_change() -> void:
	var ex := _explorer()
	_use(ex, Vector2i.DOWN)
	var fight := _fights[0]
	var fresh := _explorer()
	fresh.resume_fight(fight)
	fresh.resolve_fight(true)
	assert_true(fresh.world.has_flag("cleared:" + String(fight["key"])))


# --- respawning (D-040) ------------------------------------------------------------

func _beat_enemy_at(ex: Explorer, from: Vector2i, dir: Vector2i) -> void:
	ex.world.pos = from
	_use(ex, dir)
	ex.resolve_fight(true)


func test_normal_enemies_respawn_on_reentering_the_map() -> void:
	var ex := _explorer()
	_beat_enemy_at(ex, Vector2i(0, 0), Vector2i.DOWN)
	assert_eq(ex.visible_marker_at(Vector2i(0, 1)), null)
	ex.world.pos = Vector2i(1, 0)
	ex.try_move(Vector2i.RIGHT)  # door to b
	ex.try_move(Vector2i.RIGHT)  # door back to a
	assert_eq(ex.map.id, "a")
	assert_true(ex.visible_marker_at(Vector2i(0, 1)) != null, "the slimes are back")


func test_returning_from_a_battle_does_not_respawn() -> void:
	var ex := _explorer()
	_beat_enemy_at(ex, Vector2i(0, 0), Vector2i.DOWN)
	var again := Explorer.new(ex.world, ex.hero, func(id: String) -> MapData: return MapData.parse(id, {"a": MAP_A, "b": MAP_B}[id]), 1)
	again.start()  # what the exploration scene does after a battle or a menu
	assert_eq(again.visible_marker_at(Vector2i(0, 1)), null)


func test_elites_and_guardians_never_respawn() -> void:
	var ex := _explorer()
	_beat_enemy_at(ex, Vector2i(5, 1), Vector2i.RIGHT)  # elite
	assert_eq(_fights[-1]["kind"], "elite")
	_beat_enemy_at(ex, Vector2i(1, 2), Vector2i.DOWN)  # guardian
	ex.world.pos = Vector2i(1, 0)
	ex.try_move(Vector2i.RIGHT)
	ex.try_move(Vector2i.RIGHT)
	assert_eq(ex.visible_marker_at(Vector2i(6, 1)), null, "elite stays beaten")
	assert_eq(ex.visible_marker_at(Vector2i(1, 3)), null, "guardian stays beaten")


func test_hidden_level_parses() -> void:
	var m := MapMarker.from_definition("s", "shrine shieldwork 2 hidden 10")
	assert_true(m.hidden)
	assert_eq(m.hidden_level, 10)
	assert_eq(m.args, PackedStringArray(["shieldwork", "2"]))
	var plain := MapMarker.from_definition("h", "chest gold 99 hidden")
	assert_true(plain.hidden)
	assert_eq(plain.hidden_level, 0)


func test_light_step_makes_encounters_rarer() -> void:
	var ex := _explorer()
	ex.hero.get_skill(&"footwork").restore(50, 0.0, true)
	ex.hero.get_skill(&"footwork").apply_to(ex.hero)
	assert_almost_eq(ex.hero.stats.get_value(&"encounter_rate"), 0.85)


# --- sneaking (D-104) -----------------------------------------------------------------

func test_sneaking_lowers_the_encounter_chance() -> void:
	var ex := _explorer()
	var normal := ex.encounter_factor()
	ex.sneaking = true
	assert_almost_eq(ex.encounter_factor(), normal * Explorer.SNEAK_RATE)
	ex.hero.stats.get_stat(&"stealth").add_modifier(StatModifier.new(StatModifier.Type.FLAT, 0.5, &"test"))
	assert_almost_eq(ex.encounter_factor(), normal * Explorer.SNEAK_RATE * 0.5)


## Walks back and forth on map b (rate 1.0) for `steps`, winning any fight at once.
func _pace(ex: Explorer, steps: int) -> void:
	ex._enter_map("b", Vector2i(2, 1), "@")
	for i in steps:
		ex.try_move(Vector2i.RIGHT if i % 2 == 0 else Vector2i.LEFT)
		if ex.is_fighting():
			ex.resolve_fight(true)


func test_sneaking_steps_teach_stealth() -> void:
	var ex := _explorer()
	ex.sneaking = true
	_pace(ex, 200)
	var stealth := ex.hero.get_skill(&"stealth")
	assert_true(stealth.level > 0 or stealth.xp > 0.0, "sneaking teaches Stealth")
	var walker := _explorer()
	_pace(walker, 200)
	var s2 := walker.hero.get_skill(&"stealth")
	assert_true(s2.level == 0 and s2.xp == 0.0, "walking normally doesn't")


func test_stealth_never_removes_every_fight() -> void:
	var hero := (load("res://data/hero/starting_hero.tres") as HeroDef).create_hero()
	var s := hero.get_skill(&"stealth")
	s.restore(1000000, 0.0, true)
	s.apply_to(hero)
	assert_true(hero.stats.get_value(&"stealth") < 0.8, "diminishing toward 80%")


func test_field_skills_appear_with_their_first_xp() -> void:
	var hero := (load("res://data/hero/starting_hero.tres") as HeroDef).create_hero()
	assert_false(hero.get_skill(&"stealth").discovered)
	var lines := FieldLearning.learn(hero, "sneaked", 10.0)
	assert_true(hero.get_skill(&"stealth").discovered)
	assert_true("Stealth discovered!" in lines)



# --- stages (D-114) ------------------------------------------------------------------

func _stage(requires: Array[StringName] = []) -> StageDef:
	var st := StageDef.new()
	st.id = &"test_stage"
	st.display_name = "Test Stage"
	st.maps = PackedStringArray(["a"])
	st.requires = requires
	return st


func _in_stage() -> Explorer:
	var ex := _explorer()
	ex._change_map(Explorer.HUB_MAP, WorldState.NO_POS, "@")
	ex.world.gold = 100
	assert_true(ex.enter_stage(_stage()))
	return ex


func test_entering_a_stage_starts_a_run_at_its_spawn() -> void:
	var ex := _in_stage()
	assert_true(ex.in_stage())
	assert_eq(ex.map.id, "a")
	assert_eq(ex.world.pos, Vector2i(0, 0))
	assert_eq(ex.world.stage_gold_start, 100)
	assert_false(ex.enter_stage(_stage()), "no stage inside a stage")


func test_a_locked_stage_does_not_open() -> void:
	var ex := _explorer()
	var st := _stage([&"other"] as Array[StringName])
	assert_false(ex.is_stage_open(st))
	assert_false(ex.enter_stage(st))
	ex.world.set_flag("stage_cleared:other")
	assert_true(ex.is_stage_open(st))


func test_retreat_keeps_the_runs_gold_and_loot() -> void:
	var ex := _in_stage()
	ex.world.pos = Vector2i(1, 2)
	_use(ex, Vector2i.LEFT)  # open the 10-gold chest
	assert_eq(ex.world.gold, 110)
	assert_true(ex.retreat())
	assert_false(ex.in_stage())
	assert_eq(ex.map.id, Explorer.HUB_MAP)
	assert_eq(ex.world.gold, 110)
	assert_false(ex.retreat(), "nothing to retreat from in the hub")


func test_falling_in_a_stage_loses_only_the_runs_gold() -> void:
	var ex := _in_stage()
	ex.world.gold = 160  # 60 gained this run
	ex.hero.hp = 1.0
	ex.world.pos = Vector2i(0, 0)
	_use(ex, Vector2i.DOWN)  # the slimes
	ex.resolve_fight(false, 0, 0.5)
	assert_false(ex.in_stage())
	assert_eq(ex.map.id, Explorer.HUB_MAP)
	assert_eq(ex.world.gold, 100)
	assert_almost_eq(ex.hero.hp, ex.hero.max_hp(), 0.001, "healed in the hub")


func test_beating_the_guardian_clears_the_stage() -> void:
	var ex := _in_stage()
	var results: Array[Dictionary] = []
	ex.stage_cleared.connect(func(r: Dictionary) -> void: results.append(r))
	ex.world.stage_time = 42.0
	ex.world.pos = Vector2i(1, 2)
	_use(ex, Vector2i.DOWN)
	ex.resolve_fight(true, 5)
	assert_eq(results.size(), 1)
	assert_true(ex.world.is_stage_cleared(&"test_stage"))
	assert_false(ex.in_stage())
	assert_eq(ex.map.id, Explorer.HUB_MAP)
	var r := results[0]
	assert_true(r["first_clear"])
	assert_almost_eq(float(r["time"]), 42.0)
	assert_eq(int(r["gold"]), 5)
	assert_eq(int(r["secrets_total"]), 2)
	assert_almost_eq(ex.world.stage_best_times["test_stage"], 42.0)


func test_replaying_a_stage_brings_back_its_foes_but_not_its_chests() -> void:
	var ex := _in_stage()
	ex.world.pos = Vector2i(1, 2)
	_use(ex, Vector2i.LEFT)  # chest
	_use(ex, Vector2i.DOWN)  # guardian
	ex.resolve_fight(true)
	assert_true(ex.enter_stage(_stage()))
	assert_true(ex.visible_marker_at(Vector2i(1, 3)) != null, "the guardian is back")
	ex.world.pos = Vector2i(1, 2)
	var gold := ex.world.gold
	_use(ex, Vector2i.LEFT)
	assert_eq(ex.world.gold, gold, "the chest stays empty")


# --- potions outside fights (D-118) -----------------------------------------------------

func test_drinking_a_potion_on_the_map() -> void:
	var ex := _explorer()
	assert_almost_eq(ex.drink_potion(), -1.0, 0.0001, "none yet")
	ex.hero.inventory.add(ItemDef.load_by_id(&"potion"), 1)
	assert_almost_eq(ex.drink_potion(), -1.0, 0.0001, "full HP: keep it")
	ex.hero.hp = 10.0
	assert_almost_eq(ex.drink_potion(), 50.0)
	assert_eq(ex.hero.inventory.count(&"potion"), 0)


func test_props_block_and_do_nothing() -> void:
	var ex := _explorer()
	ex._enter_map("b", Vector2i(3, 1), "@")
	_messages.clear()
	ex.try_move(Vector2i.RIGHT)  # the pillar
	assert_eq(ex.world.pos, Vector2i(3, 1))
	assert_eq(_messages.size(), 0)
	assert_eq(_fights.size(), 0)


# --- the opening (D-143) ------------------------------------------------------------

const MAP_HUB := """[map]
name = Hub
ground = .

[markers]
@ = spawn
T = trainer strike_calls
R = trials

[grid]
@..R
..T.
"""

var _prompts: Array[String] = []
var _minigames: Array[String] = []


## A hero arriving at the hub. The test keeps no reference to the explorer (no cycles).
func _arrive(hero_levels: int = 0, world: WorldState = null) -> Explorer:
	var maps := {"a": MAP_A, "b": MAP_B, Explorer.HUB_MAP: MAP_HUB}
	var loader := func(id: String) -> MapData: return MapData.parse(id, maps[id])
	var hero := (load("res://data/hero/starting_hero.tres") as HeroDef).create_hero()
	if hero_levels > 0:
		hero.get_skill(&"swordplay").restore(hero_levels, 0.0, true)
		hero.get_skill(&"swordplay").apply_to(hero)
	if world == null:
		world = WorldState.new()
		world.map_id = Explorer.HUB_MAP
	var ex := Explorer.new(world, hero, loader, 1)
	ex.system_prompt.connect(func(t: String) -> void: _prompts.append(t))
	ex.message.connect(func(t: String) -> void: _messages.append(t))
	ex.minigame_requested.connect(func(id: String) -> void: _minigames.append(id))
	ex.start()
	return ex


func _opening_prompts(lines: Array[String]) -> int:
	return _prompts.filter(func(t: String) -> bool:
		return lines.any(func(l: String) -> bool: return t == l or (l.contains("%s") and t.begins_with(l.get_slice("%s", 0))))).size()


func test_a_new_arrival_is_greeted_once() -> void:
	var ex := _arrive()
	assert_eq(_prompts.size(), Explorer.ARRIVAL_PROMPTS.size())
	assert_true(_prompts[0].contains(ex.hero.display_name), "greeted by name")
	assert_false(ex.is_training_open())
	_prompts.clear()
	_arrive(0, ex.world)
	assert_eq(_prompts.size(), 0, "only the first time")


func test_training_is_dark_until_opened() -> void:
	var ex := _arrive()
	ex.try_move(Vector2i.RIGHT)
	ex.try_move(Vector2i.RIGHT)
	_use(ex, Vector2i.DOWN)  # the construct
	assert_eq(_minigames.size(), 0)
	assert_eq(_messages[-1], Explorer.TRAINER_LOCKED)
	ex.world.set_flag(Explorer.FLAG_TRAINING_OPEN)
	ex.open_construct("strike_calls")
	ex.construct_opened.connect(_on_construct_opened)
	_use(ex, Vector2i.DOWN)
	assert_eq(_minigames, ["menu:strike_calls"] as Array[String], "the construct's menu (D-156)")
	ex.start_training("strike_calls")
	assert_eq(_minigames[-1], "strike_calls")


func _on_construct_opened(id: String) -> void:
	_minigames.append("menu:" + id)


func test_the_first_fall_is_quiet_and_opens_nothing() -> void:
	# D-184: training waits for arc 2; the first fall is no longer a story beat.
	var ex := _arrive()
	_prompts.clear()
	assert_true(ex.enter_stage(_stage()))
	_prompts.clear()
	ex.world.pos = Vector2i(0, 0)
	_use(ex, Vector2i.DOWN)  # the slimes
	ex.resolve_fight(false, 0, 0.5)
	assert_eq(_prompts.size(), 0, "no System Prompts")
	assert_true(ex.world.has_flag(Explorer.FLAG_FIRST_FALL), "Maren notices")
	assert_false(ex.is_training_open())
	for id: StringName in ConstructUpgradeDef.all_ids():
		assert_false(ex.is_construct_open(String(id)), "%s stays dark" % id)


## Clears a test stage whose clear offers `mechanic`.
func _clear_offering(ex: Explorer, mechanic: String) -> void:
	var st := _stage()
	st.clear_mechanics = PackedStringArray([mechanic])
	assert_true(ex.enter_stage(st))
	ex.world.pos = Vector2i(1, 2)
	_use(ex, Vector2i.DOWN)  # the guardian
	ex.resolve_fight(true, 5)


func test_a_clear_offers_a_technique_trial() -> void:
	# D-183, D-191: the clear doesn't open Dodge; it offers Dodge's trial at the console.
	var ex := _arrive()
	assert_false(ex.hero.has_mechanic(Hero.DODGE), "a new hero only attacks")
	_prompts.clear()
	_clear_offering(ex, "dodge")
	assert_false(ex.hero.has_mechanic(Hero.DODGE))
	assert_true(_prompts.has(Explorer.TRIAL_PROMPT % "Dodge"))
	assert_eq(ex.pending_trials().map(func(t: TrialDef) -> StringName: return t.id), [&"dodge"])
	assert_false(ex.is_training_open(), "still no training (D-184)")


func test_stage_runs_and_trials_reach_the_play_log() -> void:
	# D-197: the explorer reports what the play log keeps.
	var ex := _arrive()
	var events: Array[String] = []
	ex.logged.connect(func(type: String, _d: Dictionary) -> void: events.append(type))
	_clear_offering(ex, "dodge")
	ex.start_trial(TrialDef.load_by_id(&"dodge"))
	ex.resolve_fight(false)
	assert_eq(events, ["stage_enter", "stage_clear", "trial_end"])


func test_winning_a_trial_keeps_the_technique() -> void:
	var ex := _arrive()
	_clear_offering(ex, "dodge")
	_prompts.clear()
	assert_true(ex.start_trial(TrialDef.load_by_id(&"dodge")))
	assert_true(ex.hero.has_mechanic(Hero.DODGE), "open during the trial")
	assert_true(ex.is_fighting())
	ex.resolve_fight(true)
	assert_true(ex.hero.has_mechanic(Hero.DODGE))
	assert_true(_prompts.has(Explorer.TRIAL_WON % "Dodge"))
	assert_true(ex.pending_trials().is_empty())


func test_losing_or_fleeing_a_trial_costs_nothing_but_the_technique() -> void:
	var ex := _arrive()
	_clear_offering(ex, "dodge")
	ex.world.gold = 50
	ex.start_trial(TrialDef.load_by_id(&"dodge"))
	ex.resolve_fight(false)
	assert_false(ex.hero.has_mechanic(Hero.DODGE))
	assert_eq(ex.world.gold, 50, "no gold lost")
	assert_almost_eq(ex.hero.hp, ex.hero.max_hp())
	assert_eq(ex.pending_trials().size(), 1, "still waiting")
	ex.start_trial(TrialDef.load_by_id(&"dodge"))
	ex.resolve_fight(false, 0, 0.0, true)
	assert_false(ex.hero.has_mechanic(Hero.DODGE), "fled: closed again")


func test_the_proving_ring_wakes_once_a_trial_is_offered() -> void:
	# D-192: the trials have their own spot in the hub, apart from the stage console.
	var ex := _arrive()
	var opened: Array[int] = [0]
	ex.trial_board_requested.connect(func() -> void: opened[0] += 1)
	ex.world.pos = Vector2i(2, 0)
	_use(ex, Vector2i.RIGHT)
	assert_eq(opened[0], 0)
	assert_true(_messages.has(Explorer.TRIALS_DARK))
	_clear_offering(ex, "dodge")
	ex.world.pos = Vector2i(2, 0)
	_use(ex, Vector2i.RIGHT)
	assert_eq(opened[0], 1)
	ex.start_trial(TrialDef.load_by_id(&"dodge"))
	ex.resolve_fight(true)
	assert_eq(ex.offered_trials().size(), 1, "a won trial stays on the list")
	assert_true(ex.pending_trials().is_empty())


func test_a_trial_not_won_doesn_t_lock_the_next_stage() -> void:
	# D-195 (was D-191's gate): skipping a trial only makes the next stage harder.
	var ex := _arrive()
	var next := StageDef.load_by_id(&"ember_caves")
	assert_false(ex.is_stage_open(next), "the Trail first")
	ex.world.set_flag("stage_cleared:greenhollow_trail")
	assert_false(ex.hero.has_mechanic(Hero.DODGE))
	assert_true(ex.is_stage_open(next))


func test_an_old_save_skips_the_opening() -> void:
	var ex := _arrive(10)
	assert_eq(_prompts.size(), 0)
	assert_true(ex.is_training_open())
	for id: StringName in ConstructUpgradeDef.all_ids():
		assert_true(ex.is_construct_open(String(id)), "%s kept" % id)


func test_a_save_with_training_open_keeps_every_construct() -> void:
	# Before D-182 training opened as a whole: such a save keeps all its constructs.
	var w := WorldState.new()
	w.set_flag(Explorer.FLAG_ARRIVED)
	w.set_flag(Explorer.FLAG_TRAINING_OPEN)
	var ex := _arrive(0, w)
	for id: StringName in ConstructUpgradeDef.all_ids():
		assert_true(ex.is_construct_open(String(id)), "%s kept" % id)


# --- the first trial (D-145) ----------------------------------------------------------

func _trial() -> StageDef:
	var st := _stage()
	st.intro_prompts = PackedStringArray(["Trial 1.", "Go, %s."])
	st.clear_prompts = PackedStringArray(["Trial complete."])
	return st


func test_a_stage_frames_itself_on_the_first_entry_only() -> void:
	var ex := _arrive()
	_prompts.clear()
	assert_true(ex.enter_stage(_trial()))
	assert_eq(_prompts.count("Trial 1."), 1)
	assert_eq(_prompts.count("Go, %s." % ex.hero.display_name), 1, "by name")
	assert_true(ex.retreat())
	_prompts.clear()
	assert_true(ex.enter_stage(_trial()))
	assert_eq(_prompts.count("Trial 1."), 0, "only the first time")


func test_clear_prompts_play_on_the_first_clear_only() -> void:
	var ex := _arrive()
	ex.world.set_flag(Explorer.FLAG_TRAINING_OPEN)
	for run in 2:
		assert_true(ex.enter_stage(_trial()))
		_prompts.clear()
		ex.world.pos = Vector2i(1, 2)
		_use(ex, Vector2i.DOWN)  # the guardian
		ex.resolve_fight(true, 5)
		assert_eq(_prompts.count("Trial complete."), 1 if run == 0 else 0)



func test_a_last_word_comes_alone_after_every_other_prompt_on_the_first_clear() -> void:
	var ex := _arrive()
	ex.world.set_flag(Explorer.FLAG_TRAINING_OPEN)
	var order: Array[String] = []
	ex.system_prompt.connect(order.append)
	ex.system_prompt_alone.connect(_alone_to.bind(order))
	var st := _trial()
	st.clear_constructs = PackedStringArray(["strike_calls"])
	st.clear_last_word = "Excellent growth."
	for run in 2:
		assert_true(ex.enter_stage(st))
		order.clear()
		ex.world.pos = Vector2i(1, 2)
		_use(ex, Vector2i.DOWN)  # the guardian
		ex.resolve_fight(true, 5)
		if run == 0:
			assert_true(order.size() >= 3, "the clear, the construct, then the last word")
			assert_eq(order[-1], "ALONE: Excellent growth.", "last, and alone")
		else:
			assert_false(order.has("ALONE: Excellent growth."), "first clear only")


func _alone_to(text: String, order: Array[String]) -> void:
	order.append("ALONE: " + text)

func test_a_first_clear_opens_its_constructs() -> void:
	var ex := _arrive()
	ex.world.set_flag(Explorer.FLAG_TRAINING_OPEN)
	var st := _trial()
	st.clear_constructs = PackedStringArray(["strike_calls", "brace_drill"])
	assert_true(ex.enter_stage(st))
	assert_false(ex.is_construct_open("strike_calls"))
	ex.world.pos = Vector2i(1, 2)
	_use(ex, Vector2i.DOWN)  # the guardian
	ex.resolve_fight(true, 5)
	assert_true(ex.is_construct_open("strike_calls"))
	assert_true(ex.is_construct_open("brace_drill"))
	assert_false(ex.is_construct_open("swinging_sandbags"))
	assert_true(_prompts.find("Trial complete.") < _prompts.find(Explorer.CONSTRUCT_PROMPT % "Strike Calls"),
		"after the clear's own prompts")

# --- time and changing NPCs (D-152, D-181) -------------------------------------------

func test_returning_to_a_stage_notes_time_passed() -> void:
	var ex := _arrive()
	ex.world.set_flag(Explorer.FLAG_TRAINING_OPEN)
	assert_true(ex.enter_stage(_trial()))
	assert_false(_prompts.has(Explorer.RETURN_PROMPT % "Test Stage"), "not on the first visit")
	assert_true(ex.retreat())
	_prompts.clear()
	assert_true(ex.enter_stage(_trial()))
	assert_true(_prompts.has(Explorer.RETURN_PROMPT % "Test Stage"), "the System can't say how long")


func _maren_says(flags: Array[String]) -> String:
	var world := WorldState.new()
	for f: String in flags:
		world.set_flag(f)
	return DialogueDef.load_by_id(&"maren").pick(world, 0).text


func test_maren_changes_with_the_story() -> void:
	assert_true(_maren_says([]).begins_with("\"Thirty winters"))
	assert_true(_maren_says([Explorer.FLAG_FIRST_FALL]).begins_with("\"You again?"))
	var cleared: Array[String] = [Explorer.FLAG_FIRST_FALL, "stage_cleared:greenhollow_trail"]
	assert_true(_maren_says(cleared).begins_with("\"The Rootwarden, felled."))


# --- no fights in passing (D-193) ------------------------------------------------------

func test_a_negligible_fight_is_still_fought() -> void:
	# D-193 (reverses D-154): skills grow from fights played, not from walking past them.
	var ex := _explorer()
	ex.hero.open_mechanic(Hero.DODGE)
	ex.hero.open_mechanic(Hero.BLOCK)
	_use(ex, Vector2i.DOWN)  # slime + bat: Negligible for a new hero
	ex.resolve_fight(true, 3)
	ex._change_map("b", WorldState.NO_POS, "@")
	ex._change_map("a", WorldState.NO_POS, "@")  # the slime and bat are back
	ex.world.pos = Vector2i(0, 0)
	_use(ex, Vector2i.DOWN)
	assert_eq(_fights.size(), 2, "the battle screen again")
	assert_true(ex.is_fighting())


# --- calibrating constructs (D-156) ----------------------------------------------------

func test_gold_calibrates_a_construct() -> void:
	var ex := _arrive()
	var up := ConstructUpgradeDef.load_by_id(&"strike_calls")
	assert_eq(ex.calibration("strike_calls"), 0)
	ex.world.gold = up.costs[0] - 1
	assert_false(ex.calibrate("strike_calls"), "not enough gold")
	ex.world.gold = up.costs[0] + up.costs[1]
	var before := ex.hero.xp_multiplier(&"swordplay")
	assert_true(ex.calibrate("strike_calls"))
	assert_eq(ex.world.gold, up.costs[1])
	assert_almost_eq(ex.hero.xp_multiplier(&"swordplay"), before * up.factor)
	assert_eq(ex.calibration_cost("strike_calls"), up.costs[1])
	assert_true(ex.calibrate("strike_calls"))
	assert_eq(ex.calibration("strike_calls"), 2)
	assert_almost_eq(ex.hero.xp_multiplier(&"footwork"), 1.0, 0.0001, "only its own skill")
	var hero2 := (load("res://data/hero/starting_hero.tres") as HeroDef).create_hero()
	hero2.load_save(ex.hero.to_save())
	assert_almost_eq(hero2.xp_multiplier(&"swordplay"), before * up.factor * up.factor, 0.0001, "saved")


func test_a_fully_calibrated_construct_costs_nothing_more() -> void:
	var ex := _arrive()
	var up := ConstructUpgradeDef.load_by_id(&"swinging_sandbags")
	ex.world.gold = 100000
	for i in up.costs.size():
		assert_true(ex.calibrate("swinging_sandbags"))
	assert_eq(ex.calibration_cost("swinging_sandbags"), -1)
	assert_false(ex.calibrate("swinging_sandbags"))


func test_calibration_bought_for_bolt_deflection_carries_over_to_brace_drill() -> void:
	# Brace Drill replaced Bolt Deflection on the Shieldwork construct (D-167).
	var ex := _arrive()
	var up := ConstructUpgradeDef.load_by_id(&"brace_drill")
	ex.hero.grant_xp_bonus(&"calibration:bolt_deflection:1", Hero.skill_xp_stat(&"shieldwork"), up.factor)
	assert_eq(ex.calibration("brace_drill"), 1, "the old level counts")
	assert_eq(ex.calibration_cost("brace_drill"), up.costs[1], "the next level is the second")
	ex.world.gold = up.costs[1]
	assert_true(ex.calibrate("brace_drill"))
	assert_eq(ex.calibration("brace_drill"), 2)
	assert_almost_eq(ex.hero.xp_multiplier(&"shieldwork"), up.factor * up.factor, 0.0001)


func test_a_stored_spot_the_map_no_longer_has_arrives_at_the_spawn() -> void:
	# A save from before a map was redrawn (D-203) mustn't put the hero inside a rock.
	var maps := {"a": MAP_A, "b": MAP_B, Explorer.HUB_MAP: MAP_B}
	var loader := func(id: String) -> MapData: return MapData.parse(id, maps[id])
	var hero := (load("res://data/hero/starting_hero.tres") as HeroDef).create_hero()
	# map A: (3, 3) is rock, (6, 1) an elite, (50, 50) off the map; (2, 1) is open ground.
	for case: Array in [[Vector2i(3, 3), Vector2i(0, 0)], [Vector2i(6, 1), Vector2i(0, 0)],
			[Vector2i(50, 50), Vector2i(0, 0)], [Vector2i(2, 1), Vector2i(2, 1)]]:
		var world := WorldState.new()
		world.map_id = "a"
		world.pos = case[0]
		var ex := Explorer.new(world, hero, loader, 1)
		ex.start()
		assert_eq(ex.world.pos, case[1], "stored %s" % case[0])
