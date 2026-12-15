class_name BugSnapshot
extends RefCounted
## A bug snapshot (D-197): F9 anywhere writes the whole game state (like a save, but with no
## slot), the screen, the last log lines and what the current scene was doing, to
## user://bug_reports/<time>/ (snapshot.json and screenshot.png). `--snapshot=latest` (or a
## folder name) loads one, straight back into its fight if one was on. Nothing is uploaded.

const DEFAULT_DIR := "user://bug_reports"
const FILE := "snapshot.json"
const SCREENSHOT := "screenshot.png"


## The snapshot's data: the hero and world as a save has them, plus `extra` (scene, fight, log).
static func build(hero: Hero, world: WorldState, extra: Dictionary = {}) -> Dictionary:
	var data := {
		"version": SaveStore.VERSION,
		"taken_at": Time.get_datetime_string_from_system(false, true),
		"hero": hero.to_save(),
		"world": world.to_save(),
	}
	data.merge(extra)
	return data


## Writes the snapshot to a new folder under `dir`, named for the time. Returns the folder.
static func write(dir: String, data: Dictionary) -> String:
	var stamp := Time.get_datetime_string_from_system(false, false).replace(":", "-").replace("T", "_")
	var folder := dir.path_join(stamp)
	var n := 2
	while DirAccess.dir_exists_absolute(folder):
		folder = dir.path_join("%s_%d" % [stamp, n])
		n += 1
	DirAccess.make_dir_recursive_absolute(folder)
	var f := FileAccess.open(folder.path_join(FILE), FileAccess.WRITE)
	if f == null:
		return ""
	f.store_string(JSON.stringify(data, "\t"))
	return folder


## The folder `which` names: "latest" (the newest), a folder name under `dir`, or a path.
## "" if there is none.
static func find(dir: String, which: String) -> String:
	if which == "latest":
		var names := DirAccess.get_directories_at(dir)
		if names.is_empty():
			return ""
		names.sort()
		return dir.path_join(names[-1])
	for folder: String in [which, dir.path_join(which)]:
		if FileAccess.file_exists(folder.path_join(FILE)):
			return folder
	return ""


## The snapshot's data, or {} if it's missing or unreadable.
static func read(folder: String) -> Dictionary:
	var path := folder.path_join(FILE)
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	var data: Dictionary = parsed if parsed is Dictionary else {}
	if not data.has("hero") or not data.has("world") or int(data.get("version", 0)) > SaveStore.VERSION:
		return {}
	return SaveStore.new().migrate(data)
