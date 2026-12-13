# Pacing framework

**Status:** Draft (D-169). The length, the escalation speed and leaving the post-game for later
are the user's answers, and so is the structure (D-170); the rest is Claude's proposal, to refine.

How content, power and story are spaced over the game, so each can be designed against targets
and checked with the balance script ([balance.md](balance.md)).

## Length (D-169)

**15–20 hours of main content**, as a base. The post-game (endless, Disgaea-style) comes later
and isn't part of this framework yet.

## Units

| Unit | Rough length | Its job |
|---|---|---|
| **Moment** | seconds | pay out: a training run, a fight, a secret found |
| **Trip** | 10–20 min | make progress: Threshold → train → a stage → back |
| **Stage** | 1–3 trips | test the build: ends in a guardian (or a first fall, D-145) |
| **Arc** | 2–3 h | change the game: a story chapter with a new layer and a new scale |
| **Game** | the arcs | 15–20 h, so **about 6–8 arcs** |

So an arc holds roughly 3–5 stages. Greenhollow Trail is the first stage of arc 1.

## Three clocks

Pacing keeps three clocks in step, and **every arc moves all three**:

- **Power:** how big the numbers are.
- **Content:** stages, enemies, minigames, systems.
- **Story:** beats, revelations, places.

The failures to watch for: power outrunning content (nothing left to test it on) and content
outrunning power (a wall to grind through).

## Power: ×10 per arc (D-169)

The headline numbers (damage dealt, HP, enemy stats) grow **about ×10 per arc**, a starting
point to tune. Within an arc, the soft cap (D-047) flattens growth; the arc's turning point
opens a **new progression layer** that lifts the curve onto the next scale.

| Arc | Headline numbers | New layer (examples, not decided) |
|---|---|---|
| 1 | tens–hundreds | training multipliers (calibration, guardians) |
| 2 | thousands | ranks / skill evolutions |
| 3 | 10⁴ | … |
| 4–8 | 10⁵–10⁸ | the System's own layers, toward the absurd |

The enemy side climbs the same staircase (vision: slimes → dragons → demons and angels →
figments of the System).

## Gates

- **The main gate is each stage's guardian:** beatable at the arc's target build after about
  N minutes of training from the build you arrive with (N to be set). Checked with the balance
  script and threat assessment (D-153).
- **Field skills stay a spice** (D-012): secrets and shortcuts, not the critical path.
- **Story gates are rare and marked:** "a sigil you can't read *yet*".

## Reward cadence (targets, TODO(tuning))

- Something new every trip.
- A new skill or minigame every stage or two.
- A new system (layer) every arc.
- A "the numbers just jumped" moment at least once per arc.

## Structure (D-170)

**A few worlds, revisited, with the System as the thread** (options C and D of the draft):

- **Two or three worlds**, each returned to across arcs. Time drifts unpredictably between
  visits (D-155), so each return finds the world changed: people older, places grown or ruined,
  new threats. The worlds carry the **characters** (Maren is the first).
- **Difficulty takes you to new parts of a world.** A return visit goes further in: deeper,
  higher, past what stopped you before, where stronger enemies live. A world's regions are its
  difficulty bands.
- **The System is the thread.** Its trials and prompts tie the worlds together, and the story
  keeps a focus on it (the hero doesn't know yet that it's using them, D-122).

Not decided yet: how many worlds, how arcs map onto worlds and visits, and the System's part in
each arc. That's the story discussion.

## Not yet covered

- The post-game (later, D-169).
- How long a trip's training takes at each arc (to set N above).
