class_name Explorer
extends RefCounted
## Exploration rules (D-022 to D-025): tile movement, doors between maps, fog of war,
## interacting with markers (D-146, D-148: face them and interact, enemies too),
## noticing hidden things (Perception, D-077), random encounters.
## Node-free: the scene calls try_move() / interact() and reacts to the signals.
## See docs/design/systems/exploration.md.

signal map_changed(map: MapData)
signal moved(pos: Vector2i)
signal message(text: String)
## fight = {enemies: Array[String] (enemy ids), enemy: first id, kind: "enemy"|"elite"|"guardian"|"random",
## key: String, xp_bonus: float}
signal fight_started(fight: Dictionary)
signal minigame_requested(minigame_id: String)
## A training construct was used once training is open (D-156): the scene shows its menu
## (train, or calibrate it with gold). start_training() then opens the minigame.
signal construct_opened(minigame_id: String)
## The System tells the hero something (D-122): a skill found or levelled, an XP bonus. The
## scene shows it as a System Prompt, not a log line.
signal system_prompt(text: String)
## A System line that waits for the screen to clear and then shows alone (D-221).
signal system_prompt_alone(text: String)
## The hub's stage console was used (D-114, D-121): the scene shows the stage list.
signal stage_board_requested
## The hub's proving ring was used with a trial offered (D-192): the scene shows the trial list.
signal trial_board_requested
## A stage run ended in a clear (D-114). result = {stage_id, name, time, best_time, new_best,
## first_clear, gold, secrets_found, secrets_total}. The hero is already back in the hub. The
## secret counts are for the play log only: the player is never told them (D-199).
signal stage_cleared(result: Dictionary)
## Someone speaks, or a sign is read (D-146): the scene shows a dialog box. `speaker` is "" for
## signs. `text` may hold page breaks (PAGE_BREAK). Call end_dialog() when it's closed.
signal dialog(speaker: String, text: String)
## Something worth keeping in the play log (D-197): a stage entered, cleared, fallen in or
## retreated from, a trial won or lost. The scene hands it to Game's SessionLog.
signal logged(type: String, data: Dictionary)

const MAPS_DIR := "res://data/maps"
## Fog reveal radius and notice radius come from the hero's sight_radius / notice_radius
## stats (Perception raises them, D-077). These are the fallbacks for a hero without them.
const DEFAULT_SIGHT := 4.5  # TODO(tuning)
const DEFAULT_NOTICE := 1.0
const PERCEPTION := &"perception"
## Steps with no random encounter after a fight or entering a map, so fights never chain (D-054).
const ENCOUNTER_GRACE_STEPS := 6  # TODO(tuning)
## Sneaking (D-104): the encounter chance × this × (1 − the stealth stat).
const SNEAK_RATE := 0.6  # TODO(tuning)
## Share of carried gold lost on defeat outside a stage (in a stage, the run's gold is lost).
const DEFEAT_GOLD_LOSS := 0.1  # TODO(tuning)
## The hub (D-114, D-121): the Threshold, with training constructs and the stage console.
## Stages start and end here.
const HUB_MAP := WorldState.START_MAP
## The opening (D-143): flags in the world state, so they save with it.
const FLAG_ARRIVED := "story:arrived"
## Training opens in arc 2 (D-184). Saves from before have it open, with every construct.
const FLAG_TRAINING_OPEN := "story:training_open"
## Set on the hero's first fall in a stage. No longer a story beat (D-184); Maren notices it.
const FLAG_FIRST_FALL := "story:first_fall"
## The System greets a new arrival at the Threshold. Placeholder wording (D-143); "%s" = the name.
const ARRIVAL_PROMPTS: Array[String] = [
	"Welcome to the Threshold, %s.",
	"From here, the System opens the way to other worlds.",
	"Approach the console. Begin.",
]
## Each open training construct is a world flag (opened in arc 2, D-184).
const CONSTRUCT_FLAG := "construct_open:"
const CONSTRUCT_PROMPT := "Construct unlocked: %s."
## A combat mechanic opening on a stage clear (D-183). "%s" = Dodge or Block.
const FIRE_LIT := "You light the cold fire pit: a place to rest. HP fully restored."
const MECHANIC_PROMPT := "Combat technique unlocked: %s."
## A clear offers a technique trial (D-191); winning it opens the technique.
const TRIAL_PROMPT := "Technique trial available: %s. Take it at the Threshold's proving ring."
const TRIAL_LOST := "The trial ends. %s waits at the proving ring: try again when ready."
## The proving ring before any clear has offered a trial (D-192). Placeholder wording.
const TRIALS_DARK := "The proving ring is dark. Clearing a stage wakes it."
const TRIAL_WON := "Technique learned: %s."
## Set when a clear offers a technique's trial: `trial_offered:<mechanic>`.
const TRIAL_FLAG := "trial_offered:"
const TRAINER_LOCKED := "The construct is dark. It doesn't answer you yet."
## An explicit page break in NPC and sign text (D-146). The scene also pages long text itself.
const PAGE_BREAK := " // "
## Re-entering a stage: time has passed there, but how much the System can't say (D-155).
## Time skips themselves are authored story beats, not a clock (D-181). Placeholder wording.
const RETURN_PROMPT := "World: %s. Time elapsed: unknown."
## Markers the interact key works on (D-146), fights included (D-148).
const INTERACTABLE: PackedStringArray = ["npc", "sign", "chest", "shrine", "trainer", "inn", "stages", "trials",
	"enemy", "elite", "guardian"]

