# Open questions

Remove an entry when it's settled, and log the answer in `decisions.md`.

## Design

- **Combat rework (direction agreed D-081, D-082):** detail questions CR1–CR8 in [design/systems/combat-rework.md](design/systems/combat-rework.md).


- **Milestone XP rewards (D-119):** guardians and shrines stay one-time rewards on first
  clears; how they're handed out in stages (which, how big, how they stack) is still open.
- **Gear and crafting, later (D-118):** to be redesigned as their own progression systems that
  unlock during the game, maybe under another name. Gold's only sink until then is construct
  calibration (D-156).
- **Hub and stages (D-114):** what clears unlock besides the next stage; how generated stages
  work and why they're worth repeating; rewards for fast or full-secret replays; whether to keep
  sneaking. Details in [design/systems/stages.md](design/systems/stages.md).
- **Core loop leftovers:** P6 (escalation layers) in `design/core-loop.md`, for later.
- **Rare skills that grow fast (idea from the user, for later):** some skills are rare to
  unlock (tiny trigger chance, unusual conditions), but once discovered they level faster
  than their unlock rate suggests. The hook exists: `SkillDef.xp_multiplier` (D-047).
  Still open: a split between "discovery chance" and "XP chance after discovery".
- **Levels past a stat ceiling (D-047, D-083):** the reaction windows stop at their ceilings
  (dodge window 0.3 s, perfect-block window 0.15 s, block reduction 90%; the 60% chances are
  gone), so Evasion and Bulwark levels past that add nothing to them (D-101). Ideas: (a) overflow converts into a
  related stat (extra dodge → counter chance or SPD); (b) high-level milestones grant new
  behaviors instead (e.g. a perfect-dodge trait at Footwork 3000); (c) overflow reduces
  enemies' ways around it (e.g. a "true strike" attack that ignores dodge); (d) nothing,
  and the other effects of the skill (SPD) keep it worth training.
- **Timed strikes follow-ups (D-089):** other action kinds (magic) would key off their own
  skill. (Extra rewards for Perfects: no, D-200.)
- **Tolerance skills (D-202):** Sundered's is built (Unyielding, D-209: a share off the extra
  Guard cost, not fewer turns). Statuses to come each get one the same way.
- **Arc 2 status candidates (D-202, proposed):** Slowed (SPD down; answer: kill the caster,
  Footwork; inverts to Hasted), Chilled (stacks, 3 = Frozen, lose a turn; Burning cancels it),
  Blinded (incoming rings appear late; block, Perception), Fatigued (no Stamina regen), Dazed
  (no Focus gain). One per stage, picked as the stages are designed.
- **Exploration rewards (D-222), drafts for the user:**
  - **Found techniques are Focus abilities** (the user, 2026-12-15), one per stage, each its
    own skill grown by using it: Rending Cut (Trail: makes the target bleed), Quickstep (Ember
    Caves: 1 Focus for Stamina and a sooner next turn), Clear Head (Hollowmere: 1 Focus to shake
    off afflictions), Sunder (the Pillar: cuts the target's DEF). The Trail's and the Caves'
    wait for Focus (stage 2's clear). Spares: Brace, Sure Strike, Sweep. Placeholders.
  - **Passives** (interesting to the user, source open): Follow-Through, Counterstep, Second Wind.
  - **Combat items** for chests and the shop: which, their prices, where the shop is.
  - **Shrines:** ×2 is worth about +70 levels of one skill on the 1% curve (four guardians, ×16
    on every skill, about +280). Keep ×2, or ×1.5 (+41) if shrines get more common?
- **More statuses (after D-201):** hero-on-enemy statuses from abilities or skill traits (e.g.
  Cleave applying Bleed, a fire ability Burning), never from timing, with combinations (Flurry
  on a bleeding enemy, Burning thaws Chill); should a Field Medicine item cure statuses? (Exposed after a mistimed dodge was dropped: a mistimed
  dodge already costs Stamina and takes the hit.)
- **Reactions in auto-battle (user idea, 2026-12-12; for the tactics discussion):** auto could
  dodge and block too, with a chance to try and a chance to succeed keyed off the skill.
  Claude's suggestion: model auto as a slightly sloppy player (a press at the impact ± random
  error, succeeding inside the window), so wider windows raise auto's success on their own,
  and tuning the error keeps auto below a good player. Stamina and Guard still limit it.
  The tactics discussion should settle how auto-battle works in general.
- **Revisit milestones after this wave's skills (user, 2026-12-12):** noticeable milestones
  are a must (Evasion, Bulwark and Precision have none yet). Existing ones (Light Step,
  Steady Guard, Recovery, …) may be removed or changed.
- **Endurance gives +HP (D-101 guideline):** raw power from a combat skill. Keep it, or move
  HP elsewhere and give Endurance a meta effect? The user is undecided.
- **Weakness follow-ups (D-112):** Breaker (getting past resistances) and Insight (seeing weaknesses
  before the first hit). Later elements (frost, lightning, arcane, shadow, radiant) come with
  their regions.
- **Endurance and the physical resistances:** if Endurance's +HP moves elsewhere (D-101
  guideline), the physical resistances may already cover the meta side of taking hits.
