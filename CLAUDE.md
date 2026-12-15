# Overskilled

A 2D RPG / RPG-adjacent game about **getting stronger in absurd, stacking ways**
(Disgaea-level escalation). Core idea: **everything is a skill**, learned by doing (D-115). Exploration, combat and many minigames, with many
parallel progression systems: grinding, items, training minigames and more.
Full pitch: [docs/design/vision.md](docs/design/vision.md).

**Status:** early foundation. The current focus is at the top of [docs/roadmap.md](docs/roadmap.md).

## Tech stack

- **Godot 4.7** with **GDScript**, statically typed. 2D.
- The Godot project lives in `game/`. Everything else (docs, tooling) sits outside it.
- No third-party addons yet. Tests use a small built-in runner (`game/tests/`).

## Commands (PowerShell, run from repo root)

Godot isn't on PATH. `tools/godot.ps1` finds it (`$env:GODOT`, then PATH, then
the winget install folder) and forwards all arguments.

```powershell
./tools/test.ps1                                 # run all tests headless (exit code 1 on failure)
./tools/test.ps1 -Filter stat                    # tests whose path contains "stat"
./tools/test.ps1 -Import                         # rebuild import/class cache first (after adding a class_name or assets)
./tools/godot.ps1 --path game                    # run the game (title screen: 3 save slots)
./tools/godot.ps1 --path game -e                 # open the editor
./tools/godot.ps1 --headless --path game --quit-after 30   # smoke-test the main scene for script errors
./tools/godot.ps1 --path game res://scenes/minigames/strike_calls/strike_calls.tscn   # run one scene directly
./tools/godot.ps1 --headless --path game --script res://tools/balance_sim.gd   # balance report (args in the script: builds, groups, react, --skills=precision:298, --perfect=0.7)
./tools/godot.ps1 --headless --path game --script res://tools/make_test_saves.gd   # slots 1-3: Dodge/Focus/Block trial waiting (backs up old slots first)
# Play data (D-197), in %APPDATA%/Godot/app_userdata/Overskilled/: play_logs/session_<date>.jsonl
# (the player's real play) and bug_reports/<time>/ (F9 snapshots: snapshot.json + screenshot.png).
./tools/godot.ps1 --path game --snapshot=latest  # load the newest snapshot (no save slot; into its fight if any)
./tools/build.ps1                                # shareable Windows builds: builds/Overskilled-windows.zip (full) and -lite.zip (pck + Play.bat, player supplies Godot)
```

`build.ps1` needs no export templates: it exports a `.pck` (preset in `game/export_presets.cfg`)
and ships the stock Godot exe beside it under the same name. Non-resource data files
(like `*.map`) must be listed in the preset's `include_filter`.

**Seeing what a scene looks like (for Claude):** record frames with Movie Maker and
read the PNGs. Write them to the scratchpad, never the repo. This opens a game
window briefly. The user's keystrokes can reach it, so mention it before recording.
```powershell
./tools/godot.ps1 --path game <scene.tscn> --write-movie <dir>/f.png --fixed-fps 10 --quit-after 100 --autostart --autoplay
```
Scenes that support it take debug flags: the minigames (Strike Calls, Swinging Sandbags, Brace Drill) have `--autostart`/`--autoplay`
 and `--autofinish=<seconds>` (ends the session, showing the result screen).
