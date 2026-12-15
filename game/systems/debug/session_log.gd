class_name SessionLog
extends RefCounted
## The play log (D-197): what happened in a play session, one JSON object per line in
## user://play_logs/session_<YYYY-MM-DD>.jsonl, appended as it happens, so Claude can read real
## play (fights, stage runs, trials, training) and compare it with the balance sims.
## Every entry has "t" (local time) and "type"; see docs/design/systems/debug-tools.md.

const DEFAULT_DIR := "user://play_logs"

var dir: String
## Off for scripted and recorded runs (see Game), so only real play is logged.
var enabled: bool = true


func _init(p_dir: String = DEFAULT_DIR) -> void:
	dir = p_dir


func path_for(date: String) -> String:
	return dir.path_join("session_%s.jsonl" % date)


## Appends one event to today's file.
func record(type: String, data: Dictionary = {}) -> void:
	if not enabled:
		return
	var entry := {"t": Time.get_datetime_string_from_system(false, true), "type": type}
	entry.merge(data)
	DirAccess.make_dir_recursive_absolute(dir)
	var path := path_for(Time.get_date_string_from_system())
	var f := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if f == null:
		return
	f.seek_end()
	f.store_line(JSON.stringify(entry))


## Every event in a log file, oldest first (unreadable lines are skipped).
static func read(path: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not FileAccess.file_exists(path):
		return out
	for line: String in FileAccess.get_file_as_string(path).split("\n", false):
		var parsed: Variant = JSON.parse_string(line)
		if parsed is Dictionary:
			out.append(parsed)
	return out
