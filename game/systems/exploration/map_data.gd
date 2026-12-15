class_name MapData
extends RefCounted
## A parsed map: terrain grid, markers and settings. Maps are ASCII text files in
## game/data/maps/<id>.map. Format:
##
##   [map]
##   name = Overworld
##   ground = .              # terrain under marker tiles
##   fog = true              # unexplored tiles stay dark
##   encounter_rate = 0.05   # default chance per step for encounter lines without a rate
##
##   [encounters]            # random encounters (D-054): <zone> <terrain> [rate] = groups
##   a . = slime | slime+bat # groups split by |, enemies in a group joined by +
##   a " 0.08 = wolf         # forest in zone a: 8% per step
##   * * = bat               # * = any zone / any terrain; the most specific line wins
##
##   [zones]                 # optional, same size as [grid]: a letter per tile, - = none
##   aaaa--bbb...
##
##   [markers]
##   T = door start_town @   # <char> = <kind> <args...> [hidden [perception level]]
##
##   [grid]
##   ~~~~~...
##
## Lines starting with ';' are comments outside [grid]. See docs/design/systems/exploration.md.

var id: String
var display_name: String
var ground: String = "."
var fog: bool = false
## Default chance per step for encounter lines that give no rate.
var encounter_rate: float = 0.05  # TODO(tuning)
## "<zone>|<terrain>" → {rate: float, groups: Array[PackedStringArray]} (D-054).
var encounter_tables: Dictionary[String, Dictionary] = {}
## Zone letter per tile ("-" = none). Empty when the map has no [zones] section.
var zones: PackedStringArray = []
## The player may save while on this map: every map unless its header says `save = false`
## (D-194; the hub only before).
var allow_save: bool = true
var width: int = 0
var height: int = 0
## Terrain rows. Marker tiles hold `ground`.
var rows: PackedStringArray = []
var markers: Array[MapMarker] = []
## markers by position (built on first lookup; markers are fixed once parsed): `markers_at` runs
## per tile per frame, and scanning every marker made big maps lag (D-203).
var _by_pos: Dictionary[Vector2i, Array] = {}
var _indexed := -1
const _NONE: Array[MapMarker] = []
## Problems found while parsing. Empty means valid.
var errors: PackedStringArray = []


static func parse(p_id: String, text: String) -> MapData:
	var m := MapData.new()
	m.id = p_id
	m.display_name = p_id
	var section := ""
	var definitions: Dictionary[String, String] = {}
	var grid: PackedStringArray = []
	var zone_rows: PackedStringArray = []
	var tables: Dictionary[String, String] = {}
	for raw: String in text.replace("\r", "").split("\n"):
		var line := raw.strip_edges(false, true)
		var trimmed := line.strip_edges()
		if trimmed.begins_with("[") and trimmed.ends_with("]") and trimmed.length() > 2:
			section = trimmed.substr(1, trimmed.length() - 2)
			continue
		if section == "grid":
			if not trimmed.is_empty():
				grid.append(line)
			continue
		if section == "zones":
			if not trimmed.is_empty() and not trimmed.begins_with(";"):
				zone_rows.append(line)
			continue
		if trimmed.is_empty() or trimmed.begins_with(";"):
			continue
		var eq := trimmed.find("=")
		if eq < 1:
			m.errors.append("Bad line in [%s]: %s" % [section, trimmed])
			continue
		var key := trimmed.substr(0, eq).strip_edges()
		var value := trimmed.substr(eq + 1).strip_edges()
		match section:
			"map":
				m._set_setting(key, value)
			"markers":
				if key.length() != 1:
					m.errors.append("Marker symbol must be one character: '%s'" % key)
				elif Terrain.is_known(key):
					m.errors.append("Marker symbol '%s' is already a terrain character" % key)
				else:
					definitions[key] = value
			"encounters":
				tables[key] = value
			_:
				m.errors.append("Line outside a known section: %s" % trimmed)
	m._build_grid(grid, definitions)
	m._build_zones(zone_rows)
	for key: String in tables:
		m._add_encounter_line(key, tables[key])
	return m


func _set_setting(key: String, value: String) -> void:
	match key:
		"name":
			display_name = value
		"ground":
			ground = value
		"fog":
			fog = value == "true"
		"encounter_rate":
			encounter_rate = value.to_float()
		"save":
			allow_save = value == "true"
		_:
			errors.append("Unknown map setting: %s" % key)