var world: WorldState
var hero: Hero
var map: MapData
## Sneak mode (D-104), toggled by the player: fewer random encounters, and each step in an
## encounter area teaches Stealth. The scene also slows the walk.
var sneaking := false
## The way the hero looks (D-146): set by every move, even a blocked one. interact() uses it.
var facing := Vector2i.DOWN

var _load_map: Callable
var _rng := RandomNumberGenerator.new()
## Steps since the last random encounter (or since this Explorer was made: a fresh map
## or a return from battle starts with grace steps).
var _steps_since_encounter := 0
var _fight: Dictionary = {}
## Threat assessments (D-153) by "<enemy ids>|<total level>": they only change as the hero grows.
var _threats: Dictionary[String, Dictionary] = {}
## System Prompts held until the open dialog closes (D-146).
var _pending_scans: Array[String] = []


## `map_loader`: Callable(id: String) -> MapData. Defaults to reading game/data/maps.
## seed 0 = random.
func _init(p_world: WorldState, p_hero: Hero, map_loader: Callable = Callable(), p_seed: int = 0) -> void:
	world = p_world
	hero = p_hero
	_load_map = map_loader if map_loader.is_valid() else func(id: String) -> MapData: return Explorer.load_map_file(id)
	if p_seed == 0:
		_rng.randomize()
	else:
		_rng.seed = p_seed


static func load_map_file(id: String) -> MapData:
	var path := MAPS_DIR.path_join(id + ".map")
	return MapData.parse(id, FileAccess.get_file_as_string(path))


## Enters the world's current map (at the spawn marker if no position is stored).
func start() -> void:
	_enter_map(world.map_id, world.pos, "@")
	if map.id == HUB_MAP and not world.has_flag(FLAG_ARRIVED):
		world.set_flag(FLAG_ARRIVED)
		if hero.total_level() > 0 or not world.stage_best_times.is_empty():
			world.set_flag(FLAG_TRAINING_OPEN)  # a save from before the opening existed
		else:
			_prompts(ARRIVAL_PROMPTS)
	_keep_old_constructs()


## Training opens in arc 2 (D-184); saves from before D-184 have it open.
func is_training_open() -> bool:
	return world.has_flag(FLAG_TRAINING_OPEN)


func is_construct_open(minigame_id: String) -> bool:
	return world.has_flag(CONSTRUCT_FLAG + minigame_id)


## Opens a construct, with a System Prompt naming it. False if it was already open.
func open_construct(minigame_id: String) -> bool:
	if is_construct_open(minigame_id):
		return false
	world.set_flag(CONSTRUCT_FLAG + minigame_id)
	var up := ConstructUpgradeDef.load_by_id(StringName(minigame_id))
	system_prompt.emit(CONSTRUCT_PROMPT % (up.display_name if up else minigame_id.capitalize()))
	return true


## Opens a combat mechanic (Hero.DODGE, Hero.BLOCK) with a System Prompt naming it (D-183).
func open_mechanic(id: StringName) -> bool:
	if not hero.open_mechanic(id):
		return false
	system_prompt.emit(MECHANIC_PROMPT % String(id).capitalize())
	return true


## A save from before D-184 had training open as a whole: it keeps every construct.
func _keep_old_constructs() -> void:
	if not is_training_open():
		return
	world.set_flag(FLAG_FIRST_FALL)  # training used to open on the first fall
	for flag: String in world.flags.keys():
		if flag.begins_with(CONSTRUCT_FLAG):
			return
	for id: StringName in ConstructUpgradeDef.all_ids():
		world.set_flag(CONSTRUCT_FLAG + String(id))


