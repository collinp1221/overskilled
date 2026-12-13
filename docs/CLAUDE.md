# Docs conventions

These docs are the project's long-term memory. A fresh session should be able to
pick up work by reading the root CLAUDE.md, `roadmap.md` and the relevant system doc.

## Files

| File | Holds | How to edit |
|---|---|---|
| `design/vision.md` | Pitch, pillars, tone, inspirations | Change only when the user changes the vision |
| `design/core-loop.md` | How the pillars connect: agreed direction + pending proposals | Move proposals to *Direction* once the user agrees |
| `design/systems/README.md` | Index of every system + its status | Update whenever a system doc is added or its status changes |
| `design/systems/<system>.md` | One system: intent, rules, formulas, data, code location | Use the template below |
| `design/minigames/<name>.md` | One training minigame: concept, rules, tiers, scoring | Shared rules live in `systems/training-minigames.md`. Don't repeat them |
| `design/m2-plan.md` | The current milestone's agreed plan and order of work | Tick steps in `roadmap.md`; keep this for the scope and answers |
| `design/regions/<region>.md` | One world region: layout, zones, enemies, secrets, pacing targets | Draft for review; mark what's agreed |
| `design/arcs/arc-<n>.md` | One story arc: targets, stages, lessons, beats, open choices | Draft for review; mark what's agreed |
| `design/pacing.md` | How content, power and story are spaced: units, arcs, escalation, gates | Draft; refine as the story and structure are decided |
| `design/balance.md` | Measured pacing (XP per run, levels per XP, fight win rates) | Re-measure with the balance script after tuning changes |
| `roadmap.md` | Milestones, current focus, done items | Move items to Done with the date |
| `decisions.md` | Numbered decision log | Append only. Supersede old entries, never delete them |
| `open-questions.md` | Unsettled questions | Remove an entry when it's settled (and log the decision) |

## System status values

- **Idea**: mentioned in conversation, not designed.
- **Designed**: rules written down and agreed, not built.
- **Prototype**: built, with placeholder tuning.
- **Implemented**: built, tested, tuned enough to keep.

## System doc template

```markdown
# <System name>

**Status:** Idea | Designed | Prototype | Implemented
**Code:** `game/systems/<folder>/` (or "none yet")
**Tests:** `game/tests/systems/test_<name>.gd` (or "none yet")

## Purpose
What this system is for, and how it makes the player stronger (if it does).

## Rules
How it works. Formulas in code blocks.

## Data
What content or config it reads, and where that data lives.

## Interactions
Which other systems it touches (most will feed the Stats system).

## Open questions
Unsettled points (also list the big ones in ../../open-questions.md).
```

Dates use YYYY-MM-DD.
