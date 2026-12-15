extends Control
## Battle scene: rough placeholder presentation (D-021). All rules live in Battle.
## Plays Game.pending_fight, then hands the result back via Game.fight_result.
## Turn-based hero turns (D-088): the fight waits on the hero's turn for a command from the
## menu (D-109): W/S move, Space/Enter confirm, Esc/Backspace go back. Enemy attacks are telegraphed (D-081): a ring
## closes on the hero and the player reacts with Space (Dodge) or by holding Shift (Block).
## The ring runs in real time at any speed.
## Debug args (when run directly): --enemies=wolf+bat (or "wolf,bat")  --autoreturn  --flee (try to flee on the first hero turn)
##   --autoreact (dodge or block every attack on time, for recordings)  --auto (start in auto-battle)
##   --menu=<keys> (menu keys on the first hero turn, one every 0.5 s: U/D move, E confirm, B back)
##   --swordplay=<level> (that Swordplay level, and full Focus: to try abilities)

const TURN_TIME := 0.9  # seconds between turns at x1  # TODO(tuning)
const MAX_LOG := 7
## Where the fight is drawn when it didn't come from the map (scene run directly).
const DEFAULT_TERRAIN := "."
## The hero is the warm one among the System's cyan (D-129, D-130).
const HERO_COLOR := Color(1.0, 0.85, 0.62)
const ENEMY_HP := Color(1.0, 0.45, 0.38)
## Command windows: header line height above the first entry.
const MENU_TOP := 30.0
const HERO_HP := Color(0.45, 0.9, 0.5)
const TIMELINE_LEN := 8
const ENEMY_COLORS := {
	&"slime": Color(0.35, 0.8, 0.4), &"bat": Color(0.5, 0.4, 0.6), &"ember_bat": Color(0.95, 0.45, 0.15),
	&"wolf": Color(0.6, 0.6, 0.65), &"stone_warden": Color(0.55, 0.5, 0.45),
	&"bristleback": Color(0.55, 0.38, 0.25), &"sporeling": Color(0.8, 0.75, 0.55),
	&"shellback": Color(0.35, 0.5, 0.45), &"cinderhide": Color(0.75, 0.3, 0.15),
	&"rootwarden": Color(0.3, 0.5, 0.25), &"alpha_wolf": Color(0.45, 0.45, 0.52),
	&"cave_bat": Color(0.4, 0.35, 0.5), &"ashcrawler": Color(0.5, 0.45, 0.42),
	&"blightling": Color(0.6, 0.65, 0.35), &"husk_beetle": Color(0.45, 0.35, 0.25),
	&"rotcaller": Color(0.5, 0.3, 0.45), &"blightmother": Color(0.4, 0.25, 0.35),
	&"chaff_mite": Color(0.85, 0.75, 0.45), &"blight_scarecrow": Color(0.7, 0.6, 0.3),
	&"dig_grub": Color(0.75, 0.65, 0.55), &"burrower": Color(0.5, 0.4, 0.32), &"rot_wisp": Color(0.75, 0.9, 0.55),
	# Stage 4's constructs (D-210): pale stone, edged in the System's cyan.
	&"shard_sentry": Color(0.7, 0.75, 0.8), &"splinter": Color(0.8, 0.82, 0.85),
	&"plinth_golem": Color(0.5, 0.52, 0.56), &"warden_shell": Color(0.6, 0.66, 0.7),
	&"sunder_sentinel": Color(0.62, 0.6, 0.72), &"rubble_hound": Color(0.58, 0.54, 0.5),
	&"sigil_mote": Color(0.55, 0.85, 0.95), &"pillar_knight": Color(0.78, 0.76, 0.7),
	# Technique trials (D-191): the System's own constructs, in its cyan.
	&"trial_striker": Color(0.35, 0.75, 0.85), &"trial_shell": Color(0.3, 0.6, 0.75),
	&"trial_shard": Color(0.45, 0.85, 0.9), &"trial_breaker": Color(0.25, 0.55, 0.7),
}
## Events shown as System Prompts instead of log lines (D-122): skills learned, levels gained.
## Skill gains (learn, level_up) show on the result screen's bars, not as prompts or log
## lines (D-140): prompts would cover the result.
const RESULT_ONLY_EVENTS: PackedStringArray = ["learn", "level_up"]
const LOG_COLORS := {
	"learn": Color(1.0, 0.85, 0.3), "level_up": Color(1.0, 0.85, 0.3), "victory": Color(0.5, 1.0, 0.5),
	"defeat": Color(1.0, 0.4, 0.4), "focus": Color(0.5, 0.85, 1.0), "riposte": Color(0.5, 0.85, 1.0),
	"dodge": Color(0.7, 0.9, 1.0), "parry": Color(0.7, 0.9, 1.0),
	"fled": Color(0.7, 0.9, 1.0), "flee_failed": Color(1.0, 0.6, 0.4),
	"block": Color(0.7, 0.9, 1.0), "dodge_failed": Color(1.0, 0.6, 0.4), "no_stamina": Color(1, 1, 1, 0.6),
	"incoming": Color(1.0, 0.75, 0.45), "strike_perfect": Color(1.0, 0.86, 0.35), "strike_great": Color(0.9, 0.95, 1.0), "winding_up": Color(1.0, 0.4, 0.3), "interrupted": Color(0.5, 0.85, 1.0),
	"enraged": Color(1.0, 0.4, 0.3), "status": Color(0.85, 0.85, 0.7), "phase": Color(1.0, 0.86, 0.35),
	"afflicted": Color(0.85, 0.6, 1.0), "status_tick": Color(0.85, 0.6, 1.0), "status_heal": Color(0.6, 1.0, 0.6), "cured": Color(0.7, 0.9, 1.0),
	"item": Color(0.5, 0.85, 1.0), "summon": Color(1.0, 0.6, 0.4), "loot": Color(0.9, 0.8, 0.5), "absorb": Color(0.6, 1.0, 0.6), "heal": Color(0.6, 1.0, 0.6),
}

## Magic attacks' telegraph (D-215): undodgeable, so it must read differently at a glance.
const MAGIC_COLOR := Color(0.78, 0.5, 1.0)
## A phase change's banner (D-219): {title, text, age}, shown this long.
const PHASE_BANNER_TIME := 2.4  # TODO(tuning)
var _phase_banner: Dictionary = {}
## A defeated enemy fades out over this long, then leaves the line-up (D-213).
const DEFEAT_FADE := 0.5  # TODO(tuning)
## Enemies fading out: index -> seconds since their defeat. Then gone: index -> true.
var _fading: Dictionary[int, float] = {}
var _gone: Dictionary[int, bool] = {}
## Where each enemy is drawn now, gliding toward its slot.
var _shown_pos: Dictionary[int, Vector2] = {}
var _battle: Battle
## The technique trial being fought (D-191), or null.
var _trial: TrialDef
var _log: Array[Dictionary] = []  # {text, color}
var _timer := 0.0
var _flash: Dictionary[int, float] = {}  # target index → seconds left
var _popups: Array[Dictionary] = []  # {target, text, color, age}
var _auto_return := false
## Hero and skill progress before the fight, for the result screen's XP bars.
var _before: Dictionary = {}
## For the play log (D-197): HP at the start, and how many of each battle event happened.
var _hp_start: float = 0.0
var _event_counts: Dictionary[String, int] = {}
var _result_view: XpGainView
var _result_rect := Rect2()
## The terrain the fight is on (D-131): from Game.pending_fight, or --terrain=<char>.
var _terrain := DEFAULT_TERRAIN
## Seconds since the result screen opened.
var _result_age := 0.0
## Real-time clock for the telegraph rings (seconds since the scene started). Frame time when
## Movie Maker records, so recordings are deterministic.
var _frame_clock := false
var _elapsed := 0.0
var _start_usec := 0
var _auto_react := false
## A short beat after a ring resolves, so the result reads before the next turn.
const AFTER_RING := 0.6  # TODO(tuning)
const RING_START := 110.0  # TODO(tuning) ring radius when it appears
## Placeholder motion (presentation only): unit index → {kind, age, dir}. Kinds and their
## length in seconds. Only the body moves; HP bars and names stay put.
## Status tags under a unit's name (D-081): id → [label, color].
const STATUS_TAGS := {
	&"winding_up": ["Winding Up", Color(1.0, 0.4, 0.3)],
	&"shelled": ["Shelled", Color(0.6, 0.8, 0.7)], &"cracked": ["Cracked", Color(1.0, 0.85, 0.4)],
	&"enraged": ["Enraged", Color(1.0, 0.4, 0.3)],
	&"poisoned": ["Poisoned", Color(0.6, 0.9, 0.35)], &"burning": ["Burning", Color(1.0, 0.55, 0.2)],
	&"bleeding": ["Bleeding", Color(0.95, 0.3, 0.35)], &"sundered": ["Sundered", Color(0.75, 0.7, 0.6)],
}
const ANIM_TIME := {"dodge": 0.4, "lunge": 0.22, "recoil": 0.25, "block": 0.2}
var _anims: Dictionary[int, Dictionary] = {}
## Expanding rings (perfect blocks): {pos, age}.
var _bursts: Array[Dictionary] = []
## Status damage effects (D-201): {target, status, age}: bubbles, flames or drops on the unit.
var _status_fx: Array[Dictionary] = []
## A flash's tint by unit (absent = the red of a hit).
var _flash_color: Dictionary[int, Color] = {}
const STATUS_FX_TIME := 0.8  # TODO(tuning)
## The targeted enemy (index into enemies) for single-target actions. Kept between turns.
var _target := 0
## The command menu (D-109): which list the cursor is in, the cursor in each, and the
## ability waiting for a target (TARGET mode) and the list to go back to from it.
enum Menu { ROOT, ABILITIES, ITEMS, TARGET }
var _menu := Menu.ROOT
var _cursor := {Menu.ROOT: 0, Menu.ABILITIES: 0, Menu.ITEMS: 0}
var _pending_ability: AbilityDef
var _target_back := Menu.ROOT
## Popups for weakness tiers (D-112).
const WEAKNESS_POPUPS := {
	&"weak": ["WEAK!", Color(1.0, 0.86, 0.35)], &"resist": ["Resisted", Color(0.7, 0.7, 0.75)],
	&"immune": ["Immune", Color(0.6, 0.6, 0.65)], &"absorb": ["Absorbed", Color(0.5, 1.0, 0.5)],
}
## Hit number colors by damage type (elements only; physical hits stay white).
const DAMAGE_COLORS := {&"fire": Color(1.0, 0.55, 0.2), &"poison": Color(0.6, 0.9, 0.35)}
## The enemy the current timed strike is aimed at (for its ring and popups).
var _strike_target := -1
## True while the strike hits every enemy (Cleave): a ring on each of them.
var _strike_all := false
## Debug: scripted menu keys for recordings (--menu=).
var _menu_keys := ""
var _menu_key_timer := 0.0