static func _lines(packed: PackedStringArray) -> Array[String]:
	var out: Array[String] = []
	out.assign(packed)
	return out


func _prompts(lines: Array[String]) -> void:
	for line: String in lines:
		system_prompt.emit(line % hero.display_name if line.contains("%s") else line)


# --- the training constructs (D-121, D-156) ------------------------------------------

func start_training(minigame_id: String) -> void:
	minigame_requested.emit(minigame_id)


## How far a construct is calibrated: 0 to its number of levels.
func calibration(minigame_id: String) -> int:
	var up := ConstructUpgradeDef.load_by_id(StringName(minigame_id))
	if up == null:
		return 0
	var level := 0
	while level < up.costs.size() and up.sources(level + 1).any(hero.has_xp_bonus):
		level += 1
	return level


## Gold for the next calibration, or -1 if there is none.
func calibration_cost(minigame_id: String) -> int:
	var up := ConstructUpgradeDef.load_by_id(StringName(minigame_id))
	var level := calibration(minigame_id)
	return up.costs[level] if up and level < up.costs.size() else -1


## Pays for the next calibration (D-156): the construct's skill XP ×factor, for good.
func calibrate(minigame_id: String) -> bool:
	var up := ConstructUpgradeDef.load_by_id(StringName(minigame_id))
	var cost := calibration_cost(minigame_id)
	if up == null or cost < 0 or world.gold < cost:
		return false
	var level := calibration(minigame_id) + 1
	if not hero.grant_xp_bonus(up.source(level), Hero.skill_xp_stat(up.skill_id), up.factor):
		return false
	world.gold -= cost
	var skill := hero.get_skill(up.skill_id)
	system_prompt.emit("Construct calibrated. %s XP x%s (now x%s)." % [
		skill.def.display_name if skill else String(up.skill_id).capitalize(), _fmt(up.factor),
		_fmt(hero.xp_multiplier(up.skill_id))])
	return true


## The marker the hero faces, if the interact key would do something with it (D-146).
func interactable_ahead() -> MapMarker:
	var m := visible_marker_at(world.pos + facing)
	return m if m and (m.kind in INTERACTABLE or m.examinable()) else null


## The enemies a fight marker holds (D-153), or [] for any other marker.
static func fight_group(m: MapMarker) -> Array[String]:
	var group: Array[String] = []
	match m.kind:
		"enemy", "elite":
			group.assign(m.args if not m.args.is_empty() else PackedStringArray(["slime"]))
		"guardian":
			group.append(m.arg(0, "guardian"))
	return group


## The System's threat assessment of a fight (D-153): {level, wins, hp_left}, cached.
func threat(enemies: Array[String]) -> Dictionary:
	var key := "%s|%d" % ["+".join(enemies), hero.total_level()]
	if not _threats.has(key):
		_threats[key] = Threat.assess(hero, enemies)
	return _threats[key]


## The interact key (D-146): use whatever the hero faces.
func interact() -> void:
	if is_fighting():
		return
	var m := interactable_ahead()
	if m:
		_interact(m)


## The dialog box was closed: the System's scan of the speaker, if any, follows (D-145).
func end_dialog() -> void:
	var scans := _pending_scans
	_pending_scans = []
	for line: String in scans:
		system_prompt.emit(line)


func is_fighting() -> bool:
	return not _fight.is_empty()


func try_move(dir: Vector2i) -> void:
	if is_fighting():
		return
	facing = dir
	var target := world.pos + dir
	if not map.in_bounds(target):
		return
	var marker := visible_marker_at(target)
	if marker and marker.blocks():
		return  # walking into something only turns to face it (D-146, D-148)
	if not map.is_walkable(target):
		return
	world.pos = target
	_learn("revealed_tile", _reveal())
	_notice()
	moved.emit(target)
	if marker and marker.kind == "door":
		_use_door(marker)
		return
	if marker and marker.kind in ["spring", "campfire"]:  # a campfire is a spring drawn as fire (D-187)
		_use_spring(marker)
		return  # a safe spot: no encounter here
	_roll_encounter()


## A place to recover mid-stage (D-145): walking over it restores HP, every time.
## `campfire unlit <text>` (D-189) is a cold fire pit: the first visit lights it for good
## (flag opened:<key>, kept across runs), and from then on it heals like any campfire.
func _use_spring(m: MapMarker) -> void:
	if is_unlit_campfire(m):
		world.set_flag("opened:" + _key(m))
		hero.heal_full()
		message.emit(FIRE_LIT)
		return
	if hero.hp >= hero.max_hp():
		return
	hero.heal_full()
	var text := " ".join(m.args.slice(1)) if m.arg(0) == "unlit" else m.text()
	message.emit(text if not text.is_empty() else "You rest a moment. HP fully restored.")


