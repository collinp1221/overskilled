extends TestCase
## The gains under an XP bar (XpGainView._flow): milestones then stat gains, wrapped between
## items, never wider than the row; what doesn't fit is counted ("+2 more").

## The Precision row that ran off the screen's edge, with its rank-up.
const ITEMS := ["Apprentice Rank! Effects x1.21", "+0.91% Great Strike Bonus", "+2.28% Perfect Strike Bonus",
	"+0.0002 s Strike Window", "+0.5% Strike Grace"]
const WIDTH := 660.0


func _font() -> Font:
	return ThemeDB.fallback_font


func _items() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for t: String in ITEMS:
		out.append({"text": t, "color": Color.WHITE})
	return out


func _texts(line: Array) -> PackedStringArray:
	var out: PackedStringArray = []
	for it: Dictionary in line:
		out.append(String(it["text"]))
	return out


func _check_width(lines: Array[Array]) -> void:
	for line in lines:
		var w := _font().get_string_size(XpGainView.GAP.join(_texts(line)), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		assert_true(w <= WIDTH, "a line fits the row: %s" % XpGainView.GAP.join(_texts(line)))


func test_gains_wrap_inside_the_row() -> void:
	var lines := XpGainView._flow(_font(), _items(), WIDTH, 15, 3)
	assert_true(lines.size() > 1, "too long for one line: wrapped")
	_check_width(lines)
	var all: PackedStringArray = []
	for line in lines:
		all.append_array(_texts(line))
	assert_eq(Array(all), ITEMS, "nothing dropped when it fits, milestones first")


func test_too_many_gains_are_counted_not_clipped() -> void:
	var lines := XpGainView._flow(_font(), _items(), 300.0, 15, 2)
	assert_eq(lines.size(), 2)
	var last := _texts(lines[-1])
	assert_true(last[-1].begins_with("+") and last[-1].ends_with("more"), "ends with the count left out")
	assert_eq(lines[0][0]["text"], ITEMS[0], "the milestone kept, first")
	var shown := 0
	for line in lines:
		shown += line.size()
	assert_eq(shown - 1 + int(last[-1].to_int()), ITEMS.size(), "the count is what was left out")
