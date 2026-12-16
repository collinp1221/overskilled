# Roadmap

## Current focus

**M2, the real opening (D-055), reshaped as a hub plus stages (D-114).** Breadth first (D-021)
still holds: every pillar exists in rough form, with placeholder tuning.

Where things stand (2026-12-15): **arc 1 is built end to end** and the user has played it through the Stone Warden.
- **Structure:** the Threshold hub (D-121, D-132, D-133) with a stage board; one stage,
  Greenhollow Trail, rebuilt as the first trial (D-145); since D-187 a short grind outward from Maren's camp to the Rootwarden.
  Stage 2, the Ember Caves (D-189), teaches dodging and opens Focus; stage 3, Hollowmere
  (D-190), teaches Focus and opens Block; stage 4, the Pillar (D-210), teaches blocking and
  ends arc 1 (D-211: a rift over the console, World 2 listed but sealed; the System's
  "Excellent growth." alone at the end, D-221). The old open-world maps
  were deleted (D-168).
- **Story and look:** System Fantasy (D-120 to D-127), the opening on Earth, name entry,
  System Prompts, and a visual pass that puts every screen in the System's look (D-128 to D-135).
- **Combat:** turn-based with timed strikes, manual Dodge/Block, Focus abilities, weaknesses
  (D-081 to D-112). Arc 1 opens Attack, then Dodge, then Focus, then Block (D-183,
  D-190). Progression is skills only, all learned in fights in arc 1 (D-184, D-185).
  Statuses (Bleeding, Sundered, D-201, D-202) and magic attacks (undodgeable, block them;
  Warding grows MDEF, D-215 to D-218) make each attack a dodge-or-block choice. Guardians can
  fight in phases with mixed combos (the Stone Warden, D-219, D-220).
  Potions are the only items (D-118).
- **Training:** Strike Calls, Swinging Sandbags and Brace Drill (Shieldwork, D-167); dark through
  arc 1, opened by its ending (D-211) with their current rules; in arc 2 they become a multiplier
  on fight-learned growth (D-184, how is open).

**Next, in order (2026-12-13, after the first-stage playtest):** (1) ~~first-stage follow-ups~~
(done: D-152 to D-156); (2) ~~the Shieldwork minigame~~ (done: Brace Drill, D-161 to D-167);
(3) ~~the story and the game's structure, on the pacing framework (D-169, `design/pacing.md`);
arc 1's skeleton (`design/arcs/arc-1.md`, D-179), then its stages~~ (arc 1 done, D-211; open for
arc 1: where weaknesses are taught, and a timed full playthrough); (4) hub growth;
(5) training progression, now arc 2's system (D-184): how the minigames multiply fight-learned
growth, construct calibration (D-156, a first pass), and whether shrines stay.

## Milestones

### M0: Foundation ✅
- [x] Pick engine (Godot 4, GDScript, 2D): 2026-12-09
- [x] Docs + CLAUDE.md structure: 2026-12-09
- [x] Headless test runner: 2026-12-09
- [x] Stat + modifier core (prototype): 2026-12-09

### M1: Rough slice of all three pillars (rescoped 2026-12-09, D-021) ✅
Everything rough and placeholder. Goal: the whole Train → Fight → Explore loop exists.
- [x] Core loop, skill effect model, starter stats/skills: 2026-12-09
- [x] Skill system + hero (stats, skills, traits, abilities): 2026-12-09
- [x] **Training:** shared minigame core + Strike Calls rough pass: 2026-12-09
- [x] **Exploration:** overworld + town + cave, fog, hidden shrine, guardian (fights stubbed): 2026-12-09
- [x] **Combat:** speed timeline, groups, traits, Focus, hero levels, learn by doing: 2026-12-09
- [x] **Loop hookups:** shrines and guardians raise caps; training makes the warden beatable: 2026-12-09
- [x] Save / load of progression (3 slots, world map only): 2026-12-09
- [x] Stat screen showing where numbers come from (per-source breakdown, D-049): 2026-12-10