## A cold fire pit not lit yet (D-189).
func is_unlit_campfire(m: MapMarker) -> bool:
	return m.kind == "campfire" and m.arg(0) == "unlit" and not is_opened(m)


## A hidden marker the hero sensed but couldn't make out yet (Perception too low, D-077).
## The scene marks it with a "?".
func is_sensed(m: MapMarker) -> bool:
	return m.hidden and not _is_found(m) and world.has_flag("sensed:" + _key(m))


func notice_radius() -> int:
	return floori(_stat(&"notice_radius", DEFAULT_NOTICE))


func sight_radius() -> float:
	return _stat(&"sight_radius", DEFAULT_SIGHT)


## Restores a fight that started before a scene change (the battle scene).
func resume_fight(fight: Dictionary) -> void:
	_fight = fight.duplicate()


## Call after a fight_started fight is over. `gold` = the battle's gold reward.
## Defeat: wake at the last inn with full HP, minus a share of carried gold.
## `fled` (D-062): the hero got away. Nothing is recorded and the enemy stays; the
## hero keeps HP and position, and random encounters get their grace steps again.
func resolve_fight(won: bool, gold: int = 0, enemy_hp_left: float = 0.0, fled: bool = false) -> void:
	if not is_fighting():
		return
	var fight := _fight
	_fight = {}
	var enemy_name := String(fight["enemy"]).capitalize()
	if fight["kind"] == "trial":
		_end_trial(StringName(fight["trial"]), won and not fled)
		return
	if fled:
		_steps_since_encounter = 0
		message.emit("You got away from the %s." % enemy_name)
		return
	world.record_try(String(fight["key"]), 0.0 if won else enemy_hp_left)
	if not won and in_stage():
		# Falling in a stage (D-114): back to the hub, losing the gold gained this run.
		var run_gold := maxi(world.gold - world.stage_gold_start, 0)
		logged.emit("stage_fall", {"stage": world.stage_id, "map": map.id, "pos": [world.pos.x, world.pos.y],
			"time": snappedf(world.stage_time, 0.1), "enemies": fight["enemies"], "gold_lost": run_gold})
		world.gold -= run_gold
		_end_run()
		message.emit("Beaten by the %s, you wake up back in %s. (Lost the run's %d gold.)" % [
			enemy_name, map.display_name, run_gold])
		world.set_flag(FLAG_FIRST_FALL)
		return
	if not won:
		var lost := int(world.gold * DEFEAT_GOLD_LOSS)
		world.gold -= lost
		hero.heal_full()
		_change_map(world.inn_map_id, world.inn_pos, "@")
		message.emit("Beaten by the %s, you wake up somewhere safe. (Lost %d gold.)" % [enemy_name, lost])
		return
	world.gold += gold
	var key: String = fight["key"]
	if not key.is_empty():
		# Normal enemies come back when their map is entered again (D-040). Elites and guardians don't.
		world.set_flag(("cleared:" if fight["kind"] == "enemy" else "defeated:") + key)
	if fight["kind"] == "guardian":
		# A guardian multiplies all training XP for good (D-047): old skills grow fast again.
		var factor := float(fight.get("xp_bonus", 1.0))
		if factor > 1.0 and hero.grant_xp_bonus(StringName("guardian:" + key), Hero.TRAINING_XP, factor):
			message.emit("The %s falls! The way is open." % enemy_name)
			system_prompt.emit("XP x%s (now x%s)." % [_fmt(factor), _fmt(hero.stats.get_value(Hero.TRAINING_XP))])
		else:
			message.emit("The %s falls! The way is open." % enemy_name)
		if in_stage():
			_clear_stage()
	else:
		message.emit("Defeated the %s." % enemy_name)


## The marker the player can see on a tile, or null. Hidden-and-unfound and
## defeated markers don't count.
func visible_marker_at(p: Vector2i) -> MapMarker:
	for m: MapMarker in map.markers_at(p):
		if not m.is_present(world.has_flag):
			continue
		if m.hidden and not _is_found(m):
			continue
		if m.kind == "enemy" and world.has_flag("cleared:" + _key(m)):
			continue
		if m.kind in ["elite", "guardian"] and world.has_flag("defeated:" + _key(m)):
			continue
		return m
	return null