func _ready() -> void:
	var ids: Array[String] = []
	var flee := false
	var sword_level := -1
	_terrain = String(Game.pending_fight.get("terrain", DEFAULT_TERRAIN))
	if _terrain.is_empty():
		_terrain = DEFAULT_TERRAIN
	if Game.pending_fight.has("enemies"):
		ids.assign(Game.pending_fight["enemies"])
	for arg: String in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if arg.begins_with("--terrain="):
			_terrain = _terrain_arg(arg.trim_prefix("--terrain="))
		elif arg.begins_with("--enemies=") and ids.is_empty():
			ids.assign(arg.trim_prefix("--enemies=").replace("+", ",").split(",", false))
		elif arg == "--autoreturn":
			_auto_return = true
		elif arg == "--flee":
			flee = true
		elif arg == "--autoreact":
			_auto_react = true
		elif arg == "--auto":
			Game.auto_battle = true
		elif arg.begins_with("--menu="):
			_menu_keys = arg.trim_prefix("--menu=").to_upper()
		elif arg.begins_with("--swordplay="):
			sword_level = int(arg.trim_prefix("--swordplay="))
	if sword_level >= 0 and Game.pending_fight.is_empty():
		var s := Game.hero.get_skill(&"swordplay")
		s.restore(sword_level, 0.0, true)
		s.apply_to(Game.hero)
	if ids.is_empty():
		ids = ["slime", "bat"]
	var defs: Array[EnemyDef] = []
	for id: String in ids:
		var def := EnemyDef.load_by_id(StringName(id))
		if def:
			defs.append(def)
		else:
			push_error("Unknown enemy: %s" % id)
	if Game.pending_fight.is_empty():  # run directly (debug): every mechanic open (D-183, D-190)
		Game.hero.open_mechanic(Hero.DODGE)
		Game.hero.open_mechanic(Hero.BLOCK)
		Game.hero.open_mechanic(Hero.FOCUS)
	_before = XpGain.snapshot(Game.hero)
	_hp_start = Game.hero.hp
	_battle = Battle.new(Game.hero, defs)
	_battle.allow_flee = Game.pending_fight.get("kind", "") != "guardian"
	_battle.request_flee(flee)
	_battle.manual_reactions = not Game.auto_battle
	_battle.manual_turns = not Game.auto_battle
	_trial = TrialDef.load_by_id(StringName(Game.pending_fight.get("trial", "")))
	if _trial:
		# A technique trial (D-191): played by hand, with full pools and the goal shown.
		_battle.goal_events = _trial.goal_events
		_battle.goal_count = _trial.goal_count
		_battle.manual_reactions = true
		_battle.manual_turns = true
		_battle.stamina = float(_battle.max_stamina())
		_battle.guard = float(_battle.max_guard())
		_battle.focus = float(_battle.max_focus())
	if sword_level >= 0 and Game.pending_fight.is_empty():
		_battle.focus = float(_battle.max_focus())
	_frame_clock = not Engine.get_write_movie_path().is_empty()
	_start_usec = Time.get_ticks_usec()
	var names: PackedStringArray = []
	for e: Combatant in _battle.enemies:
		names.append(e.display_name)
	_add_log("Battle! %s" % ", ".join(names), Color.WHITE)


func _now() -> float:
	if _frame_clock:
		return _elapsed
	return (Time.get_ticks_usec() - _start_usec) / 1_000_000.0


func _process(delta: float) -> void:
	_elapsed += delta
	_update_line_up(delta)
	if not _phase_banner.is_empty():
		_phase_banner["age"] = float(_phase_banner["age"]) + delta
		if float(_phase_banner["age"]) >= PHASE_BANNER_TIME:
			_phase_banner = {}
	for k: int in _flash.keys():
		_flash[k] -= delta
		if _flash[k] <= 0.0:
			_flash.erase(k)
			_flash_color.erase(k)
	for k: int in _anims.keys():
		_anims[k]["age"] = float(_anims[k]["age"]) + delta
		if float(_anims[k]["age"]) >= float(ANIM_TIME[_anims[k]["kind"]]):
			_anims.erase(k)
	for b: Dictionary in _bursts:
		b["age"] = float(b["age"]) + delta
	_bursts = _bursts.filter(func(b: Dictionary) -> bool: return float(b["age"]) < 0.4)
	for f: Dictionary in _status_fx:
		f["age"] = float(f["age"]) + delta
	_status_fx = _status_fx.filter(func(f: Dictionary) -> bool: return float(f["age"]) < STATUS_FX_TIME)
	for p: Dictionary in _popups:
		p["age"] = float(p["age"]) + delta
	_popups = _popups.filter(func(p: Dictionary) -> bool: return float(p["age"]) < 1.0)
	if _battle.is_over():
		if _result_view == null:
			_show_result()
		_result_age += delta
		if _auto_return and _result_done():
			_auto_return = false
			get_tree().create_timer(2.0).timeout.connect(_finish)
	elif _battle.has_outgoing():
		# Timed strike (D-089): the ring closes on the target; Space grades it.
		_strike_target = _battle.strike_target_index()
		_strike_all = (_battle.outgoing["ability"] as AbilityDef).target == AbilityDef.Target.ALL
		_battle.begin_strike(_now())
		if _auto_react and _now() >= float(_battle.outgoing["impact"]) - 0.01:
			_battle.press_strike(_now())
		var struck := _battle.update(_now())
		if not struck.is_empty():
			_timer = TURN_TIME - AFTER_RING * _speed()
			_show(struck)
	elif _battle.has_incoming():
		if _auto_react:
			_react_automatically()
		var attacker := _battle.enemies.find(_battle.incoming["attacker"])
		var resolved := _battle.update(_now())
		if not resolved.is_empty():
			_animate(attacker, "lunge", _toward(attacker, Battle.HERO))
			if _auto_react:
				_battle.set_block(false, _now())
			_timer = TURN_TIME - AFTER_RING * _speed()
			_show(resolved)
	elif _battle.is_awaiting_hero():
		# Turn-based (D-088): nothing moves until the player picks an action.
		if not _menu_keys.is_empty():
			_menu_key_timer += delta
			if _menu_key_timer >= 0.5:
				_menu_key_timer = 0.0
				var k := _menu_keys[0]
				_menu_keys = _menu_keys.substr(1)
				match k:
					"U": _move_cursor(-1)
					"D": _move_cursor(1)
					"E": _menu_confirm()
					"B": _menu_back()
		elif _auto_react:
			_timer += delta
			if _timer >= TURN_TIME:
				_timer = 0.0
				_show(_battle.hero_auto_turn())
	else:
		_timer += delta * _speed()
		if _timer >= TURN_TIME:
			_timer = 0.0
			_show(_battle.step())
			if _battle.has_incoming():
				_battle.begin_incoming(_now())
	_fix_target()
	queue_redraw()


## Keeps the target on a standing enemy.
func _fix_target() -> void:
	if _target < _battle.enemies.size() and _battle.enemies[_target].is_alive():
		return
	for i in _battle.enemies.size():
		if _battle.enemies[i].is_alive():
			_target = i
			return


func _cycle_target(step: int) -> void:
	var n := _battle.enemies.size()
	for k in range(1, n + 1):
		var i := posmod(_target + step * k, n)
		if _battle.enemies[i].is_alive():
			_target = i
			return


