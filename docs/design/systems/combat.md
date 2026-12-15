# Combat

**Status:** Prototype. Rough M1 slice built (D-021, D-032).
**Code:** `game/systems/combat/` (`battle.gd`, `combatant.gd`, `combat_learning.gd`, `enemy_def.gd`,
`attack_def.gd`, `ability_def.gd`), `game/systems/skills/xp_trigger.gd`, hero HP/levels in
`game/systems/hero/hero.gd`; scene `game/scenes/battle/`
**Data:** `game/data/enemies/`, `game/data/abilities/`, combat skills in `game/data/skills/`
(`endurance`, `fire_resistance`), level growth in `game/data/hero/starting_hero.tres`
**Tests:** `game/tests/systems/test_battle.gd`, combat data checks in `game/tests/data/test_game_data.gd`

## Purpose

The reason to train (D-008). Fights test the hero's build, and they pay out
gold, loot, XP multipliers (D-047), and XP for the skills learned by doing (all of them in arc 1, D-185).

## Agreed

- **Turn-based hero turns, real-time reactions (D-088, replaces auto-resolving D-014).** On the
  hero's turn the fight waits for the player's action. Enemy attacks are short real-time
  moments (Dodge and Block, D-081). **Auto-battle** (Q) is the grinding mode: the hero acts
  on its default tactic (later the tactics editor) and attacks land unreacted. (Fast-forward
  of easy random fights was removed in D-105; sneaking avoids fights instead.)
