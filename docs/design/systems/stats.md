# Stats & modifiers

**Status:** Prototype
**Code:** `game/systems/stats/` (`stat.gd`, `stat_modifier.gd`, `stat_block.gd`, `stat_breakdown.gd`);
breakdown screen in `game/scenes/main/main.gd`, names and number formats in `game/scenes/common/stat_format.gd`
**Tests:** `game/tests/systems/test_stat.gd`, `test_stat_block.gd`, `test_stat_breakdown.gd`, `game/tests/scenes/test_stat_format.gd`

## Purpose

The single pipeline through which a character gets stronger. Every progression
system (levels, items, training, buffs, …) contributes `StatModifier`s rather
than writing to stats directly. That keeps stacking rules in one place, makes
"where did this number come from?" answerable, and lets a source's effects be
removed cleanly.

## Rules

A `Stat` has a `base` value and a list of modifiers. Each modifier has a `type`,
a `value` and a `source` (a StringName such as `&"item:iron_sword"`).

```
final = (base + Σ FLAT) × (1 + Σ PERCENT_ADD) × Π (1 + PERCENT_MULT)
```

- `FLAT`: added to base. `value = 10` → +10.
- `PERCENT_ADD`: summed together, then applied once. `value = 0.5` → +50%.
  Two +50% give +100%, not +125%.
- `PERCENT_MULT`: each one multiplies separately (compounds). `value = 0.5` → ×1.5.
  This is the "over the top" lever. Use it deliberately.

`remove_modifiers_from(source)` strips everything one source applied.

**Ceilings (D-047):** a stat can have a hard `ceiling`: the final value is clamped to it.
The hero's reaction stats have ceilings (placeholders, `HeroDef.stat_ceilings`): `dodge_window`
0.27 s, `perfect_block_window` 0.11 s, `block_reduction` 90%. (The 60% dodge/parry chance
ceilings went with the passive chances, D-083.)
`get_uncapped_value()` gives the value before the ceiling, so the UI can show "(max)".

A `StatBlock` is a named set of stats (e.g. the hero's), keyed by StringName id.
It can strip a source's modifiers across all of its stats at once.

**Breakdowns (D-049):** `StatBreakdown.of(stat)` lists base, then each source's
contribution per modifier type (same source and type merged: FLAT and PERCENT_ADD sum,
PERCENT_MULT compounds), the ceiling, and the total (same math as `Stat`, kept in step by
tests). `Hero.describe_source(source)` turns sources into names the player reads:

| Source | Shown as |
|---|---|
| `level` | Hero Lv 5 |
| `skill:<id>` | Swordplay Lv 46 |
| `equip:<slot>` | Wooden Sword (Weapon) |
| `guardian:<map>:x,y` / `shrine:<map>:x,y` | Guardian (Overworld) / Shrine (Cave) |

The status screen (Tab from exploration) lists every stat, Training XP and each found
skill. Selecting one shows its breakdown: a bar of each source's share of the flat part,
one line per source (colour by kind: level, skill, gear, other), the ceiling (and the value
before it, when reached) and the total. A skill shows its XP progress, what it grants now
(and per level), unlocks to come, and every factor in its XP multiplier.

Values are `float` (64-bit), which covers magnitudes up to ~1e308. Integers are
exact only up to ~9e15. See decision D-006.

## Data

Starter stats (D-017): HP, ATK, DEF, MATK and MDEF (magic attack/defense, D-053), SPD (crit_chance and crit_damage were removed in D-100), one resist stat per damage type (slash, pierce, blunt, fire, poison; D-102), the strike bonuses great_strike_bonus (+20%) and perfect_strike_bonus (+50%), plus the reaction stats
stamina_max, dodge_window, guard_max, block_reduction and perfect_block_window (D-083; enemies
still use dodge_chance and parry_chance). Trait chances and strengths are stats (D-016). Base values are in
`game/data/hero/starting_hero.tres`. Every stat a skill references must exist there (enforced by a test).

## Interactions

Every progression system will feed this one. Skills already do (source `skill:<id>`).

## Open questions

- Primary vs derived stats (e.g. ATK derived from STR)? The starter set has no derived stats.
- How big should numbers get? (affects D-006) Hard ceilings exist for chance stats (D-047).
- What should levels past a stat's ceiling do? See open-questions.md.
- Do we need more modifier types (e.g. overrides, caps, "per level" scaling)?
- Should the formula order be data-configurable per stat?
