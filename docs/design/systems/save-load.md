# Save / load

**Status:** Prototype (D-033)
**Code:** `game/systems/save/save_store.gd`, `Hero.to_save/load_save`, `WorldState.to_save/from_save`,
`Skill.restore`; Game autoload (`new_game`, `load_game`, `save_game`, `can_save`); title scene `game/scenes/title/`
**Tests:** `game/tests/systems/test_save.gd`

## Purpose

Keep progress between sessions. Everything progression-related must persist.

## Rules (agreed, D-033)

- **Save anywhere outside a fight** (D-194; was hub only, D-114): in the hub and mid-stage. A
  save mid-stage resumes the run where it was (`stage_id`, `stage_time`, `stage_gold_start`,
  the defeated and opened flags). A map can opt out with `save = false` in its `[map]` header.
- **Three slots.** The title screen shows each slot's summary, with *Continue* and *New game*.
  New Game asks for the hero's name first (D-122, D-123). Saves without a name load as "Hero".
  A new game only overwrites its slot when the player saves.
- Saving is manual: status screen (Tab) → *Save*. No autosave (not discussed; see open questions).

## Data

One JSON file per slot: `user://saves/slot_<n>.json` (on Windows:
`%APPDATA%\Godot\app_userdata\<project name>\saves\`).

```
{ version, saved_at, summary: {name, total_level, map_id, gold},
  hero:  {name, hp, skills: {<id>: {level, xp, discovered}},
         xp_bonuses: {<source>: {stat, factor}},
         inventory: {stacks: {<id>: n}, gear: [{id, upgrade, slot}]}},
  world: {map_id, pos, flags[], gold, inn_map_id, inn_pos, explored: {<map>: base64},
         best_tries: {<fight key>: enemy HP share left}} }
```

- **Only progress is saved.** Definitions (skills, enemies, base stats, maps) come from
  data, and loading rebuilds the hero from `HeroDef` and then applies the save. So tuning
  changes apply to old saves automatically.
- Skills in a save that no longer exist are skipped. New skills keep their defaults.
- Writes go to a `.tmp` file first, which is then renamed over the slot, so a crash mid-save can't destroy the old save.
- `version` is checked. Newer versions are refused. `SaveStore._migrate` is where format upgrades go.
  Version history: 1 = hero + world. 2 = adds `hero.inventory`. Version 1 saves load with the starting gear.
  3 = big skill numbers (D-047): skill levels x20, plus the progress toward the next old level
  turned into extra levels (e.g. 81% of a level → +16), caps dropped.
  4 = region 1 replaced the sample world (D-059): the world restarts in Ashford (only gold
  kept), the hero keeps levels, skills and items, and the sample's XP bonuses are dropped.
  5 = Parry renamed Shieldwork (D-101).
  6 = the hero level became the Battle Experience skill (D-117): level L → skill level L - 1,
  XP carried over. The slot summary shows the overall level ("Total Lv").
  7 = gear, materials and Bartering removed (D-118); potions kept.
  8 = the hub Ashford became the Threshold (D-121): heroes there move to its spawn, Ashford's
  flags and fog are dropped.
  9 = Battle Experience removed, Evasion and Bulwark folded into Footwork and Shieldwork (D-185):
  their levels are dropped. The hero also saves its open combat mechanics (`mechanics`, D-183);
  a save without them keeps Dodge and Block.

## Interactions

Hero (skills, level, HP), WorldState (exploration), maps (`save` flag).

## Open questions

- Autosave (e.g. a separate autosave slot on entering the world map)? Not wanted so far.
- Delete-slot option on the title screen?
- Playtime in the slot summary?