# --- command menu (D-109) ------------------------------------------------------

## The entries of a menu list: {text, usable, kind, ability?, item?}.
func _entries(menu: Menu) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	match menu:
		Menu.ROOT:
			out.append({"text": "Attack", "usable": _battle.can_use(&"attack"), "kind": "attack"})
			# Abilities and Magic stay out of the menu until the hero has some (D-198); Magic has none yet.
			if not _entries(Menu.ABILITIES).is_empty():
				out.append({"text": "Abilities", "usable": true, "kind": "abilities"})
			out.append({"text": "Items", "usable": not _entries(Menu.ITEMS).is_empty(), "kind": "items"})
			# While burning, waiting puts it out (D-201): the menu says so.
			var burning := _battle.hero_unit.has_status(&"burning")
			out.append({"text": "Put Out Flames" if burning else "Wait", "usable": true, "kind": "wait"})
			out.append({"text": "Flee  %d%%" % roundi(_battle.flee_chance() * 100.0) if _battle.can_flee() else "Flee",
				"usable": _battle.can_flee(), "kind": "flee"})
		Menu.ABILITIES:
			for a: AbilityDef in _battle.hero_abilities():
				if a.id != &"attack":
					out.append({"text": "%s  %d Focus" % [a.display_name, a.focus_cost] if a.focus_cost > 0 else a.display_name,
						"usable": _battle.can_use(a.id), "kind": "ability", "ability": a})
		Menu.ITEMS:
			for item: ItemDef in Game.hero.inventory.consumables():
				out.append({"text": "%s  ×%d" % [item.display_name, Game.hero.inventory.count(item.id)],
					"usable": _battle.can_use_item(item.id), "kind": "item", "item": item})
	return out


func _move_cursor(step: int) -> void:
	if _menu == Menu.TARGET:
		_cycle_target(step)
		return
	var n := _entries(_menu).size()
	if n > 0:
		_cursor[_menu] = posmod(int(_cursor[_menu]) + step, n)


func _menu_back() -> void:
	match _menu:
		Menu.TARGET:
			_menu = _target_back
		Menu.ABILITIES, Menu.ITEMS:
			_menu = Menu.ROOT


func _menu_confirm() -> void:
	if _menu == Menu.TARGET:
		_act(_pending_ability)
		return
	var entries := _entries(_menu)
	if entries.is_empty():
		return
	var e: Dictionary = entries[clampi(int(_cursor[_menu]), 0, entries.size() - 1)]
	if not e["usable"]:
		match e["kind"]:
			"flee": _add_log("There's no running from this fight.", Color(1, 1, 1, 0.6))
			"ability": _add_log("Not enough Focus for %s." % (e["ability"] as AbilityDef).display_name, Color(1, 1, 1, 0.6))
		return
	match e["kind"]:
		"attack": _choose_target(_battle.hero_abilities()[0], Menu.ROOT)
		"abilities":
			_menu = Menu.ABILITIES
		"items":
			_menu = Menu.ITEMS
		"ability": _choose_target(e["ability"], Menu.ABILITIES)
		"item": _do(_battle.hero_use_item((e["item"] as ItemDef).id))
		"wait": _do(_battle.hero_wait())
		"flee": _do(_battle.hero_flee())


## Single-target actions pick a target first, unless only one enemy is left.
func _choose_target(ability: AbilityDef, back: Menu) -> void:
	var alive := _battle.enemies.filter(func(u: Combatant) -> bool: return u.is_alive()).size()
	if ability.target != AbilityDef.Target.SINGLE or alive <= 1:
		_act(ability)
		return
	_pending_ability = ability
	_target_back = back
	_menu = Menu.TARGET


func _act(ability: AbilityDef) -> void:
	_do(_battle.hero_act(ability.id, _target))


## Shows an action's events and returns the menu to its top for the next turn.
func _do(events: Array[Dictionary]) -> void:
	_menu = Menu.ROOT
	_timer = TURN_TIME * 0.4
	_show(events)


## The Dodge key: the hero hops back as soon as Stamina is spent, timed or not, so an early
## press visibly leaves the hero exposed when the hit lands.
func _dodge() -> void:
	var before := _battle.stamina
	_show(_battle.press_dodge(_now()))
	if _battle.stamina < before:
		_animate(Battle.HERO, "dodge", Vector2.LEFT)


func _animate(index: int, kind: String, dir: Vector2) -> void:
	_anims[index] = {"kind": kind, "age": 0.0, "dir": dir}


## Unit direction from one unit toward another.
func _toward(from: int, to: int) -> Vector2:
	return (_unit_pos(to) - _unit_pos(from)).normalized()


## How far a unit's body is moved by its current animation.
func _anim_offset(index: int) -> Vector2:
	if not _anims.has(index):
		return Vector2.ZERO
	var a := _anims[index]
	var t := clampf(float(a["age"]) / float(ANIM_TIME[a["kind"]]), 0.0, 1.0)
	var dir: Vector2 = a["dir"]
	match String(a["kind"]):
		"dodge":  # a quick hop back and up, then return
			return Vector2(-70.0, -35.0) * sin(PI * minf(t * 1.6, 1.0)) if t < 0.625 else Vector2.ZERO
		"lunge":  # a sharp jab toward the target
			return dir * 45.0 * sin(PI * t)
		"recoil":  # knocked back, with a shake
			return dir * 14.0 * (1.0 - t) + Vector2(sin(t * 60.0) * 4.0 * (1.0 - t), 0.0)
		"block":  # braced, pushed back a little
			return dir * 8.0 * sin(PI * t)
	return Vector2.ZERO


## --autoreact: a perfect player for recordings. Dodges while it has Stamina, else blocks.
func _react_automatically() -> void:
	var impact := float(_battle.incoming.get("impact", -1.0))
	if impact < 0.0 or _now() < impact - 0.02:
		return
	if _battle.can_dodge() and String(_battle.incoming["dodge"]) == "":
		_dodge()
	elif not _battle.can_dodge():
		_battle.set_block(true, _now())


## Block is held, so it needs key releases too (and the focus loss of a held key).
func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.keycode == KEY_SHIFT and not key.echo and not _battle.is_over():
		_battle.set_block(key.pressed, _now())


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if _battle.is_over():
		if _result_view == null:
			return
		if key.keycode in [KEY_SPACE, KEY_ENTER] and not _result_done():
			_result_view.skip()
			_result_age = maxf(_result_age, _retrieval_duration())
		elif key.keycode in [KEY_SPACE, KEY_ENTER, KEY_ESCAPE]:
			_finish()
		return
	if key.keycode == KEY_SPACE:
		if _battle.has_outgoing():
			_battle.press_strike(_now())
		elif _battle.is_awaiting_hero() and not Game.auto_battle:
			_menu_confirm()  # nothing is in motion on the hero's turn, so Space confirms
		else:
			_dodge()
	elif key.keycode == KEY_E and Game.auto_battle:
		Game.auto_fast = not Game.auto_fast
	elif key.keycode == KEY_Q:
		Game.auto_battle = not Game.auto_battle
		_battle.manual_reactions = not Game.auto_battle
		_battle.manual_turns = not Game.auto_battle
		_add_log("Auto-battle on: the hero acts alone and attacks land without reactions." if Game.auto_battle
			else "Auto-battle off: choose your actions and react to attacks.", Color(1, 1, 1, 0.6))
		if Game.auto_battle and _battle.is_awaiting_hero():
			_show(_battle.hero_auto_turn())
	elif key.keycode == KEY_TAB:
		_show(_battle.run_to_end())
	elif not _battle.is_awaiting_hero() or Game.auto_battle:
		return
	# The command menu (D-109), only on the hero's turn.
	elif key.keycode in [KEY_UP, KEY_W, KEY_LEFT, KEY_A]:
		_move_cursor(-1)
	elif key.keycode in [KEY_DOWN, KEY_S, KEY_RIGHT, KEY_D]:
		_move_cursor(1)
	elif key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER:
		_menu_confirm()
	elif key.keycode == KEY_ESCAPE or key.keycode == KEY_BACKSPACE:
		_menu_back()


func _finish() -> void:
	Game.fight_result = {"won": _battle.won(), "fled": _battle.fled(), "gold": int(_battle.rewards.get("gold", 0)),
		"enemy_hp_left": _battle.enemy_hp_left()}
	_log_fight()
	get_tree().change_scene_to_file(Game.return_scene)


## The fight for the play log (D-197): who, how it went, and what the hero learned.
func _log_fight() -> void:
	var gains: Array[Dictionary] = []
	for g: XpGain in XpGain.since(Game.hero, _before):
		gains.append({"skill": g.label, "from": g.from_level, "to": g.to_level})
	var enemies: PackedStringArray = []
	for e: Combatant in _battle.enemies:
		if e.enemy_def:
			enemies.append(String(e.enemy_def.id))
	var mechanics: PackedStringArray = []
	for m: StringName in Game.hero.mechanics():
		mechanics.append(String(m))
	Game.log_event("fight", {
		"kind": Game.pending_fight.get("kind", "direct"), "trial": Game.pending_fight.get("trial", ""),
		"stage": Game.world.stage_id, "enemies": enemies,
		"result": "won" if _battle.won() else ("fled" if _battle.fled() else "lost"),
		"turns": _battle.turn_count, "seconds": snappedf(_now(), 0.1), "auto": Game.auto_battle,
		"hp_start": snappedf(_hp_start, 0.1), "hp_end": snappedf(_battle.hero_unit.hp, 0.1),
		"hp_max": snappedf(_battle.hero_unit.max_hp(), 0.1), "enemy_hp_left": snappedf(_battle.enemy_hp_left(), 0.01),
		"gold": int(_battle.rewards.get("gold", 0)), "mechanics": mechanics, "events": _event_counts, "gains": gains,
	})


