# Bolt Deflection (Shieldwork)

**Status:** Rough prototype, playable (D-158, reworked in D-159). Numbers and the name are placeholders.
**Trains:** Shieldwork (block reduction, Max Guard, Riposte)
**Code:** `game/systems/minigames/bolt_deflection/` (logic), `game/scenes/minigames/bolt_deflection/` (scene)
**Data:** `game/data/minigames/bolt_deflection.tres`
**Tests:** `game/tests/systems/test_bolt_deflection_game.gd`
**Play:** the shield rack construct on the Threshold (`W`), or run the scene directly (`--autostart`, `--autoplay`, `--autofinish=<s>`).

Shared rules (endless, ramp, multiplier, score → XP) are in
[../systems/training-minigames.md](../systems/training-minigames.md). This doc covers only what's specific.

## Concept (the user's idea, D-158; direction C, D-159)

osu!-style, played with the mouse, and deliberately not Swords & Souls' shield training (a
shield circling the hero, which the first version copied). Emitters around the edge of a
construct arena fire bolts of light at three **wards** in the middle. The **shield is a free
cursor**: wherever the mouse is. Each bolt shows an **approach ring** at its intercept point,
just in front of its ward, closing as the bolt arrives. Blocking keeps the wards standing;
deflecting is how you score and recover. Deflects fly back and **crack the emitters**, a preview
of Riposte (Shieldwork 250, a counter after a perfect block).

## Rules

- **Block:** the shield (radius `shield_radius`, 46) is over a bolt's intercept point when it
  arrives. The intercept is `guard_distance` (64) in front of its ward, along the bolt's path.
  Points 5.
- **Deflect (perfect):** a block with a click from `deflect_early` (0.13 s) before the impact to
  `deflect_late` (0.08 s) after it. The approach ring closes onto a fixed target circle at the
  intercept: click when they meet. The shield is drawn under the rings so they stay visible. Points 10, counts double (D-046). The bolt flies back to its
  emitter (`return_time`, 0.35 s) and takes one of its `emitter_hp` (3) pips.
- **Cracking an emitter:** its last pip gone, it scores `points_crack` (30, a bonus outside the
  streak: `MinigameRun.add_bonus`), **mends the last broken ward**, and goes dark for
  `rekindle_time` (5 s), then comes back at full strength.
- **Early / Late:** a click within `click_reach` (0.35 s) of a bolt's impact but outside its
  deflect window only costs that bolt's deflect (it can still be blocked; its ring disappears).
- **Whiff:** a click with no bolt within `click_reach` locks clicks for `whiff_lockout` (0.35 s),
  so spamming loses deflects. The shield dims while locked. (First playtest: a slightly early
  click used to lock out the right one, so deflects seemed not to work.)
- **Ward broken:** a bolt reaches its intercept with the shield elsewhere. The ward breaks, and
  bolts already flying at it pass harmlessly. **Losing all three ends the run** and training
  starts over at tier 1. The wards are the run's lives: an exception to one life (D-073, D-159).
- Bolts come in **volleys**, `volley_gap` apart; each picks a lit emitter and a standing ward
  at random.

## Arena

Wards stand in a triangle around the arena centre (radius 130). Eight emitter slots stand on an
ellipse near the screen edge; tiers light more of them, spread out (`SLOT_ORDER`). Positions are
logic constants in `BoltDeflectionGame` (arena units = the 1280 × 720 screen).

## Difficulty (placeholder numbers, TODO(tuning))

| Tier | Interval | Travel (warning) | Emitters | Volley | New element |
|---|---|---|---|---|---|
| 1 | 1.4 s | 1.3 s | 2 | 1 | none, slow and readable |
| 2 | 1.3 s | 1.2 s | 3 | 1 | another direction |
| 3 | 1.2 s | 1.1 s | 4 | 1 | four sides |
| 4 | 1.4 s | 1.1 s | 4 | 1–2 | **pairs** 0.4 s apart |
| 5 | 1.2 s | 1.0 s | 5 | 1–2 | faster |
| 6 | 1.3 s | 1.0 s | 6 | 2–3 | **triples** 0.35 s apart |
| 7 | 1.1 s | 0.9 s | 8 | 2–3 | every emitter |
| 8+ | ×0.95 per tier | ×0.95 per tier | | | floors 0.55 s / 0.65 s |

Tiers need 8, 10, 12, 12, 14, 16 successes, then 16 each. XP = score × 0.1.

## Ideas for later (discussed, not built)

- Curving bolts, so the intercept isn't on a straight line from the emitter.
- Heavy bolts that need the button **held** through the impact (a brace).
- Wards that drift, or a fourth ward at higher tiers.
