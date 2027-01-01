class_name DayAnnouncement
extends CanvasLayer
## Fades "Monday, Day 1" in and out as each day starts, with the HUD put away
## and interaction paused. The player can still walk and look around.

## The screen has been handed back.
signal finished

const FADE := 1.0
const HOLD := 2.0

@export var calendar: DeskCalendar
@export var hud: CanvasLayer
@export var ui: InteractionUI
@export var interaction: InteractionManager

var _tween: Tween

@onready var _text: Label = $Text


func _ready() -> void:
	calendar.day_started.connect(play)
	_text.resized.connect(_center_sway)
	_center_sway()
	play()


func play() -> void:
	show_message("%s, Day %d" % [calendar.weekday(), calendar.day])


func show_message(message: String) -> void:
	if _tween:
		_tween.kill()
	_text.text = message
	_text.modulate.a = 0.0
	_set_announcing(true)
	_tween = create_tween()
	_tween.tween_property(_text, "modulate:a", 1.0, FADE)
	_tween.tween_interval(HOLD)
	_tween.tween_property(_text, "modulate:a", 0.0, FADE)
	_tween.tween_callback(finish)


## Ends the announcement early and hands the screen back.
func finish() -> void:
	if _tween:
		_tween.kill()
	_set_announcing(false)
	finished.emit()


func _set_announcing(announcing: bool) -> void:
	visible = announcing
	hud.visible = not announcing
	ui.visible = not announcing
	interaction.process_mode = PROCESS_MODE_DISABLED if announcing else PROCESS_MODE_INHERIT


# The sway turns about the middle of the text.
func _center_sway() -> void:
	(_text.material as ShaderMaterial).set_shader_parameter("center", _text.size / 2.0)
