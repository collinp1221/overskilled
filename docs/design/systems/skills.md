# Skills

**Status:** Prototype
**Code:** `game/systems/skills/` (`skill_def.gd`, `skill.gd`, `skill_effect.gd`,
`stat_grant.gd`, `trait_unlock.gd`, `ability_unlock.gd`); `game/systems/hero/`
(`hero.gd`, `granted_set.gd`)
**Tests:** `game/tests/systems/test_skill.gd`, `test_skill_effects.gd`, `test_hero.gd`, `test_granted_set.gd`

## Purpose

Skills are the unit of training (D-010). Minigames give skill XP. Skills have **big
numbers** (D-047): hundreds or thousands of levels, each worth a little. There is **no
cap**: rising XP costs make a soft cap, and progress gives XP multipliers that lift it.

**Skills are diverse (D-015).** A skill isn't just a stat booster. Some skills
give stat bonuses, while others give behaviors, such as a counterattack after a perfect
block. Each skill should feel distinct.

**Growing by grinding (D-184, D-185).** Arc 1's system is learning by doing: every combat
skill grows in fights. Swordplay from dealing damage (ATK), Endurance from taking it (HP, DEF),
Footwork from dodging and from hitting faster enemies ("keeping up": SPD, Stamina, the dodge
window; Evasion folded in), Shieldwork from blocking (Guard, block reduction, the perfect-block
window; Bulwark folded in), Precision from timed strikes. Battle Experience was removed. The
training minigames return in arc 2 as a multiplier on this growth (how: open).

**Training vs combat skills (D-101, superseded in part by D-185).** Minigame skills gave **raw
power**: stats, resources (Stamina, Guard), abilities; fights gave the subtler **meta** side:
the timing windows (Precision), resistances to damage types, and so on. Exceptions are allowed: Composure gives
Focus regen; Endurance's +HP is still open. Field skills: to be worked out later. Every skill
needs **noticeable milestones**, since a tiny per-level window change can't be felt on its own.

## Effect model (agreed, D-016)

A skill has a list of **effects** (`SkillEffect` resources). Each effect becomes
active at `min_level` (default 1), and it can scale with level from there. Kinds:

| Kind | Class | What it does | Example |
|---|---|---|---|
| **Stat bonus** | `StatGrant` | Adds a `StatModifier`: `flat + per_level × level`, or diminishing toward `approach` (D-102) | Swordplay: +2 ATK per level |
| **Trait** (passive) | `TraitUnlock` | Adds a trait id to `hero.traits`. Its chance or strength is a stat | Shieldwork 250: Riposte, a counter after a perfect block |
| **Ability** (active) | `AbilityUnlock` | Adds an ability id to `hero.abilities`, used through tactics or Focus (D-014) | Swordplay 20: "Cleave" |
| **Field use** | (none needed) | Exploration checks read `hero.get_skill_level()` directly (D-012) | Climbing 10 scales a cliff |

- **Trait chances and strengths are stats** (`perfect_block_window`, `block_reduction`, …). Items, buffs and other skills boost them through the same
  modifier pipeline, so Disgaea-style stacking works for behaviors too.
- **Combat owns trait and ability rules.** Skills only unlock them and feed their numbers.
- **Milestones:** a `StatGrant` with `per_level = 0`, `flat = X` and `min_level = N`
  is a one-off bonus at level N.

Example, the **Shieldwork** skill (named Parry until D-101; placeholder numbers):
- `StatGrant(block_reduction, +0.0006 per level)`
- `StatGrant(guard_max, flat 1, min_level 100)`: a milestone
- `TraitUnlock(riposte, min_level 250)`: counterattack after a perfect block.

## Rules

- A skill starts at **level 0**. Nothing is active at level 0. **No cap** (D-047).
- XP to go from level L to L+1 grows ~1% per level:
  ```
  xp_to_next(L) = xp_base × xp_growth ^ L        # placeholder: 5 × 1.01^L
  ```
  Level 100 costs ~14 XP, level 500 ~720, level 1000 ~105,000. That steepness is the
  **soft cap**: doubling your XP buys roughly 70 more levels, not double the levels.
- XP carries over between levels, and one big XP gain can give many levels.
- **XP multipliers (D-047).** `Hero.train()` multiplies XP by `Hero.xp_multiplier(skill)`:
  ```
  multiplier = def.xp_multiplier × stat(training_xp:<skill>) × stat(training_xp)   # last one: training skills only
  ```
  - `training_xp`: guardians multiply it (x2 each, placeholder). Going back to old skills
    after a guardian is fast again.
  - `training_xp:<skill>`: that skill's shrines multiply it (x2, placeholder).
  - `def.xp_multiplier`: per-skill data, for rare skills that grow fast.
  Bonuses are `PERCENT_MULT` modifiers tagged with their source (`guardian:<key>`,
  `shrine:<key>`), granted once per source, saved with the hero (`xp_bonuses`).
