# Decision log

Append-only. To change a decision, add a new entry that supersedes the old one,
and mark the old one `Superseded by D-xxx`.

---

### D-001: Engine is Godot 4 with GDScript (2026-12-09)
Installed version: 4.7.2 (via winget).
Free, lightweight and strong at 2D. Scenes and scripts are plain text, so AI
tooling can read and edit nearly everything, and it runs headless for automated
tests. GDScript over C# because it's the engine's first-class language, iterates
faster, and has the most examples and docs.

### D-002: 2D (2026-12-09)
Most practical for a systems-heavy RPG, and faster to iterate on. Art style undecided.

### D-003: Godot project lives in `game/` (2026-12-09)
Keeps docs and tooling out of Godot's resource scanning, and keeps the repo root tidy.

### D-004: Game logic is separate from presentation (2026-12-09)
Rules live in node-free `RefCounted` classes under `game/systems/`, so they can be
tested headless. Scenes only present state. Matters more than usual here because
the game is dominated by interacting numeric systems.

### D-005: Built-in minimal test runner instead of GUT/gdUnit4 (2026-12-09)
No third-party dependencies to install or keep up to date. Covers plain logic
tests. Revisit if we need scene, input or async testing (gdUnit4 would be the candidate).

### D-006: Stat values are `float` (provisional) (2026-12-09)
64-bit floats reach ~1e308, which is enough for Disgaea-scale escalation. They
lose integer precision above ~9e15, which is fine for display but not for
exact counts. Revisit if numbers need to go beyond 1e308 (that would need a
mantissa/exponent BigNumber type) or if exact huge integers matter.

### D-007: Repo lives at `C:\dev\untitled-game`, outside OneDrive (2026-12-09)
OneDrive sync conflicts with `.git/` and Godot's `.godot/` cache. Backups should
come from a git remote instead (not set up yet).

### D-008: Three pillars: Training, Exploration, Combat (2026-12-09)
Training is the heart and the "real" game: minigames whose scores become
skill/stat XP (like Swords & Souls and Cauldron). Combat is the reason to train:
turn-based, with auto-battle at least as an option and possibly some player
input. Exploration happens on a world map with towns and dungeons, full of
hidden rewards. Details are in `design/core-loop.md`.

### D-009: Core loop is Train → Fight → Explore → Train (2026-12-09)
Each pillar must feed the other two. See `design/core-loop.md`.

### D-010: Skills are the unit of training (2026-12-09) (amended by D-015)
Minigames give skill XP. Skill levels grant `StatModifier`s (source `skill:<id>`).
There are combat skills and field skills. (Implied by D-011. The user can still revise it.)

### D-011: Training pacing comes from skill caps raised by progress (2026-12-09)
No energy or timers: training is never rationed. Each skill has a cap that combat
and exploration progress raises. This keeps the fun part unlimited while making
the other pillars necessary.

### D-012: Field skills gate parts of the world, sparingly (2026-12-09)
Trained skill levels unlock some places and secrets. Use it as spice, mostly for
optional content, and don't make it the main gating structure.

### D-013: Solo hero (2026-12-09)
One protagonist, no party/roster.

### D-014: Combat is auto-resolving turns with tactics and limited manual input (2026-12-09)
Roughly agreed: pre-fight tactics (priority rules), a limited in-fight resource
for manual actions, and a full-auto toggle. Details are TBD in the combat design.

### D-015: Skills are diverse, not just stat boosters (2026-12-09)
Amends D-010. A skill can grant stat bonuses, and also behaviors, e.g. Parry
(chance to deflect certain weapon attacks), or chances to dodge, block or counter.
The exact effect model is proposed in `design/systems/skills.md` (not yet agreed).

### D-016: Skill effect model (2026-12-09)
A skill has a list of effects, each active from a `min_level`: stat bonuses
(`StatGrant`), passive traits (`TraitUnlock`), active abilities (`AbilityUnlock`).
Field use reads skill levels directly. Trait chances and strengths are stats, so
they stack through the modifier pipeline. Combat owns the trait/ability rules.
Details in `design/systems/skills.md`.

### D-017: Starter stats and skills (2026-12-09)
Stats: HP, ATK, DEF, SPD, plus trait stats parry_chance and dodge_chance.
Skills: Swordplay (ATK, Cleave ability), Parry (parry_chance, Parry/Riposte
traits), Footwork (SPD, dodge_chance, Dodge trait). Numbers are placeholders.
Data: `game/data/skills/*.tres`, `game/data/hero/starting_hero.tres`.

### D-018: Shared rules for training minigames (2026-12-09)
Endless: play until you fail a set number of times. Starts easy, then gets faster
and more intense. Lasting longer pays more (growing multiplier or point values).
Final score becomes skill XP. Should feel like training. Input (mouse, keyboard,
or both) is chosen per minigame. See `design/systems/training-minigames.md`.

### D-019: Swordplay minigame is Strike Calls (2026-12-09)
A rhythm drill: the coach drums, spots on a dummy are called, and you strike
them on the beat. Swinging Sandbags is kept in reserve for another skill
(likely Parry or Footwork). Design in `design/minigames/strike-calls.md`.

### D-020: Strike Calls design tentatively approved (2026-12-09)
Build the design in `design/minigames/strike-calls.md` as proposed. The
fine-grained details (keyboard layout, miss penalty, life regain, skill-level
influence, all numbers) are provisional and get revisited after the user has
playtested. See "Revisit after playtesting" in `open-questions.md`.

### D-021: Breadth first: rough versions of every pillar before polishing any (2026-12-09)
Get Training, Exploration and Combat into the game in a rough state first, then
deepen once the game is more completely defined. Strike Calls stays a rough
first pass (tiers 1-4, placeholder art and audio) until then.

### D-022: World is an overworld plus enterable subareas (2026-12-09)
Early-FF style: a big overworld, with towns, dungeons and caves entered as their
own maps. Secrets can hide at both scales.

### D-023: Tile-by-tile movement (2026-12-09)
Grid steps on both the overworld and subareas.

### D-024: Encounters use both visible enemies and random encounters (2026-12-09)
Which areas use which is proposed in `design/systems/exploration.md` (not yet agreed).

### D-025: Exploration rewards that feed training (2026-12-09)
New minigames/trainers, cap-raising shrines, and gear/items. This settles
core-loop P3. Region discovery records are not wanted for now.

### D-026: Exploration details approved; maps are ASCII text files (2026-12-09)
Approved as proposed in `design/systems/exploration.md`: visible enemies on the
overworld, random encounters in dungeons and wild zones, guardians/bosses as fixed
fights that raise caps, fog of war, hidden tiles found by searching, and the
rough M1 slice. Maps are `.map` text files in `game/data/maps/`.

### D-027: Combat turn order is a speed timeline (2026-12-09)
FF10-style: a visible queue of upcoming turns. Higher SPD means more turns.

### D-028: Solo hero vs groups of enemies (2026-12-09)
Groups of 1–3 enemies, larger later.

### D-029: Focus triggers abilities manually (2026-12-09)
Spend Focus to make the hero use a chosen ability right away, overriding tactics.
(Timed action-command inputs were not chosen.)

### D-030: Combat rewards, and combat-only skills (2026-12-09)
Fights give gold and loot, hero levels (the grinding path), and cap progress from
bosses and guardians. Some skills gain XP **only** from combat and are not
available through training. Training skills get no XP from combat.
Settles core-loop P4.

### D-031: Learn by doing in combat (FF2-style) (2026-12-09)
Things that happen in combat have a chance to give XP to related combat-only
skills, e.g. taking fire damage may raise Fire Resistance. The proposed mechanism
(XP triggers on skills, significance scaling, discovering unknown skills,
elements/resistances) is in `design/systems/combat.md`, not yet agreed.

### D-032: Combat details approved, rough slice built (2026-12-09)
Approved as proposed in `design/systems/combat.md`: ratio damage formula, attack
types (weapon / natural / magic) for Dodge and Parry, default tactics, Focus
(1 per turn and per hit taken, max 3), uncapped hero level, HP carries over, inns
heal, defeat wakes you at the last inn minus 10% gold, XP triggers with
significance scaling, hidden combat skills discovered on first XP, elements and
resistances as stats.

### D-033: Save on the world map only, 3 slots (2026-12-09)
Saving is allowed only on the world map, never in subareas. Three save slots,
picked on a title screen. Saves are JSON and store progress only (not definitions),
with a format version. Details in `design/systems/save-load.md`.

### D-034: Equipment slots and what gear does (2026-12-09)
Weapon, armor and 2 accessories. Gear gives stats, can grant traits and abilities
(same effect model as skills), and the weapon sets the attack's type and element.

### D-035: Item sources (2026-12-09)
Chests and secrets, shops, enemy drops, and crafting from materials.

### D-036: Gear escalates by upgrading (2026-12-09)
Gear has an upgrade level with no cap, so favorite pieces stay relevant.
Proposed details in `design/systems/items.md`, not yet agreed.

### D-037: Item details approved, rough slice built (2026-12-09)
Approved as proposed in `design/systems/items.md`: gear reuses the skill effect
model with upgrade level as the level, the weapon's type and element drive the
hero's attacks, potions are Focus actions, smith crafts and upgrades, shops buy
and sell at 50%, save format version 2 adds the inventory.

### D-038: Resistance above 100% absorbs, for everyone (2026-12-09)
Resistance below 0 is a weakness. Above 100% the element heals instead, for the
hero and enemies alike. It should be possible but very rare and hard to reach.

### D-039: Equipment has its own slot panel; items get sprites (2026-12-09)
The inventory screen shows equipped gear in dedicated slots (weapon, armor,
2 accessories), separate from the bag. The bag is a grid of item cells. Items
will have sprites (`ItemDef.icon`). Until then, placeholders are drawn from kind and name.

### D-040: Normal enemies respawn; elites and guardians don't (2026-12-09)
Normal visible enemies are a renewable resource: once beaten they stay gone
until the hero next enters that map (through a door, or waking at an inn).
Returning from a battle or menu doesn't count. New `elite` marker kind: a fixed
fight that never respawns and gives no cap bonus. Guardians never respawn either.

### D-041: The bag is an icon list (2026-12-09)
Supersedes D-039's bag grid: the bag is a list with an icon on each row. The
separate equipment slot panel from D-039 stays as it is.

### D-042: Footwork trains with Swinging Sandbags (dodge version) (2026-12-09)
The reserve concept from D-019, flipped to evading: sandbags swing through lanes
and the hero steps between lanes to stay clear. Proposed details in
`design/minigames/swinging-sandbags.md`, not yet agreed.

### D-043: Swinging Sandbags swings in waves (2026-12-10)
Supersedes D-042's free-swinging bags, after playtest 1. One bag per lane, and the
coach releases waves on a steady tempo. Every bag in a wave hits at once, each wave
aims at the hero's lane, and at least one lane is always left open. Difficulty is
speed first, then harder patterns (several bags at once), then more lanes, which with
waves make it harder. Tried and rejected on the way: independent swing periods (felt
loose and sometimes undodgeable) and "more bags than lanes" (felt weird).

### D-044: Minigame tuning from playtest 2 (2026-12-10)
- **Lives come back every 3rd tier**, not every tier, in all training minigames
  (shared `MinigameRules.tiers_per_life`, placeholder 3). Every tier was too generous.
- **Swinging Sandbags: the gap is always within reach.** Every wave leaves an open lane
  within 2 lanes of the hero (`max_gap_distance`, placeholder). A gap 4 lanes away
  couldn't be reached in time.
- **Swinging Sandbags: sweeping across lanes scores.** Passing through a lane counts as
  having stood in it, so crossing several lanes before a wide wave scores several dodges.
  Kept on purpose: it feels good.

### D-045: Swinging Sandbags long dashes (2026-12-10)
Amends D-044's 2-lane gap limit: the limit is per tier (`max_gap_distance`). From tier 7
the nearest gap can be up to 4 lanes away. A gap more than 2 lanes away gets extra time:
the wave comes later and its bags swing in earlier, 0.25 s per extra lane (placeholder).
User's idea, to try in the next playtest.

### D-046: Perfects count double for streak and tier (2026-12-10)
In all training minigames, a perfect hit (Strike Calls' Perfect, Swinging Sandbags'
close call) counts 2 toward the streak (so the multiplier) and 2 toward the next tier
(shared `MinigameRules.perfect_weight`, placeholder). Overshoot carries into the next
tier. User's idea: clean play should ramp faster.

### D-047: Big skill numbers, soft cap with XP multipliers, chance ceilings (2026-12-10)
Supersedes D-011 (caps raised by progress).
- **Big numbers:** skills have ~20x the levels, each worth 1/20 as much (Swordplay
  +0.1 ATK, Fire Resistance +0.1%, Footwork +0.02% dodge per level), so early power is
  unchanged but the player gains far more levels. Milestones moved accordingly (Cleave
  and Riposte at 200).
- **No skill caps.** XP per level grows ~1% per level (5 × 1.01^L), so returns diminish:
  a soft cap.
- **Progress gives XP multipliers** instead of caps: guardians multiply all *training*
  XP (x2 each, placeholder), shrines multiply one skill's XP (x2). They are compounding
  stat modifiers on `training_xp` / `training_xp:<skill>`, saved with the hero. Combat-only
  skills don't get the guardian multiplier. A skill can have its own `xp_multiplier`
  (the hook for rare fast-growing skills).
- **Hard ceilings for chance stats:** dodge_chance and parry_chance stop at 60%
  (placeholder). What extra levels past the ceiling should do is an open question.
- Saves go to version 3: skill levels x20, caps dropped. Guardian cap bonuses in old
  saves are not converted.

### D-048: Result screens animate XP bars level by level (2026-12-10)
User's idea, and called important: getting stronger must feel satisfying. After a
training run and after a fight (two separate result screens), every XP bar that moved
fills on screen, once per level gained: 20 levels means 20 fills. The hero level bar
comes first in combat, then each skill (newly discovered ones from Lv 0). Fills
accelerate so big gains become a rush, capped at a few seconds per bar; each level-up
flashes, pops the level, throws sparks and rings a rising note; milestones and the end
of a bar play a fanfare. Space skips to the end. Timings and sounds are placeholders.
Details: `design/systems/xp-gain-screen.md`.

### D-049: Status screen breaks every number down by source (2026-12-10)
The last M1 item, picked by the user. The status screen lists stats, Training XP and
skills; selecting one shows where its value comes from (base, hero level, each skill,
each piece of gear, guardians and shrines, the ceiling), using the `source` every
modifier already carries. Skills show their grants and every factor of their XP
multiplier. Rough presentation (D-021). Details: `design/systems/stats.md`.

### D-050: Capitalization rule for player-facing text (2026-12-10)
The user found the mixed capitalization funky. Title Case for titles, headers, buttons,
key hints, labels and names; sentence case for full sentences; ALL CAPS only for big
callouts; never a raw id on screen. The rule lives in `game/CLAUDE.md`.

### D-051: Fights get luck and show progress on a loss (2026-12-10)
The user's concern: fights were pass/fail cliffs (0% → 100% win over a few skill levels), so
training didn't show until a gate opened. Chosen by the user:
- Damage rolls ±25% (was ±10%).
- Critical hits: a `crit_chance` stat, 1% base (hero and sample enemies), ×2 damage.
  Skills should raise it later (a trainable skill, maybe a luck skill gained another way).
- The defeat screen shows each enemy's HP left, and marker fights remember the best try
  ("Closer than last time!").
Measured: more luck alone only widens the ramp somewhat, so the HP-left feedback is what
makes progress visible before a win (`design/balance.md`).

