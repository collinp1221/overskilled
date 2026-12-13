extends Node
## Global session state (autoload "Game"): the hero, the world, and the save slot.
## Saving works only on maps with `save = true` (the world map, D-033).

const STARTING_HERO := "res://data/hero/starting_hero.tres"
const EXPLORATION_SCENE := "res://scenes/exploration/exploration.tscn"
const TITLE_SCENE := "res://scenes/title/title.tscn"
## The opening on Earth (D-127), played after a new game's name entry.
const INTRO_SCENE := "res://scenes/intro/intro.tscn"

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
## Sneak mode on the map (D-104), toggled with C. Kept for the session.
var sneaking: bool = false
## Set by the battle scene when it ends: {won: bool, gold: int}.
var fight_result: Dictionary = {}


## System Prompts waiting to be shown (D-122). SystemPromptView drains it.
var system_prompts: Array[String] = []
var _prompt_view: SystemPromptView


func _ready() -> void:
	_reset(_hero_def().create_hero(), WorldState.new())
	# One prompt overlay above every scene, so prompts carry over scene changes.
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	_prompt_view = SystemPromptView.new()
	layer.add_child(_prompt_view)


## Queues a System Prompt (D-122): the System telling the hero about a skill, a level, a rank
## or an XP bonus.
func system_prompt(text: String) -> void:
	if not text.is_empty():
		system_prompts.append(text)


## Starts a fresh game that will save to `slot`. Nothing is written until the player saves.
## `hero_name` is the name the player entered (D-122).
func new_game(slot: int, hero_name: String = Hero.DEFAULT_NAME) -> void:
	var hero := _hero_def().create_hero()
	hero.display_name = Hero.clean_name(hero_name)
	_reset(hero, WorldState.new())
	current_slot = slot


## Returns false if the slot is empty or unreadable.
func load_game(slot: int) -> bool:
	var loaded := saves.load_slot(slot, _hero_def())
	if loaded.is_empty():
		return false
	_reset(loaded["hero"], loaded["world"])
	current_slot = slot
	return true


func can_save() -> bool:
	return current_slot > 0 and pending_fight.is_empty() and Explorer.load_map_file(world.map_id).allow_save


func save_game() -> Error:
	if not can_save():
		return ERR_UNAVAILABLE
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
	if _prompt_view:
		_prompt_view.clear()


func _hero_def() -> HeroDef:
	return load(STARTING_HERO) as HeroDef