### M2: The real opening (D-055)
The real first region, designed and tuned, replacing the sample maps. Plan: `design/m2-plan.md`.
- [x] Plan agreed (answers to Q1–Q8): 2026-12-10
- [x] Region 1 on paper: 2026-12-10 (names pending)
- [x] New enemies, the maps (Greenhollow, Ashford, two caves) and a balance pass: 2026-12-10
- [-] ~~Parry minigame~~: moved to a later wave (D-076)
- [x] Significant skill levels: ranks, rank bonus, three rank unlocks (D-078, D-079): 2026-12-10
- [x] Perception field skill; noticing replaces searching (D-077): 2026-12-10
- [x] Sample maps removed: 2026-12-10
- [x] Combat rework: manual Dodge/Block, telegraphs, fast-forward (D-081 to D-083; `design/systems/combat-rework.md`): 2026-12-12
  - [x] Step 1, the core: rings, Dodge + Stamina, Block + Guard, perfect block, auto toggle: 2026-12-12
  - [x] Playtest the feel (dodge window good; motion added; keys off WASD): 2026-12-12
  - [x] Step 2: elite/guardian patterns, statuses, Power Strike, Cleave at 100, balance: 2026-12-12
  - [-] ~~Playtest step 2~~: folded into the next full playtest
  - [x] Step 3: fast-forward: 2026-12-12 (removed after playtesting, D-105)
  - [x] Turn-based hero turns, Focus as an ability resource (D-088): 2026-12-12
  - [x] Playtest turn-based combat (feels a lot better): 2026-12-12
  - [x] Timed strikes on every attack (D-089): 2026-12-12
  - [x] Playtest timed strikes (Attack keeps timing; Perfect tightened, D-090): 2026-12-12
- [x] Rework the in-combat action menu: FF-style commands Attack / Abilities / Magic / Items / Wait / Flee (D-109): 2026-12-12
- [x] Enemy weaknesses: named tiers, region 1 table, revealed on first hit, mid-fight weapon swap (D-112): 2026-12-12
- [x] Shieldwork minigame (was Parry; back in M2, D-081): Bolt Deflection (D-158), replaced by Brace Drill (D-167): 2026-12-13
  - [x] Placeholder: a button gives +10 Shieldwork levels (D-108), now at the Threshold's shield rack (D-133): 2026-12-12
- [ ] More skills from combat and exploration (added 2026-12-10, discussion first)
  - [x] Precision, learned by timed strikes; crits removed (D-100): 2026-12-12
  - [x] Evasion and Bulwark take the timing windows; Precision gets the strike windows;
        Parry renamed Shieldwork (D-101): 2026-12-12
  - [x] Damage types (delivery + damage type) and a resistance skill per type: slash, pierce,
        blunt (weaker), fire, poison (D-102): 2026-12-12
  - [x] Slayer skills (enemy families), Field Medicine, Escape Artist; fled fights teach (D-103): 2026-12-12
  - [x] Sneak mode (C toggle) and the Stealth field skill (D-104): 2026-12-12
  - [x] Bartering field skill (D-106): 2026-12-12
  - [x] Skill discovery: conditions, first XP, trained skills via their minigame (D-107): 2026-12-12
  - [ ] Later (user, 2026-12-12): combat skills set aside for now. Next candidates when we
        return: Breaker, Insight, Momentum, Vitality; Perfect-strike effects; the Endurance HP question
  - [ ] Later (user, 2026-12-12): field skills (Scavenging, Foraging, Lockpicking, …) and
        exploration mechanics in general, as one discussion. Combat skills and mechanics come first.
  - [ ] Revisit milestones once this wave's skills are in
