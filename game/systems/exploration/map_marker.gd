class_name MapMarker
extends RefCounted
## Something placed on a map tile: a door, enemy, chest, NPC, ...
## Defined in a map file's [markers] section as `<char> = <kind> <args...> [hidden [level]]`.
## See docs/design/systems/exploration.md for the kinds.

## Kinds you bump into instead of stepping onto.
const BLOCKING_KINDS: PackedStringArray = ["enemy", "elite", "guardian", "npc", "sign", "trainer", "inn", "chest", "shrine",
	"stages", "trials", "prop"]
## Scenery (D-133): `prop <type>` blocks the way and does nothing when bumped; the scene draws
## it by type. The types it knows how to draw:
## `house` (D-190) is a cottage drawn over 3×2 tiles with it at the bottom middle; `house_wall`
## fills the rest of that footprint (blocks, draws nothing).
const PROP_TYPES: PackedStringArray = ["dummy", "bag_frame", "shield_rack", "pillar", "broken_pillar", "pylon",
	"house", "house_wall", "well", "fence", "fence_v", "barrels"]

var symbol: String
var kind: String
var args: PackedStringArray = []
## Invisible until noticed: the hero walks within notice range with Perception >= hidden_level (D-077).
var hidden: bool = false
## Perception needed to notice it (`hidden 20`). 0 = anyone.
var hidden_level: int = 0
var pos: Vector2i


## Parses a definition like "door start_town @", "shrine swordplay 5 hidden" or "shrine parry 2 hidden 10".
static func from_definition(p_symbol: String, definition: String) -> MapMarker:
	var m := MapMarker.new()
	m.symbol = p_symbol
	var words := definition.strip_edges().split(" ", false)
	if words.is_empty():
		return m
	m.kind = words[0]
	words.remove_at(0)
	if words.size() >= 2 and words[-2] == "hidden" and words[-1].is_valid_int():
		m.hidden = true
		m.hidden_level = words[-1].to_int()
		words.resize(words.size() - 2)
	elif not words.is_empty() and words[-1] == "hidden":
		m.hidden = true
		words.remove_at(words.size() - 1)
	m.args = words
	return m


func blocks() -> bool:
	return kind in BLOCKING_KINDS


## Free text of npc/sign markers (all args joined).
func text() -> String:
	return " ".join(args)


## An NPC's line splits on " | " (D-145): the first part is what they say, the rest are System
## Prompts (the System's scan of them, which only the hero sees).
func spoken() -> String:
	return text().get_slice(" | ", 0)


func scans() -> PackedStringArray:
	var parts := text().split(" | ")
	return parts.slice(1)


func arg(i: int, default: String = "") -> String:
	return args[i] if i < args.size() else default