func is_explored(p: Vector2i) -> bool:
	if not map.fog:
		return true
	if not map.in_bounds(p):
		return false
	return world.explored[map.id][p.y * map.width + p.x] == 1


func is_opened(m: MapMarker) -> bool:
	return world.has_flag("opened:" + _key(m))


func _interact(m: MapMarker) -> void:
	match m.kind:
		"enemy", "elite":
			_start_fight(fight_group(m), m.kind, _key(m))
		"guardian":
			_start_fight([m.arg(0, "guardian")] as Array[String], "guardian", _key(m), m.arg(1, "1").to_float())
		"npc":
			if m.text().begins_with("@"):
				_talk(m.text().trim_prefix("@"))
				return
			var said := m.spoken()
			var speaker := ""
			var colon := said.find(": ")
			if colon > 0 and colon <= 30 and not said.left(colon).contains("\""):
				speaker = said.left(colon)
				said = said.substr(colon + 2)
			_pending_scans.assign(m.scans())
			dialog.emit(speaker, said)
		"sign":
			dialog.emit("", m.text())
		"prop":  # an examinable prop (D-211)
			var parts := m.prop_text().split(" | ")
			_pending_scans.assign(parts.slice(1))
			dialog.emit("", parts[0])
		"trainer":
			if is_construct_open(m.arg(0)):
				construct_opened.emit(m.arg(0))
			else:
				message.emit(TRAINER_LOCKED)
		"inn":
			hero.heal_full()
			world.inn_map_id = map.id
			world.inn_pos = world.pos
			message.emit("You rest at the inn. HP fully restored.")
		"chest":
			_open_chest(m)
		"shrine":
			_use_shrine(m)
		"stages":
			stage_board_requested.emit()
		"trials":
			if offered_trials().is_empty():
				message.emit(TRIALS_DARK)
			else:
				trial_board_requested.emit()


func _open_chest(m: MapMarker) -> void:
	if is_opened(m):
		message.emit("The chest is empty.")
		return
	world.set_flag("opened:" + _key(m))
	match m.arg(0):
		"gold":
			var amount := m.arg(1, "0").to_int()
			world.gold += amount
			message.emit("You open the chest: %d gold!" % amount)
		"item":
			var def := ItemDef.load_by_id(StringName(m.arg(1)))
			var amount := maxi(m.arg(2, "1").to_int(), 1)
			if def == null:
				message.emit("The chest holds something strange (%s)." % m.arg(1))
				return
			hero.inventory.add(def, amount)
			message.emit("You open the chest: %s%s!" % [def.display_name, " ×%d" % amount if amount > 1 else ""])
		_:
			message.emit("The chest is empty (unknown contents: %s)." % " ".join(m.args))


func _use_shrine(m: MapMarker) -> void:
	var skill := hero.get_skill(StringName(m.arg(0)))
	if skill == null:
		message.emit("A shrine to a skill you don't know.")
		return
	if is_opened(m):
		message.emit("The %s shrine is quiet now." % skill.def.display_name)
		return
	world.set_flag("opened:" + _key(m))
	hero.discover(skill.def.id)  # a shrine names its skill (D-107)
	# A shrine multiplies one skill's XP for good (D-047).
	var factor := m.arg(1, "2").to_float()
	hero.grant_xp_bonus(StringName("shrine:" + _key(m)), Hero.skill_xp_stat(skill.def.id), factor)
	message.emit("An old shrine of %s!" % skill.def.display_name)
	system_prompt.emit("%s XP x%s (now x%s)." % [skill.def.display_name, _fmt(factor),
		_fmt(hero.stats.get_value(Hero.skill_xp_stat(skill.def.id)))])


## 2.0 → "2", 1.5 → "1.5".
static func _fmt(x: float) -> String:
	return String.num(x, 2).trim_suffix(".0")


func _use_door(m: MapMarker) -> void:
	_change_map(m.arg(0), WorldState.NO_POS, m.arg(1, "@"))


## Travel to a map (door, waking at the inn). Its normal enemies respawn (D-040).
## Returning from a battle or menu uses start() instead, which doesn't respawn anything.
func _change_map(id: String, pos: Vector2i, arrive_symbol: String) -> void:
	var prefix := "cleared:%s:" % id
	for flag: String in world.flags.keys():
		if flag.begins_with(prefix):
			world.flags.erase(flag)
	_enter_map(id, pos, arrive_symbol)


