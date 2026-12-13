# Brace Drill (Shieldwork)

**Status:** Prototype, Shieldwork's minigame since D-167 (it replaced Bolt Deflection). Began as an
experiment (D-161), on a beat since D-162. Numbers and the name are placeholders.
**Trains:** Shieldwork (training it gives real Shieldwork XP)
**Code:** `game/systems/minigames/brace/` (logic), `game/scenes/minigames/brace/` (scene)
**Data:** `game/data/minigames/brace.tres`
**Tests:** `game/tests/systems/test_brace_game.gd`
**Play:** the shield rack construct on the Threshold (`W`, minigame id `brace_drill`; calibration
in `data/upgrades/brace_drill.tres`), or run the scene directly:
`./tools/godot.ps1 --path game res://scenes/minigames/brace/brace.tscn` (`--autostart`, `--autoplay`, `--autofinish=<s>`).

Shared rules (endless, one life, ramp, multiplier, score → XP) are in
[../systems/training-minigames.md](../systems/training-minigames.md).

## Concept (the user's idea)

osu!-style in **first person**: a sparring construct stands ahead and strikes at you. Each blow
flies from its hand toward a point on the screen, growing as it comes, with an approach ring
closing on the target circle where it will land. The shield follows the mouse; the button
**braces** (raises it). Brace as the ring closes, with the shield over the target.

**Look:** only targets are circles. The blow in flight is a small spinning white diamond with
a trail, drawn under every target and ring, fading over the last quarter of its flight so it
never sits on its target as the ring closes (playtest: blue blows looked like targets and hid
them).

## Rules

- **Tap blows:** brace within `good_window` (0.12 s) of landing, shield within `shield_radius`
  (64) of the target: Good (5 points); within `perfect_window` (0.05 s): Perfect (10, counts
  double). A brace before landing is judged when the blow lands.
- **Heavy blows** (orange, an arc that runs down): brace on time and **hold** until the blow is
  spent (`hold_time`, 0.6 s). Letting go early (beyond `release_grace`, 0.08 s) lets it through.
  Holding to the end adds `points_hold` (5, a bonus outside the streak).
- **Sweeps** (osu's sliders): a heavy blow along a path. Hold, and keep the shield on the moving
  target (within `follow_slack` 1.35 × the radius) to the path's end.
- **A blow through ends the run** (one failure, D-073): no brace by `good_window` after it lands,
  the shield elsewhere, a let-go, or a fumble.
- **Too Early / Too Late:** a brace within `click_reach` (0.35 s) of a blow but off time fumbles
  it. A brace with no blow near locks bracing for `whiff_lockout` (0.3 s), so mashing fails.

## Rhythm (D-162)

The sparring construct **stomps a beat** (a drum, accented on each bar's first beat; it dips and
a ring runs across the floor), with a 4-beat count-in (`count_in_beats`). Blows come in
**phrases** from the tier's data, one character per half-beat:

- `x` a tap, `h` a heavy blow, `s` a sweep; each `-` after `h` or `s` holds it one half-beat more.
- `.` a rest. Phrases are written a bar (8 characters, 4 beats) long, rests included, and
  always start on a bar's first beat, the accented stomp (D-164). `rest_beats` (0) adds whole
  beats after one, padded to the bar's end.
- Example: `x.h---` = a tap on the beat, then a heavy blow on the next beat held for 1.5 beats.

A phrase's blows form a **shape**, osu-style, `spacing` (150 px) apart: `line` (stepping
across), `jump` (a zigzag that moves on), `triangle` (a step out each lap). **No two blows on
screen together land within `min_separation` (100 px)** (D-164): placements that crowd are
retried (later tries anywhere in the area), and if none fits the least crowded is used
(measured: 2 pairs in ~34,000 come to 98 px). The next phrase starts within
`phrase_jump` (260 px) of the last blow. The beat grid is built as phrases are planned, so
stomps and blows stay in step when a tier changes the tempo.

**Half-beats (D-165):** a blow landing between two stomps gets a **tick** as it lands (the
stomp's drum, higher and softer), so the half-beat is heard; and a blow landing half a beat
after the one before it is **linked to it by small arrows** under the targets (osu's follow
points), so a pair reads as one quick double before it lands. (A solid band was tried first; it
looked like a sweep's path and invited holding and dragging, D-166.) (Playtest: tier 3's 4th blow, on the "and" of
beat 3, felt out of sync.)

**After a hold (D-166):** a hold ends at least a beat before the next blow, the next phrase's
first included (`h--.x...`, not `h---x...`), so there's time to let go, press again and move.
A test checks every phrase.

**Tempo changes (D-163):** the first playtest found a sudden tempo change hard to adjust to. Now
a new tempo gets its own **count-in**: 4 stomps at it with no blows before the next phrase (the
construct says "New tempo: 110. Listen..."). And approach rings take **2 beats**
(`warning_beats`), not a fixed time, so they pulse with the stomps and shorten as the tempo
rises (1.33 s at 90 BPM, 1.0 s at 120), never under `min_warning` (0.55 s).

## Difficulty (placeholder numbers, TODO(tuning))

| Tier | BPM | Phrases | New element |
|---|---|---|---|
| 1 | 90 | `x...x...` `x.x.x...` | quarter notes, zigzags only |
| 2 | 90 | `x.x.x.x.` `x.x.x...` `x...x.x.` | runs, lines |
| 3 | 100 | `x.x.xx..` `xx..x...` `x.xxx...` | **eighth-note pairs** (on the beat), triangles |
| 4 | 100 | adds `h---x...` `x.h---..` | **heavy blows** |
| 5 | 110 | `s--.x...` `x.s---..` `h--.x.x.` … | **sweeps** |
| 6 | 110 | `x.xxx.x.` `xxx.x...` `s--.x.x.` … | longer runs, tighter shapes |
| 7 | 120 | `.x.xx.x.` `xx.xx...` `h-..s--.` … | **off-beats** |
| 8+ | +6 per tier (max 170) | | |

**Measured (perfect bot, balance script, D-167):** in line with the other minigames, about
10–20% above them. Tier 7: 36 s, 304 XP (Sandbags 274); tier 9: 51 s, 625 XP (Sandbags 555).
Left as is. Bolt Deflection was the slow one, not this.
