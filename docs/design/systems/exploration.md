# Exploration

**Status:** Prototype. Rough M1 slice built (D-021, D-026). Since D-114 the world is a hub plus stages ([stages.md](stages.md)); the open-world maps are unreachable for now.
**Code:** `game/systems/exploration/` (`explorer.gd`, `map_data.gd`, `map_marker.gd`, `terrain.gd`, `world_state.gd`); scene `game/scenes/exploration/`
**Data:** `game/data/maps/*.map`: region 1 (D-059): `threshold` (the hub, D-121; replaced the town `ashford`) and the stages' maps (`greenhollow_trail`). The open-world maps (`overworld`, `dripstone_hollow`, `greyfang_caverns`, region 1: [../regions/region-1.md](../regions/region-1.md)) were deleted (D-168).
**Tests:** `game/tests/systems/test_explorer.gd`, map checks in `game/tests/data/test_game_data.gd`

## Purpose

The third pillar. A mysterious, *full* world with valuable rewards hidden everywhere.
Exploring feeds training (new minigames, XP shrines, gear) and leads to
fights. See [../core-loop.md](../core-loop.md).

## Agreed (2026-12-09)

- **Overworld + subareas (D-022).** A large overworld map you walk across. Towns,
  dungeons, caves and so on are entered as their own smaller maps. Secrets can hide at both scales.
- **Tile-by-tile movement (D-023)** on a grid, like early Final Fantasy.
- **Encounters: both kinds (D-024).** Visible enemies in some places, random encounters in others.
- **Exploration rewards that feed training (D-025):**
  - **New minigames / trainers:** trainers, training equipment, harder minigame variants.
  - **XP shrines:** hidden shrines or relics that multiply one skill's XP for good (D-047).
  - **Gear and items:** chests and secret spots.
- Field skills gate some spots, sparingly (D-012).
- Discovery records ("12/15 secrets found") are **not** wanted: the game never tells the player how
  many secrets a place has or how many are found (D-199). Secrets should feel mysterious.

## Details (approved, D-026)

### Where each encounter type is used
- **Overworld: random encounters (D-054, replaces visible enemies here).** Somewhat
  infrequent so walking isn't annoying, but frequent enough to farm. Each area of the map
  (a zone) has its own encounter table per terrain type, so two forests can differ and a
  forest can differ from the plains next to it (they can share enemies). Roads are safe.
  Strong visible enemies (elites) still guard treasure and paths.
- **Dungeons and wild zones** (deep forest, caves): random encounters too, which
  bring the classic "push deeper" tension. Each area has a danger level that sets enemy strength.
- **Light Step (Footwork 50, D-079):** the hero's `encounter_rate` stat (base 1.0, −0.15
  from Light Step) multiplies every encounter chance. (Its place is up for the milestone revisit.)
- **Sneak mode (D-104):** **C** toggles it (kept for the session, `Game.sneaking`). While
  sneaking the hero walks at 70% speed and is drawn smaller and dimmer, and the encounter
  chance is × `SNEAK_RATE` (0.6) × (1 − `stealth`). It's opt-in, so grinding (walking
  normally) keeps the full rate. Each step in an encounter area that doesn't start a fight
  teaches **Stealth**, a field skill (0.2 XP a step): `stealth` grows with diminishing returns
  toward 80% (half of that at level 500 after ranks), so sneaking never removes every fight.
  Code: `Explorer.sneaking`, `Explorer.encounter_factor()`.
- **Pacing (placeholder):** after a fight or on entering a map, 6 grace steps with no
  encounters; then each step rolls the table's rate (5% grass, 8% forest on the sample
  overworld). Measured: about one fight per 24 steps on grass, per 20 in woods.
- **Bosses and guardians:** always visible, fixed fights. Beating them opens paths
  and gives a training XP multiplier (guardians, D-047).

### Making the world feel mysterious and full
- **Fog of war:** unexplored map is dark and reveals as you walk, so there's always
  an edge to push.
- **Something every few screens.** A rough density target: one notable thing
  (chest, secret, shrine, trainer, landmark, guardian) per ~10×10 tiles of overworld.
- **Hidden tiles (D-077):** some secrets are invisible until **noticed**. There is no
  search key: walking within notice range finds a secret if Perception reaches its level,
  and otherwise "senses" it once and leaves a **?** on the map. See [perception.md](perception.md).
- **Landmarks** visible from a distance (a tower, a glowing tree) that pull you toward them.
- **Rumors** from townsfolk hint at secrets ("they say the old well isn't dry").

### Towns
A town is a small map with: **trainers** (minigames), an **inn** (shops and the smith were removed, D-118)
(rest, and maybe save), and **townsfolk** (rumors). Later: town-specific trainers
found only there.

### Dungeons
Denser and more dangerous. They have random encounters, chests, maybe a shrine,
and a boss at the end. Later: generated dungeons for endless post-game depth
(Disgaea item-world spirit, P6).

