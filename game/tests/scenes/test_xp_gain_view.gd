extends TestCase
## The unlock line of an XP bar (XpGainView._fit_lines): wraps, and keeps the latest when full.

const ITEMS := ["Steady Guard: +0.25 Focus per parry!", "+0.05 Guard per Turn!", "Novice Rank! Effects x1.1"]


func _font() -> Font:
	return ThemeDB.fallback_font


func _width(lines: Array[PackedStringArray]) -> float:
	var w := 0.0
	for line in lines:
		w = maxf(w, _font().get_string_size("   ".join(line), HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x)
	return w


func test_unlocks_wrap_inside_the_width() -> void:
	var lines := XpGainView._fit_lines(_font(), PackedStringArray(ITEMS), 520.0, 18, 3)
	assert_true(lines.size() > 1, "too long for one line: wrapped")
	assert_true(_width(lines) <= 520.0)
	var all: PackedStringArray = []
	for line in lines:
		all.append_array(line)
	assert_eq(Array(all), ITEMS, "nothing dropped when it fits")


func test_too_many_unlocks_keep_the_latest_and_count_the_rest() -> void:
	var lines := XpGainView._fit_lines(_font(), PackedStringArray(ITEMS), 520.0, 18, 1)
	assert_eq(lines.size(), 1)
	assert_true(lines[0][0].begins_with("+") and lines[0][0].ends_with("more"), "starts with the count left out")
	assert_eq(lines[0][-1], ITEMS[-1], "the latest kept")
	assert_true(_width(lines) <= 520.0)