- [x] Hub + stages prototype: stage board, Greenhollow Trail, retreat / fall / clear, faster walk, auto-map (D-114): 2026-12-12
- [x] Hero level → Battle Experience skill; overall level = sum of skills (D-117): 2026-12-12
- [x] Gear, crafting, shops and Bartering removed; fixed sword and shield; potions only (D-118): 2026-12-12
- [x] Setting and tone: System Fantasy, sincere turning absurd (D-120): 2026-12-12
- [x] The hub becomes the Threshold: platform in the void, constructs, central console (D-121): 2026-12-12
- [ ] Hub growth through the story (D-121): how and when it changes
- [x] Name entry on a new save (D-122, D-123): 2026-12-12
- [x] Messages styled as System Prompts (D-122, D-123): 2026-12-12
- [x] Opening scene on Earth: the wish and the first System Prompt (D-127, D-128): 2026-12-12
- [x] Visual pass: System windows and construct spaces for training (D-129): 2026-12-12
- [x] Visual pass: battle as the world with the System overlay (D-130): 2026-12-12
- [x] Battle backdrop in the colours of the terrain the fight started on (D-131): 2026-12-12
- [x] The hub drawn as one floating stone slab, not a grid (D-132): 2026-12-12
- [x] Hub structures: training equipment, console dais and pylons, old pillars (D-133): 2026-12-12
- [x] Title screen in the System's look (D-134): 2026-12-12
- [x] Stage maps drawn without squares; System HUD, log and minimap (D-135): 2026-12-12
- [x] Stamina and Guard regenerate slowly (D-136); skill ranks raise the regen (D-137); fights start with 1 each (D-138); perfect block reduces instead of negating (D-139): 2026-12-12
- [x] No prompts over the combat result; new skills marked on their bars, with their flavour line (D-140, D-141): 2026-12-12
- [x] Shellback tough but fair: no slash resist, DEF 12, Perfect strikes crack shells (D-142): 2026-12-12
- [x] The opening at the Threshold: greeting, training locked until the first fall (D-143): 2026-12-12
- [x] Greenhollow Trail as the first trial: lesson fights, springs, Rootwarden retune, Maren (D-145): 2026-12-13
- [x] Interact key with hints, paged dialog box, placeholder hero sprite with a walk cycle (D-146): 2026-12-13
- [x] Defeat screen: the System retrieving the hero instead of enemy stats (D-147): 2026-12-13
- [x] Theming and story: setting, the System as villain, the arrival, the hub redesign (D-120 to D-135): 2026-12-12
- [ ] Full playtest of everything since the hub + stages change (structure, combat step 2, story, new look)
- [ ] Tuning pass after the playtest (incl. the Rootwarden on auto-battle, ~10% win rate)
- [ ] Stage 2
  - [x] Decide the old open-world maps (overworld, two caves): deleted (D-168): 2026-12-13
- [ ] Which world each stage belongs to (pinned story question, D-124)

### Later (unordered)
- Strike Calls: playtest pass (see "Revisit after playtesting"), then doubles, holds, combos, real art/audio.
- Swinging Sandbags: playtest the wave version (D-043), then tuning.
- Gear (maybe under another name) and crafting as their own progression systems, unlocked later (D-118).
- How milestone multipliers are handed out; tactics for auto-battle.
- More minigames, more progression layers.

## Done log

