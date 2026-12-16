# Balance reference

Measured pacing of the current systems, to design areas and enemies against. Numbers
change whenever tuning does: re-run the balance script and update this page.
The sample overworld, town and cave are placeholders that will be replaced (user,
2026-12-10), so their enemies are not tuned: what matters here is the system pacing.

**Tool:** `game/tools/balance_sim.gd`, a headless report (command in `CLAUDE.md`). It prints XP
per training run, skill levels per XP, and fight win rates for hero builds against
enemy groups (`--builds=`, `--groups=`, `--seeds=`).

## Statuses (2026-12-15, D-201)

Poison in Hollowmere and burns in the Ember Caves, measured the same way (150 seeds per cell,
fight win rates at reactions 0 / 0.5 / 0.8; builds Swordplay/Footwork/Endurance; no resistance
levels, so a real player who has learned some does a bit better).

| Fight (build) | Before | First try (2% poison, 6% burn) | Kept | Ticks at turn start (D-204) |
|---|---|---|---|---|
| 3 Blightlings (230/100/215) | 68 / 100 / 100% | 0 / 58 / 93% | 72 / 99 / 100% | 72 / 100 / 100% |
| 3 Blightlings + wolf (230/100/215) | 0 / 62 / 95% | 0 / 0 / 19% | 0 / 58 / 96% | 0 / 55 / 96% |
| Rotcaller (230/100/215) | 3 / 93 / 100% | 0 / 60 / 93% | 4 / 94 / 100% | 4 / 93 / 100% |
| Blightmother (350/170/300) | 0 / 0 / 49% | 0 / 0 / 5% | 0 / 2 / 54% (HP 470) | 0 / 3 / 44%; at HP 450: 0 / 4 / 53% (300 seeds) |
| 2 Ember Bats (120/50/110) | 70 / 100 / 100% | 0 / 22 / 60% | 14 / 91 / 100% | 9 / 84 / 98% |
| Cinderhide (240/104/230) | 0 / 88 / 98% | 0 / 78 / 100% | 0 / 84 / 99% | 0 / 89 / 100% |

Kept: poison 1% a stack, burn 4%, the inflicting hits weakened (see combat.md), and the auto
tactic only Waits out a burn below half HP. On auto (0) early Ember Bat pairs are still much
harder than before: auto is the weaker grinding mode (D-088).

## Stage 3, Hollowmere (2026-12-14, D-190)

**D-200 (2026-12-15): Flurry replaces Power Strike here.** Not re-run through whole stages;
fight win rates (150 seeds, Dodge and Focus) at Swordplay/Footwork/Endurance 230/100/215
(fresh from the caves) and 350/170/300 (at the clear), reactions 0 / 0.5 / 0.8:

| Fight | Before (Power Strike, stagger) | Flurry, shell at 2 hits; Blightmother 520 HP |
|---|---|---|
| Husk Beetle, fresh | 100 / 100 / 100% | 94 / 100 / 100% (HP left a bit lower) |
| Husk Beetle + Blightling, fresh | 100 / 100 / 100% | 26 / 100 / 100% |
| Blightmother, at the clear | 0 / 2 / 41% | 0 / 0 / 49% |

Cracking at the third hit instead made the dig much harder on auto (beetle + blightling 0% on
auto, fresh). At 650 HP the Blightmother was unbeatable without the stagger (3% at 0.8). Packs
and the Rotcaller don't use these abilities and didn't change.

**D-206, Hollowmere's new enemies** (build 230/100/215, the stage's start; win % at reactions
0 / 0.5 / 0.8, 150 seeds; for comparison 3 Blightlings 72 / 100 / 100%, Rotcaller 4 / 93 / 100%):

| Group | Win % |
|---|---|
| 4 Chaff Mites | 100 / 100 / 100% |
| 5 Chaff Mites | 1 / 89 / 100% |
| Blight Scarecrow + 2 Blightlings | 1 / 90 / 100% |
| 2 Dig Grubs | 100 / 100 / 100% |
| 3 Dig Grubs | 0 / 77 / 100% |
| Burrower | 100 / 100 / 100% |
| Burrower + Dig Grub | 2 / 92 / 100% |
| 2 Rot Wisps | 100 / 100 / 100% |
| 2 Blightlings + Rot Wisp | 100 / 100 / 100% |
| Rotcaller + Rot Wisp (auto tactic: the summoner first) | 0 / 2 / 8% |
| Rotcaller + Rot Wisp (the wisp first, a patched tactic) | 0 / 27 / 81% |
| Rotcaller + Blightling (existing) | 0 / 40 / 86% |
| Rotcaller + Husk Beetle (existing, dropped) | 0 / 0 / 0% |