### How maps are made (D-026)
Maps are written as **ASCII text files** with a legend (`.` grass, `^` mountain,
`~` water, `T` town, `D` dungeon, `$` chest, …). The game turns them into tiles.
This makes maps easy to author and edit as text, by the user or by Claude, and
easy to review in diffs. A visual editor can come later if needed. Map logic
(grid, movement, triggers, fog) is pure logic with tests. Scenes only draw it.

### Rough M1 slice (breadth first, D-021)
Placeholder coloured tiles throughout:
1. Overworld, about 40×30 tiles, with fog of war.
2. A starting town: a trainer (opens Strike Calls), an inn, one rumor NPC.
3. One cave dungeon: random encounters, a chest, a hidden shrine that multiplies Swordplay XP.
4. A few visible enemies and one guardian on the overworld.
5. Fights are **stubbed** (instant placeholder result) until combat exists, which is designed next.

## Map file format

Maps are drawn without visible tile squares (D-132 hub, D-135 stages): terrain edges blend in
layers and detail is scattered; the data stays a grid.

Maps are `game/data/maps/<id>.map`. There's no world map since D-114 (the old `overworld` was deleted, D-168). A new game starts at the `@` of `WorldState.START_MAP` (`threshold`, the hub, D-121). A map may have several `spawn` markers; doors name the one they arrive at (e.g. `door cave @`).

```
[map]
name = Greyfang Cave
ground = :              ; terrain under marker tiles
fog = true              ; unexplored tiles stay dark
encounter_rate = 0.05   ; default chance per step for encounter lines without a rate

[encounters]            ; <zone> <terrain> [rate] = <group> | <group> | ...
a . = slime | slime+bat ; a group is enemy ids joined by +
a " 0.08 = wolf         ; forest tiles in zone a, 8% per step
* * = bat               ; * = any zone / any terrain

[zones]                 ; optional, same size as [grid]: zone letter per tile, - = none
-aaaaa-
-aaabb-
---b---

[markers]
@ = spawn
E = door overworld C    ; door <map> [<arrival symbol>, default @]
S = shrine swordplay 5 hidden

[grid]
#######
#@:::S#
###E###
```

- **Terrain:** `.` grass, `"` forest, `=` road (walkable). `^` mountain, `~` water,
  `#` wall (blocked). `_` floor and `:` cave floor are walkable. The hub (D-121): `*` void
  (blocked; drawn as a speckled dark beyond the map edge too) and `+` platform (walkable). Defined in `terrain.gd`.
- **Interacting (D-146):** the hero faces the way they last moved (a blocked move still turns
  them). **Space** (or Enter, or E) uses the marker they face; walking into a marker only turns
  them to it, enemies, elites and guardians included (D-148): fights start with Space too. What the
  hero faces gets a hint over it ("Space: Read", "Space: Talk", ...); opened chests and used
  shrines get none. Code: `Explorer.facing`, `interactable_ahead()`, `interact()`.
- **Dialog box (D-146):** NPCs and signs speak in a box at the bottom of the screen instead of
  the log: text types in, Space finishes the page, then pages on; long text pages itself
  (3 lines a page). Movement waits while it's open. `Explorer.dialog(speaker, text)`;
  the scene calls `end_dialog()` on close, which releases any held System Prompts.
- **The hero sprite (D-146):** a placeholder drawn in code (tunic, hair, face) that faces the
  way they move and has a walk cycle synced to the camera's glide. Real art comes later.
- **Draw order by row (D-149):** markers on rows below the hero are drawn after the hero, so
  pillars, pylons and constructs cover the hero standing behind them. The hero's row switches
  halfway through a step. Shadows always stay under the hero.