### D-052: Crit damage is a stat; physical and magic will be separate (2026-12-10)
User's direction.
- `crit_damage` is its own stat: a crit does × (1 + crit_damage), +100% base (×2). At least
  one skill should raise it (not designed yet).
- Physical and magic damage will use separate stats to deal and to defend. Magic is not
  in the game from the start: a later area introduces it, with skills to train for it.
  Not built yet. Today all attacks use ATK/DEF.

### D-053: Physical/magic split built now (2026-12-10)
The user chose to build D-052's split now rather than with the magic area. New stats MATK
and MDEF (placeholder names); MAGIC attacks use them instead of ATK/DEF, and still can't be
dodged. Elements stay independent of physical/magic. The hero starts with MATK 0 and
MDEF 5. The sample's Ember Breath and Quake became NATURAL attacks, so no enemy casts yet.

### D-054: Overworld random encounters, per zone and terrain (2026-12-10)
User's call; replaces D-026's "overworld: visible enemies". The overworld has random
encounters: somewhat infrequent so they aren't annoying, frequent enough to farm. Areas
have separate encounter tables per tile type: two forests can differ, and a forest and
the plains next to it can differ while sharing enemies.
Built as: an optional `[zones]` grid on a map plus `[encounters]` lines
(`<zone> <terrain> [rate] = groups`); roads have none; 6 grace steps after a fight or map
change (placeholder). The sample overworld lost its plain visible enemies; the elite
wolves and the Stone Warden stay fixed. The cave uses the same format.

### D-055: M2 is the real first region (2026-12-10)
User's answers to the M2 proposal (`design/m2-plan.md`):
- **One continuous overworld**, tentatively; revisit when region 2 is built.
- **Plan three regions in a line each, build only region 1.** Region 2 brings magic.
- **Region 1 is a classic RPG starter area:** a small town with people to talk to, plains,
  woods, some caves.
- **Crit chance** will come from a precision minigame (a later wave). **Crit damage** is the
  next wave's topic.
- **The new minigame in M2 trains Parry.**
- **M2 systems: significant skill levels and one field skill.** Tactics and the 60% ceiling come later.
- **The sample maps are removed** once region 1 replaces them. **Art stays placeholder.**

### D-056: The story starts with an amnesiac hero (2026-12-10)
User's call: the game has somewhat of a story. It starts with the protagonist waking up in
the starter town with no memories. The intro sequence is a later wave.

### D-057: Region 1 agreed (2026-12-10)
User's review of `design/regions/region-1.md`: the layout is good (second opinion after a
playthrough); the enemy list is a good start; the guardian summons adds; two caves; 60–75
minutes to the guardian is the intended pace. The hero was found by the trainer, a grizzled
mentor figure. Today's items are placeholders, to be reworked later. Claude proposes names.

### D-058: Region 1 names, and enemies that summon (2026-12-10)
User's picks: valley Greenhollow, town Ashford, mentor Old Brannoch ("Bran"), guardian the
Rootwarden, pass Wardens' Gap, caves Dripstone Hollow and Greyfang Caverns, cave elite
Cinderhide, boar Bristleback, landmark the Lone Spire.
The guardian summoning adds (R4) is built as enemy data: `summon_id`, `summon_count` and
HP thresholds `summon_at`; each threshold summons once, on the enemy's next turn.
New enemies: Bristleback, Sporeling, Shellback, Cinderhide, the Rootwarden (stats tuned
to the region 1 pacing targets with the balance script; all TODO(tuning)).

### D-059: Region 1 built; the sample world is gone (2026-12-10)
Built from `design/regions/region-1.md`: Greenhollow is the world map (`overworld.map`,
60×45, zones a–e with their own encounter tables), plus Ashford, Dripstone Hollow and
Greyfang Caverns. The sample town and cave are deleted (D-055, Q7). A new game starts in
Ashford by the inn (D-056). Saves go to version 4: the hero keeps levels, skills, items and
gold; the world restarts in Ashford; the sample guardian and shrine XP bonuses are dropped.

### D-060: Slower Focus, driven by stats and the Composure skill (2026-12-10)
User: Focus came too fast and Focus attacks felt spammable; Focus should tie into skills,
and other resources (e.g. mana) may come later. Built (Claude's proposal, user approved):
Focus is fractional and comes from hero stats `focus_regen` (0.5 per hero turn),
`focus_start` (0) and `focus_max` (3). Taking hits no longer gives Focus. The new
combat-only skill **Composure** is learned by spending Focus and raises regen per level,
Starting Focus +1 at Lv 50, Max Focus +1 at Lv 100 and 300. Supersedes the Focus gain in
D-029/D-032. All numbers TODO(tuning). Mana for magic is a later topic.

### D-061: Low resistances in the starter area (2026-12-10)
User: the Ember Bat took no fire damage (100% fire resist). Starter-area enemies with
resistances should have low values. Ember Bat fire resist 1.0 → 0.2, Cinderhide 1.0 →
0.25 (TODO(tuning)). High resistances and immunities are for later regions.

### D-062: Fleeing (2026-12-10)
User: fights get a Flee option with a chance to succeed, influenced by hero SPD vs the
enemies. Built: F makes the hero's next turn a flee attempt; chance 50% × hero SPD /
fastest enemy SPD, clamped 10–95%; a failure spends the turn. Fleeing gives no rewards
and records nothing; the enemy stays and the hero keeps HP and position. Guardian
fights can't be fled (Claude's call, revisit if unwanted). Numbers TODO(tuning).

### D-063: Guardian fights can't be fled (2026-12-10)
User confirmed D-062's call: guardian fights stay unfleeable.

### D-064: The plains elite is an Alpha Wolf pack (2026-12-10)
User: the elite wolf pair was too easy, nearly beatable without training. It's now an
Alpha Wolf (new enemy, placeholder name: HP 120, ATK 15, SPD 15, 5% crit, a heavy maul)
leading two wolves: a mid-region target (55% at the ~30-minute build, 0% before).

### D-065: No skill XP from lost fights (2026-12-10)
User: the player shouldn't get skill XP for fights they lose. Learn-by-doing XP is now
held during a fight and given only on a victory (supersedes "what was learned stays"
from D-031/D-051). Fleeing gives none either (Claude's call: otherwise fleeing just before
a loss would keep the XP). Training minigames are unaffected.

### D-066: Fleeing gives no skill XP (2026-12-10)
User confirmed D-065's call: a fled fight teaches nothing, like a lost one.

### D-067: Bigger, less square Greenhollow; bosses ~25% harder (2026-12-10)
User's playtest: the starting area was smaller than imagined (want ~1.5× the playtime),
the map was too square, and the bosses should be ~25% harder. Built: Greenhollow is now
~100×60 (about twice the walkable area) with a noise-shaped outline, a new zone f
(Mirror Lake shore), and more secrets (two more elites' chests incl. a Bristleback pair at
the lake, a woodcutter camp, hidden chests, a hermit, more signs). Cinderhide and the
Rootwarden were raised so their 50% win point needs ~25% more power (Rootwarden: Lv 8 /
Swordplay 250 instead of Lv 6 / 200). Pacing targets ×1.5 (guardian ~90–110 minutes).

### D-068: Swinging Sandbags gives lives back less often (2026-12-10)
User: life regain still too frequent in Swinging Sandbags. Its `tiers_per_life` goes from
3 to 5 (a life at tiers 6, 11, 16…). Strike Calls is unchanged. TODO(tuning).

### D-069: Strike Calls also gives lives back every 5th tier (2026-12-10)
User: same change as D-068 for Strike Calls (`tiers_per_life` 3 → 5). TODO(tuning).

### D-071: Focus per turn back to 0.5 (2026-12-10)
User reverted D-070: at 0.25, Composure (learned by spending Focus) would level about half
as fast. Base Focus per turn is 0.5 again.

### D-072: Continuous training sessions (2026-12-10)
User (after Swords & Souls): losing a minigame shouldn't exit training. Out of lives, the
run restarts at the base difficulty and multiplier, and play continues until the player is
done; the stat growth shows at the very end. Built for both minigames: `TrainingSession`
banks each run's XP; Esc finishes; the skill is trained once and the result screen shows
the whole session (runs, best tier, total score, XP).

### D-073: Minigames have one life (2026-12-10)
User: drop lives from the minigames entirely. One miss (Strike Calls) or hit (Swinging
Sandbags) ends the run, and the continuous session (D-072) starts over at tier 1.
Supersedes the lives rules of D-018/D-044/D-068/D-069. `MinigameRules` keeps the lives
fields; the data sets 1 life and no regains, and the HUD hides a single life.

### D-074: Restarts flow straight on (2026-12-10)
User: training should feel continuous, so the "Back to tier 1" banner goes. After a fail
the next run starts at once at tier 1; the first call or bag comes after a short lead-in
(1.2 s, TODO(tuning)) so the player can get their bearings. The games take a `lead_in`
argument for this.

### D-075: Longer restart lead-in for Swinging Sandbags (2026-12-10)
User: 1.2 s works for Strike Calls but is too short for Swinging Sandbags. Sandbags now
uses 2.0 s (the same as its first-run start delay). TODO(tuning).

### D-076: No Parry minigame in M2 (2026-12-10)
User, after playtesting region 1: two minigames feel right for the first area, so no third
one yet. The Parry minigame (Q5 of D-055) moves to a later wave. Parry keeps training by
fighting (learn by doing) and its hidden shrine in Greyfang Caverns.

### D-077: Perception, and noticing replaces searching (2026-12-10)
User agreed the proposal (`design/systems/perception.md`) with these answers:
- No search key: hidden things are noticed passively by walking within notice range.
- Fixed rules, no rolls: Perception at or above a secret's level finds it.
- Below that level, the secret is "sensed" once and leaves a **?** on the map (kept for
  now, judged in the playtest).
- Perception trains by exploring: revealing fog, noticing and sensing secrets.
- It has no combat effect. Milestones: notice range +1 at 15 and 40, sight +1 at 60.
- Region 1 secret levels: overworld 0, Footwork shrine 5, Parry shrine 10, and the hills
  Perception spot is a Composure ×2 shrine at 20 (kept for now).
All numbers TODO(tuning).

### D-078: Significant skill levels are ranks on one shared ladder (2026-12-10)
User's answers to the proposal (`design/systems/significant-levels.md`):
- One ladder for every skill, so training always has a next level to reach.
- The rungs are 10, 25, 50, 100, 200, 300, 500 and 1,000, then 2,000, 5,000 and so on.
- The rank names are a good start: Novice, Apprentice, Journeyman, Adept, Expert,
  Veteran, Master, Grandmaster, then Legend, Mythic and so on.
- Each rank gives a universal bonus: noticeable but not night and day, so +10% per rank
  to the skill's per-level effects, compounding (TODO(tuning)).
- Perception's milestones move onto rungs (25, 50, 100), replacing D-077's 15, 40 and 60.
Still open: the authored unlocks on each rank (SL5).

### D-079: Rank unlocks, and per-level values lowered for the rank bonus (2026-12-10)
- **The user picked three new unlocks (SL5):**
  - Light Step (Footwork 50): random encounters −15%.
  - Steady Guard (Parry 50): +0.25 Focus per parry.
  - Recovery (Endurance 50): heal 5% of max HP after each won fight.

  No other new unlocks for now.
- **Rebalance:** the +10% per rank bonus made every region 1 boss about 100% at its tuned
  build. Per-level values were lowered so typical region 1 builds land near the D-067
  numbers, and ranks read as +10% steps:
  - Swordplay 0.065.
  - Footwork 0.037 SPD and 0.015% dodge.
  - Parry 0.019%.
  - Endurance 0.2.
  - Composure 0.0007.
  - Fire Resistance 0.0467%, so it's still 100% at 1000.

  Measured: the Rootwarden at the target build is 74% (was 54%), Cinderhide 27% (24%), and
  the Alpha pack 46% (55%). All TODO(tuning), to check in the playtest.
- Minigames got an `--autofinish=<seconds>` debug flag for recordings.

### D-080: A spread-out rank ladder (2026-12-10)
User playtest: one Swinging Sandbags session of two runs reached Journeyman, three rank-ups.
That's too many. The ladder is now 50, 100, 250, 500, 1,000, 2,500, 5,000, 10,000, 25,000, …
with the same names in order (Novice at 50 … Expert at 1,000). The rank bonus stays +10%
per rank (the user chose it over +15%).
- **Unlocks moved onto the new rungs:**
  - Cleave and Riposte 200 → 250.
  - Composure's +1 Max Focus 300 → 250.
  - Perception 50 / 100 / 250, with its XP doubled.
  - Light Step, Steady Guard and Recovery stay at 50.
- **Per-level values retuned:**
  - Swordplay 0.075.
  - Footwork 0.045 SPD and 0.018% dodge.
  - Parry 0.022%.
  - Endurance 0.24.
  - Composure 0.00087.
  - Fire Resistance 0.0621%.

  Measured: the Rootwarden at the target build is 63% (was 54%), Cinderhide 19% (24%), and
  the Alpha pack 40% (55%).
Supersedes D-078's rungs and Perception milestones, and D-079's per-level numbers.

### D-081: Combat reactions are manual Block and Dodge (2026-12-12)
User's direction for the combat rework (replaces the proposal's Guard and Sidestep Focus actions):
- **Dodge** (Footwork) and **Block** (Parry) are manual actions against incoming enemy
  attacks. Each has its **own resource**, keyed off its skill (not Focus).
- **Dodge needs timing:** press at impact for no damage. Bad timing fails and takes the
  full hit.
- **Block is held:** if it's held when the attack connects, damage is reduced (not
  avoided). A **perfect block** (tighter timing than a dodge) parries outright.
- **Every enemy attack is telegraphed** and readable. Only elites and guardians get heavy
  or patterned attacks (the user may revisit this after testing).
- Focus stays offensive. Passive dodge and parry chances stay as the floor for
  presses that miss and for auto-battle (proposed, to confirm in the rewrite).
- **The Parry minigame comes back into M2** (partly reverses D-076), after the new combat
  is playtested and feels good.
Still open: instant wins for outclassed fights, and how they fit with learning by doing.

### D-082: Easy fights fast-forward, and learning still happens (2026-12-12)
User agreed: when the hero vastly outclasses a fight, it is **fast-forwarded, not skipped**.
- The whole battle still runs in logic on auto-battle (passive dodge and parry chances),
  so every combat event fires and learning by doing works as usual.
- XP already scales with how big each moment is (D-031), so trivial fights teach almost
  nothing. Skills that need manual play (e.g. perfect blocks) can't grow there at all.
  Farming stays fast, and growing means fighting enemies that still test you.
- Details proposed in `design/systems/combat-rework.md`: a quick pre-fight sim decides
  "outclassed", a player toggle, never for elites or guardians, and a one-line result on
  the map.

### D-083: Combat rework details (2026-12-12)
The user's answers to CR1–CR8 (`design/systems/combat-rework.md`):
- **Numbers:** the proposed numbers are placeholders until playtested: windups 0.8–1.2 s, dodge ±0.12 s,
  perfect block ±0.06 s, block −50%, Stamina and Guard 2 max with +1 per hero turn.
- **Windows widen with training:** Footwork widens the dodge window and Parry the
  perfect-block window.
- **No passive dodge or parry chances.** The hero's `dodge_chance`/`parry_chance` and the
  passive Dodge/Parry traits go, along with their 60% ceilings (D-047). Reactions are
  active only, and auto-battle takes every hit.
- **Perfect blocks** parry any physical attack, bites included.
- **Balance target:** winning at the guardian's target build needs decent reactions.
- **Abilities:** Focus abilities from level 1 (Power Strike). Cleave moves to Apprentice (100).
- **Enemy mechanics:** the region 1 list as proposed.
- **Keys:** Dodge = Space, Block = hold Shift. The speed toggle moves off Space.

