# Combat rework (M2): read, react, plan

**Status:** Steps 1–3 built (2026-12-12). Step 3 (fast-forward) was removed again in D-105. Since D-101 the Parry skill is **Shieldwork**, and
the timing windows come from combat skills (Evasion, Bulwark, Precision), not Footwork/Parry. Step 1 playtested (dodge window feels good).
Playtest of steps 2–3: too much happening at once, so hero turns became turn-based (D-088).
Steps 4–5 designed (D-081 to D-083). Rules as built: [combat.md](combat.md). Changes [combat.md](combat.md) once agreed. The auto-battle + Focus core
(D-014, D-029) stays.

## Why combat feels flat

- **There's almost nothing to decide.** For most of region 1 the hero has Attack, and Focus only
  makes it happen sooner. Cleave arrives at Swordplay 250, right at the boss (D-080).
- **There's nothing to react to.** Enemies attack at random, and nothing warns you a big hit
  is coming.
- **Enemies all play alike,** and the visible turn order doesn't matter.

## Agreed (D-081, D-082)

- **Manual Dodge** (Footwork) and **Block** (Parry) against incoming attacks, each with its own
  resource keyed off its skill. Dodge needs timing and avoids the hit. Block is held, reduces
  damage, and a perfect block (tighter timing than a dodge) parries.
- **Every enemy attack is telegraphed** and readable. Only elites and guardians get heavy or
  patterned attacks.
- **Focus stays offensive.**
- **Easy fights fast-forward,** and learning still happens (D-082).
- **The Parry minigame comes back into M2,** after the new combat is playtested (D-081).

The idea behind it: **player skill and grinding are two routes to the same power.** A sharp
player can beat a guardian under-leveled by reacting well, and a grinder can out-level it
until the passive numbers carry them. Training feeds both: Swinging Sandbags already teaches
"move when the ring closes", which is now literally how you dodge.

## 1. Enemy attacks become short real-time moments

Hero turns stay turn-based. When an **enemy attacks the hero:**
1. The log names the attack ("The wolf lunges at you!").
2. A **ring closes on the hero** over the attack's windup time, the same cue as Strike Calls
   and Swinging Sandbags. The fight waits for it.
3. The hit lands **when the ring closes,** and that's when Dodge and Block are judged.

- **Windup time** is per attack (data, `AttackDef.windup`): about 0.8–1.2 s, TODO(tuning).
  Speed ×2/×4 speeds up everything else, not this.
- **Several enemies** attack one after another, each with its own ring. The tension comes
  from the resource budget: which hits do you spend on?
- **Heavy and patterned attacks** (elites and guardians only):
  - **Heavy:** a windup turn first (log line, a red **!** on its next turn in the turn order),
    then a bigger hit (about 2–2.5×) with a slower, larger ring.
  - **Combo:** 2–3 quick hits in a row, each needing its own reaction.
  - **Delayed:** the ring closes slower than usual, to catch early presses.
- The logic takes explicit time for these moments (`update(now)`, like the minigames), so
  it stays testable headless.

## 2. Dodge (Footwork)

- **Press Dodge** (a key, TBD) when the ring closes.
  - **In the window** (± 0.12 s, TODO(tuning)): no damage.
  - **Outside it:** the full hit, and no second try for this attack.
- **Stamina:** each press costs 1, hit or miss. The hero has 2 at most and gets +1 back each
  hero turn (TODO(tuning)). Superseded by D-136: +0.34 per hero turn.
- **Footwork gives:** a wider window, then more max Stamina on its ranks (e.g. +1 at
  Apprentice and Adept). Light Step stays.

## 3. Block (Parry)

- **Hold Block.** If it's held when the hit lands: −50% damage (more with Parry level), and
  1 **Guard** is spent. Without Guard left, holding does nothing.
- **Perfect block:** Block **started** within ± 0.06 s of the hit (tighter than a dodge). That
  parries outright: no damage, and Riposte strikes back if unlocked.
