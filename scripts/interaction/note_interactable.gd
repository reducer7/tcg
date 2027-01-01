class_name NoteInteractable
extends InspectInteractable
## The landlord's note on the door. The paper there is a small copy of the
## printout, which is shown full size once the player has leant in to read it.

const THEME := preload("res://scenes/holo_desktop_theme.tres")
## The width of the printout on the door, in metres.
const PAPER_WIDTH := 0.36

var _copy := LandlordSheet.new()
var _reading := LandlordSheet.new()
var _overlay := CanvasLayer.new()
var _view := SubViewport.new()


func _ready() -> void:
	_view.size = Vector2i(int(DotMatrixSheet.WIDTH), int(LandlordSheet.HEIGHT))
	_view.disable_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_view)
	_copy.theme = THEME
	_view.add_child(_copy)

	var picture := Sprite3D.new()
	picture.name = "Printout"
	picture.texture = _view.get_texture()
	picture.pixel_size = PAPER_WIDTH / DotMatrixSheet.WIDTH
	picture.shaded = true
	add_child(picture)

	_overlay.layer = 2
	_overlay.hide()
	add_child(_overlay)
	_reading.theme = THEME
	_overlay.add_child(_reading)
	var hint := Label.new()
	hint.text = get_exit_hint()
	hint.theme = THEME
	hint.theme_type_variation = &"Muted"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE)
	_overlay.add_child(hint)


func set_note(note: Dictionary) -> void:
	_copy.set_note(note)
	_reading.set_note(note)
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE


func arrived(_camera: Camera3D) -> void:
	_overlay.show()


func leaving() -> float:
	_overlay.hide()
	return 0.0


func is_reading() -> bool:
	return _overlay.visible
