class_name HeroDef
extends Resource
## Data for a fresh hero: base stats and starting skills.
## The starting hero is game/data/hero/starting_hero.tres.

## Stat id → base value. Every stat a skill or item references must be listed here.
@export var base_stats: Dictionary[StringName, float] = {}
@export var skills: Array[SkillDef] = []
## Gear the hero starts with, equipped.
@export var starting_equipment: Array[ItemDef] = []
## Stat id → hard upper limit, e.g. dodge_chance 0.6 (D-047).
@export var stat_ceilings: Dictionary[StringName, float] = {}


func create_hero() -> Hero:
	var hero := Hero.new()
	for id: StringName in base_stats:
		hero.stats.add_stat(id, base_stats[id])
	for id: StringName in stat_ceilings:
		hero.stats.get_stat(id).ceiling = stat_ceilings[id]
	for def: SkillDef in skills:
		hero.add_skill(def)
	for item: ItemDef in starting_equipment:
		hero.inventory.equip(hero.inventory.add(item), hero)
	hero.heal_full()
	return hero
