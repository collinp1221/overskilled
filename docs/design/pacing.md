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

## Four clocks

Pacing keeps four clocks in step, and **every arc moves all four**:

- **Power:** how big the numbers are.
- **Content:** stages, enemies, minigames, systems.
- **Story:** beats, revelations, places.
- **Combat depth (D-177):** how much there is to do in a fight. Combat grows more complex as
  the game goes on (the user): it starts with attacks, dodge, block and Focus abilities, and
  magic comes later.

The failures to watch for: power outrunning content (nothing left to test it on) and content
outrunning power (a wall to grind through).

## Power: ×10 per arc (D-169)

The headline numbers (damage dealt, HP, enemy stats) grow **about ×10 per arc**, a starting
point to tune. Within an arc, the soft cap (D-047) flattens growth; the arc's turning point
opens a **new progression layer** that lifts the curve onto the next scale.

| Arc | Headline numbers | New layer (examples, not decided) |
|---|---|---|
| 1 | tens–hundreds | learning by doing: grinding, guardian XP multipliers, ranks (D-184) |
| 2 | thousands | the training minigames, a multiplier on fight-learned growth (D-184) |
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

- **Three worlds** (D-174), each returned to across arcs. Time drifts unpredictably between
  visits (D-155), so each return finds the world changed: people older, places grown or ruined,
  new threats. The worlds carry the **characters** (Maren is the first).
- **Difficulty takes you to new parts of a world.** A return visit goes further in: deeper,
  higher, past what stopped you before, where stronger enemies live. A world's regions are its
  difficulty bands.
- **The System is the thread.** Its trials and prompts tie the worlds together, and the story
  keeps a focus on it (the hero doesn't know yet that it's using them, D-122).

## Arc map (draft, D-174)

A first map of the story (vision: D-124, D-125, D-126, D-171 to D-173) onto 7 arcs and 3 worlds.
**The 3 worlds and the set of layers are agreed** (D-174, D-175); the rest is a draft to refine,
the layers' order included.

| Arc | Where | Story beat | Enemies | Scale | New layer (example) | The System's voice (D-126) |
|---|---|---|---|---|---|---|
| 1 | World 1, its edge | Arrival, the wish answered, first trials. Maren. | slimes, wolves | 10–10² | **Learning by doing** (D-184): skills grow by grinding; ranks, guardian XP multipliers | neutral facts |
| 2 | World 2, its edge | More is everywhere. New people. | beasts, bandits | 10³ | **Training** (D-184): the minigames multiply fight-learned growth; how is open. Learning (below) may join it or move later | "Excellent growth." |
| 3 | World 1, deeper | The first return: time has moved on, Maren is older. Protecting begins (D-172). | dragons' outriders | 10⁴ | open (Bonds, if revisited) | "More." |
| 4 | World 2, deeper | The other System user appears, further along. | dragons | 10⁵ | **Fusions** | "Exceeding projections." |
| 5 | World 3 | The worlds start breaking. | demons, angels | 10⁶ | **Gear that grows** | hungry |
| 6 | All three, their hearts | Saving people they know. The reveal: their clears help break the worlds. | angels and demons at full strength | 10⁷ | **Limiters** | the mask slips |
| 7 | The System | The overflow climax; the figments. Home, the question (epilogue). | figments of the System | 10⁸ → breaks | breaking the last limit | glitching |

### The progression layers (D-175)

Each multiplies the layers below it, and is a skill where it can be.

- **Built (arc 1):** skills learned by doing (D-185: every combat skill grows in fights), with a
  soft cap (D-047), XP multipliers (guardians, shrines), ranks (D-078).
- **Training (arc 2, D-184):** the training minigames and calibration, a multiplier on top of
  fight-learned growth. Direct XP, a rate multiplier on fight XP, or both: open.
- **Learning:** a meta-skill that levels from gaining levels in other skills, and multiplies
  all XP. The System noticing how fast the hero grows.
- **Bonds** (a maybe, to revisit, D-176): the people the hero protects grow too, and their growth
  feeds the hero's. Options on record: (A) a Bond skill per person, learned by doing things with
  and for them, ranks unlocking what they teach, time drift letting them grow and age between
  visits; (B) bonds with places that grow between visits; (C) people first, with their places
  growing around them. Open: can a bonded person die; how many (3–6); and a story hook, that bond
  growth is the one kind the System can't harvest.
- **Fusions:** two skills at high rank combine into a new skill (Swordplay + Footwork → a
  blade-dance skill).
- **Gear that grows:** equipment returns (removed in D-118); an item levels as it's used. Must
  not become a copy of Disgaea's Item World.
- **Limiters:** the System caps the hero, and they train to break the caps; the last break is the
  overflow climax (D-126).
- **Not picked:** titles, mentors as a layer (the hub's people may still come as hub growth),
  rebirth.

### Combat depth by arc (draft, D-177)

Each arc adds one thing to how you fight; older mechanics stay needed (enemies keep demanding
them), and auto-battle must keep handling the old ones for grinding. Where it can, the new
mechanic comes from that arc's progression layer.

| Arc | New in combat | Tied to |
|---|---|---|
| 1 | timed attacks; Dodge (Stamina) from the Trail clear, Focus abilities from stage 2's, Block (Guard) from stage 3's (D-183, D-190); weaknesses | the basics, one button per stage |
| 2 | open (Focus moved to arc 1, D-190) | |
| 3 | **magic**: its own skills, MATK/MDEF and elements (D-052, D-053; can't be dodged, only blocked) | the first return to World 1 |
| 4 | **fused techniques**: fused skills bring abilities that combine both | Fusions |
| 5 | **gear actives**: equipment with its own moves | Gear that grows |
| 6 | **limit breaks**: briefly exceeding a cap in a fight, at a cost | Limiters |
| 7 | **figments break the rules**: enemies that ignore or rewrite mechanics you rely on | the System |

### What each arc holds

- **3–5 stages.** The first an "edge" or "return" stage, the last ending in a guardian.
- **One new progression layer.**
- **One new combat mechanic** (D-177).
- **1–2 new skills or minigames.**
- **One people beat:** someone met, or met again and changed by time.
- **One System beat:** its prompts escalate a step.
- **One hub change:** the Threshold grows (D-121, constructs → people).

#Arc plans: [arcs/arc-1.md](arcs/arc-1.md) (draft).

### The content budget this implies

Roughly **25–30 stages, 7 progression layers, 7–14 new skills or minigames, 3 worlds with 2–3
regions each** for 15–20 hours. How many stages are generated rather than hand-made is open.

## Not yet covered

- Bonds (a maybe, D-176), and what fills arc 3's layer slot without it; the layers' order; how
  each one works and multiplies. This absorbs the
  training-progression roadmap item (XP multipliers, calibration, shrines).
- Generated stages: the bulk of the 25–30, with hand-made stages for story beats, or extras for
  replay?

- The post-game (later, D-169).
- How long a trip's training takes at each arc (to set N above).