## Whether the hero can stand at `p` on the current map: open ground, nothing blocking it.
func _can_stand(p: Vector2i) -> bool:
	if not map.is_walkable(p):
		return false
	for m: MapMarker in map.markers_at(p):
		if m.blocks() and m.is_present(world.has_flag):
			return false
	return true


func _enter_map(id: String, pos: Vector2i, arrive_symbol: String) -> void:
	map = _load_map.call(id)
	_steps_since_encounter = 0
	for e: String in map.errors:
		push_error("Map %s: %s" % [id, e])
	world.map_id = id
	if pos != WorldState.NO_POS and not _can_stand(pos):
		pos = WorldState.NO_POS  # a stored spot the map no longer has (redrawn, D-203): arrive fresh
	if pos == WorldState.NO_POS:
		var arrival := map.find_symbol(arrive_symbol)
		pos = arrival.pos if arrival else Vector2i.ZERO
	world.pos = pos
	if not world.explored.has(id) or world.explored[id].size() != map.width * map.height:
		var bytes := PackedByteArray()
		bytes.resize(map.width * map.height)
		world.explored[id] = bytes
	_learn("revealed_tile", _reveal())
	_notice()
	map_changed.emit(map)
	moved.emit(pos)


func _start_fight(enemies: Array[String], kind: String, key: String, xp_bonus: float = 1.0) -> void:
	# "terrain": the ground under the hero, which the battle is drawn on (D-131).
	_fight = {"enemies": enemies, "enemy": enemies[0], "kind": kind, "key": key, "xp_bonus": xp_bonus,
		"terrain": map.terrain_at(world.pos)}
	# Every fight is fought on screen (D-193): no more resolving in passing (D-154).
	fight_started.emit(_fight.duplicate())


## Random encounters (D-054): the tile's zone and terrain pick a table; after a few
## grace steps each step rolls its rate, and a hit picks one of its groups.
func _roll_encounter() -> void:
	_steps_since_encounter += 1
	var table := map.encounter_at(world.pos)
	if table.is_empty() or _steps_since_encounter <= ENCOUNTER_GRACE_STEPS:
		return
	# Light Step (Footwork 50, D-079) and anything else on encounter_rate scale the chance.
	if _rng.randf() < float(table["rate"]) * encounter_factor():
		var groups: Array[PackedStringArray] = table["groups"]
		var group: Array[String] = []
		group.assign(groups[_rng.randi_range(0, groups.size() - 1)])
		_steps_since_encounter = 0
		_start_fight(group, "random", "")
	elif sneaking:
		# A step slipped through an encounter area unseen teaches Stealth (D-104).
		_learn("sneaked")


## Clears fog around the hero. Returns how many tiles were seen for the first time.
func _reveal() -> int:
	if not map.fog:
		return 0
	var bytes := world.explored[map.id]
	var radius := sight_radius()
	var r := ceili(radius)
	var fresh := 0
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var p := world.pos + Vector2i(dx, dy)
			if map.in_bounds(p) and Vector2(dx, dy).length() <= radius:
				var i := p.y * map.width + p.x
				if bytes[i] == 0:
					bytes[i] = 1
					fresh += 1
	world.explored[map.id] = bytes
	return fresh


## Noticing (D-077) replaces searching: every unfound hidden marker within notice range is
## found if Perception reaches its level. If not, it is "sensed" once: a message, a "?" on
## the map and a little XP. Deterministic, no rolls.
func _notice() -> void:
	var radius := notice_radius()
	var perception := hero.get_skill_level(PERCEPTION) if hero.has_skill(PERCEPTION) else 0
	for m: MapMarker in map.markers:
		if not m.hidden or _is_found(m) or _chebyshev(m.pos, world.pos) > radius or not m.is_present(world.has_flag):
			continue
		if perception >= m.hidden_level:
			world.set_flag("found:" + _key(m))
			message.emit("You notice %s!" % _clue(m))
			_learn("noticed", 1, m.hidden_level)
		elif not world.has_flag("sensed:" + _key(m)):
			world.set_flag("sensed:" + _key(m))
			message.emit("Something's here, but you can't make it out.")
			_learn("sensed")


static func _clue(m: MapMarker) -> String:
	match m.kind:
		"chest":
			return "a chest tucked out of sight"
		"shrine":
			return "an old shrine, half-buried"
		"door":
			return "a hidden way through"
	return "something hidden"


## Exploration learn-by-doing (D-077): field skills get XP from their triggers for `event`,
## times `count`, plus `bonus` (a secret's level when noticed). See FieldLearning.
func _learn(event: String, count: int = 1, bonus: float = 0.0) -> void:
	for line: String in FieldLearning.learn(hero, event, count, bonus):
		system_prompt.emit(line)