- **Guard:** the hero has 2 at most and gets +1 back each hero turn (TODO(tuning)). Superseded
  by D-136: +0.5 per hero turn. It's only
  spent when a hit is blocked, so holding Block through a whole fight drains it on weak
  hits too. That's the cost of not paying attention.
- **Parry gives:** more reduction, then more max Guard on its ranks. Steady Guard (Focus per
  parry) and Riposte (250) stay.
- If both are pressed, Dodge is judged first.

## 4. Passive chances, auto-battle and fast-forward

- **Passive `dodge_chance` and `parry_chance` stay as the floor.** They roll as today when the
  player doesn't react (proposed: not after a failed press, which is committed). Every
  Footwork and Parry level still counts for a player who never presses.
- **Auto-battle** (a toggle, remembered): no rings or waiting. Enemy attacks resolve at once
  on the passive chances. That's the grinding mode.
- **Fast-forward (D-082):** before a random encounter, a quick auto-battle sim (a few seeds,
  like the balance script). If the hero wins every time and loses under 5% HP
  (TODO(tuning)), the fight is fast-forwarded:
  - The real fight runs on auto in logic, so every event fires and learning by doing works.
  - The map shows one line: "Wolf ×2 defeated in a flash. +12 XP, +8 gold.", plus any
    level-up lines.
  - It's never used for elites, guardians or marker fights, and an option turns it off.

## 5. Focus abilities, earlier

Focus keeps its job: offense, on your own timing. Each combat skill gives a Focus ability at
**level 1,** and more on its ranks (D-080):

| Skill | Level 1 | Apprentice (100) | Journeyman (250) |
|---|---|---|---|
| Swordplay | **Power Strike** (Focus 2: power 2.0, **staggers**) | **Cleave** (moved from 250) | *idea:* Flurry (3 hits ×0.6) |
| Footwork | (Dodge itself) | *idea:* Quick Step (Focus: your next turn comes now) | |
| Parry | (Block itself) | | Riposte (stays) |

Basic Attack stays (Focus 1: act now).

## 6. Statuses and enemy mechanics

A **status** is a named effect on a combatant with a duration in turns. Numeric statuses are
stat modifiers with a source (`status:<id>`, pipeline rule 2). Region 1 needs:

| Status | Effect |
|---|---|
| Winding up | Next turn is the heavy attack (red **!**) |
| Staggered | Pushed back on the turn order (delay +50% of a turn). Power Strike causes it, and it delays a windup too |
| Shelled | Takes 25% damage until a hit of power ≥ 2 cracks it (for 2 turns) |
| Enraged | +50% SPD below a HP share |

| Enemy | Mechanic |
|---|---|
| Slime, bat, wolf, sporeling | One plain telegraphed attack: learn the timing |
| Bristleback (common, tough) | Plain attacks, but a slower ring on its Gore |
| Shellback | **Shelled.** Power Strike cracks it |
| Alpha Wolf (elite) | **Savage Maul** (heavy). **Enraged** below 50% HP. Its pack's bites come in quick succession |
| Cinderhide (elite) | **Ember Breath** (heavy, fire). A **combo** claw. Enraged below 30% |
| Rootwarden (guardian) | **Root Slam** (heavy), a **delayed** sweep, and its summons ("The roots stir…") |

## 7. Tactics editor (later step)

D-014's planning layer: an ordered list of rules for the hero's own turns, edited from the
status screen.
- **Conditions:** enemy count, own HP %, target HP %, an enemy winding up, Focus ≥ N.
- **Actions:** Attack, unlocked abilities, a potion.
- **Targets:** lowest HP, highest ATK, the winding-up enemy, first.

Reactions stay manual (or passive on auto).

## Order of work

1. **The core:** real-time enemy attacks with the ring, Dodge + Stamina, Block + Guard,
   perfect block, the passive fallback, the auto toggle. Basic enemies get one telegraphed
   attack. Then **a playtest of the feel.**
