# Training minigames

**Status:** Prototype. Shared core built. Strike Calls is a rough first pass (D-021).
**Code:** `game/systems/minigames/` (`minigame_rules.gd`, `minigame_run.gd`)
**Tests:** `game/tests/systems/test_minigame_run.gd`

## Purpose

The heart of the game (D-008). You play a minigame, and your final score becomes
skill XP (D-010). Each minigame trains one skill (maybe more later).

## Shared rules (agreed, D-018)

These apply to every training minigame unless its doc says otherwise:

- **Endless.** No timer: a run lasts until your **first** failure. **One life (D-073):** there are no lives to lose or regain.
- **Continuous sessions (D-072, like Swords & Souls):** failing doesn't end training. The
  run starts over at tier 1 (streak and multiplier reset) **at once, with no banner or
  pause**: the usual miss/hit feedback shows, then a lead-in with no calls or bags (1.2 s in Strike Calls, 2 s in Swinging Sandbags, D-075) lets
  the player get their bearings (D-074). Its XP is banked. The player trains as long as they like and
  presses Esc to finish; the skill then gets the whole session's XP at once and the result
  screen animates it (runs, best tier, total score). Logic: `TrainingSession`
  (`systems/minigames/training_session.gd`).
- **Ramps up.** It starts easy and calm, then gets faster and more intense the
  longer you last.
- **Rewards lasting longer.** Points per success grow as the run goes on
  (a multiplier or rising point values), so long runs are worth much more than short ones.
- **Final score → XP** for the skill being trained.
- **Should *feel* like training:** a dojo or training yard, with a coach, dummies, targets.
  Since D-129 the System runs it: a construct space in the void (a glowing grid floor), the
  dummy, beam and bags are dark constructs edged in light, and the coach is the construct's
  readout window. The hero is the only warm-coloured thing in it.
- **Input is chosen per minigame:** mouse, keyboard, or both.

### Shared structure (built, numbers provisional per D-020)

So every minigame plays and pays out consistently, and new ones are cheap to add:
- A common logic core: lives, score, multiplier, difficulty level, and an `ended(score)` signal.
- **Lives:** `MinigameRules` still supports several lives and regaining them
  (`starting_lives`, `max_lives`, `tiers_per_life`), but every minigame uses 1 life and no
  regains (D-073). The HUD hides lives when there's only one.
  Each minigame supplies only its own gameplay and difficulty curve.
- **Multiplier** grows with a streak of clean hits, and a miss resets it
  (proposed). Alternative: it grows with time survived and a miss doesn't reset it.
- **Perfects count double** (D-046): a perfect hit (Strike Calls' Perfect, Sandbags' close
  call) adds 2 to the streak and 2 toward the next tier (`MinigameRules.perfect_weight`,
  placeholder). Clean play climbs the multiplier and the tiers twice as fast.
- **Difficulty tier** rises after a per-tier number of successes (a list, so early tiers can be short). Each tier speeds things up and/or
  introduces a new element, so ramp-ups feel like "level ups" within a run.
- **XP = final score × a per-minigame rate** (placeholder). Because the
  multiplier ramps, XP grows faster than linearly with run length.

## Minigame roster

| Minigame | Skill | Status | Doc |
|---|---|---|---|
| Strike Calls | Swordplay | Rough prototype (D-021) | [../minigames/strike-calls.md](../minigames/strike-calls.md) |
| Swinging Sandbags | Footwork | Rough prototype (D-042, D-043): dodging waves | [../minigames/swinging-sandbags.md](../minigames/swinging-sandbags.md) |
| Bolt Deflection | Shieldwork | Rough prototype (D-158 to D-160): free shield guards three wards, click every bolt to deflect it |
| Brace Drill | Shieldwork | Experiment (D-161, D-162), not on the Threshold: first person, brace blows osu-style on the construct's beat, hold heavy ones, follow sweeps | [../minigames/bolt-deflection.md](../minigames/bolt-deflection.md) |

## Original Swordplay ideas (2026-12-09)

### A. Strike Calls (rhythm, keyboard or mouse)
A training dummy in the yard, with a coach beating a drum. On each beat a spot on
the dummy lights up (high, low, left, right, centre), and you strike it on the beat.
- **Ramp:** the drum tempo rises. New elements over time: double strikes,
  held strikes, combos called in advance, and *feints* (red marks you must NOT hit).
- **Fail:** wrong spot, off-beat, or hitting a feint.
- **Feel:** closest to the Swords & Souls feel, but it's about reading the call
  and keeping the rhythm, not directional apples. The drum makes the speed-up felt.

### B. Straw Cutting (precision slashing, mouse)
Straw rolls and bamboo are tossed into the air. Each shows a cut line, and you
slash along it with a mouse drag before it lands.
- **Ramp:** more items at once, faster tosses, thinner targets, cut lines shown only briefly.
- **Fail:** a miss, or a cut far off the line. Bonus for near-perfect angles.
- **Feel:** satisfying swipes. Skill comes from precision more than rhythm.

### C. Swinging Sandbags (timing, keyboard lanes)
Sandbags on ropes swing toward you from several lanes. Strike each one at the
bottom of its arc. Too early or too late, and it knocks you back.
- **Ramp:** more lanes active, faster swings, bags at different rope lengths (different periods).
- **Fail:** getting hit. Bonus for perfect timing.
- **Feel:** predictable arcs you learn to read, with the yard filling up as it ramps.
  (Arguably a better fit for **Parry** or **Footwork**.)

### D. Training Master (call and response, keyboard)
The master performs a short sequence of strikes, and you repeat it.
Sequences get longer and faster.
- **Feel:** memory more than intensity, so a weaker fit for "fast-paced". It might suit a later skill.

Ideas not used for Swordplay can serve other skills.

## Open questions

- Multiplier rule: streak-based (miss resets) or time-based?
- Does the trained skill's level change the minigame (e.g. slightly wider timing
  windows), or is the minigame purely player skill?
- Per-minigame high scores / records, and a reward for beating them?

## Result screen
The result panel animates the trained skill's XP bar, one fill per level: see
[xp-gain-screen.md](xp-gain-screen.md) (D-048).
