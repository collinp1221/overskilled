extends SceneTree
## Balance report, run headless (see CLAUDE.md): XP per training run, skill levels per
## amount of XP, and fight win rates of hero builds against enemy groups. Use it when
## designing an area: pick the builds a player should have there and check the fights.
##
## Args (all optional):
##   --builds=0/0/0/0,100/60/0/20    Swordplay / Footwork / Shieldwork / Endurance levels, comma-separated
##   --groups=wolf+wolf,stone_warden enemy ids joined by +, comma-separated
##   --seeds=200                     fights per build and group (seeded, so repeatable)
##   --react=0,0.6,0.9               reaction models: the chance each dodge/block is well timed
##                                   (0 = auto-battle, takes every hit). One column each.
##   --mechanics=dodge+block          the combat mechanics the hero has (D-183); "none" = Attack only
##   --no-training                   skip the training part
##   --skills=precision:298,construct_slayer:89   more skill levels on every build
##   --perfect=0.3                   share of the bot's well-timed strikes that are Perfect

const HERO := "res://data/hero/starting_hero.tres"
const DEFAULT_BUILDS := "0/0/0/0,60/40/0/10,120/60/0/20,200/100/40/30,300/200/100/50"  # TODO(tuning)
const DEFAULT_GROUPS := "slime,wolf,wolf+wolf,bat+slime,ember_bat+bat,stone_warden"
var _mechanics: PackedStringArray = ["dodge", "block"]
var _extra_skills: Dictionary[StringName, int] = {}
var _perfect_share := 0.3


func _init() -> void:
	var args := {}
	for a: String in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if a.begins_with("--") and a.contains("="):
			args[a.get_slice("=", 0).trim_prefix("--")] = a.get_slice("=", 1)
		elif a.begins_with("--"):
			args[a.trim_prefix("--")] = ""
	for pair: String in String(args.get("skills", "")).split(",", false):
		_extra_skills[StringName(pair.get_slice(":", 0))] = int(pair.get_slice(":", 1))
	_perfect_share = float(args.get("perfect", "0.3"))
	if args.has("mechanics"):
		_mechanics = String(args["mechanics"]).split("+", false)
	if not args.has("no-training"):
		_training()
	var reacts: Array[float] = []
	for r: String in String(args.get("react", "0,0.6,0.9")).split(",", false):
		reacts.append(float(r))
	_fights(String(args.get("builds", DEFAULT_BUILDS)), String(args.get("groups", DEFAULT_GROUPS)),
		int(args.get("seeds", "200")), reacts)
	quit()


# --- training -------------------------------------------------------------------

func _training() -> void:
	print("== Training: a perfect bot, run ended when it reaches tier T (real players score less)")
	for t in [3, 5, 7, 9]:
		var sc := StrikeCallsGame.new(load("res://data/minigames/strike_calls.tres") as StrikeCallsTuning, 7)
		var a := 0.0
		while sc.run.tier < t and a < 3600.0:
			for c: StrikeCall in sc.pending_calls():
				if not c.is_feint and a >= c.time:
					sc.press(c.zone, c.time)
			sc.update(a)
			a += 0.01
		var sb := SandbagsGame.new(load("res://data/minigames/swinging_sandbags.tres") as SandbagsTuning, 7)
		var b := 0.0
		while sb.run.tier < t and b < 3600.0:
			sb.autoplay_step(b)
			sb.update(b)
			b += 0.01
		var bd := BraceGame.new(load("res://data/minigames/brace.tres") as BraceTuning, 7)
		var c := 0.0
		while bd.run.tier < t and c < 3600.0 and not bd.run.is_over:
			bd.autoplay_step(c, 1.0)
			bd.update(c)
			c += 0.01
		print("  tier %d   Strike Calls %3ds  %4d XP    Swinging Sandbags %3ds  %4d XP    Brace Drill %3ds  %4d XP" % [
			t, int(a), int(sc.run.get_xp()), int(b), int(sb.run.get_xp()), int(c), int(bd.run.get_xp())])
	print("== Skill levels from XP (Swordplay's curve, no multipliers)")
	var def := load("res://data/skills/swordplay.tres") as SkillDef
	for start in [0, 50, 100, 200, 300, 400, 600]:
		var row := "  from Lv %3d:" % start
		for xp in [100.0, 300.0, 1000.0]:
			var s := Skill.new(def)
			s.level = start
			s.add_xp(xp)
			row += "   +%4d XP -> Lv %3d" % [int(xp), s.level]
		print(row)


# --- fights ---------------------------------------------------------------------

func _fights(builds: String, groups: String, seeds: int, reacts: Array[float]) -> void:
	print("== Fights (no Focus, no items, mechanics: %s), %d seeds. Per reaction model: win%% (hero HP left when won)" % [
		"+".join(_mechanics) if not _mechanics.is_empty() else "Attack only", seeds])
	print("   Reaction model = chance each dodge/block is well timed (D-083); 0 = auto-battle.")
	for build: String in builds.split(",", false):
		var b := build.split("/")
		var cfg: Array[int] = []
		for i in 4:
			cfg.append(int(b[i]) if i < b.size() else 0)
		var h := _hero(cfg)
		print("Swordplay %d, Footwork %d, Shieldwork %d, Endurance %d:  ATK %s  DEF %s  SPD %s  HP %d  Stamina %d  Guard %d  Block %s" % [
			cfg[0], cfg[1], cfg[2], cfg[3], StatFormat.num(h.stats.get_value(&"atk")),
			StatFormat.num(h.stats.get_value(&"def")), StatFormat.num(h.stats.get_value(&"spd")),
			int(h.max_hp()), int(h.stats.get_value(&"stamina_max")), int(h.stats.get_value(&"guard_max")),
			StatFormat.value(&"block_reduction", h.stats.get_value(&"block_reduction"))])
		for group: String in groups.split(",", false):
			var defs: Array[EnemyDef] = []
			for id: String in group.split("+", false):
				var d := EnemyDef.load_by_id(StringName(id))
				if d == null:
					push_error("Unknown enemy: %s" % id)
					continue
				defs.append(d)
			var cols: PackedStringArray = []
			for react: float in reacts:
				var wins := 0
				var hp_left := 0.0
				for i in seeds:
					var hero := _hero(cfg)
					var battle := Battle.new(hero, defs, i + 1)
					battle.bot_reaction = react
					battle.bot_perfect_share = _perfect_share
					battle.run_to_end()
					if battle.won():
						wins += 1
						hp_left += hero.hp / hero.max_hp()
				cols.append("r%s %3d%% (%2d%%)" % [String.num(react, 1), 100 * wins / seeds,
					int(100 * hp_left / maxf(wins, 1))])
			print("    %-24s %s" % [group, "   ".join(cols)])


func _hero(cfg: Array[int]) -> Hero:
	var h: Hero = (load(HERO) as HeroDef).create_hero()
	var skills: Array[StringName] = [&"swordplay", &"footwork", &"shieldwork", &"endurance"]
	for i in skills.size():
		var s := h.get_skill(skills[i])
		if s:
			s.restore(cfg[i], 0.0, true)
			s.apply_to(h)
	for id: StringName in _extra_skills:
		var extra := h.get_skill(id)
		if extra == null:
			push_error("Unknown skill: %s" % id)
			continue
		extra.restore(_extra_skills[id], 0.0, true)
		extra.apply_to(h)
	for m: String in _mechanics:
		if m != "none":
			h.open_mechanic(StringName(m))
	h.heal_full()
	return h