- **Threat assessment (D-153):** facing a fight marker, the hint adds the System's rating:
  "Space: Fight   Threat: Severe". `Threat.assess` runs 12 simulated fights (`Battle.simulate`:
  no XP, loot or learning; the hero's HP restored) at full HP with 50% reactions: Negligible
  (all won, never below 85% HP), Low (95%+ won), Moderate (60%+), High (20%+), Severe. Cached by
  enemies and the hero's total level (`Explorer.threat`), so it moves as the hero grows.
- **Drawing cost (performance, 2026-12-15):** big maps lagged (Hollowmere 93 ms a frame fully
  explored), so: `MapData.markers_at` reads an index by position instead of scanning every
  marker; the minimap is an image rebuilt only when the hero moves or a flag changes; the
  terrain (ground, edges, detail) is cached in 16×16-tile chunks behind the scene, redrawn only
  when a tile in one is revealed (water ripples, markers and fog are still drawn every frame).
  Now about 9 ms. Keep per-frame work to what's on screen and moving.
- **A stored spot the map no longer has (D-203):** if a save's position is off the map, not
  walkable or under a blocking marker (a map redrawn since), the hero arrives at the map's
  spawn instead (`Explorer._can_stand`).
- **Every fight is fought (D-193):** fights resolved in passing (D-154) are gone: an encounter
  always opens the battle screen, however weak, so skills only grow from fights the player
  plays (or flees). Old saves may still hold `beaten:<enemy id>` flags; nothing reads them.
- **NPCs who change (D-152):** a `DialogueDef` (`data/dialogue/*.tres`) has a speaker and an
  ordered list of `DialogueLine`s, each with text, scans and conditions: a world
  `flag` (story progress, and authored time skips, D-181), `min_total_level`. The NPC says the last line whose conditions hold.
- **Marker kinds:**

| Kind | Args | Behavior |
|---|---|---|
| `spawn` | none | Arrival point (`@` by convention) |
| `door` | `<map> [<symbol>]` | Step on it to go to that map, arriving on `<symbol>` |
| `enemy` | `<enemy id> [<enemy id>...]` | Visible. Interact to fight that group. Gone once beaten, back when you next enter the map (D-040) |
| `elite` | `<enemy id> [<enemy id>...]` | Like enemy, but never respawns. Guards treasure and paths |
| `guardian` | `<id> <xp factor>` | Like enemy. Beating it multiplies all training XP by the factor, once (D-047) |
| `chest` | `gold <n>` or `item <item id> [<count>]` | Interact to open once |
| `shrine` | `<skill> <xp factor>` | Interact once to multiply that skill's XP by the factor (default 2) |
| `trainer` | `<minigame id>` | Interact to open the minigame |
| `stages` | none | The hub's stage board: interact to pick a stage (D-114, [stages.md](stages.md)) |
| `trials` | none | The hub's proving ring: interact to pick a technique trial (D-192, [stages.md](stages.md)) |
| `prop` | `<type>` | Scenery (D-133): blocks the way, nothing to interact with. Types: `dummy`, `bag_frame`, `shield_rack`, `pillar`, `broken_pillar`, `pylon`, `house` (a cottage over 3×2 tiles, it at the bottom middle; D-190), `house_wall` (the rest of that footprint: blocks, draws nothing), and the village's `well`, `fence` (across), `fence_v` (along a column), `barrels` (D-203) and `rift` (a tear over the Threshold's console showing another world, D-211) (`MapMarker.PROP_TYPES`, drawn by the scene). Words after the type make it **examinable** (D-211): Space shows them like a sign, with System Prompts after ` \| ` like an NPC's: `prop pillar Old marks. \| Scan: [no data].` |
| `inn` | none | Rest: full HP, and the hero wakes here after a defeat |
| `spring` | free text (optional) | Walk over it to restore full HP, every time; no encounter roll on it (D-145) |
| `campfire` | `[unlit]` free text (optional) | A spring drawn as a campfire (D-187): same healing, e.g. Maren's camp. `unlit` (D-189): a cold fire pit, lit for good on the first visit (flag `opened:<map>:<x>,<y>`, kept across runs) |
| `npc` / `sign` | free text | Interact to read, in a dialog box (D-146). An NPC's text may start with a speaker (`Maren: ...`, shown as the box's name tab), may hold page breaks (` // `), and can add System Prompts after ` \| `, shown when the box closes (D-145): `npc Maren: "Hi." // "Bye." \| Scan: Maren. \| Swordplay 14`. `npc @<id>` instead uses lines that change over time (D-152): `data/dialogue/<id>.tres` |

- **Random encounters (D-054):** a tile's zone (from `[zones]`, `-` if none or no section)
  and terrain pick the most specific `[encounters]` line: zone+terrain, then zone+`*`,
  then `*`+terrain, then `*`+`*`. No matching line means no encounters (e.g. roads). A hit
  picks one group from the line at random (repeat a group to make it more likely). A road
  (`=`) can't be named in a line because `=` separates the groups; leave roads safe or use `*`.
- **Fast-forward was removed (D-105):** every random fight opens the battle scene. To avoid
  fights, sneak (C, D-104).
- Add `hidden` (or `hidden <level>`) at the end of any marker to make it invisible until the hero notices it: within notice range, with Perception at least that level (D-077).
- **Markers that change with the story (D-211):** a word `if:<flag>` anywhere after the kind shows the
  marker only once that world flag is set, `unless:<flag>` only until then (`MapMarker.is_present`):
  `Q = prop rift if:stage_cleared:pillar`. An absent marker doesn't draw, block or get noticed. This is
  how the hub grows (D-121).
- Comments outside `[grid]` start with `;`. `tests/data/test_game_data.gd` checks
  that every map parses, every door target exists, and every shrine or trainer
  references something real.

## Open questions

- What happens on defeat (back to the last inn, lose something)?
- Day/night, weather, or other world state? (Probably later.)