## What the fight looks like right now, for a bug snapshot (D-197).
func debug_state() -> Dictionary:
	var enemies: Array[Dictionary] = []
	for e: Combatant in _battle.enemies:
		enemies.append({"name": e.display_name, "id": String(e.enemy_def.id) if e.enemy_def else "",
			"hp": snappedf(e.hp, 0.1), "hp_max": snappedf(e.max_hp(), 0.1)})
	return {"turn": _battle.turn_count, "hero_hp": snappedf(_battle.hero_unit.hp, 0.1), "enemies": enemies,
		"stamina": _battle.stamina, "guard": _battle.guard, "focus": _battle.focus, "over": _battle.is_over(),
		"events": _event_counts}



## The combat result screen: victory or defeat, rewards, then every XP bar that moved.
func _show_result() -> void:
	var gains := XpGain.since(Game.hero, _before)
	_result_view = XpGainView.new()
	var extra := _progress_height()
	# The bars fit the screen: compact rows, then columns, when there are many (D-111).
	var bars := XpGainView.height_for(gains.size(), size.y - 20.0 - (150.0 + extra + 50.0))
	if _is_defeat():
		bars = 0.0  # nothing to show: a lost fight teaches nothing (D-107)
		_result_view.visible = false
	var height := 150.0 + extra + bars + 50.0
	_result_rect = Rect2((size.x - 760.0) / 2.0, maxf((size.y - height) / 2.0, 10.0), 760.0, height)
	_result_view.position = _result_rect.position + Vector2(50, 140 + extra)
	_result_view.size = Vector2(_result_rect.size.x - 100, bars)
	add_child(_result_view)
	_result_view.play(gains)


## A defeat (D-147): no stats, just the System pulling the hero out. Placeholder wording
## (TODO(story)); "%s" = the hero's name. The fall itself is recorded in the hub (D-143).
const RETRIEVAL_LINES: Array[String] = [
	"Vital signs failing.",
	"Hostile integrity: %s.",  # how close the fight was (D-153): the enemies' HP left
	"Candidate preserved.",
	"Returning %s to the Threshold.",
]
## Seconds between retrieval lines; characters typed per second.
const RETRIEVAL_GAP := 0.7
const RETRIEVAL_CPS := 45.0


func _is_defeat() -> bool:
	return not _battle.won() and not _battle.fled()


## Height of the defeat screen's retrieval block (0 after a win or an escape).
func _progress_height() -> float:
	return RETRIEVAL_LINES.size() * 36.0 - 40.0 if _is_defeat() else 0.0


## Seconds until every retrieval line is fully typed.
func _retrieval_duration() -> float:
	var last := RETRIEVAL_LINES.size() - 1
	return last * RETRIEVAL_GAP + _retrieval_line(last).length() / RETRIEVAL_CPS


func _retrieval_line(i: int) -> String:
	var line := RETRIEVAL_LINES[i]
	if line.begins_with("Hostile integrity"):
		var left := _battle.enemy_hp_left()
		return line % ("<1%" if left > 0.0 and left < 0.01 else "%d%%" % ceili(left * 100.0))
	return line % Game.hero.display_name if line.contains("%s") else line


## The System's retrieval, typed in line by line in its own voice (D-147).
func _draw_retrieval(font: Font, at: Vector2) -> void:
	var width := _result_rect.size.x - 100.0
	for i in RETRIEVAL_LINES.size():
		var t := _result_age - i * RETRIEVAL_GAP
		if t <= 0.0:
			break
		var line := _retrieval_line(i)
		var shown := line.left(int(t * RETRIEVAL_CPS))
		var y := at.y + 24.0 + i * 36.0
		draw_string(font, Vector2(at.x, y), "◆", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, SystemStyle.EDGE)
		draw_string(font, Vector2(at.x + 22, y), shown, HORIZONTAL_ALIGNMENT_LEFT, width - 22, 20, SystemStyle.TEXT)
		if shown.length() < line.length() and fmod(_result_age, 0.5) < 0.3:
			var cx := at.x + 22 + font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 2
			draw_rect(Rect2(cx, y - 15, 9, 18), Color(SystemStyle.EDGE, 0.8))


## The result screen is finished: bars filled and, after a defeat, the System done speaking.
func _result_done() -> bool:
	return _result_view.is_done() and (not _is_defeat() or _result_age >= _retrieval_duration())


func _show(events: Array[Dictionary]) -> void:
	for e: Dictionary in events:
		var type: String = e["type"]
		_event_counts[type] = _event_counts.get(type, 0) + 1
		if type in RESULT_ONLY_EVENTS:
			pass
		elif not String(e["text"]).is_empty():
			_add_log(e["text"], LOG_COLORS.get(type, Color.WHITE))
		var target: int = e["target"]
		match type:
			"hit":
				_flash[target] = 0.25
				_animate(target, "recoil", Vector2.LEFT if target == Battle.HERO else Vector2.RIGHT)
				if target != Battle.HERO and not _anims.has(Battle.HERO):
					_animate(Battle.HERO, "lunge", _toward(Battle.HERO, target))
				var damage_type: StringName = e.get("damage_type", &"")
				_popups.append({"target": target, "text": str(int(e["damage"])), "age": 0.0,
					"color": DAMAGE_COLORS.get(damage_type, Color.WHITE)})
				_weakness_feedback(e)
			"absorb", "item":
				_popups.append({"target": target, "text": "+%d" % int(e["heal"]), "age": 0.0, "color": Color(0.5, 1.0, 0.5)})
				if type == "absorb":
					_weakness_feedback(e)
			"dodge":
				_popups.append({"target": target, "text": "Dodge", "age": 0.0, "color": Color(0.7, 0.9, 1.0)})
			"parry":
				_bursts.append({"pos": _unit_pos(Battle.HERO), "age": 0.0})
				_popups.append({"target": target, "text": "PERFECT", "age": 0.0, "color": Color(1.0, 0.85, 0.3), "size": 32})
				if e.has("damage"):  # what still got through (D-139)
					_animate(target, "block", Vector2.LEFT)
					_popups.append({"target": target, "text": "%d" % int(e["damage"]), "age": 0.0,
						"color": Color(0.7, 0.9, 1.0), "offset": -34.0})
			"block":
				_flash[target] = 0.15
				_animate(target, "block", Vector2.LEFT)
				_popups.append({"target": target, "text": "%d" % int(e["damage"]), "age": 0.0, "color": Color(0.7, 0.9, 1.0)})
			"strike_perfect":
				if _strike_target >= 0:
					_popups.append({"target": _strike_target, "text": "PERFECT", "age": 0.0, "color": Color(1.0, 0.86, 0.35),
						"size": 30, "dx": 130.0, "offset": 40.0})
					for t: int in _strike_targets():
						_bursts.append({"pos": _unit_pos(t), "age": 0.0})
			"strike_great":
				if _strike_target >= 0:
					_popups.append({"target": _strike_target, "text": "GREAT", "age": 0.0, "color": Color(0.9, 0.95, 1.0),
						"size": 24, "dx": 130.0, "offset": 40.0})
			"dodge_failed":
				_popups.append({"target": target, "text": "Mistimed", "age": 0.0, "color": Color(1.0, 0.6, 0.4), "size": 22})
			"status_tick":  # D-201 (a new status shows as its tag, no popup)
				_flash[target] = 0.2
				_flash_color[target] = (STATUS_TAGS.get(e["status"], ["", Color(1, 0.3, 0.3)])[1] as Color).lerp(Color.WHITE, 0.15)
				_status_fx.append({"target": target, "status": e["status"], "age": 0.0})
				var tick_tag: Array = STATUS_TAGS.get(e["status"], ["", Color.WHITE])
				_popups.append({"target": target, "text": str(int(e["damage"])), "age": 0.0, "color": tick_tag[1]})
			"status_heal":
				_popups.append({"target": target, "text": "+%d" % int(e["heal"]), "age": 0.0, "color": Color(0.5, 1.0, 0.5)})
			"cured":
				_popups.append({"target": target, "text": "Put Out", "age": 0.0, "color": Color(0.7, 0.9, 1.0), "size": 20})
			"phase":  # D-219: a banner across the field, a burst on the enemy
				_phase_banner = {"title": "PHASE %d" % (int(e.get("phase", 0)) + 2), "text": e["text"], "age": 0.0}
				_flash[target] = 0.4
				_flash_color[target] = Color(1.0, 0.86, 0.35)
				_bursts.append({"pos": _unit_pos(target), "age": 0.0})


