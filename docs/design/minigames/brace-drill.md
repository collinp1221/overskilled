# Brace Drill (Shieldwork, experiment)

**Status:** Experiment (D-161), built to compare with Bolt Deflection. Not on the Threshold: run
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

## Difficulty (placeholder numbers, TODO(tuning))

| Tier | Interval | Warning | Combo | Heavy | Sweep (of heavy) | New element |
|---|---|---|---|---|---|---|
| 1 | 1.4 s | 1.1 s | 1 | | | single blows |
| 2 | 1.2 s | 1.0 s | 1 | | | faster |
| 3 | 1.3 s | 1.0 s | 1–2 | | | **combinations** 0.4 s apart |
| 4 | 1.3 s | 1.0 s | 1–2 | 30% | | **heavy blows** |
| 5 | 1.3 s | 0.95 s | 1–2 | 35% | 60% | **sweeps** |
| 6 | 1.2 s | 0.9 s | 2–3 | 35% | 60% | longer combinations |
| 7 | 1.0 s | 0.8 s | 2–3 | 40% | 60% | faster |
| 8+ | ×0.95 per tier | ×0.95 per tier | | | | floors 0.5 s / 0.55 s |

Consecutive blows land 160–320 px apart inside the area `(300, 190)–(980, 570)`.

## Open

- Keep it, Bolt Deflection, or merge ideas (the user's call after playing both).
