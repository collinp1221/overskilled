extends Node
## Global session state (autoload "Game"): the hero, the world, and the save slot.
## Saving works on any map without `save = false` (D-194), outside fights.
## Also the debug tools (D-197): the play log, and F9 bug snapshots.

const STARTING_HERO := "res://data/hero/starting_hero.tres"
const EXPLORATION_SCENE := "res://scenes/exploration/exploration.tscn"
const TITLE_SCENE := "res://scenes/title/title.tscn"
## The opening on Earth (D-127), played after a new game's name entry.
const INTRO_SCENE := "res://scenes/intro/intro.tscn"
const BATTLE_SCENE := "res://scenes/battle/battle.tscn"
## Lines kept for a bug snapshot: the combat log, messages and System Prompts, newest last.
const RECENT_LINES := 80

var hero: Hero
var world := WorldState.new()
var saves := SaveStore.new()
## The slot this game saves to (1..SaveStore.SLOT_COUNT). 0 = none (a scene run directly).
var current_slot: int = 0
## Where minigames and the status screen go back to.
var return_scene: String = EXPLORATION_SCENE
## Recent exploration messages, kept across scene changes.
var exploration_log: PackedStringArray = []
## Name of the map last announced in the exploration log (avoids repeats on scene return).
var last_announced_map: String = ""
## Explorer fight handed to the battle scene (see Explorer.fight_started).
var pending_fight: Dictionary = {}
## Auto-battle (D-081): enemy attacks land with no rings or reactions. Kept for the session.
var auto_battle: bool = false
## Auto-battle runs at x2, or x4 when this is on (E in an auto fight). Kept for the session (D-205).
var auto_fast: bool = false
## Sneak mode on the map (D-104), toggled with C. Kept for the session.
var sneaking: bool = false
## Set by the battle scene when it ends: {won: bool, gold: int}.
var fight_result: Dictionary = {}


## System Prompts waiting to be shown (D-122). SystemPromptView drains it.
## Each is {text, alone}: an alone prompt (D-221) waits for the screen to clear, then shows by
## itself.
var system_prompts: Array[Dictionary] = []
## While true, queued prompts wait (D-221): the Stage Clear window holds them until it closes.
var prompts_held: bool = false
var _prompt_view: SystemPromptView
## The play log (D-197). Off for scripted, recorded and headless runs: only real play.
var play_log := SessionLog.new()
## The last RECENT_LINES lines of text the game showed, for bug snapshots.
var recent: PackedStringArray = []


func _ready() -> void:
	_reset(_hero_def().create_hero(), WorldState.new())
	# One prompt overlay above every scene, so prompts carry over scene changes.
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	_prompt_view = SystemPromptView.new()
	layer.add_child(_prompt_view)
	play_log.enabled = _is_real_play()
	for arg: String in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		if arg.begins_with("--snapshot-after="):  # debug: press F9 for me after this many seconds
			get_tree().create_timer(arg.trim_prefix("--snapshot-after=").to_float()).timeout.connect(take_snapshot)
	process_mode = Node.PROCESS_MODE_ALWAYS  # F9 works even when a scene pauses


## Scripted and recorded runs (Claude's checks) stay out of the play log.
static func _is_real_play() -> bool:
	if DisplayServer.get_name() == "headless" or not Engine.get_write_movie_path().is_empty():
		return false
	for arg: String in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		if arg.begins_with("--quit-after") or arg.begins_with("--auto") or arg.begins_with("--snapshot") \
				or arg.begins_with("--script"):
			return false
	return true


## Records an event in the play log (D-197), with where the hero is.
func log_event(type: String, data: Dictionary = {}) -> void:
	var entry := {"slot": current_slot, "map": world.map_id, "total_level": hero.total_level() if hero else 0}
	entry.merge(data, true)
	play_log.record(type, entry)


## Keeps a line of shown text for bug snapshots.
func note(text: String) -> void:
	if text.is_empty():
		return
	recent.append(text)
	if recent.size() > RECENT_LINES:
		recent = recent.slice(recent.size() - RECENT_LINES)


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.keycode == KEY_F9:
		get_viewport().set_input_as_handled()
		take_snapshot()


