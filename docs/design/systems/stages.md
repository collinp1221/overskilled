# Hub and stages

**Status:** Prototype (D-114). One hand-made stage; the hub is generic until the theming and story discussion.
**Code:** `game/systems/exploration/stage_def.gd` (StageDef), stage runs in `explorer.gd` and `world_state.gd`; scene `game/scenes/exploration/exploration.gd` (stage board, clear panel, auto-map, retreat key)
**Data:** `game/data/stages/*.tres` (file name = id); stage maps in `game/data/maps/` (`greenhollow_trail`)
**Tests:** `game/tests/systems/test_explorer.gd` (stage section), `test_save.gd`, `game/tests/data/test_game_data.gd`

## Purpose
Replaces the open world (D-114). Exploring every corner of one big world felt slow next to
training and combat. Instead there's a **hub** (all training and services; saving) and
**stages** picked from a board: compact dungeons you run, clear and replay. Some stages will be
hand-made, some generated and meant to be repeated (not built yet).

## Rules
- **The hub** is **the Threshold** (`Explorer.HUB_MAP`, map `threshold`, D-121): a platform
  adrift in the System's void, drawn as one slab of stone rather than tiles (D-132). Training
  constructs stand on it, and the **stage console**
  (marker kind `stages`) in the middle opens the stage list. You can save there or mid-stage (D-194). It's meant to change visibly through the story (not
  built yet).
- **Starting a run:** pick an open stage. The hero heals fully and starts at the first map's
  `@`. Each run brings back the stage's normal enemies, elites and guardians. Opened chests,
  used shrines and found secrets stay done for good.
- **Locked stages:** a stage opens once every stage in its `requires` is cleared. Technique
  trials don't gate it (D-195, reverses D-191's gate): a hero who skips one meets the next stage
  without the technique, falls, and comes back.
- **Clearing:** beating a guardian on a stage map clears it. The hero goes back to the hub
  (healed) and sees a result panel: time, best time, gold gained, first clear. Secrets are never
  counted for the player, here or on the console (D-199): finding one should be a surprise.
  Sets the flag `stage_cleared:<id>`.
- **Retreat:** R, then R again within 2 s. Back to the hub, keeping all loot, gold and XP.
- **Falling** in a stage: back to the hub, healed, losing the gold gained this run (gold above
  what you had when the run started). Outside stages the old 10% rule still applies.
- **In stages:** a faster walk (step delay 0.09 s vs 0.13 s in the hub), a run timer in the HUD,
  and an **auto-map** of explored tiles top right (M toggles it; unopened chests yellow, a seen
  guardian red). Sneaking (C) still works, tentatively (the user may remove it).
- **Time in the worlds (D-155, D-181):** time passes there at another, unpredictable rate, but
  it isn't simulated. **Time skips are authored story beats** (mostly a return to a world in a
  later arc), told through dialogue and changed places; an NPC line or place can depend on the
  story flag a skip sets. Re-entering a stage shows "World: <name>. Time elapsed: unknown."
  (`Explorer.RETURN_PROMPT`). (The random 1–4 seasons per run of D-152/D-157 were removed: replays
  drove the clock and multiplied the writing.)
- **Saved run state:** `WorldState.stage_id`, `stage_gold_start`, `stage_time`, `stage_best_times`.
  Saving isn't allowed in stages, so a loaded game is always in the hub.

### The opening (D-143)
- **Arrival:** the first time a new hero is in the hub (after the Earth intro), the System
  greets them by name in three System Prompts and points them at the console
  (`Explorer.ARRIVAL_PROMPTS`).
- **Training starts locked:** the training constructs are dark and their equipment is a faint
  ghost; using a construct only logs "The construct is dark. It doesn't answer you yet."
