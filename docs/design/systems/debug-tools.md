# Debug tools: play log and bug snapshots

**Status:** Prototype
**Code:** `game/systems/debug/` (`SessionLog`, `BugSnapshot`), hooks in `game/autoload/game.gd`
**Tests:** `game/tests/systems/test_debug_tools.gd`

## Purpose
Let Claude see real play (D-197): what happened over a session, and the exact game state at a
moment the player noticed something wrong. Nothing leaves the player's machine; files sit in
the game's user folder (`%APPDATA%/Godot/app_userdata/Overskilled/` on Windows) until the
player points Claude at them.

## Rules
- **Play log:** `user://play_logs/session_<YYYY-MM-DD>.jsonl`, one JSON object per line,
  appended as it happens. Every entry has `t` (local time), `type`, `slot`, `map` and
  `total_level`. Types:
  - `new_game` (`name`), `load` (`stage`, `gold`), `save` (`stage`).
  - `fight`: `kind` (random, enemy, elite, guardian, trial, direct), `trial`, `stage`, `enemies`,
    `result` (won, lost, fled), `turns`, `seconds`, `auto`, `hp_start`, `hp_end`, `hp_max`,
    `enemy_hp_left`, `gold`, `mechanics`, `events` (a count per battle event type: dodges,
    blocks, strikes…), `gains` (`skill`, `from`, `to` levels).
  - `stage_enter` (`stage`, `hp`, `gold`), `stage_clear` (`stage`, `time`, `first_clear`, `gold`,
    `secrets`, `trials`), `stage_fall` (`stage`, `map`, `pos`, `time`, `enemies`, `gold_lost`),
    `stage_retreat` (`stage`, `time`, `gold`).
  - `trial_end` (`trial`, `won`), `training` (`minigame`, `summary`, `skill`, `from`, `to`),
    `snapshot` (`folder`).
  - **Off** for headless runs, Movie Maker recordings and runs with `--quit-after`, `--auto…`,
    `--snapshot…` or `--script`: only real play is logged.
- **Bug snapshot (F9, anywhere):** a new folder `user://bug_reports/<YYYY-MM-DD_HH-MM-SS>/` with
  `snapshot.json` (the hero and world as a save has them, the save version, the slot, the
  scene, the fight handed to the battle, auto-battle and sneaking, the current scene's own state
  if it has `debug_state()` (the battle: turn, HP, enemies' HP, Stamina, Guard, Focus, event
  counts), and the last 80 lines of text shown: combat log, messages, System Prompts) and
  `screenshot.png`. A System Prompt names the folder.
- **Loading one:** `--snapshot=latest` or `--snapshot=<folder name>` opens the game from it with
  no save slot (Save is off, so no slot can be overwritten). A snapshot taken in a fight opens
  that fight again from its start (the fight's own turn state isn't restored); otherwise the map
  at the same tile. Older snapshots go through the save migration.
- `--snapshot-after=<seconds>` takes one on a timer (for Claude's checks; delete what it makes).

## Data
None: the files above, in the user folder.

## Interactions
- `Explorer.logged(type, data)` carries the stage and trial events; the exploration scene hands
  them to `Game.log_event`. The battle scene logs `fight`; the training result logs `training`.
- `Game.note(text)` keeps the recent lines: the battle's combat log, exploration messages and
  System Prompts.

## Open questions
- Should the play log ever be pruned (one file a day, small lines)?