## Drinks a potion outside a fight (D-118: the bag is potions only). Returns HP healed,
## or -1 if there's none or the hero is at full HP.
func drink_potion() -> float:
	if hero.inventory.count(&"potion") <= 0:
		message.emit("You have no potions.")
		return -1.0
	if hero.hp >= hero.max_hp():
		message.emit("You're already at full HP.")
		return -1.0
	var healed := hero.inventory.use(&"potion", hero)
	message.emit("You drink a potion: +%d HP (%d left)." % [int(healed), hero.inventory.count(&"potion")])
	return healed


# --- stages (D-114) -------------------------------------------------------------

## The stage being run (cached; loaded by id after a scene change).
var _stage: StageDef

func in_stage() -> bool:
	return not world.stage_id.is_empty()


func current_stage() -> StageDef:
	if not in_stage():
		return null
	if _stage == null or String(_stage.id) != world.stage_id:
		_stage = StageDef.load_by_id(StringName(world.stage_id))
	return _stage


## A stage is open once every stage it requires is cleared. Technique trials don't gate it
## (D-195): skipping one only makes the stage harder.
func is_stage_open(stage: StageDef) -> bool:
	for id: StringName in stage.requires:
		if not world.is_stage_cleared(id):
			return false
	return true


## Technique trials a clear has offered (D-191), won or not, in the order offered: the proving
## ring's list (D-192).
func offered_trials() -> Array[TrialDef]:
	var out: Array[TrialDef] = []
	for flag: String in world.flags.keys():
		if not flag.begins_with(TRIAL_FLAG):
			continue
		var trial := TrialDef.load_by_id(StringName(flag.trim_prefix(TRIAL_FLAG)))
		if trial:
			out.append(trial)
	return out


## Technique trials waiting at the proving ring: offered, not won yet.
func pending_trials() -> Array[TrialDef]:
	return offered_trials().filter(func(t: TrialDef) -> bool: return not hero.has_mechanic(t.id))


## Starts a technique trial (D-191): from the hub, at full HP, with the technique open for the
## fight. Winning keeps it; losing or fleeing closes it again, with nothing else lost.
func start_trial(trial: TrialDef) -> bool:
	if in_stage() or is_fighting() or not pending_trials().has(trial):
		return false
	hero.heal_full()
	hero.open_mechanic(trial.id)
	var enemies: Array[String] = []
	enemies.assign(trial.enemies)
	_fight = {"enemies": enemies, "enemy": enemies[0], "kind": "trial", "key": "", "xp_bonus": 1.0,
		"terrain": map.terrain_at(world.pos), "trial": String(trial.id)}
	fight_started.emit(_fight.duplicate())
	return true


## Starts a run from the hub. Its guardians, elites and enemies come back for every run;
## chests, shrines and secrets found stay done.
func enter_stage(stage: StageDef) -> bool:
	if in_stage() or is_fighting() or stage.maps.is_empty() or not is_stage_open(stage):
		return false
	for id: String in stage.maps:
		for prefix: String in ["defeated:%s:" % id, "cleared:%s:" % id]:
			for flag: String in world.flags.keys():
				if flag.begins_with(prefix):
					world.flags.erase(flag)
	world.stage_id = String(stage.id)
	_stage = stage
	logged.emit("stage_enter", {"stage": world.stage_id, "hp": hero.max_hp(), "gold": world.gold})
	world.stage_gold_start = world.gold
	world.stage_time = 0.0
	hero.heal_full()
	_change_map(stage.maps[0], WorldState.NO_POS, "@")
	if not world.has_flag("stage_entered:" + world.stage_id):
		world.set_flag("stage_entered:" + world.stage_id)
		_prompts(_lines(stage.intro_prompts))
	else:
		system_prompt.emit(RETURN_PROMPT % stage.display_name)
	return true


## An NPC with lines that change with the story (D-152, D-181): `npc @<dialogue id>`.
func _talk(dialogue_id: String) -> void:
	var def := DialogueDef.load_by_id(StringName(dialogue_id))
	var line := def.pick(world, hero.total_level()) if def else null
	if line == null:
		return
	_pending_scans.assign(line.scans)
	dialog.emit(def.speaker, line.text)


## Leaves the stage for the hub, keeping everything found and learned (D-114).
func retreat() -> bool:
	if not in_stage() or is_fighting():
		return false
	var gained := world.gold - world.stage_gold_start
	logged.emit("stage_retreat", {"stage": world.stage_id, "time": snappedf(world.stage_time, 0.1), "gold": gained})
	_end_run()
	message.emit("You retreat to %s with your spoils (%+d gold)." % [map.display_name, gained])
	return true