## Weakness tiers (D-112): a popup for a non-neutral tier, and the hit reveals the tier.
func _weakness_feedback(e: Dictionary) -> void:
	if not e.get("reveals", false):
		return
	var target: int = e["target"]
	EnemyKnowledge.record(Game.world, _battle.enemies[target].enemy_def.id, e["damage_type"])
	if WEAKNESS_POPUPS.has(e.get("tier", &"")):
		var p: Array = WEAKNESS_POPUPS[e["tier"]]
		_popups.append({"target": target, "text": p[0], "age": 0.0, "color": p[1], "size": 20, "offset": -30.0})


func _add_log(text: String, color: Color) -> void:
	Game.note(text)
	_log.append({"text": text, "color": color})
	while _log.size() > MAX_LOG:
		_log.remove_at(0)


# --- drawing ------------------------------------------------------------------

## Where a unit is drawn now: enemies glide to their slot when the line-up changes (D-213).
func _unit_pos(index: int) -> Vector2:
	if index == Battle.HERO:
		return Vector2(size.x * 0.25, size.y * 0.45)
	return _shown_pos.get(index, _slot_pos(index))


## The enemies still drawn (D-213): alive, or fading out after their defeat.
func _lined_up() -> Array[int]:
	var out: Array[int] = []
	for i in _battle.enemies.size():
		if _battle.enemies[i].is_alive() or _fading.has(i):
			out.append(i)
	return out


## An enemy's place in the line-up of those still drawn; a gone one keeps its last place.
func _slot_pos(index: int) -> Vector2:
	var line := _lined_up()
	var slot := line.find(index)
	if slot < 0:
		return _shown_pos.get(index, Vector2(size.x * 0.7, size.y * 0.41))
	var n := line.size()
	if n <= 4:
		var spacing := minf(124.0, 300.0 / maxf(n - 1, 1))
		return Vector2(size.x * 0.7, size.y * 0.41 + (slot - (n - 1) / 2.0) * spacing)
	# Five or more (swarms, summons): staggered left and right, so names stay clear (D-206).
	var side := -55.0 if slot % 2 == 0 else 55.0
	return Vector2(size.x * 0.7 + side, size.y * 0.4 + (slot - (n - 1) / 2.0) * 300.0 / (n - 1))


## Fades out the defeated and moves the rest toward their slots (D-213).
func _update_line_up(delta: float) -> void:
	for i in _battle.enemies.size():
		if not _battle.enemies[i].is_alive() and not _fading.has(i) and not _gone.has(i):
			_fading[i] = 0.0
	for i: int in _fading.keys():
		_fading[i] = float(_fading[i]) + delta
		if float(_fading[i]) >= DEFEAT_FADE:
			_fading.erase(i)
			_gone[i] = true
	var step := 1.0 - exp(-delta * 10.0)
	for i: int in _lined_up():
		var target := _slot_pos(i)
		_shown_pos[i] = target if not _shown_pos.has(i) else (_shown_pos[i] as Vector2).lerp(target, step)


func _draw() -> void:
	var font := get_theme_default_font()
	_draw_backdrop()
	_draw_timeline(font)
	_draw_unit(font, Battle.HERO, _battle.hero_unit, HERO_COLOR, 34.0)
	for i: int in _lined_up():  # the defeated fade out, then are gone (D-213)
		var e := _battle.enemies[i]
		_draw_unit(font, i, e, ENEMY_COLORS.get(e.enemy_def.id, Color(0.8, 0.3, 0.3)), 28.0)
	for f: Dictionary in _status_fx:
		_draw_status_fx(f)
	for p: Dictionary in _popups:
		var age: float = p["age"]
		var pos := _unit_pos(p["target"]) + Vector2(-90 + float(p.get("dx", 0.0)), -50 + float(p.get("offset", 0.0)) - age * 40.0)
		var c: Color = p["color"]
		c.a = 1.0 - age
		draw_string(font, pos, p["text"], HORIZONTAL_ALIGNMENT_CENTER, 180, int(p.get("size", 26)), c)
	_draw_ring()
	_draw_strike_ring()
	_draw_key_prompts(font)
	_draw_trial_hint(font)
	for b: Dictionary in _bursts:
		var bt := float(b["age"]) / 0.4
		draw_arc(b["pos"], lerpf(36.0, 90.0, bt), 0, TAU, 48, Color(1.0, 0.9, 0.4, 1.0 - bt), 6.0 * (1.0 - bt) + 1.0)
	_draw_hud(font)
	_draw_phase_banner(font)


## A phased enemy's body (D-219): cracks from its second phase, glowing in its third.
func _draw_cracks(c: Vector2, r: float, phase: int) -> void:
	var col := Color(0.15, 0.12, 0.1) if phase == 0 else Color(1.0, 0.7 + 0.2 * sin(_elapsed * 6.0), 0.35)
	var w := 2.0 if phase == 0 else 2.5
	for crack: PackedVector2Array in [
			PackedVector2Array([Vector2(-0.2, -0.95), Vector2(-0.05, -0.4), Vector2(-0.3, 0.05), Vector2(-0.1, 0.5)]),
			PackedVector2Array([Vector2(0.75, -0.55), Vector2(0.3, -0.2), Vector2(0.45, 0.3), Vector2(0.2, 0.9)]),
			PackedVector2Array([Vector2(-0.05, -0.4), Vector2(0.3, -0.2)])]:
		var pts := PackedVector2Array()
		for p: Vector2 in crack:
			pts.append(c + p * r)
		draw_polyline(pts, col, w)


## A phase change (D-219): a band across the field with the phase and its announcement,
## fading in and out over PHASE_BANNER_TIME.
func _draw_phase_banner(font: Font) -> void:
	if _phase_banner.is_empty():
		return
	var t := float(_phase_banner["age"]) / PHASE_BANNER_TIME
	var a := clampf(minf(t * 6.0, (1.0 - t) * 4.0), 0.0, 1.0)
	var band := Rect2(0, size.y * 0.16, size.x, 92)
	draw_rect(band, Color(0.04, 0.04, 0.08, 0.8 * a))
	draw_line(band.position, band.position + Vector2(size.x, 0), Color(1.0, 0.86, 0.35, 0.8 * a), 2.0)
	draw_line(band.end - Vector2(size.x, 0), band.end, Color(1.0, 0.86, 0.35, 0.8 * a), 2.0)
	draw_string(font, band.position + Vector2(0, 44), String(_phase_banner["title"]), HORIZONTAL_ALIGNMENT_CENTER,
		size.x, 40, Color(1.0, 0.86, 0.35, a))
	draw_string(font, band.position + Vector2(0, 76), String(_phase_banner["text"]), HORIZONTAL_ALIGNMENT_CENTER,
		size.x, 20, Color(1, 1, 1, a))


## A status's damage on a unit (D-201), over STATUS_FX_TIME: poison bubbles up and pops,
## flames lick up the body, blood drops spray out and fall.
func _draw_status_fx(f: Dictionary) -> void:
	var target: int = f["target"]
	var at := _unit_pos(target) + _anim_offset(target)
	var t := float(f["age"]) / STATUS_FX_TIME
	var fade := clampf((1.0 - t) * 1.6, 0.0, 1.0)
	match StringName(f["status"]):
		&"poisoned":
			for k in 9:
				var start := k * 0.07
				if t < start:
					continue  # bubbles start one after another
				var phase := (t - start) / (1.0 - start)
				var x := ((k * 5) % 9 - 4) * 8.0 + sin(phase * 8.0 + k) * 5.0  # scattered, not in order
				var p := at + Vector2(x, 24.0 - phase * 95.0)
				var r := 4.0 + phase * 7.0 + (k % 3) * 1.5
				var c := Color(0.55, 0.95, 0.3, 0.95 * fade)
				draw_circle(p, r, Color(0.45, 0.85, 0.2, 0.45 * fade))
				draw_arc(p, r, 0, TAU, 20, c, 2.0)
				draw_circle(p + Vector2(-r * 0.35, -r * 0.35), r * 0.28, Color(1, 1, 1, 0.75 * fade))
		&"burning":
			var grow := clampf(t * 5.0, 0.0, 1.0)
			for k in 7:
				var x := (k - 3) * 10.0
				var flick := 0.75 + 0.25 * sin(_elapsed * 28.0 + k * 2.1)
				var h := (48.0 + 22.0 * sin(k * 1.7 + 0.5)) * flick * grow * fade
				if h <= 1.0:
					continue
				var base := at + Vector2(x, 34.0)
				var sway := sin(_elapsed * 9.0 + k) * 5.0
				draw_colored_polygon(PackedVector2Array([base + Vector2(-9, 0), base + Vector2(sway, -h),
					base + Vector2(9, 0)]), Color(1.0, 0.35, 0.05, 0.85 * fade))
				draw_colored_polygon(PackedVector2Array([base + Vector2(-5, 0), base + Vector2(sway * 0.6, -h * 0.6),
					base + Vector2(5, 0)]), Color(1.0, 0.85, 0.3, 0.95 * fade))
			for k in 8:  # embers
				var e := at + Vector2(sin(k * 2.3) * 28.0 + sin(_elapsed * 5.0 + k) * 4.0, 10.0 - t * 110.0 - k * 7.0)
				draw_circle(e, 2.5, Color(1.0, 0.75, 0.3, fade))
		&"bleeding":
			var s := t * 0.75
			for k in 12:
				var ang := -PI / 2.0 + (k - 5.5) * 0.26
				var v := Vector2(cos(ang), sin(ang)) * (110.0 + (k % 3) * 35.0)
				var p := at + v * s + Vector2(0, 320.0 * s * s)
				var r := 5.0 - t * 2.5
				draw_circle(p, r, Color(0.8, 0.05, 0.1, fade))
				draw_circle(p - v.normalized() * r * 0.9, r * 0.6, Color(0.8, 0.05, 0.1, 0.7 * fade))  # a tail
			if t < 0.3:  # the wound opening: a red slash across the body
				var a := 1.0 - t / 0.3
				draw_line(at + Vector2(-20, -14), at + Vector2(20, 14), Color(0.9, 0.1, 0.15, a), 4.0)
		_:
			pass