**D-207, the tactic finishes off what it kills within two goes** (same builds; only the groups
that moved; stages 1 and 2 unchanged):

| Group | Before | After |
|---|---|---|
| Rotcaller + Rot Wisp | 0 / 2 / 8% | 0 / 26 / 89% |
| Rotcaller + Blightling | 0 / 40 / 86% | 0 / 53 / 95% |
| 3 Blightlings | 72 / 100 / 100% | 69 / 100 / 100% |
| Blightmother (350/170/300) | 0 / 7 / 53% | 0 / 99 / 100% |

The sims stand in for a player choosing targets at every reaction level; only reactions 0 is
auto-battle, and it barely moved. The Blightmother falls easily once her Blightlings die as they
come: her HP (450) was tuned on summoner-first targeting.

**D-208, the Blightmother retuned** for that targeting (350/170/300; 0 / 0.5 / 0.8):

| HP / ATK | Win % |
|---|---|
| 650 / 22 | 0 / 83 / 100% |
| 850 / 22 | 0 / 44 / 99% |
| 1050 / 22 | 0 / 14 / 94% |
| 800 / 28 | 0 / 32 / 98% |
| **750 / 32 (kept)** | 0 / 33 / 97% |
| 850 / 32 | 0 / 14 / 96% |
| 750 / 32, summons every 3 turns | 0 / 22 / 96% |
| 650 / 42 | 0 / 27 / 94% |

Good reactions stay near 95% whatever the numbers: a hero who dodges 80% of her attacks takes
little damage, and pushing that column toward 50% leaves typical reactions near 0%. So the
target is now hard at typical reactions, reliable at good ones (was 7 / 53%).

The Rot Wisp first poisoned (2 stacks a turn); with a Rotcaller that was unwinnable even wisp
first, so it hits for poison damage without the status. The auto tactic never kills the wisp
first (see open-questions). Stage-level fights to clear not re-measured (no stage sim kept).

30 simulated players through all three stages (the Trail and caves as below; Focus opens after
the caves). Hollowmere: each trip goes out one spoke from the hearth (4 safe steps, then 10 of
the spoke), pushed fields → dig → rot wood, then the heart. The auto tactic uses Focus (D-190).

| Reactions | Fights to clear | Falls / player | Levels after (Sw / En / Fw / Composure) |
|---|---|---|---|
| 0.5 | median 21 (7–31) | 3.0 (1.5 at the Blightmother) | 354 / 308 / 169 / 143 |
| 0.8 | median 19 (7–29) | 2.9 | 341 / 280 / 169 / 131 |

- The hero after the caves: HP ~169, ATK ~36, DEF ~21, SPD ~16 (Footwork), Focus 0.5 a turn.
- First pass (Blightling 45/14, Husk Beetle 120/18, Rotcaller 90/14, Blightmother 900/26): the
  spokes were free (no falls) and every fall was at the guardian.
- Blightmother 800/24: 29 fights but 2.5 falls at it per player; 650/22/16 kept (1.5).
- Good reactions barely help here: the hero is far faster than these enemies, and Focus does
  the work.

## Stage 2, the Ember Caves (2026-12-14, D-189)

30 simulated players grind the Trail (as below), then the caves: a line of steps out from the
mouth's fire pit, with a second pit halfway that heals once reached. Same rules as stage 1, and
after a loss to the guardian a player grinds 6 more fights before trying again. Dodge open;
`bot_reaction` is the share of dodges on time.

| Reactions | Fights to clear | Falls / player | Levels after (Sw / En / Fw) |
|---|---|---|---|
| 0.5 (typical) | median 28 (15–48) | 4.0 (1.7 at the Cinderhide) | 240 / 230 / 104 |
| 0.8 (good) | median 15 (8–30) | 1.5 | 214 / 196 / 93 |

