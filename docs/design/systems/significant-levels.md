# Significant skill levels

**Status:** Prototype (agreed D-078 and D-079; built 2026-12-10)
**Code:** `game/systems/skills/skill_ranks.gd` (ladder), `skill.gd` (rank bonus), `stat_grant.gd`, `xp_gain.gd`; `scenes/common/xp_gain_view.gd` (banner); `scenes/main/main.gd` (status)
**Data:** `game/data/ranks/skill_ranks.tres`
**Tests:** `game/tests/systems/test_skill_ranks.gd`, unlock tests in `test_battle.gd` / `test_explorer.gd`, `test_unlocks_sit_on_rank_rungs`

## Purpose

M2's second system (D-055 Q6). Getting stronger must feel great (D-048), but with big
numbers (D-047) one level is tiny: +0.1 ATK. Significant levels give the climb **landmarks**:
certain levels are worth stopping for, get their own spectacle, and give something you can
feel. They also make "train a bit more" concrete: you aren't just 12 levels short, you're
12 levels from *Adept*.

## Today

- Skills unlock things at set levels: Cleave (Swordplay 200), Riposte (Shieldwork 200),
  Composure +1 Starting Focus at 50 and +1 Max Focus at 100/300, Perception's ranges at 15/40/60.
- The result screen shows a gold line and a fanfare only for **ability and trait unlocks**.
  One-off stat milestones (Composure's Focus, Perception's ranges) pass silently. That's a gap
  this proposal fixes either way.
- The levels are unrelated per skill, so there's no shared sense of "a big level".

## Proposal

### 1. One shared ladder of ranks
Every skill uses the same **rungs**, and each rung is a named **rank** the skill reaches.

**Revised (D-080):** the first draft's ladder (10, 25, 50, 100, 200, 300, 500, 1,000, …) gave
three rank-ups in one session of two Swinging Sandbags runs. The low rungs were too cheap.
The ladder is now spread out:

| Level | Rank | Total XP (no multipliers) | Region 1 reach |
|---|---|---|---|
| 50 | Novice | 322 | About one good run |
| 100 | Apprentice | 852 | About three runs |
| 250 | Journeyman | 5,516 | Swordplay at the guardian's target build |
| 500 | Adept | 71,886 | Needs multipliers (region 2–3) |
| 1,000 | Expert | ~10.5 million | Far later |
| 2,500, 5,000, 10,000, 25,000, … | Veteran, Master, Grandmaster, Legend, Mythic, … | | The Disgaea-style tail |

The player learns it once, and it reads the same across all skills and the status screen.
Past 250 the XP gaps grow very fast, which is where guardian and shrine multipliers come in.

**Region 1:** Swordplay reaches Journeyman (250) by the guardian; Footwork and Shieldwork reach
Apprentice (100). That's 2–3 rank-ups per main skill over the region, the first one after
about one good run.

### 2. Every rank gives something
- **A rank bonus (all skills):** each rank adds **+10% to the skill's per-level effects**
  (compounding: Adept ×1.46, Expert ×1.61, Grandmaster ×2.14). Swordplay 200 at Expert gives
  20 × 1.61 = 32 ATK instead of 20. This goes through the stat pipeline as a `skill_power:<id>`
  stat that scales that skill's `StatGrant`s, so items or buffs could raise it later too.
  It is a big stacking multiplier, which is the game's pillar. It would need a balance pass
  (lower per-level values, or the boss numbers retuned).
- **Authored unlocks sit on rungs.** Existing unlocks move to the nearest rung, and new ones
  fill the gaps. Proposed:

*The table below is the first draft's (before D-079 and D-080); see "As built" for what's in the game.*

| Skill | 25 | 50 | 100 | 200 | 300 |
|---|---|---|---|---|---|
| Swordplay | | | *new:* +1% crit chance | Cleave (stays) | *new idea:* a double-strike chance |
| Footwork | | | *new idea:* a free first move (acts first on turn 1) | | *new idea:* a counter after a dodge |
| Shieldwork | | | | Riposte (stays) | |
| Composure | | +1 Starting Focus (stays) | +1 Max Focus (stays) | | +1 Max Focus (stays) |
| Perception | notice +1 (was 15) | sight +1 (was 60) | notice +1 (was 40) | | |
| Endurance | | | *new idea:* Second Wind (once per fight, heal at low HP) | | |

  Perception's milestones change from D-077 (15/40/60) to sit on rungs. A thorough player
  still reaches the first one in region 1.

### 3. Spectacle
On the result screen (training, combat), and in the exploration log for Perception:
- **Normal levels** stay as they are (flash, sparks, rising note).
- **A rank-up** stops the bar for a beat:
  - a full-width banner ("SWORDPLAY — JOURNEYMAN!") with a bigger fanfare and a screen flash;
  - the bar takes the rank's color from then on;
  - one gold line lists what the rank gives: the rank bonus, plus the authored unlock if any.