## A technique trial's goal and how to reach it (D-191), under the turn order.
func _draw_trial_hint(font: Font) -> void:
	if _trial == null or _battle.is_over():
		return
	var text := _trial.hint
	if _trial.goal_count > 0:
		text = text % [mini(_battle.goal_progress, _trial.goal_count), _trial.goal_count]
	var width := 600.0  # left of the enemy column
	var lines: PackedStringArray = []
	var line := ""
	for word: String in text.split(" "):
		var next := word if line.is_empty() else line + " " + word
		if not line.is_empty() and font.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x > width - 36:
			lines.append(line)
			line = word
		else:
			line = next
	lines.append(line)
	var box := Rect2(40, 104, width, 34 + lines.size() * 21)
	SystemStyle.draw_window(self, font, box, _trial.display_name)
	for i in lines.size():
		draw_string(font, box.position + Vector2(18, 44 + i * 21), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16,
			SystemStyle.TEXT)


## The ground the fight started on (D-131): the terrain's own colour, dimmed so the System's
## overlay reads over it, darker toward the horizon, with a speckled near ground and a horizon
## silhouette for forest, hills and caves.
func _draw_backdrop() -> void:
	var base := TerrainPalette.color(_terrain)
	var horizon := size.y * 0.42
	var enclosed := _terrain in TerrainPalette.ENCLOSED
	# Far: from deep shadow at the top to haze at the horizon.
	for k in 30:
		var band := Rect2(0, horizon * k / 30.0, size.x, horizon / 30.0 + 1.0)
		var f := k / 29.0
		draw_rect(band, base.darkened(lerpf(0.85 if enclosed else 0.75, 0.5, f)))
	# Near: the ground, lightening toward the viewer.
	for k in 20:
		var band := Rect2(0, horizon + (size.y - horizon) * k / 20.0, size.x, (size.y - horizon) / 20.0 + 1.0)
		draw_rect(band, base.darkened(lerpf(0.5, 0.3, k / 19.0)))
	# Texture: tufts, pebbles, shadows (fixed per tile of screen, so it doesn't crawl).
	for i in 160:
		var h := hash(i * 7349 + _terrain.unicode_at(0))
		var fx := float(h % 1000) / 1000.0
		var fy := pow(float((h / 1000) % 1000) / 1000.0, 0.7)
		var p := Vector2(fx * size.x, horizon + 6.0 + fy * (size.y - horizon - 6.0))
		var shade := base.lightened(0.15) if h % 2 else base.darkened(0.25)
		var w := lerpf(3.0, 9.0, fy)
		draw_rect(Rect2(p, Vector2(w, maxf(w * 0.4, 1.5))), shade.darkened(lerpf(0.5, 0.3, fy)))
	_draw_horizon(base, horizon, enclosed)


## --terrain= takes a terrain character or its name ("forest"): quotes don't survive PowerShell.
static func _terrain_arg(value: String) -> String:
	for c: String in Terrain.TYPES:
		if value == c or value == String(Terrain.TYPES[c]["name"]):
			return c
	return DEFAULT_TERRAIN


## A dark silhouette along the horizon: trees, peaks, or rock hanging from a cave roof.
func _draw_horizon(base: Color, horizon: float, enclosed: bool) -> void:
	var dark := base.darkened(0.7)
	if enclosed:
		dark = base.darkened(0.45)
		for i in 26:
			var h := hash(i * 31337)
			var x := (i + float(h % 100) / 100.0) * size.x / 25.0
			var len := 30.0 + float(h % 90)
			draw_colored_polygon(PackedVector2Array([Vector2(x - 18, 0), Vector2(x + 18, 0), Vector2(x, len)]), dark)
		return
	match _terrain:
		"\"":  # forest: a ragged tree line
			for i in 40:
				var h := hash(i * 7919)
				var x := (i + float(h % 100) / 100.0) * size.x / 38.0
				var tall := 40.0 + float(h % 50)
				draw_colored_polygon(PackedVector2Array([Vector2(x - 22, horizon), Vector2(x + 22, horizon),
					Vector2(x, horizon - tall)]), dark)
		"^":  # hills and peaks
			var pts := PackedVector2Array([Vector2(0, horizon)])
			for i in 13:
				var h := hash(i * 104729)
				pts.append(Vector2(i * size.x / 12.0, horizon - 40.0 - float(h % 110)))
			pts.append(Vector2(size.x, horizon))
			draw_colored_polygon(pts, dark)
	draw_line(Vector2(0, horizon), Vector2(size.x, horizon), base.darkened(0.6), 2.0)


## The timed strike (D-089): a gold ring closing on the target. Space as it meets the outline.
func _draw_strike_ring() -> void:
	if not _battle.has_outgoing() or _strike_target < 0:
		return
	var p := _battle.strike_progress(_now())
	var gold := Color(1.0, 0.86, 0.35)
	# One ring per enemy the strike will hit: Cleave's close on all of them together.
	for t: int in _strike_targets():
		var at := _unit_pos(t)
		draw_line(_unit_pos(Battle.HERO), at, Color(gold, 0.15 + 0.25 * p), 2.0)
		draw_arc(at, 28.0, 0, TAU, 48, Color(1, 1, 1, 0.5), 2.0)
		draw_arc(at, lerpf(28.0 + RING_START, 28.0, p), 0, TAU, 64, Color(gold, 0.4 + 0.6 * p), 5.0)
	var pos := _unit_pos(_strike_target)
	# A Flurry's rings still to come (D-200): a gold pip each, under the target.
	var left := _battle.strike_hits_left()
	for i in left:
		draw_circle(pos + Vector2((i - (left - 1) / 2.0) * 14.0, 44.0), 4.0, Color(gold, 0.85))


## The enemies the current strike will hit: every living one for Cleave, else its target.
func _strike_targets() -> Array[int]:
	var out: Array[int] = []
	if _strike_all:
		for i in _battle.enemies.size():
			if _battle.enemies[i].is_alive():
				out.append(i)
	elif _strike_target >= 0:
		out.append(_strike_target)
	return out


## Key prompts left of the hero while an attack is in motion (D-110): Dodge and Block when an
## enemy attacks (dimmed without Stamina or Guard), Strike on the hero's own timed strike.
func _draw_key_prompts(font: Font) -> void:
	if _auto_react or Game.auto_battle:
		return
	var at := _unit_pos(Battle.HERO) + Vector2(-300, -26)
	if _battle.has_incoming():  # only the reactions the hero has (D-183)
		if _battle.dodge_open():
			if _battle.incoming_is_magic():  # D-215: say so, so the player blocks instead
				_draw_key(font, at, "Space", "Can't Dodge Magic", false, false, true)
			else:
				_draw_key(font, at, "Space", "Dodge", _battle.can_dodge())
		if _battle.block_open():
			# Sundered (D-202): the prompt says what a block costs now.
			var cost := _battle.block_cost()
			var label := "Hold to Block" if is_equal_approx(cost, 1.0) else "Hold to Block: %s Guard" % StatFormat.num(cost)
			_draw_key(font, at + Vector2(0, 36), "Shift", label, _battle.can_block(), _showing_block())
	elif _battle.has_outgoing():
		_draw_key(font, at + Vector2(0, 18), "Space", "Strike", true)


## One prompt: a key cap and what it does. `lit` highlights it while held.
## `as_is` shows `action` unchanged when unusable (no "(empty)").
func _draw_key(font: Font, at: Vector2, key: String, action: String, usable: bool, lit := false,
		as_is := false) -> void:
	var alpha := 1.0 if usable else 0.35
	var cap := Rect2(at, Vector2(64, 28))
	draw_rect(cap, Color(SystemStyle.EDGE, 0.35) if lit else Color(SystemStyle.BG, 0.9 * alpha))
	draw_rect(cap, Color(SystemStyle.EDGE, 0.85 * alpha), false, 1.5)
	draw_string(font, at + Vector2(0, 20), key, HORIZONTAL_ALIGNMENT_CENTER, 64, 15, Color(1, 1, 1, alpha))
	draw_string(font, at + Vector2(74, 20), action if usable or as_is else "%s (empty)" % action,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, alpha))


