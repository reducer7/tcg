class_name Settings
## The player's own preferences, shared by every save slot.

## Radians turned per pixel of mouse movement, at a sensitivity of 1.
const LOOK_SPEED := 0.002
const MIN_SENSITIVITY := 0.2
const MAX_SENSITIVITY := 3.0

static var path := "user://settings.cfg"
static var mouse_sensitivity := 1.0
static var invert_x := false
static var invert_y := false


static func _static_init() -> void:
	load_file()


## Mouse movement as the view should turn by it.
static func look(relative: Vector2) -> Vector2:
	var flip := Vector2(-1.0 if invert_x else 1.0, -1.0 if invert_y else 1.0)
	return relative * flip * LOOK_SPEED * mouse_sensitivity


static func load_file() -> void:
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return
	mouse_sensitivity = clampf(file.get_value("mouse", "sensitivity", 1.0),
			MIN_SENSITIVITY, MAX_SENSITIVITY)
	invert_x = file.get_value("mouse", "invert_x", false)
	invert_y = file.get_value("mouse", "invert_y", false)


static func save_file() -> void:
	var file := ConfigFile.new()
	file.set_value("mouse", "sensitivity", mouse_sensitivity)
	file.set_value("mouse", "invert_x", invert_x)
	file.set_value("mouse", "invert_y", invert_y)
	var error := file.save(path)
	if error != OK:
		push_warning("Could not save settings: %s" % error_string(error))