- **Wait's payoff (D-109):** Wait only skips the turn for now. It could later restore some
  Stamina or Guard, or build Focus; for the tactics discussion.
- **Combat skills, on hold (user, 2026-12-12):** come back later to Breaker, Insight,
  Momentum, Vitality, Perfect-strike effects, the Endurance HP question, tactics and the
  milestone revisit.
- **Field skills and exploration mechanics (queued by the user, 2026-12-12):** one later
  discussion covering the remaining field skills (Scavenging, Foraging, Lockpicking, …) and
  how exploration should work in general. Combat skills and combat mechanics come first,
  since the user sees them as intertwined.
- **Sneak milestones (ideas, for the milestone revisit):** less slowdown at higher Stealth;
  an ambush (the hero acts first) when a fight starts while sneaking. Light Step's −15%
  encounter rate on Footwork may move to Stealth.
- **Magic (D-052, D-053):** MATK/MDEF exist; magic comes in a later area. The user expects
  other resources beside Focus, such as **mana** for magic (D-060). Open: which skills
  and minigames train magic, how the hero casts (abilities? a weapon type?), and the final
  stat names (MATK/MDEF are placeholders).
- **Focus tuning (D-060):** 0.5 per turn, Composure's XP rate and milestones are
  placeholders. Revisit after playtesting. More skills could feed Focus later.
- **Item tuning:** prices, drop rates, upgrade cost curve and gear numbers are placeholders.
- **Combat tuning:** every number in `data/enemies/`, the damage formula, Focus gain and learning chances are placeholders. Revisit after playtesting.
- **Skill numbers tuning (D-047):** XP curve (5 XP, +1% per level), per-level effects,
  multiplier sizes (guardians x2, shrines x2) and the 60% ceiling are placeholders.
- **Abilities:** do they come from skill levels, combat, or both?
- **Perspective:** top-down is implied by the tile world map (D-022, D-023). Confirm, including for towns and dungeons?
- **Stats:** primary vs derived stats? (starter set agreed in D-017)
- **Number ceiling:** how big should numbers get? (affects D-006)
- **System Prompts (D-123):** a first window is built. Open: whether the System ever says more
  than facts (a voice, hints, things that grow stranger as the story goes), and whether
  important prompts (a rank, a new skill) should pause the game until dismissed.
- **Story questions are pinned (D-127):** the entries below are parked until the work needs
  them. Raise each one when it becomes relevant, not before.