- 2026-12-15: "Excellent growth." shows alone, after every other prompt (D-221); System Prompts wait while the Stage Clear window is up. Combat report skill rows no longer run into their gain. Docs tidied after arc 1.
- 2026-12-15: The Stone Warden a step harder (D-220); the Stage Clear window draws again (broken since the arc ending's board change).
- 2026-12-15: The Stone Warden fights in three phases (D-219): enemy phases and mixed-hit combos (Verdict), a phase banner.
- 2026-12-15: A perfect block works on magic, without the Riposte (D-218).
- 2026-12-15: Warding halved to 0.05 MDEF a level after measuring its pace (D-217).
- 2026-12-15: Warding (D-216): a skill that grows magic defence (MDEF), learned from magic hits.
- 2026-12-15: Stage 4's shard and sigil attacks are magic (D-215): undodgeable, so block; a violet ring and "(Magic)" tag mark them.
- 2026-12-15: Dodge's window tightened to 0.13 s (cap 0.19 s; D-214).
- 2026-12-15: Defeated enemies fade out of battle and the rest re-form (D-213).
- 2026-12-15: The Pillar's random fights get four more constructs (D-212): Sunder Sentinel, Rubble Hound, Sigil Mote, Pillar Knight.
- 2026-12-15: Arc 1's ending (D-211): the Pillar's clear opens the constructs and lists World 2 (sealed); a rift over the console; the System's first "Excellent growth."; examinable props and flag-dependent markers.
- 2026-12-15: Stage 4, the Pillar (D-210): three walled rings, four bleeding constructs, the Stone Warden rebuilt; Unyielding, the Sundered tolerance skill (D-209).
- 2026-12-15: Blightmother retuned for smart targeting: HP 750, ATK 32 (D-208).
- 2026-12-15: Auto tactic finishes off what it kills within two goes (D-207).
- 2026-12-15: Hollowmere: five new enemies (D-206): Chaff Mite, Blight Scarecrow, Dig Grub, Burrower, Rot Wisp.
- 2026-12-15: Overworld lag fixed: marker index, cached minimap, terrain cached in chunks (Hollowmere 93 → 9 ms a frame).
- 2026-12-15: Statuses tick at the start of the turn (D-204); auto-battle at x2, E for x4, fights you play at x1 (D-205); status damage effects.
- 2026-12-15: Hollowmere redrawn bigger (D-203): an irregular village with a well, fences and barrels; the heart moved south-east, by the mere.
- 2026-12-15: Status ground rules (D-202); Sundered built (blocks cost more Guard) for stage 4's guardian, Bleeding planned for stage 4's enemies.
- 2026-12-15: Lingering statuses (D-201): Poisoned (Hollowmere), Burning (Ember Caves; Wait puts it out), Bleeding (built, for arc 2); each trains its resistance.
- 2026-12-15: Flurry (3 fast strike rings, cracks shells) is the early ability; Power Strike interrupts heavy attacks instead of staggering and unlocks at Swordplay 500; Blightmother HP 520 (D-200).
- 2026-12-15: Secret counts removed from the stage console and the clear panel (D-199).
- 2026-12-15: Debug tools (D-197): a play log and F9 bug snapshots (`--snapshot=latest`); the debug train button removed. Abilities and Magic hidden from the combat menu until unlocked (D-198).
- 2026-12-15: Trials no longer gate the next stage; the proving ring is dark when idle and blazes while a trial waits (D-195).
- 2026-12-15: Saving mid-stage (D-194): every map allows saving outside a fight; a save resumes the run.
- 2026-12-15: Fights are no longer resolved in passing (D-193): every encounter is fought on screen.
- 2026-12-15: Technique trials moved to their own spot in the Threshold, the proving ring (D-192); the console lists stages only. Test saves for the trials (`tools/make_test_saves.gd`).
- 2026-12-15: Technique trials (D-191): a clear offers its technique (shown on the clear panel), and a guided trial fight at the console opens it; the next stage waits on it; the status screen lists techniques.
- 2026-12-14: Stage 3, Hollowmere (D-190): Maren's village teaches Focus (opened by the caves' clear) and opens Block; Blightling, Husk Beetle, Rotcaller, the Blightmother; scheduled summoners; the auto tactic uses Power Strike and targets summoners; cottages.
- 2026-12-14: Stage 2, the Ember Caves (D-189): teaches dodging, one kind of attack per depth; fire pits light on the first visit; new Cave Bat and Ashcrawler; the Cinderhide retuned as guardian; Stamina starts full (2) and comes back faster (0.5); clearing it opens Block.
- 2026-12-13: Maren drawn as a person; Shellbacks softened (D-188).
- 2026-12-13: Greenhollow Trail rebuilt for grinding (D-187): Maren's camp by the spawn is the only heal, random encounters get harder northward, springs and fixed lesson fights removed; Trail enemies at the hero's speed (D-186).

