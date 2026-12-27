extends RefCounted

const FILE := "victories.cfg"
const KEEP_RECENT := 10


static func load_history(directory: String) -> ConfigFile:
	var config := ConfigFile.new()
	config.load(directory.path_join(FILE))
	return config


static func save_win(directory: String, run: Resource, plants: Array[Dictionary]) -> void:
	var config := load_history(directory)
	var record := {
		"character": run.character_id, "difficulty": run.difficulty, "seed": run.run_seed,
		"route_version": run.route_version, "route": run.route_path.duplicate(), "route_kinds": run.route_kinds.duplicate(), "plants": plants, "modifiers": run.relics.duplicate(),
		"event_modifiers": run.event_relics.keys(), "date": Time.get_date_string_from_system(),
		"health": run.health, "max_health": run.max_health,
	}
	var recent: Array = config.get_value("victories", "recent", [])
	if recent.any(func(entry: Dictionary): return entry.seed == record.seed and entry.character == record.character):
		return
	recent.push_front(record)
	recent.resize(mini(recent.size(), KEEP_RECENT))
	config.set_value("victories", "recent", recent)
	var existing: Dictionary = config.get_value("best", run.character_id, {})
	if existing.is_empty() or run.difficulty >= int(existing.difficulty):
		config.set_value("best", run.character_id, record)
	DirAccess.make_dir_recursive_absolute(directory)
	var target := directory.path_join(FILE)
	var pending := target + ".tmp"
	if config.save(pending) != OK or DirAccess.rename_absolute(pending, target) != OK:
		push_error("无法保存远征通关记录")
