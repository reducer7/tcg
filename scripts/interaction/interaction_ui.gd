class_name InteractionUI
extends CanvasLayer

@onready var _prompt: Control = $Prompt
@onready var _prompt_text: Label = $Prompt/Text
@onready var _dialogue: Control = $Dialogue
@onready var _dialogue_text: Label = $Dialogue/Lines/Text
@onready var _dialogue_hint: Label = $Dialogue/Lines/Hint

var _lines: PackedStringArray
var _index := 0


## An empty string hides the prompt.
func show_prompt(text: String) -> void:
	_prompt_text.text = text
	_prompt.visible = not text.is_empty()


func open_dialogue(lines: PackedStringArray) -> void:
	_lines = lines
	_index = 0
	_show_line()
	_dialogue.show()


## Returns false when there are no more lines.
func advance_dialogue() -> bool:
	if _index + 1 >= _lines.size():
		return false
	_index += 1
	_show_line()
	return true


func close_dialogue() -> void:
	_dialogue.hide()


func _show_line() -> void:
	_dialogue_text.text = _lines[_index]
	_dialogue_hint.text = "[E] Continue" if _index + 1 < _lines.size() else "[E] Close"
