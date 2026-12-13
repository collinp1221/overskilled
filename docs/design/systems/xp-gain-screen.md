# XP gain screen (result screens)

**Status:** Prototype
**Code:** `game/systems/skills/xp_gain.gd`, `game/systems/skills/xp_bar_timeline.gd` (logic);
`game/scenes/common/xp_gain_view.gd`, `game/scenes/common/training_result.gd`, `game/scenes/battle/battle.gd` (presentation)
**Tests:** `game/tests/systems/test_xp_gain.gd`

## Purpose
Make getting stronger *feel* good (D-048). At the end of a training run or a fight, every
XP bar that moved fills on screen. Gaining 20 levels fills the bar 20 times. This is the
moment the game's core promise (absurd, stacking growth) pays off, so it gets juice.

## Rules
- **Two screens, one shared bar view.**
  - *Training result:* run summary (score, tier, XP × multiplier) and the trained skill's bar.
  - *Combat result:* VICTORY / DEFEAT (a defeat shows only the System's retrieval lines, D-147), gold and loot, then every skill bar that moved (Battle Experience first until it was removed, D-185), every skill that gained XP in the fight, including skills discovered
    mid-fight (they start at Lv 0). Hidden skills are not shown.
- **Which bars:** a snapshot of every skill's level/XP is taken before
  the run or fight (`XpGain.snapshot`). Afterwards, `XpGain.since` lists the bars that moved.
- **Bars fill all at once (D-111),** so the screen lasts as long as the longest bar. Fanfares
  closer than 0.12 s play once. A rank-up holds only its own bar.
- **Fitting the screen (D-111):** full rows (96 px) when they fit; otherwise compact rows
  (58 px: name, level, a thin bar, one line where milestones win over stat gains, and just
  "+N" for levels), in as many columns as it takes. `XpGainView.height_for(count, max_height)`
  gives the height; the combat result sizes its panel from it.
- **Pacing per bar** (`XpBarTimeline`, all placeholder):
  ```
  full bar i takes max(0.07, 0.5 * 0.8^i) s     # each level-up faster: a rush
  level-ups together capped at 4 s               # bars after the first 3 squeezed to fit
  final partial bar: max(0.25, 0.8 * fill) s, ease-out
  ```
  So 1 level takes about 1.2 s, 20 levels about 3 s, and 5,000 levels still about 4 s.
  Bars start 0.15 s after the screen opens (sped up after the first playtest).
- **Each level-up:** the bar flashes white, a glow swells around it, sparks fly from the
  bar's end, "Lv N" pops (scale and gold) and "+N LEVELS" counts up and grows a little.
  A bell rings, rising one step of a major pentatonic scale per level and held at the top.
  The rings are throttled so fast rushes stay readable.
- **Live effect line** under the bar: what the levels so far grant (e.g. "+1.35 SPD
  +0.54% dodge chance", Swordplay: "+0.075 ATK ..."). It counts up with the bar.
- **Milestones** crossed (ability or trait unlocks, e.g. Cleave at Swordplay 100) appear
  in gold under the bar with a fanfare when the bar reaches that level.
- A fanfare plays when a bar that gained levels finishes.
- **New skills** (discovered since the snapshot, `XpGain.discovered`, D-140): the row is
  scanned in left to right by a cyan line, gets a pulsing gold "NEW SKILL" tag after its level
  ("NEW" on compact rows) and gold corner brackets. This replaces the System Prompt in battle.
  Its discovery flavour line (`discovery_text`) fades in under the effect line, in the System's
  cyan (D-141); full rows only, and a crossed milestone takes that line instead.
- **Skip:** Space / Enter during the animation jumps every bar to its end. Pressing again
  continues (training: train again; combat: back to the map). Esc in training still leaves.

## Data
None yet. Pacing constants live in `XpBarTimeline` and the view, marked `TODO(tuning)`.
Sounds are placeholders from `SfxSynth` (`ding`, `fanfare`, `tick`).

## Interactions
- Skills (reads levels, XP, `xp_to_next`, StatGrant and unlock effects).
- Training minigames (Strike Calls, Swinging Sandbags) and the battle scene show it.

## Open questions
- **Significant levels:** built (D-078, D-079). A rank-up holds the bar, flashes, shows
  a banner and recolors the bar; every milestone with text gets a gold line. See
  `significant-levels.md`.
- Real art and audio; whether big gains get extra spectacle (screen shake, a "LEVEL
  RUSH" banner) and at what size.
- Showing XP gains elsewhere (inns, quests, items) once those give XP.
