extends TestCase
## The play log and bug snapshots (D-197).

const LOG_DIR := "user://test_play_logs"
const SNAP_DIR := "user://test_bug_reports"


func _clear(dir: String) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	for sub: String in DirAccess.get_directories_at(dir):
		for f: String in DirAccess.get_files_at(dir.path_join(sub)):
			DirAccess.remove_absolute(dir.path_join(sub).path_join(f))
		DirAccess.remove_absolute(dir.path_join(sub))
	for f: String in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	DirAccess.remove_absolute(dir)


func test_the_play_log_appends_one_event_per_line() -> void:
	_clear(LOG_DIR)
	var log := SessionLog.new(LOG_DIR)
	log.record("fight", {"enemies": ["wolf"], "result": "won"})
	log.record("stage_clear", {"stage": "greenhollow_trail"})
	var events := SessionLog.read(log.path_for(Time.get_date_string_from_system()))
	assert_eq(events.size(), 2)
	assert_eq(events[0]["type"], "fight")
	assert_eq(events[0]["enemies"], ["wolf"])
	assert_true(events[0].has("t"), "timed")
	assert_eq(events[1]["stage"], "greenhollow_trail")
	log.enabled = false
	log.record("fight")
	assert_eq(SessionLog.read(log.path_for(Time.get_date_string_from_system())).size(), 2, "off: nothing written")
	_clear(LOG_DIR)


func test_a_snapshot_round_trips_the_game_state() -> void:
	_clear(SNAP_DIR)
	var hero := (load("res://data/hero/starting_hero.tres") as HeroDef).create_hero()
	hero.get_skill(&"swordplay").restore(120, 0.0, true)
	hero.get_skill(&"swordplay").apply_to(hero)
	hero.open_mechanic(Hero.DODGE)
	var world := WorldState.new()
	world.stage_id = "ember_caves"
	world.map_id = "ember_caves"
	world.pos = Vector2i(4, 9)
	world.gold = 77
	var fight := {"enemies": ["ashcrawler"], "kind": "random", "key": ""}
	var first := BugSnapshot.write(SNAP_DIR, BugSnapshot.build(hero, world, {"pending_fight": fight, "recent": ["a", "b"]}))
	var second := BugSnapshot.write(SNAP_DIR, BugSnapshot.build(hero, world))
	assert_true(first != second, "two snapshots in the same second get their own folders")
	assert_eq(BugSnapshot.find(SNAP_DIR, "latest"), second)
	assert_eq(BugSnapshot.find(SNAP_DIR, first.get_file()), first, "by folder name")
	assert_eq(BugSnapshot.find(SNAP_DIR, "nope"), "")
	var data := BugSnapshot.read(first)
	var h2 := (load("res://data/hero/starting_hero.tres") as HeroDef).create_hero()
	h2.load_save(data["hero"])
	var w2 := WorldState.from_save(data["world"])
	assert_eq(h2.get_skill(&"swordplay").level, 120)
	assert_true(h2.has_mechanic(Hero.DODGE))
	assert_eq(w2.stage_id, "ember_caves")
	assert_eq(w2.pos, Vector2i(4, 9))
	assert_eq(w2.gold, 77)
	assert_eq(data["pending_fight"]["enemies"], ["ashcrawler"])
	assert_eq(data["recent"], ["a", "b"])
	_clear(SNAP_DIR)