## Secrets (hidden markers) in a stage: {found, total}. For the play log only, never shown (D-199).
func stage_secrets(stage: StageDef) -> Dictionary:
	var found := 0
	var total := 0
	for id: String in stage.maps:
		var m: MapData = _load_map.call(id)
		for marker: MapMarker in m.markers:
			if marker.hidden:
				total += 1
				if world.has_flag("found:%s:%d,%d" % [id, marker.pos.x, marker.pos.y]):
					found += 1
	return {"found": found, "total": total}


func _clear_stage() -> void:
	var stage := current_stage()
	var id := world.stage_id
	var time := world.stage_time
	var first := not world.is_stage_cleared(StringName(id))
	var best: float = world.stage_best_times.get(id, INF)
	var new_best := time < best
	if new_best:
		world.stage_best_times[id] = time
	world.set_flag("stage_cleared:" + id)
	var secrets := stage_secrets(stage) if stage else {"found": 0, "total": 0}
	var result := {"stage_id": id, "name": stage.display_name if stage else id, "time": time,
		"best_time": minf(best, time), "new_best": new_best and not first, "first_clear": first,
		"gold": world.gold - world.stage_gold_start,
		"secrets_found": secrets["found"], "secrets_total": secrets["total"], "trials": PackedStringArray()}
	if stage:  # the technique trials this clear offers (D-191), for the clear panel
		for m: String in stage.clear_mechanics:
			if not hero.has_mechanic(StringName(m)) and TrialDef.load_by_id(StringName(m)):
				result["trials"].append(String(m).capitalize())
	logged.emit("stage_clear", {"stage": result["stage_id"], "time": snappedf(float(result["time"]), 0.1),
		"first_clear": result["first_clear"], "gold": result["gold"],
		"secrets": [result["secrets_found"], result["secrets_total"]], "trials": result["trials"]})
	_end_run()
	stage_cleared.emit(result)
	if first and stage:
		_prompts(_lines(stage.clear_prompts))
		for c: String in stage.clear_constructs:
			open_construct(c)
	if stage:  # every clear checks, so a mechanic added to a cleared stage still opens
		for m: String in stage.clear_mechanics:
			if hero.has_mechanic(StringName(m)):
				continue
			if TrialDef.load_by_id(StringName(m)):
				if not world.has_flag(TRIAL_FLAG + m):
					world.set_flag(TRIAL_FLAG + m)
					system_prompt.emit(TRIAL_PROMPT % String(m).capitalize())
			else:
				open_mechanic(StringName(m))  # no trial for it: open at once
	if first and stage and not stage.clear_last_word.is_empty():
		system_prompt_alone.emit(stage.clear_last_word)  # after everything above (D-221)


## A technique trial is over (D-191): won, the technique stays open; otherwise it closes again.
func _end_trial(id: StringName, won: bool) -> void:
	var trial := TrialDef.load_by_id(id)
	var name := trial.display_name if trial else String(id).capitalize()
	hero.heal_full()
	logged.emit("trial_end", {"trial": String(id), "won": won})
	if won:
		system_prompt.emit(TRIAL_WON % String(id).capitalize())
		return
	hero.close_mechanic(id)
	message.emit(TRIAL_LOST % name)


## Back to the hub with full HP; the run is over.
func _end_run() -> void:
	world.stage_id = ""
	world.stage_time = 0.0
	hero.heal_full()
	world.inn_map_id = HUB_MAP
	world.inn_pos = WorldState.NO_POS
	_change_map(HUB_MAP, WorldState.NO_POS, "@")


## How the hero scales the random-encounter chance: encounter_rate (Light Step), and while
## sneaking SNEAK_RATE × (1 − stealth) (D-104).
func encounter_factor() -> float:
	var f := _stat(&"encounter_rate", 1.0)
	if sneaking:
		f *= SNEAK_RATE * (1.0 - clampf(_stat(&"stealth", 0.0), 0.0, 0.95))
	return f


func _stat(id: StringName, fallback: float) -> float:
	return hero.stats.get_value(id) if hero.stats.has_stat(id) else fallback


func _is_found(m: MapMarker) -> bool:
	return world.has_flag("found:" + _key(m))


func _key(m: MapMarker) -> String:
	return "%s:%d,%d" % [map.id, m.pos.x, m.pos.y]


func _chebyshev(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))
