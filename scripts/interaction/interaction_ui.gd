class_name InteractionUI
extends CanvasLayer

const FADE_IN := 0.18
const FADE_OUT := 0.12

## Black screen behind the prompts, for hiding places to fade through.
@onready var fade: ColorRect = $Fade
@onready var crosshair: Control = $Crosshair
@onready var _prompt: Control = $Prompt
@onready var _prompt_text: Label = $Prompt/Text
@onready var _dialogue: Control = $Dialogue
@onready var _dialogue_text: Label = $Dialogue/Lines/Text
@onready var _dialogue_hint: Label = $Dialogue/Lines/Hint
@onready var _exit_hint: Label = $ExitHint

var _lines: PackedStringArray
var _index := 0
var _fade_tween: Tween


func _ready() -> void:
	_dialogue.modulate.a = 0.0


## An empty string hides the prompt.
func show_prompt(text: String) -> void:
	_prompt_text.text = text
	_prompt.visible = not text.is_empty()


## An empty string hides the hint.
func show_hint(text: String) -> void:
	_exit_hint.text = text
	_exit_hint.visible = not text.is_empty()


func open_dialogue(lines: PackedStringArray) -> void:
	_lines = lines
	_index = 0
	_show_line()
	_dialogue.show()
	_fade_dialogue(1.0, FADE_IN)


## Returns false when there are no more lines.
func advance_dialogue() -> bool:
	if _index + 1 >= _lines.size():
		return false
	_index += 1
	_show_line()
	return true


func close_dialogue() -> void:
	_fade_dialogue(0.0, FADE_OUT).tween_callback(_dialogue.hide)


# Replaces any running fade, so reopening during a fade-out is not hidden by it.
func _fade_dialogue(alpha: float, duration: float) -> Tween:
	if _fade_tween:
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(_dialogue, "modulate:a", alpha, duration)
	return _fade_tween


func _show_line() -> void:
	_dialogue_text.text = _lines[_index]
	_dialogue_hint.text = "[E] Continue" if _index + 1 < _lines.size() else "[E] Close"
