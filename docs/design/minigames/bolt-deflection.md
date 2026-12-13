# Bolt Deflection (Shieldwork, retired)

**Status:** Retired (D-167): Brace Drill replaced it as Shieldwork's minigame, and its code, data and
tests were removed (in git history before D-167). Kept as a record. It was a rough prototype
(D-158, reworked in D-159 and D-160).
**Trains:** Shieldwork (block reduction, Max Guard, Riposte)
**Code:** `game/systems/minigames/bolt_deflection/` (logic), `game/scenes/minigames/bolt_deflection/` (scene)
**Data:** `game/data/minigames/bolt_deflection.tres`
**Tests:** `game/tests/systems/test_bolt_deflection_game.gd`
**Play:** the shield rack construct on the Threshold (`W`), or run the scene directly (`--autostart`, `--autoplay`, `--autofinish=<s>`).

Shared rules (endless, one life, ramp, multiplier, score → XP) are in
[../systems/training-minigames.md](../systems/training-minigames.md). This doc covers only what's specific.

## Concept (the user's idea, D-158; direction C, D-159)

osu!-style, played with the mouse, and deliberately not Swords & Souls' shield training (a
shield circling the hero, which the first version copied). Emitters around the edge of a
construct arena fire bolts of light at three **wards** in the middle. The **shield is a free
cursor**: wherever the mouse is. Each bolt shows an **approach ring** at its intercept point,
just in front of its ward, closing as the bolt arrives. Every bolt must be deflected with a
click, and deflects fly back and **crack the emitters**, a preview
of Riposte (Shieldwork 250, a counter after a perfect block).

## Rules (D-160)

- **Every bolt needs a click.** The shield (radius `shield_radius`, 46) must be over a bolt's
  intercept point when it arrives (`guard_distance`, 64, in front of its ward), and you click as
  its approach ring meets the target circle:
  - **Perfect deflect:** a click within `perfect_window` (0.05 s) of the impact. Points 10,
    counts double (D-046).
  - **Deflect:** a click within `good_window` (0.12 s). Points 5.
  - A click before the impact is judged when the bolt arrives (the shield is checked then); a
    click after it, at once.
- **Ward broken, run over:** a bolt gets through if the shield is elsewhere at impact, nobody
  clicks within `good_window`, or the click was mistimed. Its ward breaks and training starts
  over at tier 1. One failure, like the other trainers (D-073).
- **Too Early / Too Late:** a click within `click_reach` (0.35 s) of a bolt's impact but outside
  `good_window` fumbles that bolt (its ring turns red): it will get through.
- **Whiff:** a click with no bolt within `click_reach` locks clicks for `whiff_lockout` (0.3 s),
  so mashing doesn't pay. The shield dims while locked.
- **Emitters:** every deflect flies back (`return_time`, 0.35 s) and takes one of its emitter's
  `emitter_hp` (5) pips. The last one cracks it: `points_crack` (30, a bonus outside the streak,
  `MinigameRun.add_bonus`), and it goes dark for `rekindle_time` (5 s), one direction fewer to
  cover, then comes back at full strength.
- Bolts come in **volleys**, `volley_gap` apart; each picks a lit emitter and a ward at random.

**History:** the first playtest (D-159's rules) had blocks without a click and three wards as
lives that cracked emitters mended: too hard to lose, out of line with the other trainers, and
clicking felt optional. A slightly early click also used to lock out the right one.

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