2. Heavy, combo and delayed attacks for elites and guardians, statuses, Power Strike,
   Cleave at 100, and a balance pass.
3. Fast-forward for easy fights.
4. The Parry minigame (D-081), training the perfect-block timing.
5. The tactics editor.

## Balance

The balance script takes `--react=0,0.5,0.7,0.9`: a bot that dodges while it has Stamina, then
blocks, with each reaction well timed at that chance (30% of good blocks are perfect). 0 =
auto-battle. Step 1, 200 seeds, win% (each column a reaction model):

| Build (Lv/Swordplay/Footwork/Parry) | Rootwarden r0 / .5 / .7 / .9 | Cinderhide | Alpha pack |
|---|---|---|---|
| 8/250/150/125 | 49 / 99 / 100 / 100 | 100 / 100 / 100 / 100 | 100 all |
| 6/200/100/90 | 0 / 36 / 90 / 100 | 97 / 100 / 100 / 100 | 100 all |
| 5/170/100/90 | 0 / 7 / 65 / 100 | 6 / 98 / 100 / 100 | 100 all |
| 4/120/80/40 | 0 / 0 / 8 / 89 | 0 / 59 / 96 / 100 | 40 / 99 / 100 / 100 |
| 3/90/60/30 | 0 / 0 / 0 / 68 | 0 / 6 / 60 / 100 | 0 / 54 / 96 / 100 |

Auto-battle is weaker than before (the boss build was 63% with passive chances, now 49%), and
reacting is worth a lot: two or three builds' worth of grinding.

**After step 2** (heavy, combo and delayed attacks, shells, enrage, Cleave at 100, and the
Rootwarden's ATK 30 → 36 for CR5, D-086). The script doesn't use Focus, so Power Strike isn't
counted:

| Build | Rootwarden r0 / .5 / .7 / .9 | Cinderhide | Alpha pack |
|---|---|---|---|
| 8/250/150/125 (target) | 11 / 88 / 98 / 100 | 100 all | 100 all |
| 6/200/100/90 | 0 / 27 / 65 / 96 | 22 / 98 / 100 / 100 | 100 all |
| 5/170/100/90 | 0 / 9 / 48 / 94 | 0 / 80 / 97 / 100 | 100 all |
| 4/120/80/40 | 0 / 0 / 15 / 77 | 0 / 17 / 72 / 99 | 87 / 99 / 100 / 100 |
| 3/90/60/30 | 0 / 0 / 1 / 53 | 0 / 0 / 17 / 91 | 0 / 58 / 95 / 100 |

At the target build the guardian now needs reactions: 11% on auto, 88% when half are well
timed. The Alpha pack stays easy from level 4 up. Its "quick succession" bites aren't built.

## Interactions

- **Skills:** Footwork and Parry gain window, reduction and resource effects. New Focus
  abilities at level 1 and on ranks.
- **Learning by doing:** dodges and blocks fire `dodged` and `parried` events (training skills
  still get no combat XP, D-030). A future combat skill could be learned only from perfect
  timing: a seed for the skills discussion.
- **Minigames:** the same ring cue everywhere. Swinging Sandbags practices dodging, and the
  Parry minigame practices perfect blocks.
- **Composure:** still learned by spending Focus.

## Answers (D-083)

CR1 placeholders as proposed · CR2 yes, levels widen the windows · CR3 **no passive chances at
all**: reactions are active only, and auto-battle takes every hit · CR4 perfect blocks parry
any physical attack · CR5 winning at the target build needs decent reactions · CR6 yes ·
CR7 yes · CR8 Dodge Space, Block hold Shift.

Because of CR3, section 4's "passive floor" is gone. Auto-battle and fast-forward resolve
enemy attacks with no reaction. Fast-forward still triggers only when the hero loses under
5% HP that way. The balance script gets a **reaction model** (a chance to react well) so it
can measure builds as a player who reacts.
