class_name SaveGame
## The save slot files, and which one is being played. What goes in them is
## gathered by GameState.

const SLOTS := 3
const VERSION := 3

static var folder := "user://saves"
## The slot being played, from 1. At 0 nothing is saved, as when the bedroom is
## run on its own.
static var slot := 0
## A save waiting to be applied by the next bedroom. Empty for a new game.
static var pending := {}
## The seed asked for by a new game. Empty for a random one.
static var new_seed := ""


static func path(of: int) -> String:
	return "%s/slot_%d.save" % [folder, of]


static func exists(of: int) -> bool:
	return FileAccess.file_exists(path(of))


## Empty if there is no save there, or it cannot be read.
static func read(of: int) -> Dictionary:
	var file := FileAccess.open(path(of), FileAccess.READ)
	if not file:
		return {}
	# Objects are never decoded, so a save file cannot carry code.
	var data: Variant = file.get_var()
	if data is Dictionary and data.get("version") == VERSION:
		return data
	return {}


## Writes beside the old save first, so that failing part way does not lose it.
static func write(of: int, data: Dictionary) -> Error:
	var error := DirAccess.make_dir_recursive_absolute(folder)
	if error != OK:
		return error
	var temporary := path(of) + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if not file:
		return FileAccess.get_open_error()
	data.version = VERSION
	file.store_var(data)
	error = file.get_error()
	file.close()
	if error != OK:
		return error
	return DirAccess.rename_absolute(temporary, path(of))


## The next bedroom starts afresh in this slot, replacing whatever was there.
static func start_new(of: int, universe_seed := "") -> void:
	slot = of
	pending = {}
	new_seed = universe_seed


## The next bedroom carries on from this slot. False if it cannot be read.
static func start_saved(of: int) -> bool:
	var data := read(of)
	if data.is_empty():
		return false
	slot = of
	pending = data
	return true