## The telegraph: a ring closing on the hero, in the attacker's color. The hit lands when it
## meets the hero's outline. A line ties it to the attacker.
func _draw_ring() -> void:
	if not _battle.has_incoming():
		return
	var attacker: Combatant = _battle.incoming["attacker"]
	var color: Color = ENEMY_COLORS.get(attacker.enemy_def.id, Color(0.8, 0.3, 0.3))
	color = color.lightened(0.35)
	var attack: AttackDef = _battle.incoming["attack"]
	var start := RING_START
	var width := 5.0
	var magic := attack.type == AttackDef.Type.MAGIC
	if magic:  # D-215: violet, whatever the attacker's color
		color = MAGIC_COLOR
	if attack.heavy:
		color = MAGIC_COLOR.lerp(Color(1.0, 0.35, 0.3), 0.35) if magic else Color(1.0, 0.35, 0.3)
		start *= 1.4
		width = 9.0
	var p := _battle.incoming_progress(_now())
	var hero_pos := _unit_pos(Battle.HERO)
	var from := _unit_pos(_battle.enemies.find(attacker))
	draw_line(from, hero_pos, Color(color, 0.15 + 0.25 * p), 2.0)
	draw_circle(from, 36.0, Color(color, 0.8), false, 3.0)
	draw_arc(hero_pos, 34.0, 0, TAU, 48, Color(1, 1, 1, 0.5), 2.0)
	var r := lerpf(34.0 + start, 34.0, p)
	draw_arc(hero_pos, r, 0, TAU, 64, Color(color, 0.4 + 0.6 * p), width)
	if magic:  # glyphs riding the ring as it closes (D-215)
		for k in 6:
			var a := TAU * k / 6.0 + _elapsed * 1.6
			var g := hero_pos + Vector2(cos(a), sin(a)) * r
			var d := 5.0 + width * 0.4
			draw_colored_polygon(PackedVector2Array([g + Vector2(0, -d), g + Vector2(d * 0.6, 0), g + Vector2(0, d),
				g + Vector2(-d * 0.6, 0)]), Color(1.0, 0.9, 1.0, 0.5 + 0.5 * p))
	if _showing_block():
		hero_pos += _anim_offset(Battle.HERO)
		draw_arc(hero_pos, 42.0, -PI * 0.75, -PI * 0.25, 16, Color(0.7, 0.9, 1.0), 6.0)


## Shift held with Guard for a block: holding it with too little Guard shows nothing.
func _showing_block() -> bool:
	return _battle.is_blocking() and _battle.can_block()


func _draw_unit(font: Font, index: int, u: Combatant, color: Color, radius: float) -> void:
	var pos := _unit_pos(index)
	var body := pos + _anim_offset(index)
	if not u.is_alive() and not u.is_hero:  # fading out (D-213): greys, shrinks, sinks
		var t := clampf(float(_fading.get(index, DEFEAT_FADE)) / DEFEAT_FADE, 0.0, 1.0)
		draw_circle(body + Vector2(0, 10.0 * t), radius * (1.0 - 0.4 * t), Color(0.3, 0.3, 0.3, 1.0 - t))
		return
	if not u.is_alive():
		color = Color(0.3, 0.3, 0.3)
	if _flash.has(index):
		color = _flash_color.get(index, Color(1, 0.3, 0.3))
	if _anims.has(index) and _anims[index]["kind"] == "dodge":
		# Afterimages along the hop.
		var t := float(_anims[index]["age"]) / float(ANIM_TIME["dodge"])
		draw_circle(pos, radius, Color(color, 0.35 * (1.0 - t)))
		draw_circle(pos.lerp(body, 0.5), radius, Color(color, 0.25 * (1.0 - t)))
	draw_circle(body, radius, color)
	if not u.is_hero and u.phase >= 0:
		_draw_cracks(body, radius, u.phase)
	draw_circle(body, radius, Color.BLACK, false, 2.0)
	# The System's scan of it (D-130): lock brackets on enemies, a gauge and a name readout.
	if not u.is_hero and u.is_alive():
		SystemStyle.draw_lock(self, body, radius + 6.0, Color(SystemStyle.EDGE, 0.45))
	var bar := Rect2(pos + Vector2(-60, radius + 10), Vector2(120, 8))
	SystemStyle.draw_gauge(self, bar, u.hp / u.max_hp(), HERO_HP if u.is_hero else ENEMY_HP)
	draw_string(font, pos + Vector2(-90, radius + 38), u.display_name, HORIZONTAL_ALIGNMENT_CENTER, 180, 16,
		SystemStyle.TEXT if u.is_alive() else SystemStyle.DIM_TEXT)
	draw_string(font, pos + Vector2(-90, radius + 54), "%d / %d" % [ceili(u.hp), ceili(u.max_hp())],
		HORIZONTAL_ALIGNMENT_CENTER, 180, 12, SystemStyle.DIM_TEXT)
	if u.winding_attack and u.is_alive():
		draw_string(font, body + Vector2(-20, -radius - 8), "!", HORIZONTAL_ALIGNMENT_CENTER, 40, 34, Color(1.0, 0.35, 0.3))
	if u.is_hero and u.is_alive():
		_draw_hero_statuses(font, body + Vector2(0, -radius - 12))
	if not u.is_hero and u.is_alive():
		var tags: PackedStringArray = []
		var tag_color := Color.WHITE
		for id: StringName in u.statuses:
			if STATUS_TAGS.has(id):
				tags.append(_tag_label(u, id))
				tag_color = STATUS_TAGS[id][1]
		if not tags.is_empty():
			draw_string(font, pos + Vector2(-110, radius + 72), ", ".join(tags), HORIZONTAL_ALIGNMENT_CENTER, 220, 14,
				tag_color if tags.size() == 1 else Color(1, 0.85, 0.6))
		# Known weaknesses and resistances (D-112), right of the enemy.
		var known := EnemyKnowledge.tag_text(Game.world, u.enemy_def)
		if not known.is_empty():
			draw_string(font, pos + Vector2(radius + 16, 5), known, HORIZONTAL_ALIGNMENT_LEFT, -1, 14,
				Color(1.0, 0.9, 0.65, 0.9))


## A status tag's text: its name, with the stack count once there are several (D-201).
func _tag_label(u: Combatant, id: StringName) -> String:
	var n := u.stacks(id)
	return STATUS_TAGS[id][0] + (" ×%d" % n if n > 1 else "")


