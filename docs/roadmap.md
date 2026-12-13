# Roadmap

## Current focus

**Breadth first (D-021):** get a rough version of every pillar into the game before
polishing any. All three pillars now exist in rough form: training (Strike Calls),
exploration (overworld, town, cave) and combat (speed timeline, Focus, learn by doing).
Save/load exists (3 slots, world map only). Items are potions only since D-118 (gear, crafting and shops removed, to return as their own systems).
Two training minigames exist (Strike Calls, Swinging Sandbags), skills use big numbers with a
soft cap (D-047), and result screens animate XP gains (D-048). The status screen breaks every
stat down by source (D-049), which completes M1. **Now: M2, the real first region** ([design/m2-plan.md](design/m2-plan.md), D-055).
Region 1 ([design/regions/region-1.md](design/regions/region-1.md), D-057, D-058) is built: its
enemies and maps (Greenhollow, Ashford, two caves) replaced the sample world (D-059). Perception (D-077) and
significant skill levels (D-078, D-079) are built. Next: your playtest and tuning pass. The
Parry minigame moved to a later wave (D-076).
**Structure change (D-114):** the open world became a hub plus stages; first prototype built
([design/systems/stages.md](design/systems/stages.md)). Next topics: theming and story (incl. the hub).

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
- [ ] Combat rework: manual Dodge/Block, telegraphs, fast-forward (D-081 to D-083; `design/systems/combat-rework.md`)
  - [x] Step 1, the core: rings, Dodge + Stamina, Block + Guard, perfect block, auto toggle: 2026-12-12
  - [x] Playtest the feel (dodge window good; motion added; keys off WASD): 2026-12-12
  - [x] Step 2: elite/guardian patterns, statuses, Power Strike, Cleave at 100, balance: 2026-12-12
  - [ ] Playtest step 2
  - [x] Step 3: fast-forward: 2026-12-12 (removed after playtesting, D-105)
  - [x] Turn-based hero turns, Focus as an ability resource (D-088): 2026-12-12
  - [x] Playtest turn-based combat (feels a lot better): 2026-12-12
  - [x] Timed strikes on every attack (D-089): 2026-12-12
  - [x] Playtest timed strikes (Attack keeps timing; Perfect tightened, D-090): 2026-12-12
- [x] Rework the in-combat action menu: FF-style commands Attack / Abilities / Magic / Items / Wait / Flee (D-109): 2026-12-12
- [x] Enemy weaknesses: named tiers, region 1 table, revealed on first hit, mid-fight weapon swap (D-112): 2026-12-12
- [ ] Parry minigame, back in M2 (D-081), after the new combat is playtested
  - [x] Placeholder: a button in Ashford gives +10 Shieldwork levels (D-108): 2026-12-12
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
- [ ] Playtest the hub + stages prototype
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
- [ ] Later (user, 2026-12-12): theming and story, including the hub redesign and why there are stages
- [ ] Playtest and tuning

### Later (unordered)
- Strike Calls: playtest pass (see "Revisit after playtesting"), then doubles, holds, combos, real art/audio.
- Swinging Sandbags: playtest the wave version (D-043), then tuning.
- Gear (maybe under another name) and crafting as their own progression systems, unlocked later (D-118).
- More minigames, more progression layers.

## Done log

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
