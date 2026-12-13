# Perception (field skill) and hidden things

**Status:** Prototype (agreed 2026-12-10, D-077; built the same day)
**Code:** `game/systems/exploration/explorer.gd` (`_notice`, `_learn`), `map_marker.gd` (`hidden_level`), `game/data/skills/perception.tres`
**Tests:** `game/tests/systems/test_explorer.gd`

## Purpose

M2's one field skill (D-055 Q6). It does two jobs:

1. **Replaces searching.** The user didn't like pressing F next to every suspicious tile.
   Hidden things are now *noticed* by walking near them, with no key to press.
2. **Makes exploring a way to get stronger.** Perception trains by exploring and widens what
   the hero notices, so the world shows more as it grows. Field skills gate optional
   secrets only, sparingly (D-012).

## What's wrong with searching today

- There's no signal: the player either presses F everywhere (busywork) or misses things.
- A search that finds nothing teaches nothing. A secret you aren't ready for looks the same
  as empty ground.
- There's no way to get better at it, so it doesn't fit the game's "everything grows" pillar.

## Proposed rules

### Noticing replaces the search key
- The F key and `Explorer.search()` are gone. (The autowalk debug flag lost its `F` letter.)
- Every hidden marker has a **level**: `hidden` is level 0, `hidden 20` is level 20.
- After every step, every unfound hidden marker within the hero's **notice radius**
  (Chebyshev distance, so diagonals count) is checked:
  - **Perception ≥ level:** found right away. A message names the clue ("You notice a
    loose stone in the wall…") and the marker appears.
  - **Perception < level:** the first time only, "Something's here, but you can't make it
    out." The tile gets a faint **?** that stays on the map and in the save, so the player
    knows where to come back to.
- **Deterministic, no rolls.** With a random chance, walking past and finding nothing
  wouldn't tell the player whether a secret is there. Without one, "I walked past and saw
  nothing" means nothing is there that they can see yet.

### What Perception gives
Milestones sit on the shared rank ladder: 50 / 100 / 250 (D-080; first 15 / 40 / 60, then 25 / 50 / 100).
Each effect is a stat on the hero (StatModifier pipeline, sourced "Perception skill"):

| Perception | Effect | Stat |
|---|---|---|
| 0 | Notice radius 1 (adjacent tiles), level-0 secrets only | `notice_radius` 1 |
| every point | Can notice secrets up to its level | (the skill level itself) |
| 50 | Notice radius 2 | `notice_radius` +1 |
| 100 | Fog reveal radius +1 (see farther as you walk) | `sight_radius` +1 |
| 250 | Notice radius 3 | `notice_radius` +1 |

These milestones are a natural first user of **significant skill levels** (the next M2
proposal), which will decide how they are announced.

### How it trains (learning by doing, no minigame: D-076)
**XP doubled (D-080)** when the first milestone moved to 50: 0.04 per tile, 20 + level per
secret noticed, 4 per secret sensed. A thorough region 1 pass now reaches about Perception 55.
| Action | XP |
|---|---|
| Each fog tile revealed for the first time | 0.02 |
| Noticing a secret | 10 + its level |
| Sensing a secret you can't make out yet (the first time) | 2 |

All values are TODO(tuning). Perception uses the shared skill curve (5 × 1.01^L per level).
XP is applied right away (it isn't combat, so the victory-only rule of D-065 doesn't apply).

**Estimate for region 1:** about 4,000 overworld tiles get revealed on a thorough pass
(80 XP), plus the caves (about 15), plus 7 or 8 secrets (about 90). That's about 185 XP, or
**Perception about 30**. A player who sticks to the roads ends nearer 12–15.

## Region 1 content

| Secret | Where | Level | Notes |
|---|---|---|---|
| Hidden chests (60, 50, 100 gold) | Hills edge, south meadows | 0 | Today's `hidden` chests, now noticed by walking by |
| Duelist's ring chest | Meadows corner | 0 | Same |
| Swordplay ×2 shrine | Overworld | 0 | Same |
| Footwork ×2 shrine | Dripstone Hollow (deleted, D-168) | 5 | Early taste of "come back later" |
| Shieldwork ×2 shrine | Greyfang Caverns (deleted, D-168) | 10 | |
| **The Perception spot** | Off-path in the hills | **20** | Proposed: a **Composure ×2** shrine (Composure has none yet) |

Rumors and signs stay the hint layer ("they say the old well isn't dry").

## Data

- Map files: `hidden` takes an optional level, `hidden <N>` (default 0). No other format change.
- `data/skills/perception.tres`: source `EXPLORATION`, milestone `StatGrant`s, and
  `xp_triggers` for the events `revealed_tile`, `noticed` (plus the secret's level) and `sensed`.
- Hero base stats `notice_radius` 1 and `sight_radius` 4.5 (`starting_hero.tres`).
- Save: no version bump. Found and sensed secrets are world flags (`found:`, `sensed:`),
  which are already saved, and a hero loaded from an older save gets Perception 0.

## Interactions

- **Exploration:** `Explorer` checks for noticing after each step, replacing `search()`.
  The scene draws the **?** marks.
- **Skills / Stats:** a new skill plus `notice_radius` and `sight_radius` stats.
- **Significant skill levels:** Perception 15/40/60 are milestones to show off.
- **Status screen:** Perception appears with the other skills.

## Decisions (D-077)

The user's answers to the proposal: noticing replaces the search key (a passive ability);
fixed rules, no rolls; keep the **?** mark for now and judge it in the playtest; the hills
spot is a Composure ×2 shrine for now; the training sources are right; no combat effect.

## Open questions

- **Revisit after playtesting:** is the **?** mark too much of a hint? Is the Composure
  shrine the right reward for the Perception spot?
