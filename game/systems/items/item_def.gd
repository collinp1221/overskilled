class_name ItemDef
extends Resource
## An item type (D-034). Data: game/data/items/<id>.tres. See docs/design/systems/items.md.
## Gear effects use the skill effect model (D-016). The effect "level" is the piece's
## upgrade level, so effects on gear should use min_level 0.

enum Kind { WEAPON, ARMOR, ACCESSORY, CONSUMABLE, MATERIAL }

const DIR := "res://data/items"

@export var id: StringName
@export var display_name: String
@export_multiline var description: String = ""
## Sprite for slots and the bag. Null = a placeholder drawn from kind and name.
@export var icon: Texture2D
@export var kind: Kind = Kind.MATERIAL
## Shop price. Selling pays half. TODO(tuning)
@export var value: int = 1
## Gear only: what equipping grants, scaled by upgrade level.
@export var effects: Array[SkillEffect] = []
## Weapons only: the hero's attacks use this type and damage_type.
@export var attack_type: AttackDef.Type = AttackDef.Type.WEAPON
@export var damage_type: StringName = &""
## Consumables only: HP restored.
@export var heal: float = 0.0
## Gear only: material the smith uses to upgrade it.
@export var upgrade_material: StringName = &""


static func load_by_id(p_id: StringName) -> ItemDef:
	var path := DIR.path_join(String(p_id) + ".tres")
	return load(path) as ItemDef if ResourceLoader.exists(path) else null


func is_gear() -> bool:
	return kind in [Kind.WEAPON, Kind.ARMOR, Kind.ACCESSORY]


func stacks() -> bool:
	return not is_gear()