- The hero after the Trail: HP ~133, ATK ~23, DEF ~14, SPD 10. The cave's enemies at their old
  numbers were beaten in passing (4 fights to clear); scaled up to the hero (above).
- The Cinderhide at its old 500/22/18 caused 11 falls a player (the hero reached it too
  early, past the weak old cave enemies); 800/30/20 with the scaled enemies, ~3 at it alone.
  650/24/16 kept.
- Three-enemy packs (three Cave Bats; Ashcrawler + 2 Cave Bats) caused most falls on the way
  and were removed.

## Stage 1 rebuilt for grinding (2026-12-13, D-187)

Maren's camp by the spawn is the only heal; random encounters by zone get harder northward.
Simulated players (40, auto-battle) walk the road from the camp: they push into the next zone
once a fight there costs under 25% HP, head home below 50% HP, and try the Rootwarden when they
reach the clearing above 60% HP. Encounters roll per step at the map's rate (6%, 6 grace steps).

- **Fights to clear:** median 22 (14–27); about 12 minutes at 30 s a fight and 0.25 s a step
  (real fights with timed strikes likely run longer).
- **Falls:** 2.5 per player: 44 pushing into the river, 30 at the Rootwarden, 25 walking home.
  With wolf + wolf in the river (replaced by wolf + bat): 3.4 per player.
- **Levels at the clear:** Swordplay ~110, Endurance ~122.
- **Rootwarden HP** 440 / 500 added falls at it (3.6 / 4.8 per player) more than useful
  grinding (median 12.8 / 14.4 minutes): kept at 380.

## Stage 1 with Attack only, replaying the old lesson trail (2026-12-13, D-183 to D-185; superseded by D-187)

The hero has Attack only on the Trail (no Dodge, Block or Focus), grows only from won fights,
and replays the trail's fixed fights (healing at the springs) until the Rootwarden falls.
40 simulated fresh heroes on auto-battle (no timed strikes, so Precision stays 0):

- **Runs to clear:** 2 (1 hero), 3 (38), 4 (1). Falls: 46 at the Rootwarden, 34 at the wood
  edge's wolf + bat.
- **Levels at the clear (mean):** Swordplay 108, Endurance 110, Footwork 0; max HP 131.
- **Equal speed (playtest, 2026-12-13):** the hero acted about twice as often as the slime
  (SPD 10 vs 6). Every Trail enemy now has SPD 10, ATK scaled by old SPD / 10. Before that:
  3–4 runs, Swordplay 118, Endurance 118, Footwork 28 (keeping up with the wolves).
- **Swordplay vs Endurance (playtest, 2026-12-13):** Swordplay outgrew Endurance (155 vs 45; the
  first slime alone gave +22 Swordplay): a dealt hit's size was measured against the target's
  max HP, and early enemies have far less HP than the hero, and a 30% roll made lucky jackpots.
  Fixed: both measure against the hero's max HP and roll on every hit (Swordplay 8 XP,
  Endurance 25 XP × the hit's size).
- **Rootwarden (HP 380, ATK 13, DEF 15, no summons), single fight, no skills but Swordplay:**
  0% at Swordplay 0 and 60, 70% at 100, 100% at 150.
- **The bridge:** two Bristlebacks back to back were 0% for a fresh hero without Block; one is
  54% at Swordplay 0, 100% from Swordplay 30.

Balance script: `--mechanics=none` runs fights with Attack only; builds are now
Swordplay / Footwork / Shieldwork / Endurance.

## Stage 1, the first trial (2026-12-13, D-145; before D-183, with Dodge and Block)

Fresh hero, the trail's lesson fights in order with HP carried (no Focus or potions), 200 seeds:

| Reactions | Without springs | With springs (as built) |
|---|---|---|
| Auto (none) | 0% reach the Rootwarden (wolves) | 0% (wolves: never dodging means an early fall) |
| 50% | 1% (Bristlebacks) | 97%, arriving at 34% HP before Maren's campfire |
| 80% | 71% | 100% |

The Rootwarden (HP 560, ATK 24, DEF 20), win % at 0 / 50 / 80 / 95% reactions, 100 seeds:

