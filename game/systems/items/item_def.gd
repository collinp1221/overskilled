class_name ItemDef
extends Resource
## A consumable (D-118: gear, materials and crafting were removed; gear comes back later as
## its own progression system). Data: game/data/items/<id>.tres. See docs/design/systems/items.md.

const DIR := "res://data/items"

@export var id: StringName
@export var display_name: String
@export_multiline var description: String = ""
## HP restored.
@export var heal: float = 0.0


static func load_by_id(p_id: StringName) -> ItemDef:
	var path := DIR.path_join(String(p_id) + ".tres")
	return load(path) as ItemDef if ResourceLoader.exists(path) else null
