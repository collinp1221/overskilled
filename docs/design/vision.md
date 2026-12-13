# Vision

> Title: **Overskilled** (D-115)

## Core idea (D-115)

**Everything is a skill, and you learn by doing.** Every kind of growth should be a skill
that rises from doing the thing: swinging a sword trains Swordplay, getting hit trains
resistances, healing mid-fight trains Field Medicine, walking quietly trains Stealth. Training minigames
are focused, fast ways to do the thing.

## Pitch

A 2D RPG (or RPG-adjacent) game whose core fantasy is **becoming stronger**:
endlessly, in many ways at once, to absurd levels. There's exploration, combat
and a variety of minigames, all serving that power-growth fantasy.

## Gameplay pillars

The game is built on three pillars. How they connect is in [core-loop.md](core-loop.md).

1. **Training: the heart of the game.** Minigames whose scores become skill and
   stat growth. This should be the most fun part.
2. **Combat: the reason to train.** Turn-based and (at least optionally) auto-battle.
   This is where your build gets tested.
3. **Exploration: the reward for curiosity.** Stages picked from a hub (D-114), some
   hand-made and some generated, with valuable things hidden everywhere.

## Guiding principles

- **Everything is a skill; learn by doing.** New kinds of power arrive as skills that grow
  from use. If something makes you stronger, ask which skill it is.
- **Getting stronger is the point.** Almost every activity should feed some
  form of growth. Numbers go up, and keep going up.
- **Many parallel paths to power.** Grinding, items, training minigames, and more
  systems over time. They stack and interact.
- **Over the top.** Disgaea-style escalation: huge numbers, systems on top of
  systems, post-game depth. Restraint isn't the goal.

## Inspirations

- **Disgaea series**: absurd stat ceilings, layered progression systems, deep post-game.
- **Swords & Souls**: training minigames where your score becomes stat XP.
- **Cauldron**: minigames feeding a central incremental game.
- **Early Final Fantasy**: tile-based world map with towns and dungeons (candidate for exploration).
- **System / LitRPG fantasy**: a person from Earth in worlds run by visible skills and levels (D-120).

_(Add more as they come up.)_

## Setting: System Fantasy (D-120)

- **The hero is a human from Earth**, dropped into a strange in-between space: the hub. It
  will be reworked into something that is **not a town**.
- From the hub the hero can **cross into fantasy worlds**, plural. Some stages share a world,
  some are in different worlds. **A few worlds, revisited** (D-170): each return finds a world
  changed, and goes further into it; the System is the thread between them.
- **These worlds are governed by Skills** (the System). The hero is (mostly) unique in being
  able to **see and fully understand** skills, and exceptional in that their **growth rate is
  far beyond** that of the worlds' inhabitants. This is the story reason for "everything is a
  skill" and for the absurd numbers.
- **Enemy arc:** weaker fantasy creatures (slimes, bats) → stronger fantasy creatures (dragons)
  → demons and angels → eventually, **figments of the System itself**.

- **The hero (D-122):** a blank slate who knows they came from Earth. No amnesia. The player
  names them when starting a new save; it's their name from Earth.
- **System Prompts (D-122):** the hero sees their skills, levels and discoveries as *System
  Prompts*: that's how the System talks to them. Skill messages, level-ups and rank-ups are
  System Prompts in the fiction (and should look like it).
- **Time runs differently in the worlds (D-155):** time passes at another rate on the Threshold
  than in the worlds the hero visits, and the difference is neither consistent nor
  predictable. A world may have moved on a little or a lot between visits. In play, the skips
  are authored story beats told through dialogue, not a clock (D-181).
- **The System is using the hero (D-122).** It's why defeat sends them back to the Threshold
  instead of killing them. The hero doesn't learn this until later in the story.

## Tone (D-120)