| Build (Lv / Swordplay / Footwork / Shieldwork) | 0 | 50% | 80% | 95% |
|---|---|---|---|---|
| Fresh | 0 | 0 | 0 | 49 |
| 2 / 60 / 40 / 20 | 0 | 2 | 51 | 100 |
| 3 / 100 / 60 / 40 (target) | 0 | 48 | 95 | 100 |
| 4 / 140 / 80 / 60 | 0 | 92 | 100 | 100 |

Lesson fights for a fresh hero (single fights at full HP): meadow and wood groups 100% even on
auto; a lone Bristleback 54% on auto, 100% with 50% reactions (it teaches blocking).

## Measured 2026-12-10 (after D-047)

### Training XP per run
A perfect bot; a run ended when it reaches tier T. Real players score less.

| Run ends at | Time | XP (Strike Calls / Swinging Sandbags / Brace Drill) |
|---|---|---|
| Tier 3 | ~10–15 s | 17 / 17 / 17 |
| Tier 5 | ~20–25 s | 84 / 90 / 90 |
| Tier 7 | ~35–40 s | 239 / 274 / 304 |
| Tier 9 | ~50 s | 511 / 555 / 625 |

(Brace Drill measured 2026-12-13, D-167.)

### Skill levels from XP (5 × 1.01^L per level, no multipliers)

| From | +100 XP | +300 XP | +1000 XP |
|---|---|---|---|
| Lv 0 | 18 | 47 | 110 |
| Lv 100 | 107 | 120 | 155 |
| Lv 200 | 202 | 207 | 224 |
| Lv 300 | 301 | 303 | 309 |
| Lv 400 | 400 | 401 | 403 |

So a few good runs reach Lv 100–150, and the soft cap bites around **Lv 300–400**
(Swordplay +30–40 ATK) until XP multipliers arrive. Each ×2 multiplier moves that
point up ~70 levels.

### Combat-only skills
About 20 fights against single wolves: Endurance ~Lv 40 (+10 HP). 20 fights against
ember bats: Fire Resistance ~Lv 22 (+2.2%).

### Fights
- Starting hero (Lv 1, ATK 12, DEF 7, HP 100): beats single sample enemies, loses to
  two wolves and the Stone Warden.
- After ~1–2 training runs (Swordplay 60, Footwork 40, hero Lv 2, ATK 20): beats the Warden
  every time, with about a third of HP left. Before D-047 the same took roughly 4–10 runs.
- **Fights were cliffs** (before D-051): win rate went from 0% to 100% over a small change in
  build (a 300-HP test Warden: 0% at Swordplay 60, 85% at 90, 100% at 120), because damage
  varied only ±10%. Variants tried on that Warden (win % at Swordplay 40/60/80/100/120/140):

  | Damage luck | 40 | 60 | 80 | 100 | 120 | 140 |
  |---|---|---|---|---|---|---|
  | ±10% (old) | 0 | 0 | 14 | 84 | 100 | 100 |
  | ±30% | 0 | 1 | 23 | 69 | 98 | 100 |
  | ±25%, 15% crit ×2 | 0 | 7 | 34 | 70 | 92 | 97 |
  | ±40%, 20% crit ×2.5 | 5 | 17 | 44 | 62 | 80 | 91 |

  Luck alone widens the ramp only so much: long fights average it out.
- **Now (D-051: ±25%, 1% crit ×2) the gradual part is the HP left on a loss.** Against the
  sample Warden, losses leave it at 48% HP (untrained), 41% (Swordplay 10), 32% (20),
  25% (30), then hero Lv 2 starts winning (65% at Swordplay 30, 95% at 40). The balance
  script prints this ("losses leave the enemy N% HP").

## Design notes for new areas
- Set a gate by picking the build a player should have (from the training tables
  above) and checking the area's fights with the script.
- Win rates still ramp fairly quickly; the defeat screen's "HP left" and best try carry
  the sense of progress before a gate opens. Crits are gone (D-100); timed strikes
  and the ±25% roll carry the swing.

## Stage 4, the Pillar (D-210)

Win % at reactions 0 / 0.5 / 0.8, 150 seeds, mechanics dodge + Focus + block. The sim's reaction
bot now plays the stage's rules (D-210): it blocks while bleeding and dodges a sundering attack;
otherwise it dodges as before. Builds Swordplay / Footwork / Shieldwork / Endurance.

