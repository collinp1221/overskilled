extends SceneTree
## Minimal headless test runner.
##   godot --headless --path game -s res://tests/run_tests.gd [-- --filter=<substring>]
## Exits with code 1 if any test fails.
## A GDScript runtime error (SCRIPT ERROR) aborts the test function before its
## remaining asserts run, so the runner records script errors through a Logger
## and fails the test they happened in. Engine errors (push_error, a failed
## JSON parse, …) don't fail a test: some tests trigger them on purpose.

const TEST_ROOT := "res://tests"


## Collects script errors. Loggers can be called from any thread.
class ScriptErrorLogger extends Logger:
	var _mutex := Mutex.new()
	var _errors: PackedStringArray = []

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != ERROR_TYPE_SCRIPT:
			return
		var what := rationale if not rationale.is_empty() else code
		_mutex.lock()
		_errors.append("script error: %s (%s:%d in %s)" % [what, file, line, function])
		_mutex.unlock()

	func _log_message(_message: String, _error: bool) -> void:
		pass

	## Returns the errors recorded since the last call and clears them.
	func take() -> PackedStringArray:
		_mutex.lock()
		var out := _errors
		_errors = []
		_mutex.unlock()
		return out


func _initialize() -> void:
	var filter := ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--filter="):
			filter = arg.trim_prefix("--filter=")

	var logger := ScriptErrorLogger.new()
	OS.add_logger(logger)

	var passed := 0
	var failed := 0
	var stray: PackedStringArray = []  # script errors outside a test (e.g. loading a script)
	for path: String in _find_test_files(TEST_ROOT):
		if not filter.is_empty() and not path.containsn(filter):
			continue
		var script := load(path) as GDScript
		if script == null:
			printerr("FAIL  %s: could not load script" % path)
			failed += 1
			continue
		for method: Dictionary in script.get_script_method_list():
			var method_name: String = method["name"]
			if not method_name.begins_with("test_"):
				continue
			var test := script.new() as TestCase
			if test == null:
				printerr("FAIL  %s: does not extend TestCase" % path)
				failed += 1
				break
			stray.append_array(logger.take())  # not this test's
			test.call(method_name)
			var errors := logger.take()
			test.failures.append_array(errors)
			if test.failures.is_empty():
				passed += 1
				print("ok    %s :: %s" % [path.get_file(), method_name])
			else:
				failed += 1
				printerr("FAIL  %s :: %s" % [path.get_file(), method_name])
				for f: String in test.failures:
					printerr("        " + f)

	stray.append_array(logger.take())
	if not stray.is_empty():
		failed += 1
		printerr("FAIL  script errors outside any test")
		for e: String in stray:
			printerr("        " + e)

	OS.remove_logger(logger)
	print("\n%d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _find_test_files(dir_path: String) -> PackedStringArray:
	var found: PackedStringArray = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return found
	for sub: String in dir.get_directories():
		found.append_array(_find_test_files(dir_path.path_join(sub)))
	for file: String in dir.get_files():
		if file.begins_with("test_") and file.ends_with(".gd"):
			found.append(dir_path.path_join(file))
	return found
