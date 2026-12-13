# Brace Drill (Shieldwork, experiment)

**Status:** Experiment (D-161; on a beat since D-162), built to compare with Bolt Deflection. Not on the Threshold: run
the scene directly. Numbers and the name are placeholders.
**Trains:** Shieldwork (training it gives real Shieldwork XP)
**Code:** `game/systems/minigames/brace/` (logic), `game/scenes/minigames/brace/` (scene)
**Data:** `game/data/minigames/brace.tres`
**Tests:** `game/tests/systems/test_brace_game.gd`
**Play:** `./tools/godot.ps1 --path game res://scenes/minigames/brace/brace.tscn` (`--autostart`, `--autoplay`, `--autofinish=<s>`).

Shared rules (endless, one life, ramp, multiplier, score → XP) are in
[../systems/training-minigames.md](../systems/training-minigames.md).

## Concept (the user's idea)

osu!-style in **first person**: a sparring construct stands ahead and strikes at you. Each blow
flies from its hand toward a point on the screen, growing as it comes, with an approach ring
closing on the target circle where it will land. The shield follows the mouse; the button
**braces** (raises it). Brace as the ring closes, with the shield over the target.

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
- `.` a rest. A phrase starts on a beat; `rest_beats` (1) of quiet follow it.
- Example: `x.h---` = a tap on the beat, then a heavy blow on the next beat held for 1.5 beats.

A phrase's blows form a **shape**, osu-style, `spacing` (150 px) apart: `line` (stepping
across), `jump` (back and forth), `triangle`, `stack` (one spot). The next phrase starts within
`phrase_jump` (260 px) of the last blow. The beat grid is built as phrases are planned, so
stomps and blows stay in step when a tier changes the tempo.

## Difficulty (placeholder numbers, TODO(tuning))

| Tier | BPM | Warning | Phrases | New element |
|---|---|---|---|---|
| 1 | 90 | 1.2 s | `x...` `x.x.` | quarter notes, jumps only |
| 2 | 90 | 1.1 s | `x.x.x...` `x.x.x.x.` | runs, lines |
| 3 | 100 | 1.05 s | `x.xx` `xx.x..` `x.x.xx..` | **eighth notes**, triangles and stacks |
| 4 | 100 | 1.0 s | adds `h---..` `x.h---` | **heavy blows** |
| 5 | 110 | 1.0 s | `s---..` `x.s---` `h---x.` … | **sweeps** |
| 6 | 110 | 0.95 s | `x.xxx.x.` `xxx.` `s---x.x.` … | longer runs, tighter shapes |
| 7 | 120 | 0.9 s | `.x.xx.x.` `xx.xx.` `h-x.s---` … | **off-beats** |
| 8+ | +6 per tier (max 170) | ×0.95 per tier (min 0.55 s) | | |

**Measured (bot, 64 s):** tier 11 and ~1,076 Shieldwork XP, several times Bolt Deflection's rate
(dense phrases mean many more blows per minute). XP per blow needs tuning if this one stays.

## Open

- Keep it, Bolt Deflection, or merge ideas (the user's call after playing both).
