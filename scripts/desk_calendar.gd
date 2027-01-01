class_name DeskCalendar
extends InspectInteractable
## The in-world date. Day 1 is a Monday.

const WEEKDAYS: Array[String] = [
	"Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]
const PLUM := Color(0.24, 0.12, 0.3)
const TEAL := Color(0.22, 0.72, 0.77)
const PAPER := Color(0.8, 0.59, 0.45)
const CORAL := Color(0.78, 0.27, 0.34)
## Colour for each part of the model, by node name.
const COLOURS := {
	"stand-foot": PLUM,
	"calendar-back": PLUM,
	"page-stack": PAPER,
	"date-band": CORAL,
	"date-block": CORAL,
	"binding-loop-*": TEAL,
}

signal day_started

var rent_paid := false
var rent_overdue := false

@export_range(1, 9999) var day := 1:
	set(value):
		var next := maxi(value, 1)
		if next == day:
			return
		day = next
		if is_node_ready():
			_show_date()
			day_started.emit()


func _ready() -> void:
	for part: String in COLOURS:
		var material := StandardMaterial3D.new()
		material.albedo_color = COLOURS[part]
		for mesh: MeshInstance3D in $Model.find_children(part, "MeshInstance3D", true, false):
			mesh.material_override = material
	_show_date()


func weekday() -> String:
	return WEEKDAYS[(day - 1) % WEEKDAYS.size()]


func _show_date() -> void:
	$Weekday.text = weekday().left(3).to_upper()
	$Number.text = str(day) + (" ✓" if rent_paid else "")
	$RentReminder.visible = rent_overdue or day % 7 == 0
	$RentReminder.text = "PAY RENT" if rent_overdue or not rent_paid else "PAID"


func set_rent_markers(paid: bool, overdue: bool) -> void:
	rent_paid = paid
	rent_overdue = overdue
	_show_date()
