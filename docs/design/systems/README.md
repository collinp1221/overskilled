# Systems index

Every game system gets a doc here (template in [../../CLAUDE.md](../../CLAUDE.md)).
Most systems are ultimately **sources of stat modifiers** that feed [Stats](stats.md).
For how the systems fit together, see [../core-loop.md](../core-loop.md).

| System | Pillar | Status | Doc | Notes |
|---|---|---|---|---|
| Stats & modifiers | All | Prototype | [stats.md](stats.md) | Core pipeline that every progression path feeds. Status screen breaks each stat down by source (D-049) |
| Training minigames | Training | Prototype | [training-minigames.md](training-minigames.md) | Shared core + Strike Calls (rough, D-021) |
| Skills (+ Hero) | Training | Prototype | [skills.md](skills.md) | Unit of training. XP, uncapped levels with a soft cap, XP multipliers, effects: stats, traits, abilities (D-010, D-015, D-016, D-047) |
| Combat | Combat | Prototype | [combat.md](combat.md) | Speed timeline, groups, Focus, rewards, learn-by-doing skills (D-027 to D-031), timed strikes, no crits, timing windows from combat skills, damage types and resistances, Slayer / Field Medicine / Escape Artist (D-089 to D-103) |
| Exploration (world map & areas) | Exploration | Prototype | [exploration.md](exploration.md) | ASCII maps, fog, doors, hidden things, shrines, guardians, random encounters by zone and terrain (D-022 to D-026, D-054); markers that depend on flags, examinable props (D-211) |
| Items (consumables) | All | Prototype | [items.md](items.md) | Potions only, from chests and drops; gear, crafting and shops removed until their own system (D-118). Was: 4 slots, gear effects like skills, shops/drops/crafting, upgrades (D-034 to D-036) |
| Battle Experience (grinding) | Combat | Removed | [combat.md](combat.md) | Was the hero level (D-117); removed, the skills learned by doing are the grinding (D-185) |
| Overall level | All | Prototype | [skills.md](skills.md) | Sum of every discovered skill's level, shown in HUD, status and saves (D-117) |
| XP gain screen | All | Prototype | [xp-gain-screen.md](xp-gain-screen.md) | Training and combat result screens fill every XP bar that moved, one fill per level (D-048) |
| Save / load | n/a | Prototype | [save-load.md](save-load.md) | 3 slots, world map only, JSON, progress-only (D-033) |
| Skill discovery | Skills | Prototype | [skills.md](skills.md) | Trained skills on entering their minigame; others on first XP or a counted condition, no XP before (D-107) |
| Sneak mode and Stealth | Exploration | Prototype | [exploration.md](exploration.md) | C toggles sneaking: slower walk, fewer random fights, trains Stealth (D-104) |
| Combat rework | Combat | Prototype (steps 1–3) | [combat-rework.md](combat-rework.md) | Telegraphed attacks with manual Dodge (Stamina) and Block (Guard), perfect blocks, no passive chances, heavy/combo/delayed attacks, statuses (lingering ones: Poisoned, Burning, Bleeding, D-201), Power Strike, turn-based hero turns (D-081 to D-088; fast-forward removed in D-105). Shieldwork's minigame is Bolt Deflection (D-158) |
| Significant skill levels | All | Prototype | [significant-levels.md](significant-levels.md) | A shared ladder of named ranks, +10%/rank bonus, rank-up banners; Light Step, Steady Guard, Recovery (D-078, D-079) |
| Hub and stages | Exploration | Prototype | [stages.md](stages.md) | Hub with a stage board; stages run, retreat (keep loot), fall (lose run gold), clear (result panel); faster walk and auto-map (D-114); stage 1 is the first trial (D-145); seasons (D-152); gold calibrates the constructs (D-156); stages 1–4 and arc 1's ending, World 2 sealed on the console (D-210, D-211) |
| Perception (field skill) | Exploration | Prototype | [perception.md](perception.md) | Noticing replaces the search key; trains by exploring; secrets have levels (D-077) |
| Debug tools | All | Prototype | [debug-tools.md](debug-tools.md) | Play log of fights, stage runs, trials and training; F9 bug snapshots with a screenshot, loadable with `--snapshot=latest` (D-197) |