### D-084: Combat rework step 1, as built (2026-12-12)
Implementation choices for step 1 (`design/systems/combat-rework.md`). The numbers are placeholders:
- Dodge and Block are available from the start. The `dodge` and `parry` traits are gone.
- Footwork: +0.00024 s dodge window per level, +1 Max Stamina at 100 and 500.
- Parry: +0.00012 s perfect-block window and +0.06% block reduction per level, +1 Max Guard
  at 100 and 500.
- Duelist's Ring: Riposte, plus +0.02 s perfect-block window (it was +5% parry chance).
- Rings run in real time at any battle speed. A perfect block can be started just before
  or just after the impact.
- Keys: S cycles speed, A toggles auto-battle. Auto-battle is kept for the session, not
  saved. Tab (skip to end) lands the waiting attack and plays the rest on auto.

### D-085: Battle keys off the movement keys (2026-12-12)
Auto-battle moves from A to **Q**, and the speed toggle from S to **E**, so the movement keys (WASD) never trigger them.
Supersedes the keys in D-084.

### D-086: Combat rework step 2, as built (2026-12-12)
Step 2 of `design/systems/combat-rework.md`. The numbers are placeholders:
- **Heavy attacks:** a windup turn first, then the hit.
  - Savage Maul (Alpha Wolf): power 2.2, ring 1.3 s.
  - Cinder Breath (Cinderhide): 2.0, fire, 1.3 s. This keeps the existing name instead of "Ember Breath".
  - Root Slam (Rootwarden): 2.4, 1.4 s.
- **Combo:** the Cinderhide's Claw is 3 hits of 0.5 power, each with a 0.55 s ring.
- **Delayed:** Bramble Lash has a 1.8 s ring. Bristleback's Gore has a slower 1.4 s ring.
- **Shellback:** shell 0.75 (takes 25% damage). A power ≥ 2 hit cracks it for 2 of its turns.
- **Enrage:** Alpha Wolf below 50% HP, Cinderhide below 30%, +50% SPD each.
- **Power Strike:** Swordplay 1, Focus 2, power 2.0, staggers half a turn.
- **Cleave:** moves to Swordplay 100.
- **Rootwarden ATK 30 → 36:** winning at the target build now needs reactions (CR5): 11% on
  auto, 88% at half-good reactions.
- **Not built:** the Alpha pack's "quick succession" bites.

### D-087: Fast-forward, as built (2026-12-12)
Step 3 of `design/systems/combat-rework.md` (D-082). The numbers are placeholders:
- **The check:** 5 dry runs on auto-battle, with no reactions. The hero must win every one,
  losing at most 5% of max HP each time.
- **Which fights:** only random encounters. Never elites, guardians or marker fights.
- **The fight itself:** the real fight runs on auto in logic, with rewards and learning by doing.
- **On the map:** the log shows one line, plus loot, level-up and learning lines. No XP
  screen is shown.
- **The switch:** on by default. Exploration's F key toggles it for the session. It isn't saved.

### D-088: Turn-based hero turns; Focus as an ability resource (2026-12-12)
Playtesting steps 2–3 felt overwhelming: the hero's turns kept coming every 0.7 s while rings
chained. The user chose option 2: turn-based choices with real-time reactions.
- **Hero turns wait** for the player's action: 1–9 for abilities then items, W/S to target,
  F to flee. Enemy turns stay short real-time reaction moments. The speed turn order stays.
  This replaces D-014's auto-resolving fights for manual play.
- **Focus is a resource only** (replaces D-029). Abilities cost Focus on the hero's own turn.
  Attack is free. Nothing acts out of turn.
- **Items** take the turn and cost no Focus (this changes D-037).
- **Auto-battle (Q)** is the grinding mode. The hero uses the default tactic: Cleave when 2+
  enemies stand and Focus allows, else Attack. Power Strike is left to the player, so auto
  stays weaker. Attacks land unreacted.
- **Pacing** (placeholders): 0.9 s between turns, 0.6 s after a ring resolves.
- **Balance:** unchanged from D-086 (Rootwarden at the target build: 10% on auto, 84% at
  half-good reactions, without Power Strike).
- **Attack timing** (user idea) is to be tried after this is playtested. See open-questions.md.

### D-089: Timed strikes (2026-12-12)
The user's idea, tried after turn-based combat (D-088). Their answers:
- **Every attack** the player picks is timed, the basic Attack included. Whether Attack
  should be exempt is decided after testing.
- **Bonus only:** a miss or no press is a normal hit.
- **Damage only for now.** Other effects on a Perfect may come later.
- **Swordplay** widens the windows. Future action kinds (magic) will key off their own skill.
- **Stacks with crits.**

As built (placeholders):
- A gold ring closes on the target over 0.8 s, and Space grades the strike.
- **Perfect:** within 0.06 s, ×1.5 damage. **Good:** within 0.12 s, ×1.2.
- **Swordplay:** +0.00024 s (Good) and +0.00012 s (Perfect) per level, with ceilings of 0.3 s and 0.15 s.
- **Auto-battle and fast-forward** strike untimed.
- **Balance:** the reaction bot times strikes too. Rootwarden at the target build: 10% on
  auto, 93% at half-good reactions (was 84%).

### D-090: Basic Attack stays timed; Perfect strikes tightened (2026-12-12)
From the playtest of D-089:
- **The basic Attack keeps its timing.** It feels good.
- **Perfect strikes were too easy** (about ±0.1 s at Swordplay 250). The new values, still placeholders:
  - base 0.06 → **0.035 s**;
  - Swordplay growth 0.00012 → **0.00004 s per level**;
  - ceiling 0.15 → **0.1 s**.

  That gives ±0.048 s at Swordplay 250 and ±0.064 s at 500.
- **The Good window is unchanged** (±0.2 s at 250).

### D-091: Strike rings vary in length (2026-12-12)
After D-090, Perfects still came on almost every attack. A fixed 0.8 s ring that starts as
the action is picked is a beat you can count. Each strike's ring now lasts a random
0.55–1.05 s (placeholders), so a Perfect takes watching the ring. The window is unchanged
this round, so the playtest shows which change matters. If Perfects are still easy,
tightening the window is next.

### D-092: Strikes fire on the press; Perfect tightened again (2026-12-12)
From the playtest of D-091:
- **A press executes the strike at once.** The ring vanishes and the attack lands, graded
  against when the ring would have closed. Before, the hit waited for the ring to close.
  With no press, it lands once the late window has passed.
- **Perfects were still too easy.** The new values, still placeholders:
  - base ±0.035 → **±0.025 s**;
  - Swordplay growth 0.00004 → **0.00003 s per level**;
  - ceiling 0.1 → **0.08 s**.

  That gives about ±0.035 s at Swordplay 250. The ring lengths still vary (D-091).

### D-093: Strike windows narrowed; Perfects should be hard (2026-12-12)
The user's intent after the D-092 playtest:
- **A Perfect strike should be pretty difficult,** not something that can be done every time.
- **A Good strike should be missable.**

New values, still placeholders:

| Window | Base | Swordplay growth per level | Ceiling | At Swordplay 250 |
|---|---|---|---|---|
| Good | ±0.12 → **±0.06 s** | 0.00024 → **0.00012 s** | 0.3 → **0.15 s** | ±0.1 s |
| Perfect | ±0.025 → **±0.015 s** | 0.00003 → **0.00002 s** | 0.08 → **0.05 s** | ±0.022 s |

Presses are timed from the input event's wall clock, so windows this small still work.

### D-094: Good strikes close to Perfect (2026-12-12)
- **Perfect:** the D-093 timing is "exactly what I wanted". Unchanged.
- **Good** was still too easy: a clear miss counted. A Good should be not much easier than
  a Perfect, and count only when the ring is pretty close to the outline.

New Good values, still placeholders:

| | Before | Now |
|---|---|---|
| Base | ±0.06 s | **±0.035 s** |
| Swordplay growth per level | 0.00012 s | **0.00004 s** |
| Ceiling | 0.15 s | **0.08 s** |
| At Swordplay 250 | ±0.1 s | ±0.048 s |

At Swordplay 250 that's about twice the Perfect window, a few pixels of ring.

### D-095: "Good" strikes renamed "Great" (2026-12-12)
With the window this tight (D-094), the lesser grade is still impressive, so it's called
**Great** in the game ("GREAT" popup, "Great strike!" log line) and in code
(`Strike.GREAT`, `STRIKE_GREAT_MULT`). Earlier entries say Good.

### D-096: Swordplay barely widens the strike windows (2026-12-12)
- **The D-094 timings feel right** against the Rootwarden (Swordplay 250).
- **Swordplay's influence should be really subtle,** so Perfects never feel too easy.
- **The feel at Swordplay 250 is kept:** Great ±0.048 s, Perfect ±0.022 s. The bases rise and the growth and caps fall around that point. New values, still placeholders:

| | Base | Swordplay growth per level | Ceiling |
|---|---|---|---|
| Great | 0.035 → **0.045 s** | 0.00004 → **0.00001 s** | 0.08 → **0.06 s** |
| Perfect | 0.015 → **0.02 s** | 0.00002 → **0.000005 s** | 0.05 → **0.03 s** |

- **Result:** from Swordplay 0 to 1000, Perfect only goes from ±0.020 to ±0.028 s.
- **Where power comes from instead:** getting much stronger stays with ATK and the damage multipliers, not easier timing.

### D-097: Dodge window 15% longer (2026-12-12)
The user asked for a slightly longer dodge window, about 15%. Base, Footwork growth and cap
are all ×1.15, so it's 15% longer at every Footwork level:

| | Before | Now |
|---|---|---|
| Base | 0.12 s | **0.138 s** |
| Footwork growth per level | 0.00024 s | **0.000276 s** |
| Ceiling | 0.3 s | **0.345 s** |
| At Footwork 150 | | 0.188 s |

The block windows are unchanged.

### D-098: Footwork barely widens the dodge window (2026-12-12)
The user chose to flatten Footwork's effect on dodging, like Swordplay's on strikes (D-096).
Dodging stays a skill check. The feel at Footwork 150 (the playtest saves) is kept at 0.188 s.

| | Before (D-097) | Now |
|---|---|---|
| Base | 0.138 s | **0.18 s** |
| Footwork growth per level | 0.000276 s | **0.000044 s** |
| Ceiling | 0.345 s | **0.27 s** |
| At Footwork 500 | 0.34 s | 0.21 s |
| At Footwork 1000 | | 0.25 s |

A new hero dodges a little more easily (0.18 s, up from 0.138 s). The rank bonus (D-078) still
compounds the growth. The block windows (Parry) are unchanged.

### D-099: Parry barely widens the perfect-block window (2026-12-12)
The user chose to flatten Parry like Footwork (D-098) and Swordplay (D-096). Every timing
window now grows only a little with its skill. The feel at Parry 125 (the Rootwarden save) is
kept at 0.078 s.

| | Before | Now |
|---|---|---|
| Base | 0.06 s | **0.075 s** |
| Parry growth per level | 0.00012 s | **0.000021 s** |
| Ceiling | 0.15 s | **0.11 s** |
| At Parry 500 | | 0.09 s |
| At Parry 1000 | | 0.109 s |

- **Block reduction** (+0.06% per Parry level) is unchanged. It's damage soaked, not timing.
- **The Duelist's Ring** still adds a flat 0.02 s, +0.004 s per level, now against the lower cap.

### D-100: No critical hits; Precision raises the strike bonuses (2026-12-12)
The user's idea: now that Great and Perfect strikes exist, drop crits, and have Precision raise
the strike bonuses instead. Agreed as proposed:
- **Crits are removed** for the hero and enemies: the `crit_chance` and `crit_damage` stats,
  the "Critical!" line and the big gold number. The crit roll was the last passive chance
  (D-083), and the ±25% damage roll keeps fights from being cliffs (D-051). This supersedes
  the crit parts of D-051, D-052 and D-055.
- **The strike bonuses are hero stats:** `great_strike_bonus` 0.2 and `perfect_strike_bonus` 0.5
  (×1.2 and ×1.5, as before).
- **Precision** is a combat-only skill, hidden until discovered. It is learned by landing timed
  strikes: a Great gives 3 XP, a Perfect 9 XP. Placeholders.
- **Precision per level:** +0.00048 Great and +0.0012 Perfect bonus, so Perfect grows 2.5× as
  fast. With ranks, a Perfect does ×1.9 at Precision 250 and ×3.4 at 1000. There is no ceiling.
- **The planned precision minigame for crit chance (D-055) is dropped.** It had nothing left to train.
- **Balance:** essentially unchanged. The Rootwarden at the target build is 10% on auto and
  94% at half-good reactions.

### D-101: Timing windows come from combat skills; Parry renamed Shieldwork (2026-12-12)
The user's direction, after discussing pros and cons.

**Guideline, not a strict rule.** Skills trained by minigames give **raw power**: stats,
resources, abilities. Skills learned in fights give the subtler **meta** side of combat:
timing windows, resistances to damage types, and so on. Field skills are still to be worked
out. Composure's Focus regen is fine as an exception. Endurance's +HP is undecided (see
open-questions.md).

**The windows move fully:**
- **Footwork, Shieldwork and Swordplay** no longer widen any timing window.
- **Evasion** (new, combat-only, hidden) widens the dodge window, +0.000044 s per level.
- **Bulwark** (new, combat-only, hidden) widens the perfect-block window, +0.000021 s per level.
- **Precision** widens both strike windows (+0.00001 / +0.000005 s per level). It also keeps
  its damage growth from D-100.
- The ceilings are unchanged: 0.27 s, 0.11 s, 0.06 s and 0.03 s.

**Base windows** are raised to the playtested feel (Footwork 150, Parry 125, Swordplay 250),
so the saves play as approved:
- dodge 0.188 s;
- perfect block 0.078 s;
- Great ±0.048 s, Perfect ±0.022 s.

**Every attempt teaches a little; a success teaches more** (placeholders):

| Skill | Success | Attempt |
|---|---|---|
| Evasion | dodge 6 XP | mistimed dodge 2 XP |
| Bulwark | perfect block 6 XP | block 2 XP |
| Precision | Perfect 9 XP, Great 3 XP | mistimed press 1 XP (no press: nothing) |

**Milestones:** noticeable milestones are a must. They are designed later, when the existing
milestones are revisited after this wave's skills.

**Parry is renamed Shieldwork.** It keeps block reduction, Guard, Steady Guard and Riposte.
Save format v5 moves `parry` levels and shrine bonuses to `shieldwork`. The Greyfang shrine
now names Shieldwork. The Parry minigame keeps its name and trains Shieldwork.