| Group (350/170/40/300, the stage's start) | Win % |
|---|---|
| Shard Sentry | 100 / 100 / 100% |
| Shard Sentry + Splinter | 90 / 76 / 97% |
| Shard Sentry + 2 Splinters (inner) | 1 / 10 / 44% |
| 3 Splinters | 100 / 100 / 100% |
| 4 Splinters | 100 / 91 / 100% |
| Plinth Golem (HP 420) | 84 / 99 / 100% |
| Plinth Golem + Splinter | 44 / 100 / 100% |
| Warden Shell + 2 Splinters | 36 / 92 / 100% |
| Elite: Plinth Golem + 2 Splinters | 4 / 84 / 99% (92 / 100 / 100% at 420/200/100/360) |
| Shard Sentry + Warden Shell (not used) | 0 / 1 / 16% |

- **Bleeding at 4% a stack** made reacting worse than not: Shard Sentry + Splinter was 100% on
  auto, 60% at 0.5. At 2% reacting helps again, though not by much in that one group.
- **Block helps modestly:** without it (dodge + Focus), Sentry + Splinter 66% at 0.8 (82% with),
  Warden Shell + 2 Splinters 79% at 0.5 (92% with). A fresh blocker has 2 Guard.
- **The Stone Warden** at 450/210/120/380 (a hero grown through the stage): HP 1100: 0 / 58 /
  99%; 1300: 0 / 42 / 98%; **1450 (kept): 0 / 27 / 97%**, like the Blightmother (33 / 97%).
- Not measured: fights to clear the stage (no stage sim kept).

### More variety (D-212)

Same setup (350/170/40/300, reactions 0 / 0.5 / 0.8).

| Group | Win % |
|---|---|
| Sunder Sentinel + Splinter (outer) | 100 / 100 / 100% |
| 2 Rubble Hounds (outer) | 100 / 100 / 100% |
| Sigil Mote + Plinth Golem (middle) | 47 / 100 / 100% |
| 2 Sigil Motes + Warden Shell (middle) | 8 / 93 / 100% |
| Sunder Sentinel + Rubble Hound (middle) | 98 / 100 / 100% |
| Sunder Sentinel + Sigil Mote + Splinter (middle) | 88 / 100 / 100% |
| 2 Rubble Hounds + Splinter (inner) | 31 / 53 / 74% |
| Sunder Sentinel + 2 Splinters (inner) | 32 / 97 / 100% |
| Pillar Knight (inner) | 0 / 58 / 96% |
| Not used: 3 Hounds 2 / 2 / 1%; Hound + Shard Sentry 22 / 22 / 69%; Sentinel + Shard Sentry 0 / 9 / 52%; 2 Hounds + Mote 32 / 40 / 72% | |

- Three Hounds is a cliff: fast enemies take two goes per hero turn, and each bite bleeds.
- The Shard Sentry is harsh beside anything that isn't a Splinter.

### Magic shards (D-215)

The shard and sigil attacks became magic. With the hero's flat 5 `mdef`, MATK = ATK hit far
harder (Sentry + Splinter 64 / 80%, the Knight 21 / 67%, the Warden 9 / 65% at 0.5 / 0.8), so each
MATK was set near 0.7 × ATK. Reactions 0 / 0.5 / 0.8:

| Group | Before (physical) | After (magic) |
|---|---|---|
| Shard Sentry + Splinter (MATK 30) | 90 / 76 / 97% | 92 / 100 / 100% |
| Shard Sentry + 2 Splinters | 1 / 10 / 44% | 1 / 27 / 56% |
| 2 Sigil Motes + Warden Shell (MATK 28) | 8 / 93 / 100% | 8 / 92 / 100% |
| Pillar Knight (MATK 29) | 0 / 58 / 96% | 0 / 65 / 94% |
| Stone Warden (MATK 25; 450/210/120/380) | 0 / 27 / 97% | 0 / 31 / 92% |

The reaction bot can't dodge magic and gets a plain block from a "perfect" one, so good
reactions gain less against magic than against physical attacks.

### Warding's pace in stage 4 (D-216)

A throwaway run simulator (not kept): the stage-start build (350/170/40/300, dodge + Focus +
block) with the ×8 guardian XP bonus (×16 after the first Warden win), walking the shortest
route (77 steps in the outer ring, 31 middle, 11 inner; 6% a step after 6 grace steps, about 6
fights a run) through the real encounter tables, then the Warden. Full HP every fight; learning
kept on wins, lost on defeats; every skill learns. 20 runs of 6 runs each, averaged:

| After run | Warding Lv (0.5) | MDEF + (0.5) | Warden won (0.5) | Warding Lv (0.8) | MDEF + (0.8) | Warden won (0.8) |
|---|---|---|---|---|---|---|
| 1 | 22 | 2.5 | 5% | 17 | 1.9 | 55% |
| 2 | 54 | 6.4 | 10% | 77 | 9.0 | 90% |
| 3 | 92 | 10.9 | 50% | 130 | 15.6 | 100% |
| 4 | 121 | 14.5 | 95% | 148 | 17.8 | 100% |
| 6 | 190 | 23.0 | 100% | 184 | 22.2 | 100% |

At 0.1 MDEF a level, MDEF (5 base) passes the stage-start DEF (27) by about the sixth run. Stage
4's MATK was tuned at MDEF 5, so by the time a typical player beats the Warden (runs 3–4, MDEF
about 16–20) the Shard Rain hits about 35% softer than the tuning assumed.