- **Some stats have hard ceilings** (`HeroDef.stat_ceilings`, placeholders): `dodge_window`
  0.19 s (0.27 until D-214), `perfect_block_window` 0.11 s, `block_reduction` 90%. The old 60% dodge/parry chance
  ceilings (D-047) went with the passive chances (D-083).
- Everything a skill grants is tagged with source `skill:<id>`. On level-up the Hero
  clears that source (stat modifiers, traits, abilities) and re-applies every
  active effect, so grants are replaced, never stacked.

The **Hero** (solo, D-013) owns a `StatBlock`, its skills, and two `GrantedSet`s
(`traits`, `abilities`). An id in a `GrantedSet` stays present while *any* source
grants it, so a trait from both a skill and an item survives losing one of them.

## Discovery (D-107)

Every skill starts hidden and appears on the status screen once discovered:
- **Training skills:** when you first enter their minigame (or use one of their shrines).
  Shieldwork trains in Brace Drill (D-167; before it Bolt Deflection, D-158, which replaced the
  +10-levels placeholder button of D-108).
- **First-XP skills** (no condition): with their first XP. Swordplay, Footwork, Shieldwork
  (since D-185, from fights), Composure, Endurance; the field skills Perception (in practice at once), Stealth. (Bartering was removed, D-118.)
- **Condition-gated skills:** after a counted number of events (`SkillDef.discovery`, a list of
  event + filter triggers, and `discovery_count`). Until then they gain **no XP**, and the
  player sees no progress. Placeholder counts:

  | Skill | Discovered after |
  |---|---|
  | Field Medicine | 5 healing items used in fights |
  | Escape Artist | 3 successful escapes |
  | Beast / Plant / Ooze / Construct Slayer | 20 defeats of that family |
  | Slash / Pierce / Blunt Resistance | 25 hits of that type taken |
  | Fire / Poison Resistance | 10 hits of that type taken |
  | Unyielding (D-209) | 5 blocks while sundered |
  | Warding (D-216) | 10 magic hits taken |
  | Precision | 10 Great-or-better strikes |

  In fights the counts are held like XP: kept on a win or an escape, lost on a defeat. The
  discovering fight teaches nothing yet; learning starts with the next.

Code: `Hero.discover`, `Hero.count_discovery` (progress saved under `discovery`),
`Skill.is_locked`, `CombatLearning.count`, `FieldLearning.learn`.

## System Prompts (D-122, D-123)
Discovery, level, rank and milestone lines (and XP bonus messages) are **System Prompts**: the
System talking to the hero. They show in a framed window at the top of the screen
(`scenes/common/system_prompt_view.gd`, queued with `Game.system_prompt`), not in the
exploration or battle log. **Not in battle** (D-140): skill gains there happen at the end and
the result screen's bars already show them, so `learn` and `level_up` show only as bars, and a
skill discovered in the fight is marked "NEW SKILL" on its bar.
- Up to three show at a time, each for 2.6–6.5 s by length. While the Stage Clear window is up
  they wait (`Game.prompts_held`, D-221), so a clear's lines come once it closes.
- **Alone (D-221):** `Game.system_prompt_alone` queues a line that waits until every earlier
  prompt has gone and the screen has been empty for a second, then shows by itself, larger and
  a third of the way down, for 5 s; nothing else shows until it's gone. For the lines the player
  must not miss: a stage's `clear_last_word` ("Excellent growth.").

## Data

`SkillDef` resources (id, name, effects, XP curve, `xp_multiplier`) in
`game/data/skills/*.tres`. Combat-only skills (D-030, D-031) set `source = COMBAT`,
`starts_hidden`, a `discovery_text`, and `xp_triggers` (see `combat.md`). Exploration
skills (D-077) set `source = EXPLORATION` and use triggers for exploration events
(`revealed_tile`, `noticed`, `sensed`). Training skills have no triggers, and only they get
the guardians' training XP multiplier. The data test enforces this. `HeroDef` (base stats + starting skills) in `game/data/hero/`.
`game/tests/data/test_game_data.gd` validates all of it.

### Starter set (agreed, D-017)

Stats: **HP, ATK, DEF, SPD**, plus the reaction stats **stamina_max, dodge_window,
guard_max, block_reduction, perfect_block_window** (D-083).
Base values are in `game/data/hero/starting_hero.tres` (HeroDef).

| Skill | File | Effects (placeholder numbers) | Training minigame idea |
|---|---|---|---|
| Swordplay | `data/skills/swordplay.tres` | +0.075 ATK per level. Flurry at 1, Cleave at 100 (D-083), Power Strike at 500 (D-200). No timing windows (D-101) | Strike Calls |
| Shieldwork (was Parry, D-101) | `data/skills/shieldwork.tres` | +0.06% block reduction per level. Steady Guard at 50, +1 Max Guard at 100 and 500, Riposte at 250, +0.05 Guard per Turn at each rank (D-137). No timing windows (D-101) | Bolt Deflection (D-158) |
| Footwork | `data/skills/footwork.tres` | +0.045 SPD per level. Light Step at 50, +1 Max Stamina at 100 and 500, +0.05 Stamina per Turn at each rank (D-137). No timing windows (D-101) | Swinging Sandbags |