func _build_grid(grid: PackedStringArray, definitions: Dictionary[String, String]) -> void:
	height = grid.size()
	if height == 0:
		errors.append("Empty grid")
		return
	width = grid[0].length()
	if not Terrain.is_known(ground):
		errors.append("Unknown ground terrain '%s'" % ground)
	for y in height:
		var row := grid[y]
		if row.length() != width:
			errors.append("Row %d has length %d, expected %d" % [y, row.length(), width])
			row = row.rpad(width, ground).substr(0, width)
		var terrain := ""
		for x in width:
			var c := row[x]
			if definitions.has(c):
				var marker := MapMarker.from_definition(c, definitions[c])
				marker.pos = Vector2i(x, y)
				markers.append(marker)
				terrain += ground
			elif Terrain.is_known(c):
				terrain += c
			else:
				errors.append("Unknown character '%s' at %d,%d" % [c, x, y])
				terrain += ground
		rows.append(terrain)


func _build_zones(zone_rows: PackedStringArray) -> void:
	if zone_rows.is_empty():
		return
	if zone_rows.size() != height:
		errors.append("[zones] has %d rows, the grid has %d" % [zone_rows.size(), height])
	for y in height:
		var row := zone_rows[y] if y < zone_rows.size() else ""
		if row.length() != width and y < zone_rows.size():
			errors.append("[zones] row %d has length %d, expected %d" % [y, row.length(), width])
		zones.append(row.rpad(width, "-").substr(0, width))


## One [encounters] line: key "<zone> <terrain> [rate]", value "group | group".
func _add_encounter_line(key: String, value: String) -> void:
	var parts := key.split(" ", false)
	if parts.size() < 2 or parts.size() > 3 or parts[0].length() != 1 or parts[1].length() != 1:
		errors.append("Bad encounter line: '%s' (want <zone> <terrain> [rate])" % key)
		return
	var zone := parts[0]
	var terrain := parts[1]
	if terrain != "*" and not Terrain.is_known(terrain):
		errors.append("Encounter line for unknown terrain '%s'" % terrain)
	if zone != "*" and not _has_zone(zone):
		errors.append("Encounter line for zone '%s', which no tile uses" % zone)
	var rate := encounter_rate
	if parts.size() == 3:
		if not parts[2].is_valid_float():
			errors.append("Bad encounter rate '%s'" % parts[2])
		rate = parts[2].to_float()
	var groups: Array[PackedStringArray] = []
	for g: String in value.split("|", false):
		var ids := PackedStringArray()
		for e: String in g.split("+", false):
			if not e.strip_edges().is_empty():
				ids.append(e.strip_edges())
		if not ids.is_empty():
			groups.append(ids)
	if groups.is_empty():
		errors.append("Encounter line '%s' has no groups" % key)
		return
	var k := "%s|%s" % [zone, terrain]
	if encounter_tables.has(k):
		errors.append("Two encounter lines for zone '%s', terrain '%s'" % [zone, terrain])
	encounter_tables[k] = {"rate": rate, "groups": groups}


func _has_zone(zone: String) -> bool:
	for row: String in zones:
		if row.contains(zone):
			return true
	return false


## The zone letter at a tile, "-" for none.
func zone_at(p: Vector2i) -> String:
	if zones.is_empty() or not in_bounds(p):
		return "-"
	return zones[p.y][p.x]


## The encounter table for a tile: {rate, groups}, or {} if nothing attacks there.
## Most specific first: zone+terrain, zone+any, any+terrain, any+any.
func encounter_at(p: Vector2i) -> Dictionary:
	var z := zone_at(p)
	var t := terrain_at(p)
	for k: String in ["%s|%s" % [z, t], "%s|*" % z, "*|%s" % t, "*|*"]:
		if encounter_tables.has(k):
			return encounter_tables[k]
	return {}


## Every enemy id any table can spawn (for data checks).
func encounter_enemy_ids() -> PackedStringArray:
	var out := PackedStringArray()
	for table: Dictionary in encounter_tables.values():
		for g: PackedStringArray in table["groups"]:
			for id: String in g:
				if not id in out:
					out.append(id)
	return out


func in_bounds(p: Vector2i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < width and p.y < height


func terrain_at(p: Vector2i) -> String:
	return rows[p.y][p.x] if in_bounds(p) else ""


func is_walkable(p: Vector2i) -> bool:
	return in_bounds(p) and Terrain.is_walkable(terrain_at(p))


## All markers on a tile (usually zero or one). Read-only: shared, don't modify it.
func markers_at(p: Vector2i) -> Array[MapMarker]:
	if _indexed != markers.size():
		_by_pos.clear()
		for m: MapMarker in markers:
			if not _by_pos.has(m.pos):
				var at: Array[MapMarker] = []
				_by_pos[m.pos] = at
			_by_pos[m.pos].append(m)
		_indexed = markers.size()
	if not _by_pos.has(p):
		return _NONE
	var found: Array[MapMarker] = _by_pos[p]
	return found


## The first marker with this symbol, or null.
func find_symbol(symbol: String) -> MapMarker:
	for m: MapMarker in markers:
		if m.symbol == symbol:
			return m
	return null
