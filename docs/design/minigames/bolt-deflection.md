# Bolt Deflection (Shieldwork)

**Status:** Rough prototype, playable (D-158). Numbers and the name are placeholders.
**Trains:** Shieldwork (block reduction, Max Guard, Riposte)
**Code:** `game/systems/minigames/bolt_deflection/` (logic), `game/scenes/minigames/bolt_deflection/` (scene)
**Data:** `game/data/minigames/bolt_deflection.tres`
**Tests:** `game/tests/systems/test_bolt_deflection_game.gd`
**Play:** the shield rack construct on the Threshold (`W`), or run the scene directly (`--autostart`, `--autoplay`, `--autofinish=<s>`).

Shared rules (endless, one life, ramp, multiplier, score → XP) are in
[../systems/training-minigames.md](../systems/training-minigames.md). This doc covers only what's specific.

## Concept (the user's idea, D-158)

osu!-style, played with the mouse. The construct fires bolts of light at the hero from every
side. The shield circles the hero: the mouse's angle around the hero sets where it points.
Each bolt shows an **approach ring** at the point where it will strike the shield ring, closing
as the bolt arrives. Get the shield there in time to **block**, and click as it strikes to
**deflect** (the bolt flies back). Aim and timing, where the other trainers are timing (Strike
Calls) and moving (Sandbags).

## Rules

- **Block:** the shield covers a bolt (within `shield_half_arc`, 28°) when it reaches the ring.
  Points 5.
- **Deflect (perfect):** a block with a click from `deflect_early` (0.09 s) before the impact to
  `deflect_late` (0.05 s) after it. Points 10, counts double (D-046). The click alone doesn't
  save you: the shield must be there too.
- **Whiff:** a click with no bolt in its window locks clicks for `whiff_lockout` (0.35 s), so
  spamming clicks loses deflects instead of earning them.
- **Hit:** a bolt reaches the ring with the shield elsewhere. The run ends and training starts
  over at tier 1 (one life, D-073).
- Bolts come in **volleys**: each volley turns from the last one's direction by up to
  `max_turn`; bolts inside a volley are `volley_gap` apart and turn by up to `volley_turn`.

## Difficulty (placeholder numbers, TODO(tuning))

| Tier | Interval | Travel (warning) | Turn | Volley | New element |
|---|---|---|---|---|---|
| 1 | 1.4 s | 1.2 s | 90° | 1 | none, slow and readable |
| 2 | 1.2 s | 1.1 s | 135° | 1 | wider turns |
| 3 | 1.1 s | 1.0 s | 180° | 1 | **from any side**: flick across |
| 4 | 1.3 s | 1.0 s | 180° | 1–2 | **pairs** 0.35 s apart |
| 5 | 1.1 s | 0.9 s | 180° | 1–2 | faster |
| 6 | 1.2 s | 0.9 s | 180° | 2–3 | **triples** 0.3 s apart |
| 7 | 1.0 s | 0.8 s | 180° | 2–3 | wider turns inside a volley |
| 8+ | ×0.95 per tier | ×0.95 per tier | | | floors 0.55 s / 0.6 s |

Tiers need 8, 10, 12, 12, 14, 16 successes, then 16 each. XP = score × 0.1.

## Ideas for later (discussed, not built)

- Curving bolts, so the impact point isn't simply where a bolt starts.
- Heavy bolts that need the button **held** through the impact (a brace).
- Bolts you must not block, if they can be made to read clearly.