**Ranks (D-078, D-079):** every skill climbs one shared ladder of named ranks (50, 100,
250, 500, 1,000, …, D-080), and each rank multiplies its per-level effects by 1.1, compounding. See
`significant-levels.md`. The per-level numbers here are before that bonus.

**Battle Experience (D-117): removed (D-185).** It was the grinding path (+2 ATK, +1 DEF,
+10 HP per level from every won fight's XP); the skills are the grinding now.

**Overall level (D-117):** `Hero.total_level()`, the sum of every discovered skill's level.
A readout of all growth that grants nothing itself; shown as "Total Lv" in the exploration
HUD, the status screen and the save slots.

Combat-only (hidden until discovered): **Slayer skills (D-103):** Beast, Plant, Ooze and
Construct Slayer, learned by defeating that family (bigger enemies teach more); +0.2% damage
to it per level, uncapped. **Field Medicine (D-103):** learned by healing with items in fights;
+0.2% item healing per level, in and out of fights. **Escape Artist (D-103):** learned by
fleeing (6 XP) and failed attempts (2 XP); +0.2% flee chance multiplier per level.
**Resistances (D-102):** one per damage type, learned by
taking it, status damage included (D-201: poison ticks train Poison Resistance, burns Fire). Fire and Poison: +0.0621% per level, linear, can pass 100%. Slash, Pierce and Blunt:
diminishing toward a 50% ceiling (`StatGrant.approach` / `half_level`), a quarter of the XP.
**Unyielding (D-209):** the first tolerance skill (D-202): learned by blocking while sundered
(event `blocked_sundered`, 30 XP at 50%); +0.0621% `sundered_tolerance` per level, like Fire and
Poison: it cuts Sundered's extra Guard cost by that share, and past 100% a sundered block costs
less than a plain one. A status names its tolerance stat (`StatusDef.tolerance`).
**Warding (D-216):** magic defence, not a resistance: +0.05 flat MDEF per level (D-217; 0.1 at first; TODO(tuning)),
the way Endurance grows DEF, so magic damage falls by the same formula as physical. Learned from
magic hits taken (event `took_magic`, 30 XP at 40%, whatever the hit's damage type).
**Precision (D-100, D-101):** learned by Great (3 XP), Perfect (9 XP) and mistimed (1 XP) strikes; +0.00048 Great and +0.0012 Perfect strike bonus per level (Perfect ×1.9 at 250, ×3.4 at 1000), plus +0.00001 / +0.000005 s strike windows. **Evasion (D-101):** learned by dodges (6 XP) and mistimed dodges (2 XP); +0.000044 s dodge window per level. **Bulwark (D-101):** learned by perfect blocks (6 XP) and blocks (2 XP); +0.000021 s perfect-block window per level. Endurance +0.24 HP/level and Recovery at 50, Fire Resistance +0.0621% fire_resist/level (100% at
level 1000 with its ranks; past that it absorbs, D-038). **Composure (D-060):** learned by spending Focus
(6 XP per point); +0.00087 Focus per turn/level, +1 Starting Focus at 50, +1 Max Focus at 100
and 250. **Bartering (D-106, removed with the shops in D-118):** was learned by buying and selling (0.1 XP per gold traded);
lowers buy prices toward 30% off and raises the sell rate toward 65%, both diminishing from
the same skill (half at level 500 after ranks), so selling always pays less than buying.
Field learning is shared in `FieldLearning` (`game/systems/skills/`). **Stealth (D-104, field skill):** learned by sneaking through encounter areas (0.2 XP a
step); cuts the encounter chance while sneaking, diminishing toward 80%. **Perception (D-077, field skill):** learned by exploring; notice range +1 at 50 and 250, sight +1 at 100 (D-080, see `perception.md`). All numbers are placeholders (D-047: ~20x the
levels of the first version, each worth 1/20).

## Interactions

- **Stats:** stat grants and trait chances both go through `StatModifier`s.
- **Combat:** reads `hero.traits`, `hero.abilities` and trait stats (not built).
- **Exploration:** reads skill levels for field checks (not built).
- **Training minigames:** a score becomes XP for one or more skills (not built).
- **Combat / exploration progress** gives XP multipliers: guardians (all training XP), shrines (one skill).

## Open questions

- What do levels past a stat ceiling do? (open-questions.md)
- Tuning: curve, per-level effects, multiplier sizes.
- Does a skill's XP curve differ per skill, or is there one shared curve?