**Halved to 0.05 MDEF a level (D-217)**, same sim:

| After run | MDEF + (0.5) | Warden won (0.5) | MDEF + (0.8) | Warden won (0.8) |
|---|---|---|---|---|
| 1 | 1.3 | 5% | 0.9 | 55% |
| 3 | 5.8 | 50% | 7.8 | 100% |
| 4 | 7.6 | 90% | 9.1 | 100% |
| 6 | 12.0 | 100% | 11.4 | 100% |

By a typical Warden win (runs 3–4) the Shard Rain hits about 20% softer than tuned; Warding
barely moves the Warden's win rate (the other skills' growth does).

**Perfect blocks on magic (D-218):** with a perfect block stopping more against magic too (no
Riposte), at 0 / 0.5 / 0.8: Shard Sentry + Splinter 92 / 100 / 100%, + 2 Splinters 1 / 28 / 58%,
2 Sigil Motes + Warden Shell 8 / 94 / 100%, Pillar Knight 0 / 70 / 96%, Stone Warden (450/210/120/380)
0 / 35 / 93%. A few points up, mostly at good reactions; no retune.

### The three-phase Stone Warden (D-219)

The user found the old Warden too easy. Their real win (play log, before D-215): Swordplay 444,
Footwork 277, Shieldwork 127, Endurance 303, Precision 298, Construct Slayer 89; 14 of 20 strikes
Perfect, won at 79% HP, while the Warden (SPD 12 against 26.6) got 11 attacks in. The sim agreed:
100% at 0.8 with 64–69% HP left. The sim now models such heroes (`--skills`, `--perfect`).

Two heroes (dodge + Focus + block), 150 seeds, reactions 0 / 0.5 / 0.8:
- **Stage hero:** 450/210/120/380 with Precision 200, Construct Slayer 50, Perfect share 0.5.
- **The user's hero:** as above, Perfect share 0.7.

| Warden | Stage hero | User's hero |
|---|---|---|
| Old (one phase, HP 1450) | — | 79 / 100% at 0.5 / 0.8 (perfect 0.3) |
| Three phases, HP 1450, ATK 40, MATK 25, SPD 16 | 0 / 0 / 1% | 0 / 3 / 36% |
| **HP 1100, ATK 32, MATK 20, Pillarfall 2.3, SPD 15 (kept, D-220)** | **0 / 8 / 49%** | **0 / 34 / 85%** |
| HP 1000, ATK 31, MATK 19, Pillarfall 2.3, SPD 15 (D-219) | 0 / 18 / 72% | 0 / 52 / 95% |

The two heroes are far apart, so no setting fits both targets (25 / 85% and 45 / 85%); the
D-219 kept the easier one. The user's first real fight against it (play log, 19:37): won in 25
turns at 49 / 201 HP (25%), 20 attacks in, 16 afflictions, 6 blocks (5 perfect) to 4 dodges,
both phases reached; "maybe could be a bit harder". D-220 moved to the harder row.
