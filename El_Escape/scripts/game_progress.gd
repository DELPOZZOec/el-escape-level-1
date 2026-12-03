extends RefCounted

const SAVE_PATH := "user://biome_progress.cfg"
static var save_path := SAVE_PATH
const LEVELS := ["res://levels/main.tscn", "res://levels/relay.tscn", "res://levels/skate_trail.tscn"]
const NAMES := ["The Deep Land", "Cloudy Jumps", "Rolling Stones"]

static func unlocked() -> int:
	var save := ConfigFile.new()
	if save.load(save_path) != OK:
		return 1
	return clampi(int(save.get_value("progress", "unlocked", 1)), 1, 3)

static func completed() -> int:
	var save := ConfigFile.new()
	if save.load(save_path) != OK:
		return 0
	return clampi(int(save.get_value("progress", "completed", 0)), 0, 3)

static func complete_level(level: int) -> void:
	var save := ConfigFile.new()
	save.set_value("progress", "completed", maxi(completed(), level))
	save.set_value("progress", "unlocked", maxi(unlocked(), mini(level + 1, 3)))
	var result := save.save(save_path)
	if result != OK:
		push_warning("Could not save biome progress: " + str(result))

static func reset() -> void:
	var save := ConfigFile.new()
	save.set_value("progress", "completed", 0)
	save.set_value("progress", "unlocked", 1)
	save.save(save_path)

static func unlock_all() -> bool:
	var save := ConfigFile.new()
	save.load(save_path)
	save.set_value("progress", "unlocked", LEVELS.size())
	return save.save(save_path) == OK