- **Every milestone is shown,** stat ones included, closing today's gap.
- The **status screen** shows each skill's rank next to its level, plus "Next: Expert at 200".
- In the overworld, a Perception rank-up gets a gold log line, not a banner.

## Data

- `data/skills/ranks.tres` (new `SkillRanks` resource): the rungs, names, colors and
  rank bonus. It's shared by all skills, with no per-skill ladders.
- `SkillDef` effects keep `min_level`. A data test checks that every authored unlock sits on a rung.
- `skill_power:<id>` stats are created per skill (base 1.0) and fed by the rank bonus.

## Interactions

- **Skills / Stats:** the rank bonus is a modifier (source `rank:<skill>`). `StatGrant`
  values scale with `skill_power:<id>`.
- **XP gain screen:** rank-up banners, and milestone lines for every effect.
- **Status screen:** ranks and the next rung.
- **Balance:** the rank bonus raises power at every stage. The balance script reruns, and
  the boss numbers (D-067) may need retuning.
- **Stat ceilings (D-047):** rank bonuses reach the 60% dodge/parry ceiling sooner. This
  doesn't answer "levels past a ceiling", but rank unlocks are a natural home for idea (b)
  there (new behaviors at high ranks).

## Decisions (D-078)

- **SL1:** one ladder shared by all skills. It gives the player a level to aim for while training.
- **SL2:** the rungs as proposed (10, 25, 50, 100, 200, 300, 500, 1,000, …). **Replaced by D-080:** 50, 100, 250, 500, 1,000, 2,500, …
- **SL3:** yes to a universal rank bonus. A rank should be a noticeable boost but not night
  and day: +10% per rank, compounding, TODO(tuning) after the balance pass.
- **SL4:** the placeholder names are a good start (Novice … Grandmaster, Legend, Mythic, …).
- **SL6:** Perception's milestones move onto rungs: notice +1 at 25, sight +1 at 50, notice +1 at 100.

- **SL5 (D-079):** the new unlocks are **Light Step** (Footwork 50: random encounters
  −15%, stat `encounter_rate`), **Steady Guard** (Shieldwork 50: +0.25 Focus per parry, stat
  `parry_focus`) and **Recovery** (Endurance 50: heal 5% of max HP after a won fight, stat
  `victory_heal`). The other ideas (Swordplay 100 crit, Quick Start, Second Wind, a
  double strike, a dodge counter) are not taken for now. The crit idea also clashes with
  crit chance coming from the precision minigame.

## As built

- **Rank bonus:** a `PERCENT_MULT` modifier on `skill_power:<id>` (source `rank:<id>`),
  set in `Skill.apply_to()` before the effects. `StatGrant` multiplies only its per-level
  part by it, so flat milestones (+1 Max Focus) don't scale.
- **Rebalance (D-079, redone for the D-080 ladder):** the rank bonus made region 1 far
  easier (every boss about 100% at its tuned build). The per-level values are lowered so a
  typical region 1 build lands near the old numbers, and ranks show as +10% steps along
  the way:
  - Swordplay ATK 0.1 → 0.075.
  - Footwork SPD 0.05 → 0.045, dodge 0.02% → 0.018%.
  - Shieldwork 0.025% → 0.022%.
  - Endurance HP 0.25 → 0.24.
  - Composure 0.001 → 0.00087.
  - Fire Resistance 0.1% → 0.0621%, so it's still 100% at level 1000 (D-038).
- **Unlocks moved onto the D-080 rungs:**
  - Cleave and Riposte 200 → 250.
  - Composure's third Max Focus 300 → 250.
  - Perception 25 / 50 / 100 → 50 / 100 / 250, with its XP doubled so a thorough player
    still reaches 50 in region 1.
  - Light Step, Steady Guard and Recovery stay at 50.

  Measured results are in `../regions/region-1.md`.
- **Result screen:** every effect with `milestone_text` shows a gold line when crossed. A
  rank-up holds the bar for 0.9 s, flashes, plays a second fanfare and shows a banner
  ("SWORDPLAY — ADEPT!") across the row for 1.6 s, and the bar takes the rank's color.
  The gold line shows only the latest rank (earlier ones had their banner).
- **Exploration log** (Perception): "Perception reaches Novice rank (Lv 50)! Its effects
  grow stronger." Each milestone also gets its own line.
- **Status screen:** "Lv 132  Apprentice  (Next: Journeyman at 250)". Stat breakdowns name the rank:
  "Swordplay Lv 120 (Apprentice)".
- Ranks past the list (1,000,000+) reuse the last name. The tail names past Mythic are placeholders.

## Open questions

- Tuning: +10% per rank, the hold and banner times, and the rank colors.