**A sincere adventure that turns absurd as the numbers grow.** Not a comedy or a parody
(not Disgaea's tone, even though its escalation is an inspiration). The absurdity comes from
the scale the hero reaches, played straight.

## Story (D-120)

A real plot, with characters and an ending. It gets written later, once more of the game is
built. Open points are in [../open-questions.md](../open-questions.md).

### How the hero arrived (D-127)

The game opens on Earth for a few seconds: something mundane, the hero wishing for *more*. A
System Prompt answers ("Desire for growth detected. Candidate accepted."), and the hero wakes on
the Threshold. What the wish was about is never said, so the hero stays a blank slate.
- **At first** it reads as the System granting a wish.
- **After the reveal** it's how the harvester finds its prey: people who want to grow, grow the
  most. The hero's own wanting made them a target.
- "Home" stays ambiguous, not gone.
- Built as `scenes/intro/` (D-128); its narration is a first draft.

### Why the hero crosses into the worlds (D-124, D-173)

The motive is layered, and each layer is turned over by the reveal that the System is using the
hero (D-122):

1. **Opening: more (D-173).** The hero wished for more (the opening, D-127), and the wish has
   been answered: growth is what they want from the start, and the engine all the way through.
   The System offers a way home ("Path home: 1 / ?" on clearing a trial), and the hero barely
   bites. A quietly odd offer to someone who didn't want to go back; it pays off at the reveal.
2. *(Merged into 1 by D-173. It was: the way home as the stated goal, growth as the hidden
   engine.)*
3. **Mid-game: the people they meet, and someone else.** Two wants grow side by side:
   - **Protecting the people they meet (D-172).** The worlds are revisited (D-170) and time
     drifts between visits (D-155), so the hero watches the people they meet (Maren first) age,
     change, or be lost between one visit and the next. Keeping them safe becomes a reason to go
     back, and to get stronger.
   - **Someone else.** Another person who can use the System appears, perhaps the first person
     to come to the Threshold (constructs → people, D-121). They're further along.
4. **Late: the worlds start breaking**, and the hero fights to save them: by then, a fight for
   people they know (D-171). The reveal that their own clears help break the worlds lands on
   those people.

**The reveal recasts all of it:** the wish for more was how the harvester found them (D-127),
the growth was the hook the System built, the offer of home was bait, the other person was a
warning, and the hero's clears may be part of what breaks the worlds.

**The arc (D-173):** from "my life isn't enough", through people worth protecting, to learning
what their wanting was used for. **Home comes back at the end, changed:** after all that, is home
Earth, or the worlds and the people in them? That's the epilogue's question (D-127: home stays
ambiguous, not gone; D-171: a small epilogue choice at most).

**The ending stays fixed** (D-125, kept in D-171): the hero outgrows the System and breaks it.
At most a small epilogue might let the player choose where the hero goes afterwards; no choice
replaces the climax.

### The villain: the System is a harvester (D-125)

The System feeds on **growth**. Every level gained in its worlds is something it takes.
Natives grow slowly and yield little. Someone from Earth can see the System fully and grows
absurdly fast, which makes them the best harvest there is. The hero is being farmed.
- **Escalation is feeding.** The System sends ever-stronger enemies to keep the hero growing,
  which is why the foes climb from slimes to dragons to angels and demons.
- **The ending:** the hero grows beyond what the System can contain. Unable to harvest them
  any longer, it tries to **consume** them outright; its figments are the last enemies.
  The game's absurd numbers (Overskilled) are what break it.
- **The System Prompts get hungrier (D-126).** Early prompts are neutral facts ("Swordplay
  rises to 12"). As the story goes on, small strange additions slip in ("Excellent growth."
  "More." "You are exceeding projections."). The prompt window becomes the villain's voice.
- **The overflow climax (D-126).** When the hero passes the System's limits, the presentation
  itself breaks: numbers overflow their boxes, prompts glitch, bars can't hold their values.
  The absurd numbers become part of the story, not only the joke.