- **The villain (D-125: the System, a harvester of growth):** were there architects, and are
  they gone (the hub's old pillars, D-133, could be theirs)? Do natives know they're being harvested? What's the other System user's part
  (another harvest, a willing servant, a survivor)? How the final fight works when the System
  tries to consume the hero, and what "home" really was. For D-126: what drives the prompts
  getting hungrier (story beats, total level, both), and how far the overflow climax breaks
  the UI.
- **Story and setting details (D-120: System Fantasy, sincere tone, plot later):** the hub is the
  Threshold (D-121), but how it grows through the story is open; how crossing works (arrival: D-127); who else can see skills ("mostly" unique); the worlds and which stages share one; how
  the current Ashford trainers fit (people from a world? the System?); the plot, characters and
  ending (later, once more is built).
- **Items are placeholders (D-057):** today's items get reworked later.
  When items are revisited: the Duelist's Ring adds +0.02 s (+0.004 s per level) to the
  perfect-block window, more than Bulwark adds by level 500 now that skills barely widen timing
  windows (D-096, D-098, D-099). The user left it as is until then (2026-12-12).
- **The mentor and the trainers (D-057):** is the mentor the only trainer (running all three
  minigames), or one trainer among several in town?
- **Art style:** pixel art, hand-drawn, other? Who makes the art?

## Revisit after playtesting

- **The opening (D-143, D-145):** the System's wording at arrival and in the first trial's
  prompts is placeholder, as are Maren's lines. Does the Trail teach attacking clearly enough
  without a tutorial (dodging and blocking moved to stages 2 and 3, D-183)? The grinding loop
  from Maren's camp (D-187, D-188) felt good in the user's playtest (2026-12-13); its real length
  hasn't been timed.
- **Stage 2, the Ember Caves (D-189):** to playtest. Does it land in 25–35 minutes, and do the
  depths read as single hits, then delayed attacks, then combos? "Ashcrawler" and "Ember Caves"
  are placeholder names. Typical dodgers fall about 4 times here, against the Trail's 2.5: too many?
- **Weaknesses in arc 1 (D-112):** never taught: arc 1 gives the hero no second damage type
  (the sword is fixed, D-118). Teach them at the Pillar (which second weapon, and how it's
  found), or leave them for arc 2? Arc 1 is otherwise done.
- **Arc 1's length:** the target is 2–3 hours (arc-1.md); nobody has timed a full playthrough.
- **Stage 3, Hollowmere (D-190):** to playtest. The simulation says a median 21 fights, short of
  the 30–40 minute target (but its fights have more enemies and last longer). Placeholder names:
  Hollowmere, Elder Hollis, Bram, Blightling, Husk Beetle, Rotcaller, Blightmother. Block now
  opens on its clear: stage 4 teaches it along with everything else.
- **Stage 4, the Pillar (D-210):** to playtest. Does the spiral of rings read, and does blocking
  feel worth it (Guard caps it at 2 early)? The sim's bleeders still let standing still beat
  reacting in Shard Sentry + Splinter at typical reactions (90% auto, 76% at 0.5). Placeholder
  names: the Pillar, Shard Sentry, Splinter, Plinth Golem, Warden Shell, Unyielding, and D-212's
  Sunder Sentinel, Rubble Hound, Sigil Mote, Pillar Knight. Two Hounds + Splinter (53% at 0.5) may be harsh.
- **Magic defence (D-215 to D-217):** Warding grows MDEF from magic hits (+0.05 a level, about
  +6 by a typical Warden win; balance.md).
- **The three-phase Stone Warden (D-219, D-220):** the user's first fight was fun and a little
  easy (won at 25% HP); D-220 made it a step harder. Still to see: how a hero fresh to stage 4
  fares (the sim says 8 / 49% at reactions 0.5 / 0.8). Phase names and Verdict are placeholders.
- **Arc 1's ending (D-211):** the constructs open with their current rules, before arc 2 decides
  how training multiplies fight-learned growth (D-184): does that need changing first? What the
  sealed World 2 entry becomes. ("Excellent growth." stays, shown alone: D-221.)
- **Training progression (roadmap item 5, to discuss):** how training XP multipliers should
  grow, whether construct calibration (D-156) stays as built, and whether shrines stay.
- **Gold beyond calibration (D-156):** construct calibration costs (60 / 180 / 450, x1.25 each)
  are placeholders. Next candidates: harder construct tiers and new training equipment bought
  on the Threshold. How much gold should a stage run give against these costs?
- **Threat thresholds (D-153):** is 50% reactions the right "typical player" for the rating?
- **"Path home: 1 / ?" (D-145):** should the way home be a visible counter at all, and what
  fills it (stage clears, guardians, worlds)?

- **Ranks (D-078 to D-080):** does +10% per rank feel noticeable, and is the 50/100/250 spacing right? The Rootwarden is a little easier at the target build (63% vs 54%), the Alpha pack a little harder (40% vs 55%). Are the banner and hold times right?

- **Stamina and Guard (D-136 to D-138):** do a start of 1 + 1 and regen of 0.34 / 0.5 per turn
  make reactions feel scarce without feeling stingy? Next levers if needed: a lower max, or
  weaker reactions (less block reduction). Carrying them between fights is out (stalling).

- **Perception (D-077):** is the **?** mark for secrets you can't make out yet too much of a hint? Is a Composure ×2 shrine the right reward for the hills Perception spot?

The user wants to play first, then decide these (D-020):

- **Strike Calls:** keyboard layout, and whether mouse is an option.
- **Strike Calls:** should Swordplay level make the minigame easier (e.g. a wider Good window)?
- **Strike Calls:** all numbers (timing windows, BPM curve, points, hits per tier, XP rate).

## Technical

- **Exporting builds:** `.map` files aren't Godot resources, so an export preset must include `*.map` (non-resource files filter). Handle this when the first build is made.
- **The arc map (D-174):** refine the draft in [design/pacing.md](design/pacing.md): which beat
  lands in which arc, and the regions of each of the 3 worlds.
- **Progression layers (D-175):** the set is Learning, Fusions, Gear that grows, Limiters, and
  maybe Bonds (deferred, D-176). Open: arc 3's slot without Bonds, the order, how each works. Absorbs the
  training-progression item (XP multipliers, calibration, shrines).
- **Generated stages (D-114, D-174):** the bulk of the ~25–30 stages, or extras for replay? See [design/pacing.md](design/pacing.md).
- **Arc 2's new combat layer:** Focus moved to arc 1 (D-190), so arc 2 has none yet (the
  training minigames are its system).
- **How the training minigames multiply (arc 2, D-184):** direct XP to their skill, a rate
  multiplier on the skill's fight XP (for a while or permanently; calibration raising it), or
  both? And does the Learning meta-skill join arc 2's training layer or move later?
- **Arc 1 grinding pace (D-184, D-185):** fight XP rates (Swordplay 8 XP per hit dealt,
  Endurance 25 per hit taken, both × the hit's size against the hero's max HP; keeping up 30% × 10, Endurance's new DEF 0.05/level) and the Rootwarden (380/13/15) are
  first guesses; simulated fresh heroes clear the Trail in 2–4 runs. Tune with playtesting.
