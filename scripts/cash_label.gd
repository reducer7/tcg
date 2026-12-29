class_name CashLabel
extends Label
## The player's money, in whole dollars. Change `cash` to spend or earn.

signal changed

@export var cash := 37:
	set(value):
		cash = value
		text = "$%d" % cash
		changed.emit()


func _ready() -> void:
	cash = cash
