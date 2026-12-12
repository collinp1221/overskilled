class_name Terrain
extends RefCounted
## Terrain characters used in map grids. See docs/design/systems/exploration.md.
## Marker characters (doors, enemies, chests, ...) are defined per map instead.

const TYPES := {
	".": {"name": "grass", "walkable": true},
	"\"": {"name": "forest", "walkable": true},
	"=": {"name": "road", "walkable": true},
	"^": {"name": "mountain", "walkable": false},
	"~": {"name": "water", "walkable": false},
	"#": {"name": "wall", "walkable": false},
	"_": {"name": "floor", "walkable": true},
	":": {"name": "cave floor", "walkable": true},
	# The hub (D-121): the System's void and the platform adrift in it.
	"*": {"name": "void", "walkable": false},
	"+": {"name": "platform", "walkable": true},
}


static func is_known(c: String) -> bool:
	return TYPES.has(c)


static func is_walkable(c: String) -> bool:
	return TYPES.has(c) and bool(TYPES[c]["walkable"])


static func type_name(c: String) -> String:
	return String(TYPES[c]["name"]) if TYPES.has(c) else "?"
