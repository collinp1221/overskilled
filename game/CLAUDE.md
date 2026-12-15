# Godot project conventions

Godot 4, GDScript. `res://` = this `game/` folder.

## Layout

```
project.godot
autoload/        global singletons (add only when really needed, and register them in project.godot)
                 game.gd = "Game": session state, holds the Hero. No save yet
scenes/common/   shared presentation helpers (e.g. SfxSynth placeholder sounds; SystemStyle, the
                 System's windows and construct spaces, plus make_theme() for Buttons and the like:
                 use it for anything the System shows)
systems/<name>/  pure game logic: RefCounted classes, no Nodes, no scene access
scenes/<name>/   scenes + their scripts (presentation and input only)
data/            content as .tres Resources (items, enemies, tuning)
assets/          art/audio (imported by Godot)
tools/           dev-only scripts run headless (balance_sim.gd), not part of the game
tests/           test runner + tests, mirroring source paths (tests/systems/test_stat.gd)
```

## GDScript style

- **Static typing everywhere**: typed vars, params, returns, typed arrays
  (`Array[StatModifier]`). The project warns on untyped declarations, so treat warnings as errors to fix.
- `snake_case` files, functions and vars. `PascalCase` for `class_name` and enums. `UPPER_SNAKE` for consts.
- One `class_name` per logic file, named after the file (`stat_modifier.gd` → `StatModifier`).
- Private members start with `_`.
- Doc comments with `##` on classes and public methods.
- Use signals for "something changed" and don't poll. Logic classes emit signals; scenes connect to them.
- **Avoid reference cycles** (RefCounted has no cycle collector). When connecting a
  signal, connect a bound method and bind ids, not objects. Don't use a lambda that
  captures `self` or the emitter. The test run prints `ObjectDB instances were leaked`
  if a cycle slips in. Treat that as a bug. One exception isn't ours: `AudioStreamWAV` plus `AudioStreamPlaybackWAV`
  leaked at exit means the game quit while a sound was playing (the audio server still held the
  playback; recordings that quit mid-sound always show it). Not a cycle, and harmless.
- StringName literals (`&"foo"`) for ids and sources.
- Placeholder numbers get `# TODO(tuning)`.

## Player-facing text (D-050)

- **Title Case** for titles, headers, buttons, menu items, key hints ("Space: Train Again"),
  short labels and the names of stats, skills, items, traits and abilities: "Back to the
  World", "Dodge Chance". Lowercase short articles, conjunctions and prepositions (a, an, the,
  and, or, of, to, in, on, at, for, by) unless first.
- **Sentence case** for full sentences: messages, log lines, descriptions, tutorials.
- **ALL CAPS** only for big callouts: "VICTORY", "PERFECT", "+5 LEVELS".
- Never show a raw id (`dodge`, `fire_resist`): use a display name (`StatFormat`, defs).

## Tests

- Test files: `tests/**/test_*.gd`, `extends TestCase`. Each `func test_*() -> void` is one test.
- Asserts: `assert_eq`, `assert_almost_eq` (use it for floats), `assert_true`, `assert_false`.
- A new instance is made per test method, so tests don't share state.
- A GDScript runtime error (`SCRIPT ERROR`) inside a test fails it, with the error listed under its
  `FAIL` line: the runner catches script errors with a `Logger`, since the error aborts the test
  before its asserts run. Script errors outside any test fail the run too. Engine errors and
  `push_error`/`push_warning` don't fail a test (some tests trigger them on purpose).
- Run with `./tools/test.ps1`. After adding a new `class_name`, run it with `-Import`
  so the global class cache picks it up (otherwise you get "Could not find type" errors).

## Time-driven logic

Real-time logic (minigames) takes explicit time: `update(now)` and `press(x, now)`, with
times in seconds since start. That way tests can simulate a whole run without frames.
Scenes use the wall clock, or frame time when Movie Maker is recording (`Engine.get_write_movie_path()`).

## Data (.tres)

- Content lives in `data/`: skills in `data/skills/`, the starting hero in `data/hero/`,
  minigame tuning in `data/minigames/`, maps in `data/maps/`, enemies in `data/enemies/`,
  combat abilities in `data/abilities/`, lingering statuses in `data/statuses/`, consumables in `data/items/`, stages in `data/stages/` (file name = id).
- **Maps** are plain-text `.map` files (format in `docs/design/systems/exploration.md`).
  Edit them as text. Keep every row the same width.
- To add or change content, edit the `.tres` (by hand for small value tweaks, or in
  the editor). For new files with sub-resources, generate them with a throwaway
  `extends SceneTree` script that builds the resources and calls `ResourceSaver.save`,
  so the format is always valid.
- `tests/data/test_game_data.gd` validates all data, e.g. unknown stat ids and
  duplicate skill ids. Extend it when adding a new kind of content.

## Editing scenes (.tscn) by hand

- Fine for simple scenes. Keep `[ext_resource]` ids consistent with their uses.
- Don't invent `uid="uid://..."` values. Leave them out and Godot will add them.
- Prefer building complex or dynamic UI in code, or ask the user to lay it out in the editor.
- Godot 4.4+ creates `*.gd.uid` files next to scripts. Commit them, and move or rename them along with their script.
