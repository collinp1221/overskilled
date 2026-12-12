extends Control
## Shop (Buy / Sell) and smith (Craft / Upgrade) screen. Rules live in Trade. Rough (D-021).
## Opened from exploration with Game.trade = {kind: "shop"|"smith", arg: shop id}.
## Tab: switch page. Enter: buy / sell / craft / upgrade. Esc: back.

var _kind: String
var _shop: ShopDef
var _pages: PackedStringArray = []
var _page := 0
var _title: Label
var _list: ItemList
var _info: Label
var _status: Label
## One entry per list row: {label, detail, action: Callable → String (error or "")}.
var _rows: Array[Dictionary] = []
## Bartering level-up lines from the last trade (D-106), filled by Trade.
var _learned: Array[String] = []


func _ready() -> void:
	_kind = String(Game.trade.get("kind", "shop"))
	if _kind == "shop":
		_shop = ShopDef.load_by_id(StringName(String(Game.trade.get("arg", "general"))))
		_pages = ["Buy", "Sell"]
	else:
		_pages = ["Craft", "Upgrade"]
	_title = Label.new()
	_title.position = Vector2(48, 28)
	_title.add_theme_font_size_override("font_size", 28)
	add_child(_title)
	_list = ItemList.new()
	_list.position = Vector2(48, 80)
	_list.size = Vector2(560, 520)
	_list.item_activated.connect(_activate)
	_list.item_selected.connect(_on_selected)
	add_child(_list)
	_info = Label.new()
	_info.position = Vector2(650, 80)
	_info.size = Vector2(580, 440)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_info)
	_status = Label.new()
	_status.position = Vector2(650, 560)
	add_child(_status)
	var hint := Label.new()
	hint.text = "Tab: %s    Enter: %s    Esc: Leave" % [" / ".join(_pages), "Do It"]
	hint.position = Vector2(48, 640)
	hint.modulate = Color(1, 1, 1, 0.6)
	add_child(hint)
	_refresh(0)
	_list.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_ESCAPE:
		get_tree().change_scene_to_file(Game.EXPLORATION_SCENE)
	elif key.keycode == KEY_TAB:
		_page = (_page + 1) % _pages.size()
		_status.text = ""
		_refresh(0)
		get_viewport().set_input_as_handled()


func _refresh(select: int) -> void:
	var place := _shop.display_name if _shop else "Smith"
	_title.text = "%s: %s        Gold %d" % [place, _pages[_page], Game.world.gold]
	_rows = _build_rows()
	_list.clear()
	for r: Dictionary in _rows:
		_list.add_item(r["label"])
	if _rows.is_empty():
		_info.text = "Nothing here."
		return
	select = clampi(select, 0, _rows.size() - 1)
	_list.select(select)
	_on_selected(select)


func _on_selected(index: int) -> void:
	_info.text = _rows[index]["detail"]


func _activate(index: int) -> void:
	_learned.clear()
	var err: String = (_rows[index]["action"] as Callable).call()
	_status.text = ("Done." if err.is_empty() else err) + "".join(_learned.map(func(l: String) -> String: return "\n" + l))
	_refresh(index)


func _build_rows() -> Array[Dictionary]:
	var hero := Game.hero
	var world := Game.world
	var rows: Array[Dictionary] = []
	match _pages[_page]:
		"Buy":
			for item: ItemDef in _shop.stock:
				rows.append(_row("%s  —  %d gold" % [item.display_name, Trade.buy_price(item, hero)], _describe(item, 0),
					Trade.buy.bind(item, hero, world, _learned)))
		"Sell":
			for piece: GearPiece in hero.inventory.gear:
				if not hero.inventory.is_equipped(piece):
					rows.append(_row("%s  —  %d gold" % [piece.display_name(), Trade.sell_price(piece.def, piece.upgrade, hero)],
						_describe(piece.def, piece.upgrade), Trade.sell_piece.bind(piece, hero, world, _learned)))
			for id: StringName in hero.inventory.stacks:
				var def := ItemDef.load_by_id(id)
				if def:
					rows.append(_row("%s ×%d  —  %d gold each" % [def.display_name, hero.inventory.count(id), Trade.sell_price(def, 0, hero)],
						_describe(def, 0), Trade.sell_stack.bind(id, hero, world, _learned)))
		"Craft":
			for r: RecipeDef in RecipeDef.load_all():
				var needs: PackedStringArray = []
				for id: StringName in r.inputs:
					var def := ItemDef.load_by_id(id)
					needs.append("%s %d/%d" % [def.display_name if def else String(id), hero.inventory.count(id), r.inputs[id]])
				var detail := "%s\n\nNeeds: %s, %d gold" % [_describe(r.output, 0), ", ".join(needs), r.gold]
				rows.append(_row(r.output.display_name, detail, Trade.craft.bind(r, hero, world)))
		"Upgrade":
			for piece: GearPiece in hero.inventory.gear:
				var cost := Trade.upgrade_cost(piece)
				var mat := ItemDef.load_by_id(cost["material"])
				var mat_text := "%d %s (have %d)" % [cost["count"], mat.display_name, hero.inventory.count(mat.id)] if mat else "nothing"
				var next := GearPiece.new(piece.def, piece.upgrade + 1)
				var detail := "%s\n\nNow: %s\nNext: %s\n\nCost: %d gold, %s" % [piece.display_name(),
					", ".join(piece.describe_effects()), ", ".join(next.describe_effects()), cost["gold"], mat_text]
				rows.append(_row("%s  →  +%d" % [piece.display_name(), piece.upgrade + 1], detail,
					Trade.upgrade.bind(piece, hero, world)))
	return rows


func _row(label: String, detail: String, action: Callable) -> Dictionary:
	return {"label": label, "detail": detail, "action": action}


func _describe(def: ItemDef, upgrade: int) -> String:
	var lines: PackedStringArray = [def.display_name, def.description]
	if def.is_gear():
		lines.append_array(GearPiece.new(def, upgrade).describe_effects())
	return "\n".join(lines)
