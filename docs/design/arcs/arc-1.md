# Arc 1: Greenhollow's edge

**Status:** Draft skeleton (D-179), for the user to review. Built so far: the Threshold's opening
and stage 1 (Greenhollow Trail). Everything else here is a proposal; names are placeholders.
**Frame:** [../pacing.md](../pacing.md) (D-169 to D-178). Story canon: [../vision.md](../vision.md).

## The arc in one line

The hero arrives, the wish for more is answered, and they learn the basics of fighting and
growing. By the end they're the strongest person Greenhollow has seen, the trials look placed
rather than natural, and the console shows another world.

## Targets (from the pacing frame)

| | Target | Notes |
|---|---|---|
| Length | 2–3 h | runs, falls and the grinding between them |
| Stages | 4 (3 new) | all 4 built (stage 4 D-210), and the ending (D-211) |
| Place | World 1, its edge | Greenhollow's wild, then its people |
| Scale | headline numbers ~10 → low hundreds | ATK 12 at the start; to be measured per guardian |
| System | **learning by doing** (D-184): skills grow from fighting, with ranks and guardian XP multipliers | the training minigames wait for arc 2 |
| Combat | Attack, then Dodge (Trail clear), Focus (stage 2 clear), Block (stage 3 clear), each kept by winning its technique trial (D-183, D-190, D-191) | Focus came back from arc 2 (D-190): it differs most from Dodge |
| New minigames | none (D-184) | |
| People | Maren, then his people | |
| System's voice | neutral facts | "Path home: n / ?" counts the trials |
| Hub change | dark constructs, a promise of arc 2; the console's second world at the end | |

**Grinding share:** growth comes from replaying fights and exploring side areas; checked with
the balance script and a simulated replay loop. To tune with playtesting.

## Stages

Each stage teaches one thing at a time, the way the Trail does. Arc 1 adds one button per stage
(D-183): Attack on the Trail, Dodge in stage 2, Block in stage 3, each with the skill that grows
from using it (Swordplay, Footwork, Shieldwork; D-185). Beyond that, combat grows through **what
enemies do** (attack patterns, groups, statuses).

### 1. Greenhollow Trail (built, D-145)

- **Teaches:** attacking and strike timing, with Attack only (D-183); growing by grinding
  (D-184): push out from Maren's campfire, head back to heal, push further (D-187). Kept short:
  15–20 minutes. **Clearing it opens Dodge.**
- **Guardian:** the Rootwarden, retuned for Attack only (HP 380, ATK 7.8, DEF 15, no saplings;
  TODO(tuning)). Simulated players clear in a median 22 fights (about 12–15 minutes).
- **Speed:** every Trail enemy has the hero's base SPD (10) until Dodge opens and Footwork can
  grow; speed differences start in stage 2.
- **People / System:** Maren; the first trial; "Path home: 1 / ?"; a pale pillar in the clearing.
- **Secrets:** a Swordplay shrine, hidden chests (one needs Perception 10); elites off the trail.

### 2. Ember Caves (built, D-189)

- **Teaches:** **dodging** (Stamina, Footwork) and **reading attacks**, one kind per depth:
  single hits from faster enemies (the first speed differences), delayed attacks, combos.
  **Clearing it opens Focus** (D-190; Block until then). Weaknesses moved out (D-189): to stage 4 or later, with a second weapon.
- **Shape:** the Trail's grinding loop, plus a second fire pit halfway down that becomes the base
  once lit. Target 25–35 minutes.
- **New enemies:** Cave Bat (fast), Ashcrawler (a 2-hit combo; placeholder name); ember bats
  (delayed fire breath). An Alpha Wolf elite guards gold in a side den.
- **Guardian:** the Cinderhide, retuned (HP 650, ATK 24, DEF 16; was 500/22/18 for a Focus hero).
- **People / System:** Maren points to the caves after the Trail; "Path home: 2 / ?"; a second
  pale pillar, warm to the touch.
- **Secrets:** a Footwork shrine, hidden chests (one needs Perception 10).

### 3. Hollowmere, Maren's people (built, D-180, D-190)

- **The first people beat:** Maren's village, its fields eaten by a blight. The hero is already
  stronger than anyone in it (the System's scans of the villagers).
- **Teaches:** **Focus**: Flurry for shells, Cleave for packs, and target order (hit the
  summoner). **Clearing it opens Block.** The blight poisons (D-201).
- **Shape:** the village is the camp (its hearth heals); three spokes in any order (fields west,
  old dig north, rot wood east), then the blight's heart south-east by the mere (D-203: bigger
  than stage 2, and the guardian isn't at the top).
- **New enemies:** Blightling, Husk Beetle (shelled), Rotcaller (summoner); since D-206 also the
  Chaff Mite (swarms), Blight Scarecrow (enrages), Dig Grub (small shells), Burrower (heavy),
  Rot Wisp (glass cannon); placeholder names.
- **Guardian:** the Blightmother, a shelled summoner.
- **People / System:** Elder Hollis, Bram; "Path home: 3 / ?".

### 4. The last trial: the pillar

- **Teaches:** **blocking** (Guard, Shieldwork; opened by Hollowmere's clear, D-190), then
  everything at once; a real guardian check. Weaknesses didn't land here (still open, below).
- **Statuses (D-202):** its regular enemies **bleed** the hero (each dodge costs HP: block
  instead), and the guardian **sunders** (each block costs 2 Guard: dodge that attack
  instead). The final fight asks dodge-or-block for every attack.
- **Place:** where the pale pillars lead: a trial site the System placed (D-125's hint grows).
- **Built (D-210):** the Pillar, three walled rings with the Stone Warden at the centre
  (stages.md); more encounters (D-212), magic attacks (D-215) and a three-phase Warden (D-219). **New enemies:** constructs: Shard Sentry, Splinter, Plinth Golem, Warden Shell,
  and the Stone Warden rebuilt; placeholder names. Unyielding (D-209) is learned here.
- **Arc end (built, D-211):** "Path home: 4 / ?", "A new world is within reach.", then the
  System's first odd line, "Excellent growth.", alone after everything else (D-221). The three constructs light up. On the Threshold a
  rift opens over the console with another world showing through, and the console lists World 2
  with one sealed entry. The Pillar's own pillar carries marks the System can't read.

## Training waits for arc 2 (D-184)

Arc 1's system is learning by doing: the hero grows only by fighting. The constructs stay dark
through arc 1, a visible promise; the minigames arrive in arc 2 as a multiplier on fight-learned
growth (how they multiply is open). The first fall is no longer a story beat. (D-182, constructs
opening one at a time, is superseded; so is arc 1's own new minigame.)

## Open (for the user)

1. ~~**What ends arc 1:**~~ the Stone Warden at the pillar, then the console's World 2 (D-211).
8. **Weaknesses:** arc 1 never gives the hero a second damage type, so weakness tiers (D-112)
   go untaught. Teach them in stage 4, or leave them to arc 2? (open-questions.md)
2. ~~**The settlement:**~~ Maren's people (D-180).
3. ~~**The new skill or minigame:**~~ none: training waits for arc 2 (D-184).
7. ~~**The unlock order:**~~ superseded (D-184).
4. ~~**Seasons:**~~ removed (D-181): time skips are authored story beats, told through
   dialogue. Within arc 1, World 1 holds still; Maren's aging waits for arc 3's return.
5. ~~**The Rootwarden without Cleave:**~~ retuned for Attack only (D-183); to playtest.
6. ~~**Order of stages 2 and 3:**~~ wild then people (D-189: stage 2 is built in the wild).