**Reactions in auto-battle** (the user's idea) wait for the tactics discussion, which should
settle how auto-battle works in general.

### D-102: Damage types, each with a resistance skill (2026-12-12)
The user asked for more resistance skills like Fire Resistance, and for the damage types to
be scoped out, each with a matching resistance skill. Their answers:

1. **Two properties per attack.** **Delivery** (weapon, natural, magic) decides how you react.
   **Damage type** (exactly one per attack) decides what resists it. In code, `element` is
   renamed `damage_type` (on AttackDef, ItemDef and XpTrigger).
2. **Physical damage is split into slash, pierce and blunt.**
3. **Elements:** fire and poison now (region 1); frost, lightning and arcane in region 2;
   shadow and radiant later. More can be added as needed.
4. **Physical resistances are inferior** (option B, all four limits):
   - a 50% hero ceiling;
   - diminishing growth, 50% × x / (x + 1000);
   - they never absorb;
   - a quarter of the XP (7.5 instead of 30).

   Elements stay linear and can absorb past 100% (D-038). The reasoning: physical damage
   already has DEF, dodging and blocking against it, while magic can't be dodged or
   perfect-blocked.
5. **Region 1 enemies are retagged.** The list is in region-1.md, for the user to check.

As built:
- Five new resist stats (slash, pierce, blunt, poison, plus the existing fire).
- Four new hidden combat skills: Slash, Pierce, Blunt and Poison Resistance.
- `StatGrant` gains diminishing growth (`approach`, `half_level`).
- Weapons set the hero's damage type: Wooden Sword blunt, Iron Sword slash, Ember Blade fire,
  unarmed blunt.
- The log names elements but not physical types. Poison hits show green.
- Enemies have no physical resistances or weaknesses yet (open question).

### D-103: Slayer skills, Field Medicine, Escape Artist; fled fights teach (2026-12-12)
Picked by the user from the skill ideas. All three are combat-only skills, hidden until
discovered. Numbers are placeholders.

**Slayer skills**
- **Enemy families:** each enemy belongs to one (new `EnemyDef.family`).
  - **Beast:** Wolf, Alpha Wolf, Bristleback, Bat, Ember Bat, Shellback, Cinderhide.
  - **Plant:** Sporeling, Rootwarden.
  - **Ooze:** Slime.
  - **Construct:** the unused Stone Warden.

  "Winged" and "Reptile" were turned down as less evocative, and those enemies folded into Beast.
- **The skills:** Beast, Plant, Ooze and Construct Slayer.
- **Learning:** by defeating an enemy of that family, 5 XP × its size (max HP vs the hero's, 0.5–5).
- **Effect:** +0.2% damage to that family per level, linear and uncapped. Damage only.

**Field Medicine**
- **Learning:** by healing with an item in a fight, 6 XP × the heal's size.
- **Effect:** +0.2% item healing per level (stat `item_heal_bonus`). It applies in and out of fights.

**Escape Artist**
- **Learning:** by fleeing (6 XP) and by failed attempts (2 XP).
- **Effect:** +0.2% per level to a multiplier on the flee chance (stat `flee_bonus`), applied before the clamp.

**Fled fights now teach.** An escape keeps the skill XP the fight taught. Lost fights still
teach nothing. This changes D-065, which held fled fights back too.

### D-104: Sneak mode and the Stealth field skill (2026-12-12)
The user's concern: a lower encounter rate generally helps, but works against grinding.
Their answers:
- **A sneak mode, toggled rather than held:** C on the map.
- **Sneaking walks at 70% speed.**
- **Light Step stays on Footwork** until the milestone revisit.

As built (placeholders):
- **While sneaking,** the encounter chance is × 0.6 × (1 − `stealth`). The hero is drawn
  smaller and dimmer, and the top bar shows "C: Sneak On/Off".
- **Stealth is a field skill,** learned by sneaking. Each step in an encounter area that
  doesn't start a fight gives 0.2 XP.
- **Stealth's growth** is diminishing, toward 80% (half of that at level 500 after ranks), so
  sneaking never removes every fight.
- **It's opt-in,** so grinding (walking normally) keeps the full rate, and Stealth only
  trains when it's used.
- **Saving:** the toggle lasts for the session and isn't saved.

### D-105: Fast-forward removed; sneaking replaces it (2026-12-12)
From the user's playtesting: auto-defeating enemies doesn't feel good. Fast-forward (D-082,
D-087) is gone:
- the `FastForward` class;
- `Battle.dry_run`;
- the exploration hook;
- the F toggle and its top-bar hint;
- the `quiet` flag on `Explorer.resolve_fight`.

Every random fight now opens the battle scene. To avoid fights, sneak (D-104). Auto-battle (Q)
stays for grinding.

### D-106: Bartering, a field skill for better prices (2026-12-12)
Agreed with the user as proposed. Numbers are placeholders.
- **Learning:** buying and selling teach it, 0.1 XP per gold traded (the price actually paid
  or received). Crafting and upgrades don't.
- **Effect:** two stats from the one skill, both diminishing (half at level 500 after ranks):
  - `buy_discount` toward 30%: buy price = value × (1 − discount), at least 1 gold.
  - `sell_bonus` toward +15%: the sell rate goes from 50% toward 65%.
- **No money loop:** both grow together, and 50% + 15%·f stays below 100% − 30%·f at every
  level, so selling an item always pays less than buying it.
- **Code:** field learning moved into a shared `FieldLearning` helper, used by exploration
  (Perception, Stealth) and `Trade`. The trade screen shows Bartering prices and level-ups.

### D-107: How skills are discovered (2026-12-12)
The user's direction: discovery was mostly random chance. Now there are two kinds for
combat and field skills, and trained skills are discovered on entering their minigame.
- **Condition-gated:** discovered after a counted number of events (placeholder counts):
  Field Medicine 5 heals in fights, Escape Artist 3 escapes, each Slayer 20 defeats of its
  family, physical resistances 25 hits of their type, Fire/Poison Resistance 10, Precision 10
  Great-or-better strikes.
- **First XP:** Evasion, Bulwark, Composure, Endurance, Perception, Stealth, Bartering appear
  with their first XP. Field skills now start hidden too.
- **No XP before discovery** (user's answer): a condition-gated skill learns nothing until its
  condition is met, and the discovering event itself teaches nothing.
- **No visible progress** toward a hidden condition (user's answer). Hints may come later.
- **Fights:** counts are held like XP, kept on a win or escape, dropped on a defeat.
- **Shrines** reveal the skill they belong to.
- **Saves:** the user's saves were wiped (moved to a backup) instead of migrated, at their
  request. Progress is stored under `discovery` in the hero save.

### D-108: A placeholder Shieldwork minigame (2026-12-12)
The user asked for a stand-in until the Parry minigame is built: a button that gives a set
number of levels. A trainer in Ashford (`trainer shieldwork_placeholder`, next to the other
two) opens a screen where Space, Enter or the button gives Shieldwork +10 levels
(placeholder), ignoring XP multipliers. Entering it discovers Shieldwork (D-107). Logic:
`PlaceholderTraining` in `game/systems/minigames/`. It's removed when the real minigame lands.

### D-109: An early-Final-Fantasy-style command menu (2026-12-12)
The user's spec, with Claude's defaults agreed:
- **Commands:** Attack, Abilities (the non-magic abilities; "Skills" would clash with the
  skill system), Magic (greyed out until magic exists), Items, Wait, Flee (kept over "Run",
  to match the battle text and Escape Artist).
- **Wait** only skips the turn for now (`Battle.hero_wait`). A payoff is for the tactics discussion.
- **Controls:** W/S or arrows move, Space or Enter confirm, Esc or Backspace back. Single-
  target actions then pick a target, skipped with one enemy left. The number keys and F are gone.
- **Layout:** a command window right of the hero's resource pips, submenus beside it.

### D-110: Reaction key prompts in battle (2026-12-12)
The user kept forgetting the dodge and block keys mid-attack. While an enemy attack is in
motion, key caps left of the hero show "Space: Dodge" and "Shift: Hold to Block" (dimmed and
marked empty without Stamina or Guard; Shift lights up while held). The hero's own timed
strike shows "Space: Strike". Hidden in auto-battle.

### D-111: XP bars fill in parallel and fit the screen (2026-12-12)
From the user's playtesting: after fights with many skills the bars ran off the bottom of the
screen, and watching them one by one took too long. Now every bar fills at once, and when the
full rows don't fit, the view switches to compact rows in as many columns as needed.

### D-112: Enemy weaknesses in named tiers (2026-12-12)
The offence side of damage types (D-102). The user's answers:
- **Named tiers:** Weak ×1.5, Resist ×0.5, Immune ×0, Absorb (heals; elements only).
  Physical types cap at Immune. Values are placeholders.
- **The region 1 table** as proposed:

  | Enemy | Weak | Resists |
  |---|---|---|
  | Slime | fire | blunt |
  | Shellback | blunt | slash |
  | Bristleback | | pierce |
  | Sporeling | fire, slash | |
  | Rootwarden | fire | blunt |
  | Cinderhide, Ember Bat | | fire |
  | Wolf, Alpha Wolf, Bat | | |

  Cinderhide and Ember Bat moved from 25% and 20% to the Resist tier.
- **Revealed by the first hit and saved:** a hit of a type reveals its tier on that enemy
  for good, shown next to the enemy.
- **Mid-fight weapon swap:** from Items, taking the turn.

Every typed hit by the hero shows a popup for a non-neutral tier and notes it in the log.
The balance sim gained `--weapon=`. The Rootwarden now resists the starting Wooden Sword (see
region-1.md); whether that's the intended gate is in open-questions.md.

### D-113: The Rootwarden keeps resisting blunt (2026-12-12)
After D-112 the Rootwarden resists the starting Wooden Sword (Lv 8 build: 36% wins at 50%
good reactions, from 94%; the Iron Sword gives 98%, the Ember Blade 100%). The user kept it:
the region's main gate expects the player to bring a better weapon.

### D-114: Hub and stages replace the open world (prototype) (2026-12-12)
The open world felt slow next to training and combat, and traveling between trainers would
get worse with more content. The user chose a Disgaea-style structure, prototyped first:
- **A hub** (Ashford for now, generic; redesigned in the theming and story discussion) holds
  training, shops and services. Saving moves there (supersedes D-033's "world map only").
- **Stages** picked from a board in the hub: some hand-made, some generated and repeatable
  (later). The first is one hand-made stage in the starter-fantasy style, Greenhollow Trail,
  ending at the Rootwarden.
- **Retreat** keeps loot and XP. **Falling** in a stage loses the run's gold (supersedes the
  10% loss inside stages).
- **A faster walk and an auto-map** in stages. Sneaking stays, tentatively.
- Replays bring back enemies and the boss; chests, shrines and secrets stay done.
- Story is a separate later discussion. The old open-world maps (D-055, D-059) stay in the
  repo, unreachable. Design: `design/systems/stages.md`.

### D-115: The game is called Overskilled; everything is a skill (2026-12-12)
The user named the game **Overskilled**. Its core idea: **everything is a skill**, with
**learn-by-doing** as the core mechanic. This makes the direction of D-010 and the
learn-by-doing skills (D-027 onward) the game's identity, not one system among many.
Renamed in the title screen, the Godot project name and the build scripts. The repo folder
keeps its name. Progression that isn't a skill yet (hero level, gear, gold) is listed in
open-questions.md.

### D-116: The repo is `overskilled`, at `C:\dev\overskilled` (2026-12-12)
Follows the name (D-115). The GitHub repo is now `collinp1221/overskilled`, and the local
checkout moved to `C:\dev\overskilled` (supersedes D-007's path; still outside OneDrive).

### D-117: Hero level becomes the Battle Experience skill; an overall level sums all skills (2026-12-12)
Follows D-115 ("everything is a skill"). The user chose:
- **The hero level is now a skill, Battle Experience** (combat-only, visible from the start).
  Every won fight's XP trains it, and its effects are the old level's, unchanged for now:
  +2 ATK, +1 DEF, +10 HP per level. It keeps the old curve (`SkillDef.xp_power`, 50 × L^1.5)
  and, like any skill, climbs the rank ladder. Old hero level L = Battle Experience L - 1
  (skills start at 0). Supersedes D-030's separate hero level.
- **An overall level:** the sum of every discovered skill's level (`Hero.total_level()`).
  It grants nothing itself; it's the number shown in the HUD, the status screen and the save
  slots. Sum rather than average (Claude's default, the user didn't choose): it grows with every
  skill added, which suits the escalation theme.
Saves are version 6: old hero levels convert to Battle Experience. Balance is unchanged
(Rootwarden at the target build: 0% / 36% / 80%, as before).

### D-118: Gear, crafting, shops and Bartering removed; gear returns later as its own system (2026-12-12)
The user wants gear reworked from scratch as a separate progression system that isn't
unlocked at first (maybe under another name), and the same for crafting. For now:
- **Removed:** gear (weapons, armor, accessories, upgrades), materials, crafting, the smith,
  shops, the inventory screen, the mid-fight weapon swap (D-112's swap part), and the Bartering
  skill (D-106). Supersedes D-034 to D-039 and D-106.
- **The hero always carries a sword and shield** that can't be unequipped, so Swordplay and
  Shieldwork still make sense. The sword hits **slash**; the old starting gear's stats are
  folded into base stats (ATK 10 → 12, DEF 5 → 7).
- **Potions stay** in a consumables-only bag: from chests and enemy drops, used in battle
  (Items) or on the map (P). Field Medicine stays.
- **Gold stays** (fights, chests, the stage fall penalty) with no sink for now.
- Gear chests became gold chests; material drops were removed. Saves are version 7.
Balance: the Rootwarden no longer resists the hero's attacks (slash, not the Wooden Sword's
blunt), so D-113's gate is gone: at the target build 10% / 93% / 99% (auto / 50% / 70%
reactions), back to about where it was before D-112.

### D-119: Guardian and shrine XP multipliers stay one-time rewards (2026-12-12)
Under "everything is a skill" (D-115), the guardian (all training XP) and shrine (one skill's
XP) multipliers stay as they are: one-time milestone rewards, given on the first clear, not
skills of their own. Replays don't grant them again (already the case: each is granted once per
source). How these rewards are handed out (which stages give what, how big, how they stack) is
to be fleshed out later.

### D-120: Setting is System Fantasy; tone is sincere, turning absurd (2026-12-12)
The user's direction, close to Claude's "rifts" pitch:
- **Setting:** the hero is a human from Earth, dropped into a strange in-between space (the
  hub, to be reworked into something that isn't a town), who can cross into several fantasy
  worlds. Stages are in those worlds (some share one). The worlds are governed by **Skills**;
  the hero is (mostly) unique in seeing and fully understanding them, and grows far faster than
  the worlds' inhabitants.
- **Enemy arc:** weak fantasy creatures (slimes, bats) → strong ones (dragons) → demons and
  angels → figments of the System itself.
- **Tone:** a sincere adventure that turns absurd as the numbers grow. No comedy or parody.
- **Story:** a real plot with characters and an ending, written later once more is built.
Supersedes D-056's setting (waking in a starter town); whether any amnesia stays is open.

### D-121: The hub is the Threshold, a platform in the System's void (2026-12-12)
The user chose Claude's concept A, to feel mysterious and strange:
- **The Threshold:** a stone platform adrift in the System's void (replaces Ashford as the hub).
- **Trainers are System constructs** to start (glowing obelisks, no people). People from the
  worlds may come later.
- **Stages are picked at one central console** (convenience over a gate per world).
- **The hub changes visibly throughout the story** (new areas, constructs and more). The
  mechanism isn't built yet.
Built as a first pass: map `threshold` with void (`*`, blocked) and platform (`+`) terrain, three
constructs (Strike Calls, Swinging Sandbags, Shieldwork placeholder) and the console. No inn or
townsfolk: returning from a stage heals. Saves are version 8 (Ashford → the Threshold's spawn).

### D-122: The hero, System Prompts, and the System's motive (2026-12-12)
The user's answers to the first story questions:
- **Falling and retreating:** the System is **using** the hero; that's why defeat returns them
  to the Threshold. The hero doesn't know until later in the story.
- **The System's voice:** the hero sees skills, levels and the rest as **System Prompts**, which
  is how the System communicates with them.
- **The hero's name:** entered when starting a new save; it's the hero's name from Earth.
- **No amnesia:** the hero is a blank slate who knows they came from Earth. Supersedes the rest
  of D-056.
Not built yet: name entry, and styling messages as System Prompts.

### D-123: Name entry and System Prompt windows (2026-12-12)
Built D-122's two pieces, as placeholders for the user to judge:
- **Name entry:** New Game asks "What is your name?" (max 16 characters, whitespace trimmed;
  an empty name isn't accepted). The name is saved with the hero (`Hero.display_name`), shown
  on the slot, the exploration HUD, the status screen and in battle text ("Ada dodges...").
- **System Prompts:** skill discoveries, level-ups, ranks, milestones and XP bonuses (guardian,
  shrine) now appear as framed "SYSTEM" windows at the top of the screen instead of log
  lines. Up to three show at once, each for 2.6-6.5 s, and the queue carries over scene
  changes (`Game.system_prompt`, `SystemPromptView`). The text is unchanged: the System
  still only states facts; whether it ever says more is open.

### D-124: The hero's motive is layered (2026-12-12)
The user chose Claude's layered approach to why the hero crosses into the worlds: home is the
stated goal at the start (promised by the System), growth itself is the real engine, another
System user appears mid-game, and late on the worlds start breaking. The reveal that the System
is using the hero (D-122) turns each layer over. Details in `design/vision.md`. Still open:
how the System, or its architects, is the villain.

### D-125: The villain is the System, a harvester of growth (2026-12-12)
The user chose Claude's option 1: the System feeds on growth, and the fast-growing hero from
Earth is the prize harvest. Enemy escalation is the System feeding the hero challenges to keep
them growing. At the end the hero grows beyond what the System can contain, and it tries to
consume them. Supersedes D-124's open villain point. Architects, if any, are still open.

### D-126: Hungrier System Prompts and an overflow climax (2026-12-12)
The user chose two of Claude's ideas for D-125's harvester System:
- **Hungrier prompts:** System Prompts start as neutral facts and gain small, strange additions
  as the story goes on ("Excellent growth." "More."). The prompt window is the villain's voice.
- **Overflow climax:** at the end, as the hero outgrows the System, the UI breaks: numbers spill
  out of their boxes, prompts glitch, bars can't hold their values.
Not built. When and how the prompts change (story beats, total level, both) is open.

### D-127: How the hero arrived (2026-12-12)
The user chose Claude's option 2 presented like option 1: a short opening on Earth where the
hero wishes for more, a System Prompt answers ("Desire for growth detected. Candidate
accepted."), and they wake on the Threshold. The System, a harvester of growth (D-125), finds
people who want to grow. Details in `design/vision.md`. Not built.
The rest of the story questions are pinned: the user will come back to each when it becomes
relevant to the work.

### D-128: The opening scene, first pass (2026-12-12)
Built D-127's opening (`scenes/intro/`), played once after New Game's name entry:
- A dark room at night (a window onto lit buildings, a glowing screen) under four narration
  lines, each about 3.6 s.
- The room flickers and two System Prompts appear: "Desire for growth detected." then
  "Candidate: <name>. Accepted."
- Earth fades into the void, and the hero is on the Threshold.
Space / Enter advances a beat, Esc skips. Loading a save doesn't play it. The narration is
Claude's first draft (`TODO(story)` in `intro.gd`): the user owns the final text.

### D-129: The System's look: windows and construct spaces (2026-12-12)
The user asked for a visual pass now that the story is set, short of real art: training should
look run by the System, and skill gains should be framed as System windows. One shared style,
`scenes/common/system_style.gd` (SystemStyle):
- **System windows:** near-black blue, a faint cyan edge, bright corner brackets and a spaced
  "S Y S T E M · <header>" line. Used by System Prompts, the training result ("Training
  Complete"), the battle result ("Combat Report"), the status screen ("Status") and the
  rank-up banner. XP bars get a System track and tick marks.
- **Construct spaces:** minigames happen in the void over a glowing perspective grid. The
  Strike Calls dummy, the Sandbags beam and bags, and the Shieldwork placeholder are dark
  constructs edged in light; ropes are beams of light. The coach's lines show in a small
  "Construct" readout window. The hero keeps warm colours, the only real thing in the space.
Also fixed: the status screen's list now scrolls (it ran behind the buttons).
Still unstyled: battle itself, exploration's world maps, the title screen.

### D-130: Battle's look: the world, with the System's overlay (2026-12-12)
Fights happen in the worlds, so the battlefield stays the world (a dusk sky and the ground).
Everything laid over it is the System's view, in SystemStyle (D-129):
- Turn order in a System frame; the hero is warm-coloured (as in training), enemies keep
  their own colours.
- Enemies get lock brackets and a scan readout: a thin red gauge, the name, HP in small text.
  Targeting locks on with pulsing gold brackets.
- The hero's Focus, Stamina and Guard sit in a small frame; the command menus are System
  windows ("Command", "Abilities", "Items"); the log is the "Combat Log" window; key prompts
  are cyan-edged caps.
Layout fixes: the enemy column moved up so a third enemy no longer runs into the log, and the
resource frame sits below the hero's HP.
Still unstyled: the world maps and the title screen.

### D-131: Battles are drawn on the ground where they started (2026-12-12)
The user didn't like D-130's bluish dusk backdrop: the fight is really happening on the map, so
it should look like it. A fight now carries the terrain under the hero (`"terrain"` in the
fight data), and battle draws the field in that terrain's colour (the map's own palette, now
shared as `TerrainPalette`), dimmed so the System's overlay reads over it: darker toward the
horizon, a speckled near ground, and a horizon silhouette for forest (a tree line), hills
(peaks) and caves (rock hanging from the roof instead of a sky). Supersedes D-130's backdrop;
the overlay is unchanged.

### D-132: The hub is drawn as a place, not a grid (2026-12-12)
The user felt the Threshold looked wrong as a grid. Claude's read: visible tile seams make it a
game board, and the hub isn't terrain to explore. First try (option A of three; the others were
a composed, non-walkable hub scene, or free movement on the hub only):
- Same map data and the same tile walking, but drawn as one slab of stone: interior filled
  solid, angular rock shapes along the edge over a faint violet rim glow, cracks that ignore
  the tile lines, and rough rock hanging underneath.
- Single platform tiles are loose rocks bobbing in the void. Stars are scattered freely and
  drift slower than the platform (parallax).
- The camera glides after the hero instead of snapping a tile at a time (hub only).
If it still feels off, the next step is the composed hub scene (option B).

### D-133: Structures on the Threshold (2026-12-12)
The user found the redrawn hub (D-132) better but empty, and asked for structures and training
equipment. Built as scenery props, so the hub can grow by editing its map:
- New marker kind `prop <type>`: blocks the way, does nothing when bumped, drawn by type.
- The Threshold map grew (26×17 → 31×20) and now has a training ground along the north edge,
  each construct beside its equipment (a dummy, a bag frame, a shield rack, all System-made),
  a stone dais under the console with four light pylons around it, and old pale pillars (whole
  and broken) at the rim. The pillars look older than the constructs: a hint, not lore.
- The console's stage list and the stage-clear panel are System windows now.

### D-134: The title screen in the System's look (2026-12-12)
The title screen is the void with stars, the logo in spaced capitals with a soft cyan glow,
each save slot a System window ("System · Slot 1") with its summary and buttons, and the
Threshold floating far off on the right (a stone island with its pylons and constructs). The
name prompt uses the same look. New: `SystemStyle.make_theme()`, a Godot Theme for buttons,
text fields and panels in the System's colours, so control-based screens can match.

### D-135: The stage maps drawn without squares (2026-12-12)
Same tile data and walking; only the drawing changed (as with the hub, D-132):
- Terrain is drawn in layers (ground, road, cave floor, floor, forest, water, rock, walls); each
  layer's edge tiles spill over their neighbours as uneven discs, so borders wave instead of
  stepping. Detail is scattered freely: grass tufts and the odd flower, clumped tree canopies
  with shadows, rocky peaks, drifting water ripples and glints, pebbles, brick courses.
- Fog has a soft, rounded edge. The camera glides on stages too (faster than on the hub).
- Markers stand on soft shadows; doors are dark openings in stone, chests have a lid and band,
  unopened shrines glow on a plinth. Enemies carry the System's lock brackets (gold for elites
  and guardians), as in battle (D-130).
- The HUD is a two-line System readout (stats, then keys: they collided once the hero had a
  name), the message log and the minimap ("Map") are System frames, and the hero is drawn in
  the warm colour used in battle and training.

### D-136: Stamina and Guard regenerate slowly (2026-12-12)
At +1 each per hero turn, Dodge and Block felt unlimited: two free reactions every turn.
Now each hero turn adds the `stamina_regen` and `guard_regen` stats (0.34 and 0.5,
TODO(tuning)): Stamina, the full negation, comes back slower than Guard. Both are
fractional, like Focus, and a press needs a whole point. They're stats so skills can raise
them later. Considered and set aside (user): one shared pool (Dodge and Block shouldn't be
treated as equally potent) and recovering by spending a turn (you get it back only to spend it
on the next attack). Still open: perfect reactions refunding their cost, and Stamina/Guard
carrying over between fights in a stage.

Balance (150 seeds): small at the target build; the Rootwarden is unchanged, being slow
between attacks. It bites where enemies attack often: Cinderhide at Lv 4 with half the
reactions timed well drops from 39% to 24% won, and the hero ends fights with less HP left.

### D-137: Footwork and Shieldwork ranks raise Stamina and Guard regen (2026-12-12)
Each rank (50, 100, 250, 500, 1000) of Footwork gives +0.05 Stamina per Turn, and of Shieldwork
+0.05 Guard per Turn (TODO(tuning)). Steps on ranks, not a little per level: regen is felt in
steps, and ranks are where the game says "noticeably better". Max Stamina/Guard is burst (how
many in a row), regen is sustain (how long). The first region's target build (Footwork 150,
Shieldwork 125) reaches 0.44 Stamina and 0.6 Guard per turn: still well under one a turn.
Ranks past 1000 aren't given steps yet.

### D-138: Fights start with 1 Stamina and 1 Guard (2026-12-12)
Even with slow regen (D-136), reactions felt unlimited: ordinary fights have 1–6 enemy attacks,
and a full start (2 + 2) covered nearly all of them. Measured with a bot that times every
reaction well, at an early build: starting at 1 + 1 leaves about one attack unanswered in
group fights (bat+bat 1.3, wolf+bat 1.4) while single weak enemies stay clean. New stats
`stamina_start` and `guard_start` (1 each, TODO(tuning)), like `focus_start`, so skills can
raise them later. Set aside (user): carrying Stamina and Guard between fights, since it would
reward stalling at the end of a fight to regenerate. Harsher starts (0 Stamina, or both empty)
make even a single wolf land hits before any reaction is possible.

Balance (150 seeds): guardian fights are long enough that the start barely matters (Rootwarden
unchanged). Cinderhide at Lv 4 with half the reactions timed well: 39% won before D-136, 24%
after it, 32% now (the seeded fights shift); the Alpha pack at Lv 4 ends with less HP (40% left).

### D-139: A perfect block blocks more, not everything (2026-12-12)
A perfect block used to take no damage, which was too strong (user). Now it multiplies the
damage blocked: reduction = `block_reduction` × (1 + `perfect_block_bonus`), capped at 90%
(bonus 0.5 and cap TODO(tuning)). With the base 50% block, a perfect block stops 75%; at the
first region's target build (59%), 89%. Steady Guard Focus and Riposte still trigger, and it
still costs 1 Guard. The bonus is a stat, so a skill can raise it later. Dodge is now the only
reaction that takes no damage.

Balance: little change in the script, whose bot makes only 30% of its good blocks perfect.
Noted while measuring: the Rootwarden attacks about 0.4 times per hero turn, less than the
combined regen, so reactions never run short there; its difficulty is a damage race, which is
why D-136 to D-139 didn't move its numbers.

### D-140: No System Prompts over the combat result; new skills marked on their bars (2026-12-12)
Skill gain prompts covered the victory and defeat screen (user). In battle, `learn` and
`level_up` events no longer raise prompts or log lines: the result bars already show them. A
skill discovered during the fight gets its own moment on its bar instead: the row is scanned in,
with a pulsing gold "NEW SKILL" tag and gold corner brackets. The discovery flavour lines
("You start to feel the blow coming...") aren't shown in battle for now. Prompts elsewhere
(exploration, minigame discovery) are unchanged.

### D-141: A new skill's flavour line shows under its result bar (2026-12-12)
The discovery flavour line D-140 dropped from battle ("Every blow you take hardens you a
little...") now fades in under the new skill's bar, once the row is scanned in, in the System's
cyan. Full rows only (compact rows have no room); a milestone crossed in the same fight takes
that line instead.

### D-142: The Shellback is tough but fair (2026-12-12)
In playtesting the Shellback took far less damage than anything else (user). Three reductions
stacked: DEF 24 (above the Rootwarden's 22), 50% slash resistance against the hero's fixed sword,
and a 75% shell only Power Strike could crack, so early hits did the 1-damage minimum. The slash
resistance was there for the weapon-swap lesson (D-112), which can't be learned since D-118.
Changes: slash resistance removed (the blunt weakness stays for when weapons return), DEF 24 →
12 (still twice the Bristleback's), and any Perfect timed strike cracks a shell, so the answer
is timing, which every hero has, not only a Focus ability.

Measured (100 seeds, bot timing 70% of strikes well, 30% of those Perfect): a fresh hero now
beats a lone Shellback 80% of the time (was 1%), in ~45 hits; at Lv 2 it takes ~29 hits
(was 71) and always wins; at Lv 4, ~15 (was 36). A Bristleback of the same HP takes 10 / 7 / 4.
On auto-battle (no timing, no Focus) an early hero still can't beat it: the shell is meant to
need a Perfect strike or Power Strike.

### D-143: The opening at the Threshold; training opens after the first fall (2026-12-12)
After the Earth intro, the System greets the hero at the Threshold by name and points them at
the console. Training is locked at first: the constructs are dark and their equipment a faint
ghost (not yet materialized). The first fall in a stage makes the System unlock them ("Defeat
recorded. Growth insufficient. Training constructs unlocked. Train, <name>. Grow stronger.").
Chosen by the user: the player meets the world first, fails, and the System answers with the
means to grow, which sets up its role as the one handing out power. Added (Claude, for the
user to confirm): clearing a stage without ever falling also opens training, so a skilled
player isn't locked out. Story flags live in `WorldState.flags`; old saves skip the opening.
Wording is placeholder.

### D-144: The stage-clear fallback for opening training stays (2026-12-12)
Confirmed by the user: clearing a stage without ever falling also opens training (D-143), so a
skilled player is never locked out of it.

### D-145: Greenhollow Trail rebuilt as the first trial (2026-12-13)
The user wants the first stage to ease the player in (attack, dodge, block, the skill system)
and to serve the story; the old valley did neither (a safe road ran straight to the boss, and
the fights were random). The user chose Claude's proposal:
- **A linear trail with one lesson per step**, as fixed fights in narrows the player must pass:
  slime, bat, slime + bat (attacking, strike timing) → wolf, wolf, wolf + bat (dodging) →
  Bristleback ×2 on the bridge (blocking) → the Rootwarden. The trail has no random encounters.
- **Springs:** new marker `spring [text]`, walked over (not bumped) to restore HP, every time.
  One after each lesson; the last is the hunter's campfire. Measured with HP carried between
  fights: 0% reach the Rootwarden without them on 50% reactions, 97% with them.
- **The first fall by design:** a fresh hero can't beat the Rootwarden (0% at 80% reactions;
  near-perfect reactions win now and then, which D-144 already covers). It's retuned to be the
  return test after training, aimed at about Lv 3 / Swordplay 100 / Footwork 60 / Shieldwork 40
  (48% at 50% reactions, 95% at 80%), not the old open world's Lv 8 / 250 / 150 / 125:
  HP 1050 → 560, ATK 36 → 24, DEF 22 → 20.
- **Off the trail, for after training:** the deep wood (west: wolves, sporelings, the Alpha
  pack's den, the Swordplay shrine) and the hills (east: Shellbacks, Bristleback pairs, the
  150-gold ledge, a Perception 10 chest). Random encounters only there.
- **Story:** the stage frames itself as the System's first trial (`StageDef.intro_prompts` on the
  first entry, `clear_prompts` on the first clear, including "Path home: 1 / ?", the way-home
  promise of D-124). Hunter Maren, a native, camps by the trail; bumping an NPC can now add System
  Prompts (text after ` | `), so the hero sees Maren's skills (Swordplay 14 after thirty winters)
  and soon passes them. A pale pillar like the Threshold's is grown into the Rootwarden's
  clearing: the System put it there (D-125, unsaid).
All wording is placeholder. A tutorial comes later, once a few stages exist.

### D-146: An interact key, a dialog box, and a placeholder hero sprite (2026-12-13)
Asked by the user to make walking around nicer before real art:
- **Interact key:** Space (also Enter, E) uses what the hero faces; walking into things only
  turns the hero to them. Enemies still fight when walked into (Claude's call: walking into a
  monster reads as attacking it). The faced thing gets a "Space: <verb>" hint and System lock
  brackets.
- **Dialog box:** NPCs and signs speak in a paged box (typed-in text, name tab for speakers,
  ` // ` page breaks) instead of the log. It's drawn warm, as the world's voice, not in the
  System's cyan. An NPC's System scan (D-145) follows when the box closes.
- **Hero sprite:** drawn in code: a small figure in the hero's warm colours, facing four ways,
  with a walk cycle. A placeholder until the art pass.

### D-147: The defeat screen is the System retrieving the hero (2026-12-13)
Asked by the user: drop "Nothing is learned from a lost fight" and the enemy HP stats from the
defeat screen, and use it for flavour about the System returning the hero to the Threshold.
Under DEFEAT, the System types three lines: "Vital signs failing." / "Candidate preserved." /
"Returning <name> to the Threshold." The XP block is hidden too ("No XP gained" said the same
thing). Supersedes the display part of D-051; best tries are still saved, unused for now.
Wording is placeholder (Claude's draft); "Candidate preserved" hints at D-122 without saying it.

### D-148: Fights start with the interact key too (2026-12-13)
The user's call on D-146's open point: walking into an enemy, elite or guardian only turns the
hero to it, like everything else; Space starts the fight ("Space: Fight" hint). Random
encounters are unchanged. Scripted recordings fight with `I` in `--autowalk`.

### D-149: Objects in front of the hero draw over them (2026-12-13)
Noticed by the user on the Threshold: the taller hero sprite (D-146) was drawn over pylons and
props standing in front of (below) them. Markers are now sorted against the hero by row, in the
hub and in stages.

### D-150: Focus stays hidden until an ability costs it (2026-12-13)
The user's call after the first-stage playtest: on a fresh hero's first run Focus filled up with
nothing to spend it on (Power Strike needs Swordplay 1, which comes with training). Until the
hero has an ability that costs Focus, fights hide the Focus pips and the status screen hides the
Focus stats. Focus still builds underneath; nothing else changes.

### D-151: First-stage follow-ups and direction (2026-12-13)
From the user's playtest review of Greenhollow Trail:
- **The Rootwarden stays winnable on a first try** for players very good at dodging and
  blocking; a new player is expected to fall (D-144 covers the clear).
- **Next:** finish the first-stage tuning, then the Shieldwork minigame.
- **Weaknesses** will matter later, once the hero gets elemental magic and abilities with other
  damage types; the unbuilt equipment system may tie in. Nothing to change now.
- **Still open** (in open-questions): a use for gold, whether lesson fights return on replays,
  progress feedback after a loss, and stages where time passes between visits so NPCs like
  Maren change (the user's idea).

### D-152: Seasons in stages, and NPCs whose lines change (2026-12-13)
The user's idea (D-151), built with Claude's proposal: time passes in a stage's world while the
hero is on the Threshold, one season per run started there ("World: Greenhollow. Season 3." on
re-entry). NPCs can have lines that depend on the season, world flags and the hero's total
level (`DialogueDef`, `npc @<id>`). Maren has four: the first meeting, "You again?" after the
first fall, awe after the clear, and age after six seasons (natives age and their skills slip
while the hero only grows, a quiet tie to the harvester, D-125). All wording is placeholder.

### D-153: The System's threat assessment (2026-12-13)
Claude's proposal, accepted by the user (D-151's open points on progress after a loss and lesson
fights). The fight hint shows a threat rating, Negligible / Low / Moderate / High / Severe, from
12 simulated fights at full HP with a typical player's reactions (50%). It drops as the hero
trains, so progress shows before the next try. The defeat screen gains one retrieval line,
"Hostile integrity: <enemies' HP left>." Thresholds and sim counts are placeholders.

### D-154: Outclassed fights resolve in passing (2026-12-13)
Claude's proposal, accepted by the user: a normal enemy or random encounter the System rates
Negligible is fought off-screen if the hero has beaten all its enemies before and has half HP or
more. Rewards and learning are real. Elites and guardians are always fought. This is how
Greenhollow's lesson fights stop costing time on replays, and it scales to every stage.

### D-155: Time runs differently in the worlds (2026-12-13)
A story note from the user: time passes differently on the Threshold than in the worlds the hero
visits, and the difference isn't consistent or predictable. Recorded in `design/vision.md`.
The built seasons (D-152) advance one per run, which doesn't match yet: see open-questions.

### D-156: Gold calibrates the training constructs (2026-12-13)
Claude's proposal, accepted by the user (D-151's open point on gold): gold is spent on the
Threshold, making training better rather than buying power directly, so skills stay the only
progression (D-117). Each construct can be calibrated a few times for gold; each calibration
multiplies its skill's XP (x1.25 per level, costs 60 / 180 / 450, placeholders). Using a
construct now opens a menu (Train / Calibrate). No skill tree. Harder construct tiers and new
equipment are the next candidates for gold.

### D-157: Seasons pass irregularly (2026-12-13)
The user's choice, to match D-155: the first visit to a stage is season 1, and every later
visit moves its world on a random 1 to 4 seasons (placeholder range). Maren's aged line moves
from season 6 to season 12 to keep a similar number of visits.

### D-158: Bolt Deflection, the Shieldwork minigame (2026-12-13)
The user's idea: osu!-style, with the mouse. The shield circles the hero (the user's choice
over a shield anywhere on screen) and points where the mouse is. Bolts of light fly in with
approach rings at their impact points. The shield there in time = a block; plus a click in a
short window around the impact (the user's choice) = a deflect, the perfect. Whiffed clicks
lock clicks briefly, so spamming doesn't pay. One life as usual (D-073). Tiers widen turns,
then add volleys, then speed. It replaces the placeholder button (D-108); the construct's id is
`bolt_deflection`. Name and numbers are placeholders; iterate from playtesting.

### D-159: Bolt Deflection reworked: guard the wards, deflects crack emitters (2026-12-13)
The user's call: the first version (a shield circling the hero, D-158) was too close to the
Swords & Souls shield minigame. Inspired by that game is fine; copying its minigames 1:1 isn't.
Of three directions, the user chose C: the shield is a free cursor (the user's original "move
the shield to parts of the screen"), protecting three wards from emitters around the arena;
deflected bolts fly back and crack the emitters, and a cracked emitter mends a broken ward. The
wards are the run's lives, an exception to one life (D-073). Supersedes D-158's layout; its
osu approach rings, click-to-deflect window and whiff lockout stay.

### D-160: Bolt Deflection: one broken ward ends the run, every bolt needs a click (2026-12-13)
The user's playtest of D-159: three wards that cracked emitters mended made it very hard to
lose, out of line with the other trainers' one failure (D-073), and a click that was only
sometimes needed felt wrong ("click every time, or never"). Claude advised against a single
central ward (it brings back the circle-around-a-target layout of D-158). Agreed: three wards
stay, any broken ward ends the run; every bolt needs the shield there and a click, graded like
Strike Calls (perfect within 0.05 s, deflect within 0.12 s); a mistimed click near a bolt
fumbles it. Emitters take 5 deflects, and cracking one gives a bonus and a quieter moment but no
longer mends wards. Supersedes D-159's lives and blocks.

### D-161: Brace Drill, an experiment with the user's first-person idea (2026-12-13)
The user asked to try their original osu idea for comparison: first person, blows coming at
you, brace (raise the shield) at the right moment. Built as a separate experiment beside Bolt
Deflection, not on the Threshold: a sparring construct's blows land at points on the screen
with approach rings; the mouse moves the shield, the button braces. Taps are graded Perfect or
Good; heavy blows need the brace held; sweeps (osu's sliders) need the shield to follow them.
One failure ends the run. Which minigame Shieldwork keeps is the user's call after playing both.

### D-162: Brace Drill on a beat (2026-12-13)
The user's idea: give the attacks an osu-style rhythm. The sparring construct stomps a beat (a
count-in, then every beat), and blows come in authored phrases (one character per half-beat:
taps, heavy blows and sweeps with hold lengths, rests) that form shapes on screen (line, jump,
triangle, stack). Tiers raise the tempo and bring eighth notes, heavy blows, sweeps and
off-beats. Claude flagged the overlap with Strike Calls (also on a drum beat); Brace Drill stays
apart through aiming, holds and sweeps. Still an experiment (D-161).

### D-163: Brace Drill: a count-in at each new tempo, rings measured in beats (2026-12-13)
The user's playtest: when the tempo rose, it was hard to adjust quickly enough. Claude's fix: a
new tempo gets its own 4-stomp count-in with no blows, so it's heard before it's played; and
approach rings take 2 beats instead of a separate time per tier, so they pulse with the beat and
shorten with it (floor 0.55 s).

### D-164: Brace Drill: phrases fill whole bars, blows on screen together keep apart (2026-12-13)
The user's playtest: the timing felt odd at tier 3, and some blows came so close together that
their rings were hard to read. Causes: phrases of 2–3 beats plus a rest started on a different
beat of the bar each time (and one ended on an off-beat), and the "stack" and back-and-forth
"jump" shapes put blows on the same spot. Now phrases are written a bar long and always start on
the bar's accented first beat; tier 3's eighth notes start on the beat (off-beats stay at tier
7); "stack" is gone and "jump" is a zigzag that moves on; and no two blows on screen together
land within 100 px (`min_separation`).

### D-165: Brace Drill: off-beat blows tick, pairs are linked (2026-12-13)
The user's playtest: tier 3's 4th blow felt out of sync. It's on the "and" of beat 3 (tier 3
brings eighth notes), but only beats were audible and nothing marked it. The user chose two of
Claude's options: a softer, higher tick sounds when a blow lands between stomps, and blows half a
beat apart are drawn linked by a line. (Moving eighth notes to a later tier was not chosen.)

### D-166: Brace Drill: a beat after every hold; pairs linked by arrows, not a band (2026-12-13)
The user's playtest: the blow after a hold felt timed from the click, not the release, and the
pair lines (D-165) invited holding and dragging. The rhythm was on the beat grid as written, but
holds like `h---x...` ended half a beat before the next blow, leaving no time to release, press
and move. Now every hold ends at least a beat before the next blow (checked by a test), and pairs
are linked by small arrows (osu's follow points) instead of a band that looked like a sweep's path.

### D-167: Brace Drill replaces Bolt Deflection as Shieldwork's minigame (2026-12-13)
After playing both, the user preferred Brace Drill. It now runs on the Threshold's shield rack
construct (minigame id `brace_drill`), with its own calibration (same costs and factor). Bolt
Deflection's code, data and tests are removed (its doc stays, marked retired). Calibration bought
for Bolt Deflection still counts: an upgrade lists `former_ids`, so an old save can't buy the
same bonus twice. Measured with the balance script, Brace Drill's XP rate is in line with the
other minigames (10–20% above), so it was left as is; the earlier "several times" was against
Bolt Deflection.

### D-168: The old open-world maps are deleted (2026-12-13)
The overworld (Greenhollow), Dripstone Hollow and Greyfang Caverns had been unreachable since
the hub and stages (D-114). Claude proposed deleting the overworld and rebuilding both caves as
stage 2; the user chose to delete all three. They're in git history. Their enemies stay as data
(ember bats, sporelings, the Cinderhide, the Stone Warden; some already appear in Greenhollow
Trail, battle tests and the balance script). This also retires the one-continuous-overworld
question (D-055). Stage 2 starts fresh.

### D-169: A pacing framework: 15–20 hours, about ×10 per arc (2026-12-13)
The user asked for a framework for pacing the game's content, ahead of the story discussion
(including whether the game uses several worlds). The user's answers: **15–20 hours** of main
content as a base; headline numbers growing **about ×10 per arc** to start with; the post-game
later. Claude's proposal, drafted in `design/pacing.md`: units (moment, trip, stage, arc of
2–3 h, so about 6–8 arcs), three clocks (power, content, story) that every arc moves, a new
progression layer per arc, guardians as the main gates checked with the balance script, and
reward-cadence targets. How stages are grouped into worlds and story stays open.

### D-170: A few worlds, revisited, with the System as the thread (2026-12-13)
The game's structure, chosen by the user from the pacing draft's options (C with some of D): a
few worlds, returned to across arcs, where characters are developed; time drifting between
visits (D-155) changes each world. Difficulty progression takes the hero to new parts of these
worlds. The System ties them together and keeps a focus in the story. Open: how many worlds,
how arcs map onto visits, the System's part in each arc.

### D-171: The hero's want keeps D-124's layers; revisits make the late layer personal (2026-12-13)
Discussing what the hero wants, Claude proposed a changing want (home → protecting people →
understanding → a choice at the end) without first checking the existing story canon, which
already layers the motive (D-124) and fixes the ending (D-125). The user chose to keep the canon
and merge in what was new: through return visits (D-170) and time drift (D-155), the people the
hero meets age, change or are lost, so layer 4 (the worlds breaking) is a fight for people they
know, and the reveal that the hero's clears help break the worlds lands on them. The ending stays
D-125's climax; at most a small epilogue choice. Nothing is superseded.

### D-172: Protecting the people they meet is a mid-game want of its own (2026-12-13)
Amends D-171: the user wants protecting the people met along the way as a want in the middle of
the story, not only what makes the late layer personal. D-124's layer 3 now holds two wants side
by side: protecting the people the hero meets on return visits (watched aging and changing
through time drift), and the other System user. It grows into layer 4, the fight to save the
breaking worlds. D-124's other layers and D-125's ending stand.

### D-173: The hero opens wanting more, not home (2026-12-13)
Supersedes D-124's first layer. The user saw a clash: the opening (D-127) shows the hero
unsatisfied, wishing for more, so "find the way home" can't be their first goal. Now the opening
want is **more**: growth is what they want from the start, merging D-124's first two layers. The
System still offers a way home (the trial-clear prompt "Path home: 1 / ?" stays), and the hero
barely bites; that pays off at the reveal, which recasts the wish itself as how the harvester
found them. The arc runs from "my life isn't enough" through people worth protecting (D-172) to
learning what the wanting was used for; home returns as the epilogue's question (Earth, or the
worlds and their people).

### D-174: Three worlds; a draft arc map (2026-12-13)
The user chose three worlds (D-170 left it at two or three). Claude's draft arc map (7 arcs
across the 3 worlds, each with a story beat, enemy tier, scale, new layer and the System's voice)
is in `design/pacing.md`, with what each arc holds and the content budget it implies (~25–30
stages, 7 layers, 7–14 new skills or minigames). Only the three worlds are agreed; the map is a
draft. Next: the progression layers, then generated stages.

### D-175: The progression layers: Learning, Fusions, Gear that grows, Limiters, maybe Bonds (2026-12-13)
From Claude's candidates for one new layer per arc (arcs 2–7; arc 1 already has XP multipliers
and ranks), the user picked **Learning** (a meta-skill that grows from leveling other skills and
multiplies all XP), **Fusions** (two high-rank skills combine into a new one), **Gear that
grows** (equipment returns and levels with use) and **Limiters** (the System caps the hero, who
trains to break the caps, ending in the overflow climax). **Bonds** (the people the hero
protects grow, and feed the hero's growth) is interesting but needs defining. Not picked:
titles, mentors as a layer, rebirth. The draft order in `design/pacing.md`: Learning, Bonds,
Fusions, Gear, Limiters, the last limit.

### D-176: Bonds is a maybe, to revisit (2026-12-13)
Claude proposed definitions for Bonds (a Bond skill per person, bonds with places, or people with
their places growing around them) and questions (can a bonded person die, how many, whether bond
growth escapes the System's harvest). The user chose to leave Bonds as a possible progression
system to revisit later. The options are kept in `design/pacing.md`; arc 3's layer slot is open.

### D-177: Combat grows more complex over the game (2026-12-13)
The user: combat should become more complex as the game goes on (now attacks, dodge, block and
Focus abilities; magic later). It's a fourth pacing clock beside power, content and story, and
each arc adds a combat mechanic. Claude's draft mapping in `design/pacing.md` (magic in arc 2,
then mechanics tied to the layers: fused techniques, gear actives, limit breaks, figments that
break the rules) is a draft; the principle is agreed.

### D-178: Focus abilities unlock in arc 2, magic in arc 3 (2026-12-13)
The user's thought: Focus needn't be a mechanic in arc 1 if it's too much. Claude agreed (arc 1
was the heaviest arc for combat while arc 3's slot was empty) and the user chose it: arc 1 is
attack, dodge and block (with weaknesses); Focus abilities arrive in arc 2; magic moves to arc 3,
the first return to World 1. Not built yet: Focus still unlocks with Swordplay 1 (D-150), and the
Rootwarden, tuned around Cleave, needs a look when it changes.

### D-179: Arc plans get their own docs; arc 1's skeleton drafted (2026-12-13)
The user asked to plan arc 1 on the pacing frame before the later progression systems. Each arc
gets a doc in `design/arcs/`. Claude's draft of arc 1 (`arcs/arc-1.md`): 4 stages at World 1's
edge (the Trail, a second wild stage teaching attack patterns and weaknesses, a settlement
teaching groups and statuses, a last trial at a System-placed pillar ending with the console
showing another world), one new skill or minigame, targets from the pacing frame, and open
choices for the user. A draft for review.

### D-180: Arc 1's settlement is Maren's people (2026-12-13)
The user chose Maren's people for arc 1's third stage (the first people beat: a village under
threat), so the arc's characters grow from the one already met.

### D-181: Time skips are authored, not simulated (2026-12-13)
Supersedes D-157 and the season part of D-152. The user felt the aging mechanic added too much.
Claude's reasons to agree: seasons ticked per stage run, so replays and grinding drove the clock
(Maren could age long before the story's return to World 1), and every season range multiplied
the writing. Now time skips are **authored story beats** (mostly returns to a world in a later
arc), told through dialogue and changed places, keyed to story flags. The unpredictability stays
in the fiction (D-155). Removed: the random 1–4 seasons per run, `Explorer.season()`,
`WorldState.stage_visits` (old saves' values are ignored), `DialogueLine.min_season`, and Maren's
aged line (it returns with arc 3). Re-entering a stage now says "World: <name>. Time elapsed:
unknown." (placeholder wording).

### D-182: Arc 1 opens the training constructs one at a time (2026-12-13)
The user's proposal, for arc 1 specifically: instead of all constructs opening at the first fall
(D-143), the first fall opens one and each stage clear opens another, trickle-feeding new
content. Draft order (Claude's): Strike Calls at the first fall, Swinging Sandbags on clearing
the Trail, Brace Drill on clearing stage 2, the new arc 1 minigame on clearing stage 3. The
Rootwarden must then be beatable with Strike Calls alone (together with the no-Cleave retune,
D-178). Not built yet.
The user kept the drafted order (2026-12-13).

### D-183: Dodge and Block open during arc 1, one per stage (2026-12-13)
The user's idea: the hero starts with Attack only. Dodge opens on clearing the Trail and Block
on clearing arc 1's second stage, each with the skill that grows from using it (D-185). Stage 1
has fewer new mechanics, and later stages each have something to teach. Stamina, Guard and their
key prompts stay hidden until then; saves from before keep both.

### D-184: Arc 1's system is learning by doing; the training minigames are arc 2's (2026-12-13)
The user's idea, following "one new system per arc": in arc 1 the hero grows only by fighting
(grinding), with skills learned by doing (D-115). The training constructs stay dark through
arc 1, a visible promise; the minigames arrive in arc 2 as a multiplier on fight-learned growth.
How they multiply (direct XP, a rate multiplier on fight XP, or both) is open for arc 2.
Supersedes D-182 (constructs opening one at a time in arc 1) and the first fall opening training
(D-143). The first fall is no longer a story beat (the user): no System Prompts, and the
Rootwarden is an ordinary guardian the hero grinds up to, not a loss by design. A silent flag
still lets Maren say "You again?". Arc 1's own new minigame (an open choice) is dropped.

### D-185: The skill list reworked for growing by grinding (2026-12-13)
- Swordplay, Footwork and Shieldwork now grow in fights: Swordplay from dealing damage,
  Footwork from dodging and from fighting faster enemies ("keeping up"), Shieldwork from blocking.
- Evasion folds into Footwork (dodge window) and Bulwark into Shieldwork (perfect-block window).
- Battle Experience is removed (supersedes D-117's grinding path): the skills are the grinding.
  Its DEF moves to Endurance (Claude's placeholder, TODO(tuning)).

### D-186: Arc 1's Trail enemies match the hero's speed until Dodge opens (2026-12-13)
The user, from the playtest: at base stats the hero acted about twice as often as the slime.
Speed should stay roughly equal until Dodge opens and Footwork can grow. Every Trail enemy now
has SPD 10 (the hero's base); each one's ATK was scaled by its old SPD / 10 to keep its damage
per unit of time (TODO(tuning)). "Keeping up" (D-185) therefore doesn't fire on the Trail:
Footwork starts growing in stage 2, with Dodge.

### D-187: Greenhollow Trail rebuilt for grinding from Maren's camp (2026-12-13)
The user: Maren's campfire moves near the start, and the hero returns there to heal and talk
with him; the springs are removed. The stage is balanced around grinding outward, fighting
stronger enemies further out until the Rootwarden can be beaten, and kept fairly short (the
hero has the fewest combat mechanics). Built (Claude's layout, TODO(tuning)): the camp beside
the spawn; random encounters by zone, harder northward (meadow, wood edge, river), roads
included; the fixed lesson fights removed (they couldn't be ground); the deep wood and hills
stay optional. Target 15–20 minutes; simulated median 22 fights. Maren's lines were adjusted
(no "get your guard up" before Block exists). Maren is "he" (the user).

### D-188: Shellbacks softened; NPCs drawn as people (2026-12-13)
The user: Shellbacks are too tanky, and Maren should look like a person rather than a "?"
marker. Shellback HP 90 → 75, DEF 12 → 7 (TODO(tuning)): with Attack only and no Power Strike
in arc 1, the old shell took about 20 hits from a fresh hero; it keeps the highest DEF on the
Trail. Every `npc` marker is now drawn with the hero's figure in a placeholder hunter palette.

### D-189: Stage 2, the Ember Caves (2026-12-14)
The user approved Claude's proposal ("Build it"), with its recommendations:
- **Place:** caves past the Trail's river (fits the fire enemies); Maren points there after the
  Trail. Stage 2 is in the wild, stage 3 is Maren's people (arc 1's open order, settled).
- **It teaches dodging,** one kind of attack per depth: single hits from faster enemies (the first
  speed differences), delayed attacks, combos. Clearing it opens Block.
- **Stamina for a dodging stage:** fights start with full Stamina (2, was 1) and it comes back at
  0.5 a turn (was 0.34). TODO(tuning). Supersedes D-136's regen and D-138's start for Stamina.
- **Weaknesses move out of stage 2,** to stage 3 or 4 with a second weapon (open).
- **Two fire pits** (`campfire unlit`): the mouth and halfway down; each lights on the first visit
  and stays lit. The grinding loop of D-187, with a second base.
- **A new combo enemy** before the guardian: the Ashcrawler (placeholder name), Pincers ×2. Also a
  Cave Bat (a faster bat, SPD 13). Ember Bat's breath became a delayed attack (windup 1.6 s).
- **Guardian: the Cinderhide,** retuned for Attack and Dodge (HP 650, ATK 24, DEF 16).
Cave numbers were set for a hero fresh from the Trail and measured with a simulated grinding loop
(balance.md). TODO(tuning) throughout.

### D-190: Focus is stage 3's mechanic; stage 3 is Hollowmere (2026-12-14)
The user: Focus should be stage 3's new mechanic instead of Block, as it's the more different of
the two (a choice on the hero's own turn, not a reaction). Then, approving Claude's proposal
("Build it") with its recommendations:
- **Order:** the Ember Caves' clear opens **Focus** (was Block, D-189); Hollowmere's clear opens
  **Block**, taught in stage 4 with everything else. Supersedes D-178's "Focus waits for arc 2";
  arc 2's new combat layer is open.
- **Hollowmere** (placeholder name), Maren's village (D-180) under a blight: the village is the
  camp (its hearth heals); three spokes in any order, each leaning on one use of Focus (fields:
  packs for Cleave; old dig: shells for Power Strike; rot wood: summoners, target order), then
  the blight's heart. An elder with lines (Elder Hollis) and a villager.
- **Poison and statuses move out** of stage 3 (they don't exist yet), with weaknesses (D-189).
- **New enemies:** Blightling, Husk Beetle (shelled), Rotcaller (summoner); guardian the
  Blightmother (shelled summoner). Placeholder names and numbers, TODO(tuning).
- **Built to support it (Claude):** summoners on a schedule (`summon_every`, `summon_cap`); the
  auto tactic now Power Strikes shells and lone enemies and targets summoners first (it used to
  leave Power Strike to the player), so grinding on auto works in a Focus stage; a cottage prop.

### D-191: Techniques open through a trial at the console (2026-12-15)
The user noticed nothing told the player Dodge (or Focus) had opened: the clear's System Prompt
played under the clear panel. Of Claude's options they chose "show it, then a trial":
- **A clear offers, it doesn't open.** A stage's `clear_mechanics` now offers each technique; the
  clear panel shows "NEW TECHNIQUE: DODGE" (it stays up until closed) and a System Prompt says
  the trial waits at the Threshold's console. Supersedes D-183's "opens on clearing".
- **The technique trial:** a guided fight, listed first on the console. The technique is open
  for the fight, with full pools, a hint window with the goal and progress, played by hand (no
  auto). Win it and the technique stays ("Technique learned: Dodge."); lose or flee and it
  closes again, at no other cost (full heal, no gold lost), to retry any time.
- **Goals:** Dodge: dodge 3 attacks. Block: block or parry 3. Focus: defeat a shelled construct
  and two shards (Power Strike and Cleave). A goal met wins the fight whatever is still standing.
  Enemies are the System's own constructs, no XP or gold. Placeholder numbers and wording,
  TODO(tuning).
- **The next stage waits on the trial:** a stage opens once its required stages are cleared
  **and** their techniques learned; the console says "Locked: Technique Trial First".
- **Status screen** gets a Techniques entry: Attack plus each one learned, with how to use it.
- A mechanic with no trial data still opens on the clear, as before.

### D-192: Technique trials get their own spot, the proving ring (2026-12-15)
The user liked the trials but wanted them apart from the stages: a new spot in the Threshold,
or a separate menu on the console. Claude built the spot:
- **The proving ring** (placeholder name), left of the stage console: an engraved circle with a
  stone at its middle (marker kind `trials`). Dark until a clear offers a trial ("The proving
  ring is dark. Clearing a stage wakes it."), lit and pulsing while one waits.
- **Its list** shows every trial offered: the ones waiting (New) and the ones won, dimmed as
  Learned; the cursor starts on the first one waiting. The stage console lists stages only.
- The clear panel, prompts and status screen now point to the proving ring. Supersedes D-191's
  "listed first on the console".

### D-193: No more fights in passing (2026-12-15)
The user, from playtesting: gaining Swordplay and the like from walking around goes against
learning by doing (D-115). Fights resolved in passing (D-154) are removed: every encounter opens
the battle screen, however weak. Supersedes D-154. The `beaten:<enemy>` flags it used are no
longer set.

### D-194: Saving in stages (2026-12-15)
The user: allow saving within stages. Every map now allows saving outside a fight (a map can opt
out with `save = false`); a save mid-stage resumes the run where it was, its clock and the gold
a fall would cost included. Supersedes D-114's "save in the hub only". Reloading to undo a fall
is possible; nothing stops it.

### D-195: Trials don't gate stages; the proving ring blazes when a trial waits (2026-12-15)
The user:
- **No gate:** a stage no longer waits on the technique trial its required stages offered.
  A player who moves on without the technique just falls and comes back. Reverses D-191's gate
  (the console's "Locked: Technique Trial First" is gone).
- **The proving ring's look:** dark stone with its ring unlit while no trial waits (all won, or
  none offered yet); very prominent while one does. Built: a halo over the platform, a ripple
  running outward, a bright ring with turning runes and glowing nodes, and a column of light
  with rising motes over the stone.

### D-196: Combo attacks are Dodge's counterweight (2026-12-15)
User feedback on the Ember Caves: an enemy that attacks several times in one turn (the
Ashcrawler's Pincers, `hits = 2`) is a very good way to offset how strong dodging is. Each hit
needs its own dodge and costs its own Stamina, so a combo can empty the pool. Direction for later
stages: keep combos in the mix wherever Dodge is strong.

### D-197: A play log and bug snapshots (2026-12-15)
The user asked whether Claude could read their play data and reproduce their game state to
track bugs down. Claude recommended against exact replay (every random roll and timed press
made reproducible: too much work) and for two light tools; the user said build both:
- **Play log:** one JSON line per event (fights with their result, turns, HP, reactions and
  skill gains; stage entries, clears, falls, retreats; trials; training; saves and loads) in
  `user://play_logs/`, so real play can be compared with the balance sims.
- **Bug snapshot:** F9 anywhere writes the game state, a screenshot and the last lines shown to
  `user://bug_reports/<time>/`; `--snapshot=latest` loads it with no save slot, back into its
  fight if one was on.
- Nothing is uploaded; scripted and recorded runs don't log. See `design/systems/debug-tools.md`.
- The status screen's "Debug: Train Swordplay" button is removed (the user).

### D-198: Locked combat commands are hidden (2026-12-15)
The user: Abilities and Magic shouldn't show, greyed out, before they're unlocked. Abilities
now appears once the hero has an ability (so once Focus is open, D-178); Magic stays hidden
until magic exists. Items, Wait and Flee are unchanged (Flee still greys out where it can't be
used).

### D-199: Secrets aren't counted for the player (2026-12-15)
The user: secrets should feel mysterious and be a surprise, so the game doesn't say how many
there are or how many are found. Removed the "Secrets n/m" from the stage console and from the
clear panel. The counts stay in the play log (D-197), which only Claude reads. Matches the
exploration doc's "no discovery records" (earlier, region-wide only).

### D-200: Flurry early; Power Strike interrupts, and comes late (2026-12-15)
The user: Power Strike's stagger was close to a stun, too strong. Agreed:
- **Power Strike** loses its stagger (supersedes D-081's stagger) and **interrupts** instead: hit
  an enemy winding up a heavy attack and the attack is lost. Otherwise it's just a big hit, and it
  still cracks shells (power ≥ 2). It **unlocks at Swordplay 500** (the user: let Dodge and Block
  be the answer to heavy attacks for a while; 500 is the rank rung nearest "arc 2", D-078).
- **Flurry** (Swordplay 1, the early ability in its place): 2 Focus, 3 hits at power 0.6. The
  user wanted **a strike ring per hit**, and faster: the rings come back to back and close 1.75×
  faster than Attack's. TODO(tuning).
- **Shells crack on the second hit in one action** (`SHELL_BREAK_HITS` 2), which is Flurry's
  job in Hollowmere's old dig. Three hits was tried first: the dig got much harder on auto.
- **No new rewards for Perfects** (the user: Perfect strikes and blocks reward enough). D-142 (a
  Perfect cracks a shell) stays.
- **Blightmother HP 650 → 520:** without the stagger delaying her slams she was unbeatable at
  the clear; 520 puts her back near the old win rates. TODO(tuning).
- The default tactic follows: Flurry a shell, Power Strike a windup, Cleave packs.
- Statuses (Poison, Burn, Bleed, Exposed) come after this; see open-questions.

### D-201: Lingering statuses: Poisoned, Burning, Bleeding (2026-12-15)
Agreed with the user (Claude proposed, the user accepted every point):
- **Every status is a lesson:** its damage is typed, so it trains that resistance skill.
- **Absurd both ways:** stacks are uncapped, and past 100% resistance an element heals (poison
  you're resistant enough to becomes food, D-038).
- **Each asks a different answer:** Poisoned stacks (dodge, kill fast, resist); Burning is
  put out by Waiting; Bleeding costs HP on every dodge (block or tank instead).
- **No timing rewards:** the hero's statuses on enemies will come from abilities, never from
  timing. **They end with the fight.**
- **A dodge avoids a status; a block lessens the hit but the status still lands.**
- **Placement:** Poison in Hollowmere (the blight), Burn back into the Ember Caves, Bleed
  built but waiting for arc 2.
- Tuning to keep the stages' win rates: poison 1% max HP a stack a turn, burn 4% for 3 turns;
  the hits that carry them weakened; the Blightmother 520 → 470 HP. All TODO(tuning).
- Dropped: Exposed after a mistimed dodge (it would punish the same mistake twice).

### D-202: Ground rules for statuses; Bleeding and Sundered in stage 4 (2026-12-15)
Claude proposed, the user agreed:
- **At most one new status per stage,** tied to what the stage teaches.
- **Each status has an answer and a skill:** damage statuses train their resistance (D-201);
  others get a tolerance skill learned by suffering them.
- **Mastery inverts a status:** past 100%, it becomes its opposite (poison heals, Slowed hastes).
- **Bleeding moves to stage 4** (was arc 2): it pushes Block, which stage 4 teaches.
- **Sundered** (new) for stage 4's guardian: while it lasts every block costs 1 more Guard;
  dodge the sundering attack instead. With Bleeding on the regulars, the final fight asks
  dodge-or-block per attack. Built (`StatusDef.block_cost`) and on the Stone Warden's Stone
  Sword; the Stone Warden itself is still the old untuned enemy until stage 4 is designed.
- Open: Sundered's tolerance skill; the arc 2 candidates (open-questions).

### D-203: Stages grow; guardians aren't always up; Hollowmere redrawn (2026-12-15)
The user, playtesting: Hollowmere's four equidistant houses didn't read as a town, and its
guardian was at the top of the map like stages 1 and 2, which is too predictable.
- **Stages grow larger as the player progresses** (the user's direction). Hollowmere is now
  60×46 (the Trail 40×41, the caves 40×36).
- **The guardian's place varies by stage:** never the same direction three times running.
  Hollowmere's heart is south-east, by the mere, through the rot wood.
- **Hollowmere's village is irregular:** six cottages off a winding road, the hearth off centre,
  a well, barrels, hedged fields, trees between yards. New props `well`, `fence`, `fence_v`,
  `barrels` (placeholder art). Spokes: fields west, the old dig north, the rot wood east across
  a stream.
- A saved position the map no longer has (off the map, in rock, under a marker) falls back to
  the spawn, so saves from the old Hollowmere load safely.
- Not re-measured: the bigger map means more walking and more fights per trip.

### D-204: Statuses tick at the start of the unit's turn (2026-12-15)
The user: a tick right after the hero's attack felt odd. Poison and burn now tick as the
afflicted unit's turn begins, before it acts (for enemies too); a tick that kills ends the turn
there. Same number of ticks. Waiting out a burn now takes the tick first, then puts it out.
Measured (balance.md): the Blightmother at reactions 0.8 drops 54% → 44% (a tick can now fell
the hero before a last blow); the rest within a few points. Then (the user agreed) her HP 470 → 450: 53% again.

### D-205: Auto-battle runs faster; fights you play run at x1 (2026-12-15)
The user: auto-battle at x2 by default, with a toggle to x4 remembered between fights; no speed
change in fights you play, and no speed option shown there. E toggles x2/x4 in auto only
(`Game.auto_fast`, kept for the session like auto-battle itself).

### D-206: Five more enemies for Hollowmere (2026-12-15)
The user asked for more enemy variety in stage 3 and chose all five proposed, each leaning on
its spoke's Focus lesson, all from existing mechanics (no new code). Placeholder names and
numbers (stages.md, balance.md):
- Fields: **Chaff Mite** (swarms of 4–5, Cleave fodder), **Blight Scarecrow** (with Blightlings;
  enrages at 40%). They replace the wolf group.
- Old dig: **Dig Grub** (small shells in twos and threes), **Burrower** (heavy Cave-In). They
  replace the stage-1 Shellback.
- Rot wood: **Rot Wisp** (35 HP, fast, a 2-hit Rot Lash: poison damage but no status, which made
  it unwinnable beside a Rotcaller). Rotcaller + Husk Beetle dropped from the table (0% in the
  sim at every reaction level).
- Five or more enemies in battle stand in two staggered columns.
- Not added: random fights in the heart's marsh (small, far from the hearth).

### D-207: The auto tactic finishes off what it surely kills within two goes (2026-12-15)
The user agreed to try it after D-206: the tactic hit a summoner first, so beside a Rotcaller a
Rot Wisp never died. Now, after shells and windups, it targets an enemy the chosen action surely
kills within two goes (low end of the damage spread, shells counted; fewest goes, then highest
ATK), before a summoner. Simulated, stages 1 and 2 don't move; Rotcaller + Rot Wisp 2 → 26% (0.5),
8 → 89% (0.8); the Blightmother 7 / 53% → 99 / 100% (her summons die as they come). Auto-battle
itself (reactions 0) barely moves. Her tuning is an open question.

### D-208: The Blightmother retuned for smart targeting (2026-12-15)
The user asked to retune her after D-207 made her summons die as they come (99 / 100% at
reactions 0.5 / 0.8). HP 450 → 750, ATK 22 → 32: now 33 / 97% (auto 0%). The old 7 / 53% shape
can't be had: good reactions stay near 95% whatever her numbers (balance.md), so she is now
hard at typical reactions and reliable at good ones. Rotcaller + Rot Wisp stays 0% on
auto-battle: it takes every hit, whatever it targets.

### D-209: Unyielding, the first tolerance skill (2026-12-15)
Part of the user's stage 4 plan ("Build this plan"). Learned by blocking while sundered; its
stat `sundered_tolerance` (+0.0621% a level) cuts Sundered's extra Guard cost by that share, and
past 100% a sundered block costs less than a plain one. Changed from the plan's "a turn shorter
per rank": a share works like every resistance and inverts on its own. Statuses name their
tolerance stat (`StatusDef.tolerance`).

### D-210: Stage 4, the Pillar (2026-12-15)
The user approved the plan: a System trial site of three walled rings (70×56), gates on
alternating sides (south, north, south), the Stone Warden at the centre (a new direction after
north, north, south-east). Rest at a fire pit outside the walls; a second, lit on use, inside
the north gate (added to the plan: the walk back out is long). Four construct enemies that bleed
(Shard Sentry, Splinter, Plinth Golem as a summoner, Warden Shell); the Stone Warden rebuilt with
Stone Sword (sunders), Shard Rain (bleeds), Quake (heavy), HP 1450. Bleeding's dodge tax 4% → 2%
a stack (at 4%, reacting did worse than standing still). The sim's reaction bot blocks while
bleeding and dodges a sundering attack. Not built yet: arc 1's ending. Numbers in balance.md.

### D-211: Arc 1's ending (2026-12-15)
Claude's plan, built as proposed ("Build this plan", with Claude's defaults on its three choices):
- **The Pillar's first clear** adds "A new world is within reach." and "Excellent growth.", the
  System's first odd line (D-126; it was due in arc 2, and comes once here as a foretaste), then
  opens all three training constructs (`StageDef.clear_constructs`), ending arc 1's dark hub.
- **The Threshold changes:** a rift prop over the console's dais shows another world. Markers
  can now depend on flags (`if:<flag>` / `unless:<flag>`), so the hub grows by editing its map.
- **World 2 on the console:** stages have a `world`; the console lists each world under a
  heading, a world only once one of its stages is open. `world2_unknown` is sealed (no maps).
- **The pillar at the Pillar's centre** can be examined: marks the System can't read ("Scan:
  [no data]."), a hint at whoever built the pillars (D-133) with no answer given (D-127). Props
  with words after their type are examinable. It can be read any time, not only after the clear.
Not in it: world 2's content, a cutscene, a farewell from Maren.

### D-212: Four more constructs for the Pillar's random fights (2026-12-15)
The user wanted more variety in stage 4's random encounters and chose all four of Claude's
proposals: the Sunder Sentinel (a regular enemy that sunders, so groups ask dodge-or-block per
attack before the guardian does), the Rubble Hound (fast, bleeding bites, speeds up when hurt;
pairs only), the Sigil Mote (fragile, a heavy Flare to interrupt) and the Pillar Knight (a rare
tough one that both bleeds and sunders). Added beside the existing groups, encounter rate kept.
Numbers in balance.md; placeholder names.

### D-213: Defeated enemies leave the battle (2026-12-15)
The user: a defeated enemy should be removed rather than stay greyed out, to make room for more
enemies. It now fades out over 0.5 s and the line-up re-forms around those still standing (a
column, or two staggered ones at five or more, D-206), the rest gliding to their new places.

### D-214: A tighter Dodge window (2026-12-15)
The user found Dodge too easy to land. Its window (a press counts within it before or after the
impact) goes from 0.188 s to 0.13 s base, and its Footwork-grown cap from 0.27 s to 0.19 s, both
TODO(tuning). The perfect-block window (0.078 s) is unchanged. The balance sim's reaction bot
rolls a success chance and ignores the window, so its numbers don't move; in play, each reaction
level now asks for tighter timing.

### D-215: Stage 4's shards are magic (2026-12-15)
The user: Dodge beats Block most of the time; even bleeding attacks are best dodged, since a
dodge avoids the status. Their idea, built from Claude's plan: magic attacks, which can't be
dodged. The shard and sigil attacks become magic: the Shard Sentry's Shard Flurry, the Stone
Warden's Shard Rain, the Pillar Knight's Shard Volley, the Sigil Mote's Spark and Flare. The
Warden and the Knight now ask dodge the sword, block the shards. Bleeding shards that can't be
dodged and bleed through a block make the stage a blocking lesson. A perfect block still counts
as a plain one against magic. The tell (the user asked for one): a violet ring with glyphs, a
"(Magic)" tag in the log, and "Can't Dodge Magic" on the Dodge hint. MATK about 0.7 × ATK, since
the hero's `mdef` is a flat 5 that nothing grows yet (open). Numbers in balance.md.

### D-216: Warding, a magic defence skill (2026-12-15)
The user asked for a skill learned from magic hits, then for it to give magic defence rather
than work like the elemental resistances. Warding grows flat MDEF (+0.1 a level, TODO(tuning)),
as Endurance grows DEF, learned by taking magic hits (a new `took_magic` event, sent beside
`took_damage`). Discovered after 10 magic hits. Named Warding, not Magic Resistance, so it isn't
read as a percentage resistance.

### D-217: Warding halved to 0.05 MDEF a level (2026-12-15)
Measured in a stage 4 run sim (balance.md): at 0.1 a level, MDEF passed the hero's DEF by the
sixth run and the Warden's magic hit about 35% softer than tuned by a typical win. The user
chose to halve it, matching Endurance's DEF rate: about +6 MDEF by then, about 20% softer.
Supersedes D-216's rate.

### D-218: A perfect block works on magic, without the Riposte (2026-12-15)
The user chose Claude's recommendation: a well-timed block on a magic attack is a perfect block
(more damage stopped, Steady Guard's Focus), but Riposte answers physical attacks only. Before,
it counted as a plain block (D-215), which left blocking magic with no reward for timing. The
sim moved a few points at good reactions; no retune.

### D-219: The Stone Warden in three phases; phases and mixed combos (2026-12-15)
The user found the Warden too easy and not interesting for arc 1's final test, and asked for
iconic mechanics and multiple phases; they approved Claude's plan. Phase 1, the Keeper: Stone
Sword (sunders), Shard Rain (magic, bleeds), Pillarfall (heavy; Quake renamed). Phase 2 at 66%,
the pillar cracks: 2 Splinters, a shell, and Verdict, a mixed combo (sword, shard, shard,
sword). Phase 3 at 33%, the last stand: the shell shatters, +40% SPD, Verdict more often, a
faster Pillarfall. SPD 12 → 15. New general mechanics: `EnemyPhase` (HP-triggered phases) and
`AttackDef.sequence` (a combo of different hits), plus a phase banner and cracked look in battle.
Tuned against a stage hero and the user's own hero from the play log (the sim gained `--skills`
and `--perfect`): 18 / 72% and 52 / 95% at 0.5 / 0.8. Numbers in balance.md.

### D-220: The Stone Warden a step harder (2026-12-15)
The user beat the three-phase Warden at 25% HP and found it fun but "maybe could be a bit
harder". HP 1000 → 1100, ATK 31 → 32, MATK 19 → 20 (the measured row in balance.md): their hero
goes from 52 / 95% to 34 / 85% at reactions 0.5 / 0.8.

### D-221: "Excellent growth." comes alone (2026-12-15)
The user likes "Excellent growth." as the System's first odd line, but on the Pillar's clear it
came with six other prompts (and over the Stage Clear window), so it got lost. Now: System
Prompts wait while the Stage Clear window is up; a stage's `clear_last_word` comes after every
other prompt (the clear's, the constructs'), and an **alone** prompt waits until the screen has
been empty for a second, then shows by itself, larger, for 5 s. Timings TODO(tuning).

### D-222: What exploration hands out (direction, 2026-12-15)
The user finds exploring weak: "nothing is worth finding", and the world feels empty (measured:
things to find per 100 walkable tiles fall from 2.5 on the Trail to 0.33 at the Pillar, against
the 1 per 10×10 target). Agreed direction:
- **No skill manuals:** levels for nothing cut against learning by doing.
- **No equipment in arc 1:** power comes from the character (gear that grows stays a later
  layer, D-175).
- **Combat items in chests**, and a **shop** to buy them (D-118's "no shops" is lifted for these).
- **Found techniques:** a few new moves in chests, each its own skill learned at level 1 when
  found and grown only by using it. List drafted for the user (open-questions.md).
- **No remains of past candidates in arc 1:** arc 1 is about the world itself.
Shrines' ×2 is under discussion.