Exploration has `--autowalk=<U/D/L/R letters>`, a scripted walk (`I` presses interact, which starts fights and pages dialogs, `.` waits a frame), `--sneak` (start in sneak mode), `--stage=<id>` (start a stage run; the stages it requires count as cleared), `--offer=<dodge|focus|block>` (that technique's trial waits at the proving ring; `I` on an open list, the console's or the ring's, starts its first entry) and `--gold=<n>` (that much gold, training open)
(it also skips the title with a new game; `--continue=<slot>` loads that slot instead; any scene takes `--snapshot-after=<seconds>`, an F9 on a timer (delete the folder it makes); `--newgame` does that alone, `--name=<name>` names that hero, `--intro` plays the opening first,
`--nameprompt` opens the title's name prompt).
Battle (`res://scenes/battle/battle.tscn`) has `--enemies=wolf+bat`, `--terrain=<char or name>` (the ground it's drawn on, e.g. `--terrain=forest`), `--flee` (try to flee on the first turn), `--autoreturn`
(leave the result screen after 2 s, so autowalk recordings continue through fights), `--autoreact` (dodge or block every
attack on time), `--auto` (auto-battle), `--menu=<U/D/E/B keys>` (scripted command-menu keys) and `--swordplay=<level>`
(that Swordplay level with full Focus, to try abilities).
Pass them as plain args: PowerShell strips a bare `--`, so scenes read both
`OS.get_cmdline_args()` and `OS.get_cmdline_user_args()`. Quote args with commas
(`'--groups=wolf,bat'`): unquoted, PowerShell splits them into separate args.

Run the tests after any change to game logic, and before saying the work is done.
After changing a scene, run it windowed (headless may skip `_draw`) both with and without
`--autostart` (its title screen), and check the output for `WARNING` as well as `ERROR`.

## Repo layout

```
CLAUDE.md            this file: always loaded, keep it short and current
docs/                design and project docs (see docs/CLAUDE.md)
  design/vision.md     pitch, pillars, tone
  design/core-loop.md  how Training / Exploration / Combat feed each other
  design/systems/      one doc per game system + index
  design/balance.md    measured pacing to design areas against
  roadmap.md           milestones and current focus
  decisions.md         decision log (why things are the way they are)
  open-questions.md    undecided design/tech questions
game/                Godot project (see game/CLAUDE.md for code conventions)
tools/               dev scripts (godot.ps1, test.ps1)
```

## Architecture rules

1. **Logic separate from presentation.** Game rules (stats, formulas, combat math,
   progression) are plain `RefCounted` classes under `game/systems/`, with no
   dependency on nodes or scenes, so they can be tested headless. Scenes under
   `game/scenes/` only display state and forward input.
2. **Numeric power goes through one pipeline.** Any numeric bonus (from levels,
   items, training, buffs, …) is a `StatModifier` on a `Stat`, tagged with a
   `source`. Don't add one-off stat math in a new system. Extend the modifier
   model (and its doc) instead. Power isn't *only* numbers, though: skills and
   items can also grant behaviors (D-015, see `docs/design/systems/skills.md`).
3. **Data-driven content.** Items, enemies, minigame tuning and so on are data
   (Godot `Resource`s / `.tres` under `game/data/`), not hardcoded values in scripts.
4. **Small, testable steps.** Each new system lands with tests and a design doc.

## Working agreements (for Claude)

- **The user owns the design.** Don't invent major mechanics, story or numbers
  silently. Propose them, or add them to `docs/open-questions.md`. Placeholder
  values are fine if they are marked `# TODO(tuning)`.
- **Keep the docs in sync, in the same change as the code:**
  - New or changed system → update its doc in `docs/design/systems/` and the index there.
  - A decision made (by the user, or agreed in conversation) → append it to `docs/decisions.md`.
  - A question raised and not settled → `docs/open-questions.md`.
  - Milestone progress → `docs/roadmap.md`.
  - New convention or command → the relevant `CLAUDE.md`.
- CLAUDE.md files hold **instructions and conventions**, not design content.
  Design lives in `docs/`. Keep each CLAUDE.md short. Prune anything stale.
- **Git:** work directly on `main`. Commit at logical checkpoints, after the tests
  pass, and push to `origin` without asking. Never force-push or rewrite pushed history.
  (Git may not be on PATH in a fresh shell. If so, use `C:\Program Files\Git\cmd\git.exe`.)
- The user is an experienced programmer: be concise, skip basics.