## The hero's lingering statuses (D-201), each in its own colour, centred above the hero
## (below sits the pools panel).
func _draw_hero_statuses(font: Font, at: Vector2) -> void:
	var labels: Array[String] = []
	var colors: Array[Color] = []
	for id: StringName in _battle.hero_unit.afflictions:
		if STATUS_TAGS.has(id):
			labels.append(_tag_label(_battle.hero_unit, id))
			colors.append(STATUS_TAGS[id][1])
	if labels.is_empty():
		return
	var gap := 14.0
	var total := -gap
	for l: String in labels:
		total += font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + gap
	var x := at.x - total / 2.0
	for i in labels.size():
		draw_string(font, Vector2(x, at.y), labels[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, colors[i])
		x += font.get_string_size(labels[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + gap


func _draw_timeline(font: Font) -> void:
	if _battle.is_over():
		return
	# Turn order, as the System predicts it (D-130).
	SystemStyle.draw_frame(self, Rect2(8, 8, 70 + TIMELINE_LEN * 118.0, 48))
	draw_string(font, Vector2(20, 37), "Next", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, SystemStyle.DIM_TEXT)
	var x := 70.0
	var marked: Dictionary[Combatant, bool] = {}
	for u: Combatant in _battle.preview(TIMELINE_LEN):
		var c: Color = HERO_COLOR if u.is_hero else ENEMY_COLORS.get(u.enemy_def.id, Color(0.8, 0.3, 0.3))
		draw_rect(Rect2(x, 16, 110, 32), Color(c.darkened(0.6), 0.9))
		draw_rect(Rect2(x, 16, 110, 32), Color(c, 0.8), false, 1.5)
		draw_string(font, Vector2(x, 38), u.display_name, HORIZONTAL_ALIGNMENT_CENTER, 110, 15, SystemStyle.TEXT)
		if u.winding_attack and not marked.has(u):
			# Its next turn is the heavy attack (D-081).
			marked[u] = true
			draw_rect(Rect2(x, 16, 110, 32), Color(1.0, 0.3, 0.25), false, 3.0)
			draw_string(font, Vector2(x + 92, 40), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1.0, 0.35, 0.3))
		x += 118.0


func _draw_hud(font: Font) -> void:
	# Focus pips and Focus abilities under the hero.
	var hero_pos := _unit_pos(Battle.HERO)
	var pip_y := hero_pos.y + 118
	# Focus stays hidden until an ability costs it (D-150).
	var focus_shown := Game.hero.uses_focus()
	# Stamina and Guard only once Dodge and Block are open (D-183).
	var dodge := _battle.dodge_open()
	var block := _battle.block_open()
	var rows := int(focus_shown) + int(dodge) + int(block)
	var widest := maxi(_battle.max_focus() if focus_shown else 0,
		maxi(_battle.max_stamina() if dodge else 0, _battle.max_guard() if block else 0))
	if rows > 0:
		SystemStyle.draw_frame(self, Rect2(hero_pos.x - 104, pip_y - 20, 90 + widest * 24.0 + 40.0, 24.0 * rows + 16.0))
	if not focus_shown:
		pip_y -= 24.0
	else:
		draw_string(font, Vector2(hero_pos.x - 90, pip_y + 6), "Focus", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, SystemStyle.TEXT)
	for i in (_battle.max_focus() if focus_shown else 0):
		# Each pip fills like a pie as fractional Focus builds up (D-060).
		var c := Vector2(hero_pos.x - 5 + i * 24, pip_y)
		var fill := clampf(_battle.focus - i, 0.0, 1.0)
		draw_circle(c, 8, Color(0.25, 0.25, 0.3))
		if fill >= 0.999:
			draw_circle(c, 8, Color(0.4, 0.8, 1.0))
		elif fill > 0.0:
			var pts := PackedVector2Array([c])
			for k in 25:
				var ang := -PI / 2.0 + TAU * fill * k / 24.0
				pts.append(c + Vector2(cos(ang), sin(ang)) * 8.0)
			draw_colored_polygon(pts, Color(0.4, 0.8, 1.0, 0.75))
	if dodge:
		_draw_pips(font, Vector2(hero_pos.x - 90, pip_y + 24), "Stamina", _battle.stamina, _battle.max_stamina(),
			Color(0.55, 0.95, 0.55))
	else:
		pip_y -= 24.0
	if block:
		_draw_pips(font, Vector2(hero_pos.x - 90, pip_y + 48), "Guard", _battle.guard, _battle.max_guard(),
			Color(0.95, 0.8, 0.45))
	# Log.
	var log_top := size.y - 24 * MAX_LOG - 20
	SystemStyle.draw_window(self, font, Rect2(8, log_top - 18, size.x - 16, size.y - log_top + 10), "Combat Log")
	for i in _log.size():
		draw_string(font, Vector2(24, log_top + 30 + i * 23), _log[i]["text"], HORIZONTAL_ALIGNMENT_LEFT,
			size.x - 32, 17, _log[i]["color"])
	_draw_command_menu(font, Vector2(hero_pos.x + 110, hero_pos.y + 58), log_top - 18)
	# Controls / result.
	# Only the reactions the hero has (D-183).
	var keys := "Space: Strike / Dodge" if _battle.dodge_open() else "Space: Strike"
	if _battle.block_open():
		keys += "    Hold Shift: Block"
	var react := "Auto-Battle (Q: Off)    E: Speed x%d" % int(_speed()) if Game.auto_battle \
		else "W/S: Choose    Space / Enter: Confirm    Esc: Back    %s    Q: Auto" % keys
	var hint := "%s    Tab: Skip to End" % react
	if _battle.is_over():
		_draw_result(font)
		return
	draw_string(font, Vector2(16, 84), hint, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 32, 15, Color(1, 1, 1, 0.7))


## How fast turns pass (D-205): a fight you play runs at x1; auto-battle at x2, or x4 (E).
func _speed() -> float:
	if not Game.auto_battle:
		return 1.0
	return 4.0 if Game.auto_fast else 2.0  # TODO(tuning)


## The command menu (D-109), right of the resource pips on the hero's turn, kept above the log.
func _draw_command_menu(font: Font, at: Vector2, log_top: float) -> void:
	if not _battle.is_awaiting_hero() or Game.auto_battle:
		return
	var root := _entries(Menu.ROOT)
	at.y = minf(at.y, log_top - (MENU_TOP + 8 + root.size() * 26.0) - 10)
	var root_active := _menu == Menu.ROOT or (_menu == Menu.TARGET and _target_back == Menu.ROOT)
	_draw_menu_window(font, at, 170, root, int(_cursor[Menu.ROOT]), root_active, "Command")
	var sub := Menu.ABILITIES if _menu == Menu.ABILITIES or (_menu == Menu.TARGET and _target_back == Menu.ABILITIES) \
		else (Menu.ITEMS if _menu == Menu.ITEMS else Menu.ROOT)
	if sub != Menu.ROOT:
		_draw_menu_window(font, at + Vector2(180, 0), 240, _entries(sub), int(_cursor[sub]), _menu == sub,
			"Abilities" if sub == Menu.ABILITIES else "Items")
	if _menu == Menu.TARGET:
		_draw_target_marker()


## One command window: a box, its entries (greyed when unusable) and a cursor when active.
func _draw_menu_window(font: Font, at: Vector2, width: float, entries: Array[Dictionary],
		cursor: int, active: bool, header: String = "") -> void:
	const ROW := 26.0
	var rect := Rect2(at, Vector2(width, MENU_TOP + 8 + maxi(entries.size(), 1) * ROW))
	SystemStyle.draw_window(self, font, rect, header, 1.0 if active else 0.6)
	at.y += MENU_TOP - 8
	if entries.is_empty():
		draw_string(font, at + Vector2(28, 8 + ROW * 0.72), "Nothing", HORIZONTAL_ALIGNMENT_LEFT, -1, 16,
			Color(SystemStyle.TEXT, 0.35))
	for i in entries.size():
		var y := at.y + 8 + i * ROW
		var alpha := (1.0 if entries[i]["usable"] else 0.35) * (1.0 if active else 0.6)
		draw_string(font, Vector2(at.x + 28, y + ROW * 0.72), entries[i]["text"], HORIZONTAL_ALIGNMENT_LEFT,
			width - 34, 16, Color(SystemStyle.TEXT, alpha))
		if i == clampi(cursor, 0, entries.size() - 1):
			var c := Vector2(at.x + 16, y + ROW * 0.5)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-6, -6), c + Vector2(4, 0), c + Vector2(-6, 6)]),
				Color(1.0, 0.86, 0.35, 1.0 if active else 0.5))


## A pointer at the enemy being targeted (TARGET mode).
func _draw_target_marker() -> void:
	if _target >= _battle.enemies.size() or not _battle.enemies[_target].is_alive():
		return
	# The System locks on (D-130): bright gold brackets, pulsing, plus the pointer.
	var center := _unit_pos(_target) + _anim_offset(_target)
	var pulse := 0.5 + 0.5 * sin(_now() * 6.0)
	SystemStyle.draw_lock(self, center, 40.0 + 3.0 * pulse, Color(1.0, 0.86, 0.35), 14.0, 3.0)
	var pos := _unit_pos(_target) + Vector2(-58, 0)
	draw_colored_polygon(PackedVector2Array([pos + Vector2(-14, -10), pos + Vector2(0, 0), pos + Vector2(-14, 10)]),
		Color(1.0, 0.86, 0.35))


## Pips that fill like a pie as a fractional resource comes back (D-060, D-136).
func _draw_pips(font: Font, at: Vector2, label: String, value: float, most: int, color: Color) -> void:
	draw_string(font, at + Vector2(0, 6), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
	for i in most:
		var c := at + Vector2(85 + i * 24, 0)
		var fill := clampf(value - i, 0.0, 1.0)
		draw_circle(c, 8, Color(0.25, 0.25, 0.3))
		if fill >= 0.999:
			draw_circle(c, 8, color)
		elif fill > 0.0:
			var pts := PackedVector2Array([c])
			for k in 25:
				var ang := -PI / 2.0 + TAU * fill * k / 24.0
				pts.append(c + Vector2(cos(ang), sin(ang)) * 8.0)
			draw_colored_polygon(pts, Color(color, 0.75))


func _draw_result(font: Font) -> void:
	if _result_view == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.45))
	var r := _result_rect
	var won := _battle.won()
	SystemStyle.draw_window(self, font, r, "Combat Report")
	var title := "VICTORY" if won else ("ESCAPED" if _battle.fled() else "DEFEAT")
	var title_color := Color(0.5, 1, 0.5) if won else (Color(0.7, 0.9, 1.0) if _battle.fled() else Color(1, 0.4, 0.4))
	draw_string(font, r.position + Vector2(0, 74), title, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 44, title_color)
	var line := ""
	if _battle.fled():
		line = "You got away. No rewards, and nothing learned."
	if won:
		line = "+%d gold" % int(_battle.rewards.get("gold", 0))
		var items: Dictionary = _battle.rewards.get("items", {})
		if not items.is_empty():
			var parts: PackedStringArray = []
			for item_name: String in items:
				parts.append("%s ×%d" % [item_name, items[item_name]] if int(items[item_name]) > 1 else item_name)
			line += "    Found: %s" % ", ".join(parts)
	draw_string(font, r.position + Vector2(20, 110), line, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 40, 20,
		Color(1, 1, 1, 0.85))
	if _is_defeat():
		_draw_retrieval(font, r.position + Vector2(50, 100))
	var hint := "Space: Skip" if not _result_done() else "Space / Enter: Continue"
	draw_string(font, r.position + Vector2(0, r.size.y - 22), hint, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18,
		Color(1, 1, 1, 0.7))