## F9 (D-197): writes the game's state, the screen and the recent lines to a new folder under
## user://bug_reports. Returns the folder ("" on failure).
func take_snapshot() -> String:
	var scene := get_tree().current_scene
	var scene_state: Dictionary = scene.call("debug_state") if scene and scene.has_method("debug_state") else {}
	var data := BugSnapshot.build(hero, world, {
		"slot": current_slot, "scene": scene.scene_file_path if scene else "", "scene_state": scene_state,
		"pending_fight": pending_fight, "auto_battle": auto_battle, "auto_fast": auto_fast, "sneaking": sneaking, "recent": recent,
	})
	var folder := BugSnapshot.write(BugSnapshot.DEFAULT_DIR, data)
	if folder.is_empty():
		system_prompt("Snapshot failed.")
		return ""
	var image := get_viewport().get_texture().get_image()
	if image:
		image.save_png(folder.path_join(BugSnapshot.SCREENSHOT))
	log_event("snapshot", {"folder": folder.get_file()})
	system_prompt("Snapshot saved: %s." % folder.get_file())
	return folder


## Loads a bug snapshot (D-197) with no save slot, so nothing can overwrite one. Returns the
## scene to open: the battle if the snapshot was taken in a fight (it starts over), else the
## map. "" if there's no such snapshot.
func load_snapshot(which: String) -> String:
	var folder := BugSnapshot.find(BugSnapshot.DEFAULT_DIR, which)
	var data := BugSnapshot.read(folder) if not folder.is_empty() else {}
	if data.is_empty():
		return ""
	var loaded_hero := _hero_def().create_hero()
	loaded_hero.load_save(data["hero"])
	_reset(loaded_hero, WorldState.from_save(data["world"]))
	current_slot = 0
	auto_battle = bool(data.get("auto_battle", false))
	auto_fast = bool(data.get("auto_fast", false))
	sneaking = bool(data.get("sneaking", false))
	var fight: Dictionary = data.get("pending_fight", {})
	if not fight.is_empty():
		pending_fight = fight
		return BATTLE_SCENE
	return EXPLORATION_SCENE


## Queues a System Prompt (D-122): the System telling the hero about a skill, a level, a rank
## or an XP bonus.
func system_prompt(text: String) -> void:
	if not text.is_empty():
		system_prompts.append({"text": text, "alone": false})
		note("[System] " + text)


## A System Prompt that waits until every other has gone, then shows alone, longer (D-221).
func system_prompt_alone(text: String) -> void:
	if not text.is_empty():
		system_prompts.append({"text": text, "alone": true})
		note("[System] " + text)


## Starts a fresh game that will save to `slot`. Nothing is written until the player saves.
## `hero_name` is the name the player entered (D-122).
func new_game(slot: int, hero_name: String = Hero.DEFAULT_NAME) -> void:
	var hero := _hero_def().create_hero()
	hero.display_name = Hero.clean_name(hero_name)
	_reset(hero, WorldState.new())
	current_slot = slot
	log_event("new_game", {"name": hero.display_name})


## Returns false if the slot is empty or unreadable.
func load_game(slot: int) -> bool:
	var loaded := saves.load_slot(slot, _hero_def())
	if loaded.is_empty():
		return false
	_reset(loaded["hero"], loaded["world"])
	current_slot = slot
	log_event("load", {"stage": world.stage_id, "gold": world.gold})
	return true


func can_save() -> bool:
	return current_slot > 0 and pending_fight.is_empty() and Explorer.load_map_file(world.map_id).allow_save


func save_game() -> Error:
	if not can_save():
		return ERR_UNAVAILABLE
	log_event("save", {"stage": world.stage_id})
	return saves.save(current_slot, hero, world)


func _reset(p_hero: Hero, p_world: WorldState) -> void:
	hero = p_hero
	world = p_world
	exploration_log = []
	last_announced_map = ""
	pending_fight = {}
	fight_result = {}
	return_scene = EXPLORATION_SCENE
	system_prompts.clear()
	prompts_held = false
	recent = []
	if _prompt_view:
		_prompt_view.clear()


func _hero_def() -> HeroDef:
	return load(STARTING_HERO) as HeroDef