- 2026-12-13: Arc 1 becomes learning by doing (D-184): training waits for arc 2, the first fall is no longer a beat; Swordplay, Footwork and Shieldwork learn in fights, Evasion and Bulwark fold in, Battle Experience removed (D-185); Attack only on the Trail, Dodge and Block open on stage clears (D-183); Focus gated to arc 2 (D-178); the Rootwarden and the bridge retuned.

- 2026-12-13: Brace Drill, the user's first-person osu idea (D-161), put on a beat (D-162 to D-166) and made Shieldwork's minigame on the Threshold, replacing Bolt Deflection (D-167).

- 2026-12-13: Bolt Deflection, the Shieldwork minigame (D-158), reworked so the free shield guards wards and deflects crack emitters (D-159); one broken ward ends the run and every bolt needs a click (D-160).

- 2026-12-13: First-stage follow-ups: seasons and Maren's changing lines (D-152), the System's threat assessment (D-153), outclassed fights resolved in passing (D-154), gold calibrates the training constructs (D-156).

- 2026-12-13: Greenhollow Trail rebuilt as the first trial, teaching attack, dodge and block on the way to a designed first fall (D-145).
- 2026-12-12: Visual pass: every screen in the System's look; hub and stages drawn without squares (D-129 to D-135).
- 2026-12-12: Story foundation: System Fantasy, the System as villain, the opening on Earth, name entry, System Prompts (D-120 to D-128).
- 2026-12-12: Hub + stages replace the open world (D-114); skills-only progression (D-117); gear removed for now (D-118).
- 2026-12-12: Combat rework: turn-based, timed strikes, Dodge/Block, Focus, weaknesses (D-081 to D-112).
- 2026-12-09: Project set up (M0).
- 2026-12-09: Core loop and pillars agreed (D-008 to D-014).
- 2026-12-10: Significant skill levels: named ranks on a shared ladder, +10% per rank, rank-up banners, Light Step / Steady Guard / Recovery (D-078, D-079).
- 2026-12-10: Perception field skill: hidden things are noticed by walking near, secrets have levels, no search key (D-077).
- 2026-12-10: Overworld random encounters by zone and terrain, roads safe (D-054).
- 2026-12-10: Physical/magic split: MATK and MDEF, magic attacks use them (D-053).
- 2026-12-10: Crit Damage stat (+100% base, D-052); physical/magic split agreed as direction.
- 2026-12-10: Fights: ±25% damage, 1% crits, defeat screen shows HP left and best try (D-051).
- 2026-12-10: Balance check after D-047: pacing measured, balance script added (`design/balance.md`).
- 2026-12-10: Status screen: per-source stat and skill breakdowns; M1 done (D-049).
- 2026-12-10: Result screens: XP bars fill level by level after training and combat (D-048).
- 2026-12-10: Skills: big numbers, no caps, soft cap with XP multipliers from guardians and shrines, 60% dodge/parry ceiling (D-047).
- 2026-12-09: Swinging Sandbags (Footwork) rough prototype playable, trainer in town (D-042).
- 2026-12-09: Strike Calls rough prototype playable. Breadth-first plan adopted (D-021).
- 2026-12-09: Rough exploration slice playable (D-026).
- 2026-12-09: Rough combat playable, all three pillars connected (D-032).
- 2026-12-09: Save/load with 3 slots and a title screen (D-033).
- 2026-12-09: Items and gear: inventory, 4 slots, shop, smith, drops, upgrades, absorption (D-037, D-038).
