class_name Explorer
extends RefCounted
## Exploration rules (D-022 to D-025): tile movement, doors between maps, fog of war,
## bumping into markers, noticing hidden things (Perception, D-077), random encounters.
## Node-free: the scene calls try_move() and reacts to the signals.
## See docs/design/systems/exploration.md.

signal map_changed(map: MapData)
signal moved(pos: Vector2i)
signal message(text: String)
## fight = {enemies: Array[String] (enemy ids), enemy: first id, kind: "enemy"|"elite"|"guardian"|"random",
## key: String, xp_bonus: float}
signal fight_started(fight: Dictionary)
signal minigame_requested(minigame_id: String)
## A town service: kind "shop" (arg = shop id) or "smith" (arg unused).
signal service_requested(kind: String, arg: String)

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
## Share of carried gold lost on defeat.
const DEFEAT_GOLD_LOSS := 0.1  # TODO(tuning)

var world: WorldState
var hero: Hero
var map: MapData
## Sneak mode (D-104), toggled by the player: fewer random encounters, and each step in an
## encounter area teaches Stealth. The scene also slows the walk.
var sneaking := false

var _load_map: Callable
var _rng := RandomNumberGenerator.new()
## Steps since the last random encounter (or since this Explorer was made: a fresh map
## or a return from battle starts with grace steps).
var _steps_since_encounter := 0
var _fight: Dictionary = {}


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


func is_fighting() -> bool:
	return not _fight.is_empty()


func try_move(dir: Vector2i) -> void:
	if is_fighting():
		return
	var target := world.pos + dir
	if not map.in_bounds(target):
		return
	var marker := visible_marker_at(target)
	if marker and marker.blocks():
		_interact(marker)
		return
	if not map.is_walkable(target):
		return
	world.pos = target
	_learn("revealed_tile", _reveal())
	_notice()
	moved.emit(target)
	if marker and marker.kind == "door":
		_use_door(marker)
		return
	_roll_encounter()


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
## `quiet`: no win message (fast-forward reports the fight itself).
func resolve_fight(won: bool, gold: int = 0, enemy_hp_left: float = 0.0, fled: bool = false,
		quiet: bool = false) -> void:
	if not is_fighting():
		return
	var fight := _fight
	_fight = {}
	var enemy_name := String(fight["enemy"]).capitalize()
	if fled:
		_steps_since_encounter = 0
		message.emit("You got away from the %s." % enemy_name)
		return
	world.record_try(String(fight["key"]), 0.0 if won else enemy_hp_left)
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
			message.emit("The %s falls! The way is open. Training XP x%s (now x%s)." % [
				enemy_name, _fmt(factor), _fmt(hero.stats.get_value(Hero.TRAINING_XP))])
		else:
			message.emit("The %s falls! The way is open." % enemy_name)
	elif not quiet:
		message.emit("Defeated the %s." % enemy_name)


## The marker the player can see on a tile, or null. Hidden-and-unfound and
## defeated markers don't count.
func visible_marker_at(p: Vector2i) -> MapMarker:
	for m: MapMarker in map.markers_at(p):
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
			var group: Array[String] = []
			group.assign(m.args if not m.args.is_empty() else PackedStringArray(["slime"]))
			_start_fight(group, m.kind, _key(m))
		"guardian":
			_start_fight([m.arg(0, "guardian")] as Array[String], "guardian", _key(m), m.arg(1, "1").to_float())
		"npc", "sign":
			message.emit(m.text())
		"trainer":
			minigame_requested.emit(m.arg(0))
		"shop":
			service_requested.emit("shop", m.arg(0))
		"smith":
			service_requested.emit("smith", "")
		"inn":
			hero.heal_full()
			world.inn_map_id = map.id
			world.inn_pos = world.pos
			message.emit("You rest at the inn. HP fully restored.")
		"chest":
			_open_chest(m)
		"shrine":
			_use_shrine(m)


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
	# A shrine multiplies one skill's XP for good (D-047).
	var factor := m.arg(1, "2").to_float()
	hero.grant_xp_bonus(StringName("shrine:" + _key(m)), Hero.skill_xp_stat(skill.def.id), factor)
	message.emit("An old shrine of %s! Its XP x%s (now x%s)." % [skill.def.display_name, _fmt(factor),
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


func _enter_map(id: String, pos: Vector2i, arrive_symbol: String) -> void:
	map = _load_map.call(id)
	_steps_since_encounter = 0
	for e: String in map.errors:
		push_error("Map %s: %s" % [id, e])
	world.map_id = id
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
	_fight = {"enemies": enemies, "enemy": enemies[0], "kind": kind, "key": key, "xp_bonus": xp_bonus}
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
		if not m.hidden or _is_found(m) or _chebyshev(m.pos, world.pos) > radius:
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


## Exploration learn-by-doing (D-077): skills with source EXPLORATION get XP from their
## triggers for `event`, times `count`, plus `bonus` (a secret's level when noticed).
func _learn(event: String, count: int = 1, bonus: float = 0.0) -> void:
	if count <= 0:
		return
	for id: StringName in hero.skill_ids():
		var skill := hero.get_skill(id)
		if skill.def.source != SkillDef.Source.EXPLORATION:
			continue
		for t: XpTrigger in skill.def.xp_triggers:
			if t.matches(event, &""):
				var before := skill.level
				hero.train(id, t.xp * count + bonus)
				if skill.level > before:
					_report_levels(skill, before)


## Level-up lines for the log: the new level, a rank reached (D-078) and milestones crossed.
func _report_levels(skill: Skill, before: int) -> void:
	var ranks := SkillRanks.get_default()
	var name := skill.def.display_name
	var old_rank := ranks.rank_at(before)
	if skill.rank() > old_rank:
		message.emit("%s reaches %s rank (Lv %d)! Its effects grow stronger." % [
			name, ranks.rank_name(skill.rank()), skill.level])
	else:
		message.emit("%s rises to %d." % [name, skill.level])
	for e: SkillEffect in skill.def.effects:
		if e.min_level > before and e.min_level <= skill.level and not e.milestone_text.is_empty():
			message.emit("%s: %s!" % [name, e.milestone_text])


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