- **Solo hero** (D-013) **vs groups** of 1–3 enemies, larger later (D-028).
- **Speed timeline turn order (D-027):** a visible queue of upcoming turns. Higher
  SPD means more frequent turns (like FF10's CTB).
- **Focus is the ability resource (D-088, replaces D-029):** abilities cost Focus on the
  hero's own turn, like MP. Attack is free. Items take the turn and cost no Focus.
  **Hidden until it means something (D-150):** until the hero has an ability that costs Focus
  (Flurry comes with Swordplay 1, so after the first training), fights don't show the
  Focus pips and the status screen hides the Focus stats (`Hero.uses_focus()`).
  **Gated by the Focus mechanic (D-178, built):** skills still grant Focus abilities, but fights
  only offer them once the hero's Focus mechanic is open (`Hero.has_mechanic(Hero.FOCUS)`). Since
  D-190 that's arc 1: the Ember Caves' clear opens it, and Hollowmere teaches it.
- **Focus abilities stay quiet until Focus opens (D-178):** the result screen doesn't announce
  them and the status screen doesn't list them (`XpGain.is_locked_ability`).
- **Mechanics open one by one (D-183, D-190, D-191):** a new hero has Attack only. Clearing the
  Trail offers **Dodge**, the Ember Caves **Focus**, Hollowmere **Block**
  (`StageDef.clear_mechanics`); each opens for good by winning its technique trial (below). Until then
  the key prompts, Stamina and Guard are hidden, the keys do nothing (Shift shows no guard), and
  the auto-battle bot can't react either.
  Saved with the hero (`mechanics`); saves from before keep both.
- **Technique trials (D-191):** a guided fight that opens a mechanic (`TrialDef`, data in
  `data/trials/<mechanic>.tres`: enemies, goal, hint). `Battle.goal_events`/`goal_count`: once
  the hero has learned from that many of those events ("dodged", "blocked", "parried") the fight
  ends as a win ("Trial complete!", no gold). The scene starts the pools full, plays it by hand
  and shows the hint with progress.
- **Rewards (D-030):** gold and loot, and **XP multipliers** from guardians (D-047; every skill
  since D-185). Battle Experience was removed (D-185).
- **Learning by doing (D-030, D-185):** combat skills gain XP from fight events. Since D-185
  Swordplay, Footwork and Shieldwork learn in fights too (before, minigames only).
- **Learn by doing (D-031):** FF2-style. Things that happen in a fight have a
  *chance* to give XP to a related combat-only skill. Example: taking fire damage
  may count toward Fire Resistance.

## Details (approved, D-032)

### Turn timeline
Each unit has a countdown `delay`. The unit with the lowest delay acts, then:
```
delay += action_cost / SPD        # Attack costs 100. Heavy abilities cost more
```
The next ~8 turns are previewed, so a speed difference is visible at a glance.
Ties go to the hero.

### Actions
On the hero's turn (manual), an early-Final-Fantasy-style **command menu** (D-109):

| Command | Does |
|---|---|
| Attack | The basic attack, on a target |
| Abilities | Submenu: Power Strike, Cleave, … with Focus costs; unaffordable ones greyed. Hidden until the hero has an ability (D-198) |
| Magic | Hidden until magic exists (D-198; was greyed out) |
| Items | Submenu: consumables with counts; using one takes the turn |
| Wait | Skips the turn, nothing else (`hero_wait()`) |
| Flee | Shows the chance; greyed where you can't flee |

W/S or the arrows move the cursor, Space or Enter confirms, Esc or Backspace goes back.
Single-target actions then pick a target (W/S, the pointer remembers the last one); the step
is skipped when one enemy is left. Space only means Strike or Dodge while an attack is in
motion, never during the menu. Logic: `Battle.manual_turns`; `step()` stops at a `hero_turn`
event, then `hero_act(id, target)`, `hero_use_item(id)`, `hero_wait()` or `hero_flee()` ends
the turn. The menu itself is presentation only (`scenes/battle/battle.gd`).
- **Key prompts (D-110):** while an attack is in motion, key caps left of the hero show what
  to press: "Space Dodge" and "Shift Hold to Block" on an enemy attack (dimmed and marked
  empty without Stamina or Guard; Shift lights up while held), "Space Strike" on the hero's
  own timed strike. Hidden in auto-battle. `hero_auto_turn()` plays the default tactic.
- **Timed strikes (D-089):** every attack the player picks waits for a gold ring that closes
  on the target, its length random per strike between `STRIKE_WINDUP_MIN` and `_MAX`
  (0.55–1.05 s, D-091), so it can't be hit by counting a fixed beat. Space as it meets the outline: within
  `perfect_strike_window` (0.02 s, D-096) **Perfect**, ×1.5 damage; within `strike_window` (0.045 s, D-096)
  **Great**, ×1.2. A press strikes at once: the ring vanishes and the attack executes, graded
  against when the ring would have closed (D-092). A miss or no press is a normal hit (with
  no press it lands once the late window has passed); only the first press counts. The
  multiplier applies to the ability's power (one press for Cleave). The bonuses are hero
  stats, `great_strike_bonus` (+20%) and `perfect_strike_bonus` (+50%); **Precision** raises
  them (D-100).
  **Precision** (combat-only, D-101) also widens both windows, only subtly: +0.00001 /
  +0.000005 s per level, ceilings 0.06 / 0.03 s. Base Great ±0.048 s and Perfect ±0.022 s
  (the playtested feel); Perfect never passes ±0.03 s. Swordplay no longer touches them. Intent
  (D-093, D-094): a Perfect is hard, not something you land every time; a Great is not much
  easier and only counts when the ring is nearly on the outline (a few pixels).
  Auto-battle strikes untimed. Logic: `outgoing`, `begin_strike(now)`,
  `press_strike(now)`, `update(now)`; the balance bot times strikes at `bot_reaction`.
- **Attack:** single target, power 1.0, free.
- **Flurry** (Swordplay 1, D-200): 2 Focus, **3 hits** at power 0.6, each its own timed strike.
  The rings come back to back and close **1.75× faster** (`AbilityDef.ring_speed`); gold pips
  under the target show the rings still to come. If the target falls, the rest go to the weakest.
  Its second hit cracks a shell (below).
- **Cleave** (Swordplay 100): 2 Focus, every enemy at power 0.7, timeline cost 130. Its strike shows a ring
  on every living enemy, closing together (one press grades them all), so it reads as hitting all.
- **Power Strike** (Swordplay 500, D-200): 2 Focus, power 2.0. **Interrupts:** a hit on an enemy
  winding up a heavy attack breaks it off (the attack is lost, Winding Up cleared). Nothing else:
  no delay. Until it arrives, Dodge and Block are the answer to heavy attacks.
- **Default tactic (auto-battle, D-190, D-200):** as Focus allows, Flurry an enemy with its
  shell up (Power Strike it if there's no Flurry), else Power Strike an enemy winding up, else
  Cleave 2+ enemies, else Power Strike or Flurry a lone one, else Attack. Targets: the shell or
  the windup for those, otherwise an enemy the action surely kills within two goes (D-207: the
  fewest goes at the low end of the damage spread, then the highest ATK), then a summoner, then
  the weakest enemy without a shell.
  Off manual, each of Flurry's hits is timed on its own by the bot.
- Enemies have their own attacks, each tagged with a **type**: `weapon`, `natural`
  (claws, bites) or `magic`. Traits care about this.

### Damage (scales to huge numbers)
```
damage = ATK × power × ATK / (ATK + DEF) × random(0.75, 1.25)
timed strike (hero only): damage × (1 + great_strike_bonus | perfect_strike_bonus)
```
Ratio-based, so it behaves the same at 10 ATK and at 10 million ATK. Disgaea-style
escalation doesn't break the maths. Placeholder.

**Luck (D-051):** damage rolls ±25%, so fights near the hero's limit can go either way
instead of being a hard pass/fail line. **No critical hits (D-100):** the crit roll was the
last passive chance (D-083 removed dodge and parry chances). The hero's damage spikes are
timed strikes; enemies' are their telegraphed heavy attacks.

**Physical and magic (D-052, D-053):** WEAPON and NATURAL attacks use ATK vs DEF; MAGIC
attacks use MATK vs MDEF (same formula). Magic also can't be dodged. Elements are separate
from this: a fire sword hits physically, a fire spell magically, and fire_resist reduces both.
Magic arrives in a later area with its own skills to train: until then the hero has
MATK 0 and MDEF 5 (placeholder), and no sample enemy casts (Ember Breath and Quake are
NATURAL attacks now).

### Reactions: Dodge and Block (D-081, D-083)
The hero has **no passive dodge or parry chance.** Every enemy attack on the hero is
telegraphed, and the player reacts. Full design: [combat-rework.md](combat-rework.md).
- **The ring:** the attack is named in the log, and a ring closes on the hero over the
  attack's `windup` (default 1.0 s, real time at any battle speed). The hit lands when it
  closes. Late presses count up to the window's width after the impact.
- **Dodge** (Space, 1 **Stamina**): pressed within `dodge_window` of the impact (0.13 s base, was 0.188 until D-214,
  +0.000044 s per **Footwork** level (Evasion's until D-185), cap 0.19 s (was 0.27); D-098, D-101: it widens
  only barely, so dodging stays a skill check), the attack misses. Outside it the dodge fails ("Mistimed!") and the hit lands in full; there's no second
  try. Magic can't be dodged (no Stamina spent).
- **Magic attacks (D-215):** enemies use them from stage 4 (the shard and sigil attacks). They
  use the attacker's `matk` against the hero's `mdef` (5 base, grown by **Warding**, D-216).
  A block works on them; a perfect block (D-218) stops more and gives Steady Guard's Focus as
  on a physical attack, but never Ripostes: there's no counter to a spell. The tell:
  a violet ring with glyphs riding it, "(Magic)" after the attack's name in the log, and the
  Dodge hint reading "Can't Dodge Magic". Stage 4's loop: the shards can't be dodged and bleed
  through a block, and bleeding makes every dodge cost HP, so you block.
- **Block** (hold Shift, 1 **Guard**): held at the impact, damage × (1 − `block_reduction`).
  Started within `perfect_block_window` (0.078 s base, +0.000021 s per **Shieldwork**
  level (Bulwark's until D-185), cap 0.11 s; D-099, D-101: it widens only barely) of the impact (just before or after): a **perfect
  block** parries any physical attack: it blocks more, not all (D-139): damage ×
  (1 − `block_reduction` × (1 + `perfect_block_bonus`)), the reduction capped at 90%
  (bonus 0.5, both TODO(tuning); 50% block → 75%). It still gives Steady Guard Focus and lets
  **Riposte** strike back. Without Guard, holding does nothing.
- Dodge is judged before Block. Stamina and Guard come back slowly (D-136): each hero turn
  adds `stamina_regen` (0.5, 1 per 2 turns; 0.34 until D-189) and `guard_regen` (0.5, 1 per 2 turns),
  both TODO(tuning). They're fractional and their pips fill like Focus's; a press needs a
  whole point. Footwork and Shieldwork ranks add +0.05 each (D-137). Fights start with
  `stamina_start` 2 (full, D-189: stage 2 teaches dodging) and `guard_start` 1 (D-138),
  TODO(tuning), up to the max (2).
- **Auto-battle** (Q, kept for the session): attacks land at once with no reaction. Skipping
  to the end (Tab) does the same for the rest of the fight.
- Logic: `Battle.manual_reactions`. `step()` stops at an `incoming` event; the scene calls
  `begin_incoming(now)`, `press_dodge(now)`, `set_block(held, now)` and `update(now)`.
  Off-manual, `bot_reaction` (0–1) plays a reacting bot for the balance script.
- Enemies keep their passive `dodge_chance` / `parry_chance` (dodge → parry → hit).
- **Fast-forward was removed (D-105).** Easy random fights resolved on the map (D-082, D-087)
  felt bad in playtesting. To skip fights, sneak (D-104).
- Placeholder motion (scene only): the hero hops back with afterimages the moment a Dodge
  spends Stamina (so an early press visibly leaves the hero exposed), attackers lunge when
  their hit resolves, hit units recoil, blocks brace, and a perfect block bursts a gold ring.

### Tactics
An ordered list of rules: the first one whose condition holds is used.
```
1. If 2+ enemies         → Cleave
2. If an enemy < 30% HP  → Attack (that enemy)
3. Always                → Attack (lowest HP)
```
Conditions: enemy count, own HP %, target HP %. Targets: lowest HP, highest ATK,
first. **Rough version:** a fixed default set. The tactics editor comes later.

### Focus
**Revised (D-060):** Focus comes from three hero stats: `focus_regen` (added each hero
turn, base 0.5), `focus_start` (at the start of a fight, base 0) and `focus_max` (whole
points, base 3). Taking hits no longer gives Focus. Focus is fractional and pips fill
partway; actions cost whole points. Spending Focus trains **Composure** (below).
(Before D-060: +1 per hero turn and +1 per hit taken, max 3, which made Focus attacks spammable.)
**Steady Guard (Shieldwork 50, D-079):** each parry adds the `parry_focus` stat (+0.25) to Focus.
**Recovery (Endurance 50, D-079):** after a won fight the hero heals `victory_heal` (5%) of
max HP, logged as "Recovery: +N HP.".
Focus is spent on the hero's own turn (D-088): an ability costs its `focus_cost`. (Before
D-088 it triggered an ability at once, outside the timeline.)

### Fleeing (D-062)
Choose Flee from the command menu (D-109); the attempt is the hero's turn. Chance = 50% × hero SPD / SPD of the fastest enemy still standing,
clamped to 10–95% (same SPD 50%, twice as fast 95%). A failed attempt spends the turn.
A successful one ends the fight: no rewards, but the skill XP the fight taught is kept
(D-103; only lost fights teach nothing). **Escape Artist** multiplies the chance before the
clamp;
on the map nothing is recorded, the enemy stays, the hero keeps HP and position, and
random encounters get their grace steps again. **Guardian fights can't be fled** (D-063). Numbers TODO(tuning).

### Battle Experience (removed, D-185)
It was the grinding path (combat XP from enemies, +2 ATK, +1 DEF, +10 HP per level, D-117). The
skills learned by doing are the grinding now. `EnemyDef.xp` is unused since.

### Combat-only skills and learning by doing (D-030, D-031)
Same skill system (uncapped levels, effects, D-047), but XP comes from **combat events**.
**Won and fled fights teach; lost fights don't (D-065, D-103):** XP rolled during a fight
is held and given when you win or escape, with the discovery and level-up messages. A lost
fight gives no skill XP, so mid-fight level-ups don't happen.
Each combat-only skill lists **XP triggers**:
```
trigger = <event> [filter] → chance, xp
```
| Skill | Trigger (placeholder numbers) | Grants |
|---|---|---|
| **Precision** | `struck_great` → 100%, 3 XP; `struck_perfect` → 100%, 9 XP (D-100); `struck_missed` (a mistimed press) → 100%, 1 XP (D-101) | +`great_strike_bonus` 0.00048 and +`perfect_strike_bonus` 0.0012 per level (Perfect ×1.9 at 250, ×3.4 at 1000); strike windows +0.00001 / +0.000005 s per level (D-101) |
| **Swordplay** (D-185) | `dealt_damage` → 100%, 8 XP × the hit's size measured against the **hero's** max HP (like a hit taken) | +ATK 0.075/level; Power Strike, Cleave (usable once Focus opens) |
| **Footwork** (D-185, absorbs Evasion) | `dodged` → 100%, 6 XP; `dodge_failed` → 100%, 2 XP; `kept_up` (a hit landed on a faster enemy) → 30%, 10 XP | +SPD, Stamina milestones, +`dodge_window` 0.000044 s/level |
| **Shieldwork** (D-185, absorbs Bulwark) | `parried` (perfect block) → 100%, 6 XP; `blocked` → 100%, 2 XP | Guard, block reduction, +`perfect_block_window` 0.000021 s/level |
| **Endurance** | `took_damage` → 100% (30% until the arc 1 playtest), 25 XP × the hit's size (damage as % of the hero's max HP) | +HP; +0.05 DEF/level (D-185, TODO(tuning)) |
| **Beast / Plant / Ooze / Construct Slayer** (D-103) | `defeated` an enemy of that family → 100%, 5 XP × its size (max HP vs the hero's, 0.5–5) | +`<family>_slayer`: +0.2% damage to that family per level, linear, uncapped |
| **Field Medicine** (D-103) | `healed` with an item in a fight → 100%, 6 XP × the heal's size | +`item_heal_bonus` 0.2% per level; applies in and out of fights |
| **Escape Artist** (D-103) | `fled` → 100%, 6 XP; `flee_failed` → 100%, 2 XP | +`flee_bonus` 0.2% per level, multiplies the flee chance before the clamp |
| **Fire / Poison Resistance** | `took_damage` of that type → 40%, 30 XP, scaled the same way | +`<type>_resist`, linear (D-102) |
| **Slash / Pierce / Blunt Resistance** | `took_damage` of that type → 40%, 7.5 XP (D-102) | +`<type>_resist`, diminishing toward 50% |
| **Battle Sense** | `won_fight` → 100%, more XP for harder fights | Focus gain, later starting Focus |

- **Events** the combat system emits: `took_damage` (with element and attack type),
  `dealt_damage`, `dodged`, `parried`, `survived_low_hp`, `won_fight`, `used_ability`.
- **Bigger moments teach more:** XP scales with significance (a hit that takes
  40% of your HP teaches more than a scratch). That makes risky fights worthwhile.
- **Discovery:** combat-only skills start **unknown** and don't appear on the status
  screen. The first time one gains XP it's revealed ("Your skin hardens against
  the flames... *Fire Resistance* discovered!"). This adds to the mystery: there
  are always skills you haven't found yet.
- No caps (D-047). The guardians' training multiplier doesn't apply to these skills: how
  often their events happen is their pacing. Shrines and a skill's own `xp_multiplier` do.
- A `source` field on `SkillDef` (training / combat) keeps the two kinds apart, and
  `xp_triggers` is just more data on the skill.

### Damage types and resistances (D-102)
Every attack has two separate properties:
- **Delivery** (`AttackDef.type`: weapon, natural, magic) decides how you react: magic can't
  be dodged, and only physical attacks can be perfect-blocked.
- **Damage type** (`damage_type`, exactly one) decides what resists it. The list lives in
  `DamageTypes` (`game/systems/combat/damage_types.gd`):
  - **Physical:** slash, pierce, blunt.
  - **Elements:** fire and poison (region 1); frost, lightning and arcane (region 2, with
    magic); shadow and radiant later. More can be added as needed.

The hero's weapon sets the hero's damage type (unarmed and untyped weapons hit blunt).
Resistances are `<type>_resist` stats, fed by skills and gear through the modifier pipeline:
```
damage × (1 − resist)        # resist 0.3 = 30% less of that damage type
```
- **Below 0** is a weakness (more damage).
- **Above 100%:** an **element** is absorbed and heals, for the hero and enemies alike. It must
  be very rare (D-038, see `items.md`).
- **Physical resist never absorbs:** above 100% it counts as 100%.

Each damage type has a hidden **resistance skill**, learned by taking that damage (below).
**Physical resistances are deliberately weaker** (D-102): physical damage already has DEF,
dodging and blocking against it, while magic can't be dodged or perfect-blocked.

| | Physical (Slash, Pierce, Blunt Resistance) | Elements (Fire, Poison Resistance) |
|---|---|---|
| Hero ceiling | 50% | none, can absorb past 100% |
| Growth | diminishing: 50% × x / (x + 1000), x = level × rank bonus | linear, 0.0621% per level |
| Learning | `took_damage` of that type → 40%, 7.5 XP | `took_damage` of that type → 40%, 30 XP |
| Level 250 / 1000 | 12.5% / 30.8% | 20.7% / 100% |

**Enemy families (D-103):** each enemy has one `family` (`EnemyDef.family`): beast, plant, ooze
or construct; more come with later regions. Slayer skills deal more damage to a family.

**Enemy weaknesses (D-112):** enemies resist in named tiers, set as their `<type>_resist`
stat (`DamageTypes`): **Weak** −0.5 (×1.5 damage), **Resist** 0.5 (×0.5), **Immune** 1.0 (no
damage), **Absorb** 1.5 (heals half; elements only). The data test enforces the tiers.
- **Feedback:** the hero's typed hits on an enemy carry the tier: a popup ("WEAK!", "Resisted",
  "Immune", "Absorbed") and a log note.
- **Knowledge:** the first hit of a type on an enemy reveals that type's tier, saved in
  WorldState flags (`EnemyKnowledge`). Known weaknesses and resistances show right of the
  enemy ("Weak: Fire   Resists: Blunt"). Insight could later reveal them before the first hit.
- **Switching weapons mid-fight** was removed with gear (D-118). The hero's fixed sword hits slash.

### HP and defeat
- **HP carries over between fights.** Inns restore it, which gives towns and inns a purpose.
- **Defeat:** you wake at the last inn you visited with full HP and lose 10% of your
  carried gold. Nothing else is lost.
- **The defeat screen (D-147):** DEFEAT, then the System pulls the hero out, typed in line by
  line: "Vital signs failing." / "Hostile integrity: 25%." (the enemies' HP left, D-153) /
  "Candidate preserved." / "Returning <name> to the Threshold."
  (placeholder wording, a quiet hint that the System is using the hero, D-122). No enemy HP and no
  XP bars: a lost fight teaches nothing (D-107). Space skips the typing.
  Superseded (D-051): the screen used to show each enemy's HP left and the best try. Best tries
  are still recorded (`WorldState.best_tries`, saved) but not shown.

### Enemies as data
`EnemyDef` resources (`data/enemies/<id>.tres`): name, stats (`hp`, `atk`, `def`, `spd`
required; optional `dodge_chance`, `<element>_resist`, ...), attacks (`AttackDef`: name,
type, element, power, `windup`, `heavy`, `hits`), XP and a gold range. Drops come with items.
- Map `enemy` markers can list a group: `1 = enemy slime slime`.
- Random encounters pick a group from the tile's encounter table (D-054, see exploration.md).
- **Summons (D-058):** `summon_id`, `summon_count`, `summon_at` (HP shares, e.g. `[0.6, 0.3]`).
- **Mixed combos (D-219):** `AttackDef.sequence`, one sub-attack per hit, each with its own type,
  power, status and windup. The log names each hit ("Stone Warden's Verdict: Shard! (Magic)"),
  and its ring and the Dodge hint follow the hit on its way.
- **Phases (D-219):** `EnemyDef.phases`, a list of `EnemyPhase` (highest `at` first). When the
  enemy's HP first drops to a phase's share, it announces it (log, and a "PHASE n" banner), drops
  any wound-up heavy attack, and from then on picks from the phase's `attacks` (a phase with
  none keeps the last), takes its `shell_reduction` (0 shatters the shell), calls in its summon
  at once and gains `spd_bonus`. One big hit can pass several phases; each runs in order.
  Phased enemies show cracks from their second phase, glowing in their third.
  The first time the enemy's HP is at or below each share, its next turn calls in
  `summon_count` of `summon_id` instead of attacking. They join the timeline a normal
  turn later and must be beaten too. (The Rootwarden used it before D-183.)
  **Summoners (D-190):** `summon_every` > 0 also summons on its first turn and every that many
  of its own turns after, while fewer than `summon_cap` of `summon_id` stand. The Rotcaller and
  the Blightmother use it; the auto tactic hits summoners first.
- **Attack patterns (D-081, step 2):** elites and guardians only. Normal enemies have plain attacks.
  - **Heavy** (`heavy = true`): the turn it's picked, the enemy winds up ("gathers itself for
    …", a red **!** on its next turn in the turn order and over it). Its next turn is that
    attack, with a big red ring.
  - **Combo** (`hits = 3`): one turn, several hits; each has its own ring (`windup` per hit)
    and its own reaction. In manual mode each ring starts as the last one closes.
    **Combos are Dodge's counterweight (D-196):** every hit needs its own dodge and its own
    Stamina, so a combo drains a pool a single attack can't. Keep using them wherever Dodge is
    strong.
  - **Delayed:** just a long `windup` (1.8 s), to catch early presses.
- **Statuses** (`Combatant.statuses`, id → turns left, -1 = until removed; shown as tags
  under the name):
  - **Winding up**: holds the heavy attack.
  - *(Staggered, from Power Strike, was removed by D-200: Power Strike interrupts instead.)*
  - **Shelled** (`shell_reduction`, e.g. 0.75): takes 25% damage until it's cracked by a hit of
    power ≥ 2 (`SHELL_BREAK_POWER`, e.g. Power Strike), any **Perfect** timed strike (D-142), or
    the **second hit on it in one hero action** (`SHELL_BREAK_HITS`, D-200: Flurry). The
    cracking hit lands in full. **Cracked** lasts
    `shell_crack_turns` (2) of its turns, then the shell grows back.
  - **Enraged** (`enrage_at`): when HP first drops to that share, SPD × (1 + `enrage_spd`),
    as a `status:enraged` stat modifier.
- **Ground rules for new statuses (D-202):** at most one new status per stage, tied to what
  that stage teaches; each has an answer and a skill (damage ones train their resistance, the
  others a tolerance skill learned by suffering them); **mastery inverts** a status (past 100%,
  it becomes its opposite: poison heals, Slowed hastes).
- **Lingering statuses (D-201)** (`StatusDef`, `data/statuses/<id>.tres`; on a unit as
  `Combatant.afflictions`, id → each stack's turns left). An attack with `inflicts` leaves one
  on the hero with every hit that isn't dodged: **a dodge avoids it, a block lessens the hit but
  not the status** (Perfect blocks too: no timing rewards). The rules:
  - **Every status is a lesson.** Its damage is typed (`damage_type`): the matching resistance
    lessens it, and taking it trains that resistance like any hit (`took_damage`). Past 100%
    an element heals instead (D-038): enough Poison Resistance and poison is food.
  - **Absurd both ways:** stacks are uncapped.
  - **Each asks a different answer.** **They end with the fight** (a new `Combatant` each fight).
  - Damage is a share of the unit's max HP, so it scales at any size. Ticks come at the **start**
    of the unit's own turn, before it acts (D-204); a tick that kills ends the turn there.

  | Status | Type | Effect (TODO(tuning)) | Answer | Where |
  |---|---|---|---|---|
  | **Poisoned** | poison | 1% max HP per stack per turn; each hit adds a stack lasting 3 turns | Dodge, kill the source, Poison Resistance | Hollowmere: Spore Bite, Spore Lash, the Blightmother's Thorn Lash |
  | **Burning** | fire | 4% max HP per turn for 3 turns; doesn't stack, a new burn refreshes it | **Wait puts it out** (the menu shows Wait as "Put Out Flames") | Ember Caves: Ember Breath, Cinder Breath |
  | **Bleeding** | slash | 2% max HP per stack on every dodge attempt, 3 turns (4% made reacting worse than standing still, D-210) | Block or tank instead of dodging | The Pillar's constructs and the Stone Warden's Shard Rain (D-210) |
  | **Sundered** (D-202) | none | Every block costs 1 more Guard, 3 turns, refreshes. The Block prompt reads "Hold to Block: 2 Guard". **Unyielding** (D-209) cuts the extra cost by its `sundered_tolerance` share; past 100% a block costs less than 1 | Dodge the sundering attack | The Stone Warden's Stone Sword |

  The default tactic Waits out a burn with 2+ turns left once below half HP (waiting every
  time would never attack against bats that burn each turn). The hero's statuses show as
  coloured tags above the hero ("Poisoned ×3"); ticks pop up as numbers, tint the unit in the
  status's colour and play a short effect (poison bubbles rising, flames licking up, blood drops
  spraying; placeholder art). To keep the stages'
  win rates, the hits that carry a status were weakened (the status is the threat now): Spore
  Bite and Spore Lash 1.0 → 0.7, Thorn Lash 0.6 → 0.4, Ember Breath 1.2 → 0.75, Cinder Breath
  2.0 → 1.3, and the Blightmother's HP 520 → 470 (450 since D-204; 750 with ATK 32 since D-208).

### How the rough slice plays
- Exploration hands the fight to the battle scene (`Game.pending_fight`), which
  returns `Game.fight_result` ({won, gold}). Exploration then calls `Explorer.resolve_fight`.
- Battle keys: the command menu (W/S, Space/Enter, Esc), **Q** auto-battle, **Tab** skip to the end.
- **Speed (D-205):** a fight you play runs at x1, with no speed control. Auto-battle runs at
  x2; **E** toggles x2/x4 (shown only in auto), remembered for the session (`Game.auto_fast`).
- The result screen animates every XP bar that moved (all skills, Battle Experience first): see [xp-gain-screen.md](xp-gain-screen.md) (D-048).
- Rough balance: an untrained hero loses to the Stone Warden. Since D-047, about Swordplay 60 and
  hero Lv 2 beat it (measured, see [../balance.md](../balance.md)). The sample areas are not tuned.

### Presentation (rough)
Side view: hero on the left, enemies on the right, HP bars, the turn timeline
across the top, and a combat log. Auto-battle at x2 or x4 (D-205). Tab resolves the rest instantly.

- **The line-up (D-206, D-213):** enemies stand in a column, or two staggered columns at five
  or more. A defeated enemy fades out (greys, shrinks and sinks over 0.5 s) and leaves; the rest
  glide into a new line-up, so summons and swarms have room.

### Rough M1 slice (breadth first, D-021)
1. Timeline, Attack and Cleave, and the Dodge / Parry / Riposte traits.
2. Enemies: slime, bat, wolf (weapon-less), and the stone warden guardian. Groups of 1–3.
3. Fixed default tactics, plus Focus via number keys.
4. Gold and hero XP/levels as rewards. Guardians multiply training XP (D-047).
5. HP persists, inns heal, defeat sends you to the inn.
6. Learning by doing: Endurance and Fire Resistance, discovered in combat. Add a
   fire-breathing enemy to the cave (e.g. an ember bat) so fire damage exists.

## Playtest log

- **2026-12-12 (D-104):** Auto-defeating easy enemies (fast-forward) doesn't feel good. It
  was removed; sneaking replaces it (D-105).
- **2026-12-12 (D-103):** Slayer skills per enemy family, Field Medicine, Escape Artist; fled
  fights now teach (lost fights still don't).
- **2026-12-12 (D-102):** Damage types. Each attack has a delivery and a damage type; each
  type has a resistance skill. Physical ones are weaker (50% cap, diminishing, no absorbing,
  slower learning).
- **2026-12-12 (D-101):** Timing windows move to the combat skills (Evasion, Bulwark,
  Precision); training skills give raw power. Parry renamed Shieldwork.
- **2026-12-12 (D-100):** Crits removed now that Great/Perfect strikes exist; Precision
  (learned by timed strikes) raises the strike bonuses instead.
- **2026-12-12 (D-098):** Parry should barely widen the perfect-block window too (D-099).
- **2026-12-12 (D-097):** Footwork should widen the dodge window only subtly, like Swordplay
  and the strike windows (D-098).
- **2026-12-12 (D-096):** The dodge window should be a little longer, about 15% (D-097).
- **2026-12-12 (D-095):** These timings feel right against the Rootwarden (Swordplay 250).
  Swordplay's effect on them should be really subtle: Perfects must never feel easy (D-096).
- **2026-12-12 (D-094):** "Good" renamed **Great** (D-095): it's still an impressive press.
- **2026-12-12 (D-093):** "Exactly what I wanted" for Perfect timing. Good still too easy:
  a clear miss counted. Good narrowed to about twice the Perfect window (D-094).
- **2026-12-12 (D-092):** Still a bit too easy. A Perfect should be pretty difficult and
  not landable every time; a Good should be missable. Both windows narrowed (D-093).
- **2026-12-12 (D-091):** The attack should fire the moment Space is pressed, not when the
  ring closes. Perfects still too easy. Both changed in D-092.
- **2026-12-12 (D-090):** Still a Perfect on almost every attack at Swordplay 250: with a fixed
  0.8 s ring it's a beat to count, not a ring to read. Ring length now varies (D-091).
- **2026-12-12 (timed strikes, D-089):** Timing on the basic Attack feels good; keep it.
  Perfects were too easy (±0.1 s at Swordplay 250), so the window was tightened (D-090).
- **2026-12-12 (turn-based, D-088):** "Turn-based feels a lot better than the autobattle we
  had before." Steps 2–3 on the old auto timeline had felt overwhelming.
- **2026-12-12 (combat rework step 1):** The dodge window feels good. Placeholder motion
  (dodge hop, lunges) helped a lot. Auto-battle and speed moved off WASD (D-085).
- **2026-12-09 (rough slice):** "A good start." The hybrid auto/manual battle works:
  Focus turned out more interesting than expected. Keep it central as combat grows.
- **2026-12-09:** The user really likes randomly discovering a rare skill while exploring.
  Idea for later: rare-to-unlock skills that level fast once found (see open questions).

## Open questions

- Items and equipment in combat (potions, weapons that change attack type)? Probably a later milestone.
- Is fleeing allowed?