- **Training waits for arc 2 (D-184, supersedes D-143's first-fall unlock and D-182):** arc 1's
  system is learning by doing, so the constructs stay dark through arc 1, a visible promise.
  The first fall is no longer a story beat: it only sets the silent flag `story:first_fall`
  (Maren's "You again?"). Each construct opens on its own world flag `construct_open:<id>`
  (`Explorer.open_construct`, for arc 2); the constructs and their equipment light up one by one.
- Flags in the world state (saved): `story:arrived`, `story:first_fall`, `story:training_open`.
  A save from before the opening (any skill level or stage time) gets `arrived` and
  `training_open` silently; a save with `training_open` keeps every construct open.
- **Clears offer combat mechanics (D-183, D-191):** `StageDef.clear_mechanics` ("dodge", "focus",
  "block") are offered on the first clear: the clear panel shows "NEW TECHNIQUE", a System Prompt
  points to the proving ring, and the world flag `trial_offered:<id>` lists the trial at the
  hub's **proving ring** (D-192), a spot of its own left of the console: cold, unlit stone while no
  trial waits; while one does, ablaze (D-195): a halo over the platform, a ripple running out,
  turning runes and a column of light over the stone,
  dark (with a line) before any clear offers one; its list keeps won trials, dimmed as Learned
  (`Explorer.offered_trials`, `pending_trials`, `start_trial`). The stage console lists stages only. Winning the trial keeps the technique; a
  loss or flight closes it again at no other cost. A mechanic with no `data/trials/` file opens
  on the clear, as before (with "Combat technique unlocked: Dodge.").
- All wording is placeholder for the user to rewrite.
- **Calibrating the constructs (D-156):** once training is open, using a construct opens its
  menu: Train, or Calibrate for gold. Each calibration multiplies that construct's skill XP by
  `factor` (x1.25), up to its number of levels (`data/upgrades/<minigame id>.tres`,
  `ConstructUpgradeDef`: costs 60 / 180 / 450, all `TODO(tuning)`). They're kept as hero XP
  bonuses (source `calibration:<id>:<level>`), so they save with the hero and show in stat
  breakdowns. Gold's first sink since the shops went (D-118).

### The first trial: Greenhollow Trail (D-145, rebuilt for grinding D-187)
Stage 1 eases the player in and starts the story. A tutorial comes later. Arc 1's hero has
**Attack only** here (D-183); dodging and blocking are taught by stages 2 and 3. The stage is
kept **short** (target 15–20 minutes to the Rootwarden): the hero has the fewest mechanics.
- **Maren's camp is by the spawn (D-187):** Maren, and his campfire (a `campfire` marker, a spring drawn as fire), the only place
  in the stage to heal. The hero pushes out, heads back to the fire when hurt, and pushes further
  as they grow. The springs along the trail were removed.
- **Harder the further north (D-187):** random encounters by zone (`[zones]`), roads included
  (`<zone> *` lines). The camp itself (the tiles around the spawn) is safe.
  1. **Meadow** (`m`, just north of camp): slime, bat, slime + bat, slime + slime.
  2. **Wood edge** (`e`, the narrows): wolf, wolf + bat, sporeling ×2, wolf + sporeling.
  3. **River and bridge** (`r`): Bristleback, Bristleback + slime, Shellback, wolf + bat.
  4. **The Rootwarden's clearing** (no encounters).
  The fixed lesson fights (slime, bat, wolves, the bridge's Bristleback) were removed: they don't
  come back within a run, so they couldn't be ground.
- **Off the trail:** the deep wood (`c`, west: wolf pairs, sporeling packs, a lone Alpha Wolf)
  and the hills (`d`, east: Shellbacks and Bristlebacks). Optional, with the Alpha pack and the
  Shellback + Bristleback elite guarding treasure, and the secrets.
- **Speed (D-186):** every Trail enemy has the hero's base SPD, 10, until Dodge opens and
  Footwork can grow, so turns alternate evenly and "keeping up" doesn't fire here. Each enemy's
  ATK was scaled by its old SPD / 10 (slime 3.6, bat 6, wolf 13, Bristleback 10.8, Rootwarden
  7.8, sporeling 5.4, Shellback 7, Alpha Wolf 22.5; TODO(tuning)).
- **The Shellback, softened (D-188):** HP 75, DEF 7 (was 90 / 12): without an ability to
  crack it (Focus waits for arc 2) it took ~20 hits from a fresh hero. Still the Trail's
  highest DEF. TODO(tuning).
- **The Rootwarden (D-183, D-178):** retuned for Attack only and no Cleave: HP 380, ATK 7.8,
  DEF 15, no sapling summons (was 560/24/20 at SPD 6, with summons), TODO(tuning).
- **Measured (simulated grinding loop, [../balance.md](../balance.md)):** median 22 fights to the
  clear (14–27), about 12 minutes at 30 s a fight; about 2.5 falls per player, mostly pushing
  into the river too early or at the Rootwarden. Swordplay ~110, Endurance ~120 at the clear.
- **Story:** on the first entry the System frames the stage as a trial (`intro_prompts`); on
  the first clear it counts toward the way home (`clear_prompts`, "Path home: 1 / ?", D-124).
  **Maren**, a native hunter: talking to him shows the System's scan (Swordplay 14 after thirty
  winters; the hero passes that quickly, D-120). His lines change with the story (D-152, D-181,
  `data/dialogue/maren.tres`, placeholder wording): the first meeting (and the fire is there to
  rest by); after the hero's first fall ("You again?"); after the clear (awe: "What are you?").
  His aging moves to arc 3's return to World 1 (an authored time skip).
  A **pale pillar** like the Threshold's old ones stands in the clearing, grown through with
  roots: a hint that the System placed the Rootwarden (D-125).

### The second trial: Ember Caves (D-189)
Opens after the Trail (`requires`); Maren points to it after the clear. It teaches **dodging**:
Dodge opened on the Trail clear, and Stamina was raised for it (starts full at 2, +0.5 a turn).
**Clearing it opens Focus** (D-190; it was Block in D-189).
- **Fire pits** (`campfire unlit`): one at the mouth, one halfway down. Each lights on the first
  visit and stays lit across runs; they're the only places to heal. The hero pushes out from the
  mouth, finds the second pit, then pushes from there.
- **One kind of attack per depth** (zones, random encounters, TODO(tuning)):
  1. **Mouth** (`a`): Cave Bats (SPD 13, faster than the hero), alone or in pairs: plain single
     hits, the first speed difference ("keeping up" trains Footwork).
  2. **Middle** (`b`): Ember Bats (delayed Ember Breath, windup 1.6 s; it **burns**, D-201),
     Ashcrawlers, mixes.
  3. **Deep** (`c`): Ashcrawler combos (Pincers, 2 hits) in pairs and with Ember Bats.
  4. **The Cinderhide's hollow:** a 3-hit Claw combo and a heavy Cinder Breath (burns), enraged below
     30% HP. Retuned for Attack and Dodge: HP 650, ATK 24, DEF 16, SPD 8 (was 500/22/18).
- **Numbers** are set for a hero fresh from the Trail (HP ~133, ATK ~23, DEF ~14): Cave Bat
  50/15/4, Ember Bat 70/18/6, Ashcrawler 110/18/10 (HP/ATK/DEF), TODO(tuning).
- **Measured** (simulated players who cleared the Trail, [../balance.md](../balance.md)):
  typical reactions (50% of dodges on time) clear in a median 28 fights with about 4 falls;
  good ones (80%) in 15 fights with 1.5 falls. Footwork reaches ~100 (its first Max Stamina).
- **Off the path:** an Alpha Wolf elite in a side den guarding gold (its heavy attack previews
  the Cinderhide's), a hidden Footwork shrine, hidden chests (one needs Perception 10).
- **Story:** "Trial 2", "Path home: 2 / ?"; a second pale pillar, warm to the touch (D-125).

### The third trial: Hollowmere (D-190)
Maren's village (D-180), opened by the caves; Maren sends the hero there after the caves. It
teaches **Focus**, opened by the caves' clear: Flurry and Cleave arrive together (D-200) (the hero
is far past Swordplay 100 by now). **Clearing it opens Block** (taught in stage 4).
- **The map (redrawn bigger, D-203):** 60×46 tiles (was 40×32). The road comes in from the
  south into the village; the fields lie west, the old dig north (tunnels in the mountains,
  up a cart track), the rot wood east across a stream (one bridge), and the blight's heart
  south-east, a marsh down by the mere, reached through the rot wood. The guardian is no longer
  at the top of the map (stages 1 and 2 put theirs there).
- **The village is the camp:** the hearth (a lit `campfire`) is the only place to heal. Six
  cottages set at odd spots along a winding road, a well, barrels, the fields' hedges
  (`prop well`, `fence`, `fence_v`, `barrels`, D-203), trees between the yards (`prop house`), **Elder Hollis** (`data/dialogue/elder_hollis.tres`: a first meeting
  and an after-clear line) and Bram, a farmer; the System scans them (Swordplay 3 to 6).
- **Three spokes, any order,** each leaning on one use of Focus (zones, TODO(tuning)):
  1. **The fields** (`f`, west): Blightling packs of 2–4; swarms of 4–5 **Chaff Mites** (tiny,
     fast); the **Blight Scarecrow** with two Blightlings (it enrages below 40% HP, SPD ×2:
     Cleave while the pack is whole, then finish it). Cleave.
  2. **The old dig** (`d`, north): Husk Beetles (shelled); **Dig Grubs**, small shells in twos
     and threes (one Flurry can't open them all: pick); the **Burrower**, whose heavy Cave-In
     winds up for a turn. Flurry, or a Perfect strike, cracks a shell.
  3. **The rot wood** (`r`, east, across the stream): Rotcallers summon a Blightling on their first turn and
     every 3 turns, up to 2 standing. Hit the caller first, unless a **Rot Wisp** is with it:
     fragile (35 HP) and fast, its Rot Lash hits twice, so kill it first.
  4. **The blight's heart** (south-east, through the rot wood, by the mere): the **Blightmother**, a shelled summoner (two
     Blightlings every 4 turns) with a 2-hit Thorn Lash (poisons) and a heavy Rot Slam. HP 750, ATK 32 (D-208; 450 and 22 before, tuned on summoner-first targeting; 470 before D-204, 650 before D-200,
     when Power Strike's stagger held back her slam; 520 before D-201's poison), DEF 16,
     SPD 9.
- **Numbers** are set for a hero fresh from the caves (HP ~169, ATK ~36, DEF ~21, SPD ~16):
  Blightling 80/26/6 SPD 12, Husk Beetle 200/32/16 SPD 10, Rotcaller 150/28/12 SPD 12;
  D-206: Chaff Mite 36/24/6 SPD 15, Blight Scarecrow 200/30/14 SPD 8, Dig Grub 75/24/12 SPD 11
  (shelled), Burrower 260/34/15 SPD 9 (Cave-In: heavy, power 2.2), Rot Wisp 35/24/6 SPD 14
  (HP/ATK/DEF), TODO(tuning). The blight **poisons** (D-201): Blightlings, Rotcallers and the
  Blightmother; the hero learns Poison Resistance here.
- **Measured** (before the redraw; the bigger map means longer walks and more fights per
  trip, not re-measured; simulated players through all three stages, [../balance.md](../balance.md)):
  median 21 fights to the clear, about 3 falls (1.5 at the Blightmother), with typical or good
  dodging alike: Focus decides this stage more than reactions do.
- **Optional:** a Rotcaller + two Husk Beetles elite in the rot wood walls in a gold chest; two
  Husk Beetles in the dig; a hidden Composure shrine; hidden chests (one needs Perception 10).
- **Story:** "Trial 3", "Path home: 3 / ?". The villagers know Maren's word about the hero.

### The fourth trial: the Pillar (D-210)
- **Teaches:** blocking (Block opened on Hollowmere's clear), then everything at once. Every
  regular enemy **bleeds** the hero (each dodge costs HP, so block), and the guardian also
  **sunders** (each block costs more Guard, so dodge that attack).
- **The map (70×56, the biggest yet):** a trial site the System built where the pale pillars
  lead: three walled rings of flagstone courts, overgrown, with rubble, pools and alcoves, inside
  wild woods and hills. The gates alternate: in from the south (a lit fire pit outside the
  walls), round the outer ring to the north gate, round the middle ring to the south gate, then
  the centre court. A second fire pit just inside the north gate lights when used. The guardian
  stands at the **centre**, before a pale pillar (stage 1 and 2 put theirs north, stage 3
  south-east).
- **Zones:** `o` the outer ring (bleeders only: Shard Sentries, Splinter packs, a Warden Shell),
  `m` the middle ring (with a shell, a summoner and packs: Focus too), `i` the middle ring's
  south stretch before the last gate (the hardest groups).
- **Enemies (constructs, D-210), HP/ATK/DEF SPD, TODO(tuning):** **Shard Sentry** 150/44/18
  SPD 18, Shard Flurry: 3 hits of 0.4, magic (MATK 30, D-215), each bleeds (block the combo). **Splinter** 45/36/10
  SPD 17, packs of 3–4, a bleeding jab. **Plinth Golem** 420/48/24 SPD 9, a bleeding Edge
  Strike and a heavy Plinth Slam (2.4); sheds a Splinter on its first turn and every 3 (up to
  2). **Warden Shell** 220/46/22 SPD 11, shelled, a bleeding Shard Ram.
- **More variety (D-212), HP/ATK/DEF SPD, TODO(tuning):** **Sunder Sentinel** 170/40/20 SPD 13,
  Sundering Cut (1.1, sunders: dodge it beside bleeders you block). **Rubble Hound** 70/32/12 SPD
  20, Gravel Bite (2 hits of 0.5, bleeds), speeds up at 40% HP; in pairs (three was a cliff: 2%).
  **Sigil Mote** 50/40/8 SPD 14, a Spark (0.5) and a heavy Sigil Flare (3.0), both magic (MATK 28,
  D-215): block, interrupt it or kill it first. **Pillar Knight** 480/42/26 SPD 12, a sundering Knight's Edge (dodge it) and a bleeding 3-hit
  Shard Volley, magic at MATK 29 (D-215: block it): a rare roaming tough one in the last stretch.
- **Groups:** outer adds a Hound pair and Sentinel + Splinter; middle adds Mote + Golem, two
  Motes + Shell, Sentinel + Hound, Sentinel + Mote + Splinter; the last stretch adds two Hounds +
  Splinter, Sentinel + two Splinters, and the Knight.
- **The Stone Warden** (three phases, D-219, D-220): HP 1100, ATK 32, MATK 20, DEF 30, SPD 15, all
  TODO(tuning). The arc's final exam, a phase for each lesson:
  1. **The Keeper** (100–66%): **Stone Sword** (1.2, sunders: dodge it), **Shard Rain** (3 magic
     hits of 0.45, bleed: block them), **Pillarfall** (heavy 2.3, a turn's windup: interrupt it
     with Focus or keep Guard for it).
  2. **The pillar cracks** (66–33%): it calls 2 Splinters and grows a shell (75%: crack it with
     Power Strike or Flurry); adds **Verdict**, a mixed combo: sword (sunders), shard, shard
     (magic, bleed), sword. Dodge or block hit by hit.
  3. **Last stand** (below 33%): the shell shatters, SPD +40%, Verdict twice as likely, and
     Pillarfall's ring closes in 1.0 s, not 1.5.
- **Optional:** a Plinth Golem + two Splinters elite in the middle ring's west alcove, by a
  220-gold chest; a 120-gold chest; a hidden Shieldwork ×2 shrine and a hidden potion chest in
  outer-ring alcoves.
- **Story:** "Trial 4", "Path home: 4 / ?". The pillar at the centre can be examined: marks the
  System can't read ("Scan: [no data].", D-211).
- **Arc 1's ending (D-211):** the first clear adds "A new world is within reach.", then opens
  the three training constructs; last, alone after a pause, the System's first odd line,
  "Excellent growth." (its `clear_last_word`, D-221). Back
  on the Threshold, a rift hangs over the console's dais with another world showing through, and
  the console lists **World 2** under its own heading with one sealed entry, "Unknown".

## Data
`StageDef`: `id`, `display_name`, `description`, `maps` (first = start), `requires`, `order` (board order),
`intro_prompts` (System Prompts on the first entry, `%s` = the hero's name; flag `stage_entered:<id>`),
`clear_prompts` (on the first clear), `clear_last_word` (one line after everything else, shown alone, D-221), `clear_mechanics` (techniques it offers), `clear_constructs` (training
constructs its first clear opens, D-211), `world` (the console's heading for it, D-211). A world's stages are
listed once one of them is open, so World 2 appears on the Pillar's clear. A stage with no maps is
**sealed**: listed, not enterable (`world2_unknown`, a placeholder for arc 2).

| Stage | Maps | Boss | Notes |
|---|---|---|---|
| The Pillar | `pillar` (70×56) | Stone Warden | The fourth trial (D-210): three walled rings, gates alternating south / north / south, the guardian at the centre. Two fire pits (one lit on use). Its clear ends arc 1 (D-211). |
| Unknown (World 2) | none (sealed) | none | Arc 2's placeholder (D-211): listed after the Pillar's clear. |
| Greenhollow Trail | `greenhollow_trail` (40×41) | Rootwarden | The first trial (D-145): a lesson trail (meadow → wood edge → bridge → camp → clearing) with the deep wood west and the hills east. 4 secrets: a Swordplay ×2 shrine in the deep wood, three hidden chests (one needs Perception 10). The Alpha Wolf pack guards potions in its den; a Shellback + Bristleback elite guards a 150-gold ledge. |

The old open-world maps (`overworld`, `dripstone_hollow`, `greyfang_caverns`) were deleted (D-168);
they're in git history. Their enemies (ember bats, sporelings, the Cinderhide) stay as data;
the Stone Warden was rebuilt as the Pillar's guardian (D-210).

## Interactions
- Exploration: same map format, markers and encounters ([exploration.md](exploration.md)).
- Combat: guardian wins clear stages; defeats use the stage rule above.
- Save/load: the hub map has `save = true`.

## Open questions
- What a clear unlocks besides the next stage (rewards, hub content, training unlocks). Guardian
  and shrine XP multipliers stay one-time first-clear rewards (D-119); how they're handed out is open.
- Generated stages: how they're built, what makes them worth repeating.
- Should replays give anything for a faster time or full secrets?
- The hub's layout and theme, and why there are stages (theming and story discussion).
