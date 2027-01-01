class_name LandlordSheet
extends DotMatrixSheet
## The landlord's printout, laid out as in LANDLORD_NOTES.md. It is given a note
## from RentLedger.note().

const HEIGHT := 632.0
const HANDWRITING := preload("res://assets/fonts/PatrickHand-Regular.ttf")
const HAND_INK := Color("7a1638")
const ROOM := "Room 240/54"
const FOOTNOTE := "*Fees and penalties to be paid by transfer before Monday mornings, overdue to be paid IMMEDIATELY."
const MAX_ROWS := 6
const NAME_LENGTH := 24
const CELL := Vector2(10, 17)
const NOTICE := [
	"███╗   ██╗ ██████╗ ████████╗██╗ ██████╗███████╗",
	"████╗  ██║██╔═══██╗╚══██╔══╝██║██╔════╝██╔════╝",
	"██╔██╗ ██║██║   ██║   ██║   ██║██║     █████╗  ",
	"██║╚██╗██║██║   ██║   ██║   ██║██║     ██╔══╝  ",
	"██║ ╚████║╚██████╔╝   ██║   ██║╚██████╗███████╗",
	"╚═╝  ╚═══╝ ╚═════╝    ╚═╝   ╚═╝ ╚═════╝╚══════╝",
]
const EVICTION := [
	"███████╗██╗   ██╗██╗ ██████╗████████╗██╗ ██████╗ ███╗   ██╗",
	"██╔════╝██║   ██║██║██╔════╝╚══██╔══╝██║██╔═══██╗████╗  ██║",
	"█████╗  ██║   ██║██║██║        ██║   ██║██║   ██║██╔██╗ ██║",
	"██╔══╝  ╚██╗ ██╔╝██║██║        ██║   ██║██║   ██║██║╚██╗██║",
	"███████╗ ╚████╔╝ ██║╚██████╗   ██║   ██║╚██████╔╝██║ ╚████║",
	"╚══════╝  ╚═══╝  ╚═╝ ╚═════╝   ╚═╝   ╚═╝ ╚═════╝ ╚═╝  ╚═══╝",
]
## The way each corner of the double lines turns.
const CORNERS := {"╔": Vector2(1, 1), "╗": Vector2(-1, 1), "╚": Vector2(1, -1), "╝": Vector2(-1, -1)}

var _note := {}
var _hand := Control.new()


func _init() -> void:
	super(HEIGHT)


func _ready() -> void:
	super()
	_hand.mouse_filter = MOUSE_FILTER_IGNORE
	_hand.draw.connect(_draw_hand)
	_paper.add_child(_hand)


func set_note(note: Dictionary) -> void:
	_note = note
	_reprint()
	_hand.queue_redraw()


func _draw_print() -> void:
	if _note.is_empty():
		return
	var evicting: bool = _note.kind == "eviction"
	var confiscating: bool = _note.kind == "confiscation"
	_draw_logo(EVICTION if evicting else NOTICE, 34.0)
	_text(ROOM, LEFT, 180.0)
	if not confiscating:
		_text("OVERDUE!", LEFT, 214.0)

	var quantity_bar := 250.0
	var total_bar := 320.0
	_text("FEES", LEFT, 258.0)
	_text("QTY", 270.0, 258.0)
	_right("TOTAL", RIGHT, 258.0)
	_rule(276.0, [quantity_bar, total_bar])

	var rows: Array = [["EVICTION", 1, "3 DAYS", "$XX"]] if evicting else _priced_rows()
	var y := 300.0
	for row: Array in rows:
		_text(row[0], LEFT, y)
		_text(str(row[1]), 280.0, y)
		_text(row[2], 340.0, y)
		_text("....", 720.0, y)
		_right(row[3], RIGHT, y)
		y += 22.0

	var sums := ["$XX", "$YY", "$ZZ"]
	if confiscating:
		sums = [_money(_note.owed), _money(_note.taken - _note.owed), _money(_note.taken)]
	elif not evicting:
		sums = [_money(_note.total - _note.tribute), _money(_note.tribute), _money(_note.total)]
	var labels := ["Sub total:", "Tribute:", "Total:"]
	for i in labels.size():
		_text(labels[i], 680.0, 470.0 + i * 22.0)
		_right(sums[i], RIGHT, 470.0 + i * 22.0)

	if not confiscating:
		_text(FOOTNOTE, LEFT, 570.0)
		_text("THANK-YOU!", LEFT, 604.0)


## What he has written across the printout in his own hand.
func _draw_hand() -> void:
	if _note.get("kind") != "confiscation":
		return
	_hand.draw_set_transform(Vector2(LEFT + 20.0, 228.0), deg_to_rad(-1.8))
	_hand.draw_string(HANDWRITING, Vector2.ZERO, "\"%s\"" % _note.handwritten,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 32, HAND_INK)


## The rows of a bill or of what he took, as [name, quantity, status, price].
func _priced_rows() -> Array:
	var rows: Array = _note.rows
	var shown := rows.size() if rows.size() <= MAX_ROWS else MAX_ROWS - 1
	var printed := []
	for row: Array in rows.slice(0, shown):
		var title: String = row[0]
		if title.length() > NAME_LENGTH:
			title = title.left(NAME_LENGTH) + ".."
		printed.append([title, row[1], row[2], _money(row[3])])
	if shown < rows.size():
		var quantity := 0
		var cents := 0
		for row: Array in rows.slice(shown):
			quantity += row[1]
			cents += row[3]
		printed.append(["And more..", quantity, "", _money(cents)])
	return printed


## The block letters are drawn here, as the font has no box drawing characters.
func _draw_logo(lines: Array, top: float) -> void:
	var left: float = (WIDTH - CELL.x * lines[0].length()) / 2.0
	for row in lines.size():
		for column in lines[row].length():
			var at := Vector2(left + column * CELL.x, top + row * CELL.y)
			var centre := at + CELL / 2.0
			var character: String = lines[row][column]
			if character == "█":
				_print.draw_rect(Rect2(at, CELL), INK)
			elif character == "═":
				for side in [-2.0, 2.0]:
					_line(Vector2(at.x, centre.y + side), Vector2(at.x + CELL.x, centre.y + side))
			elif character == "║":
				for side in [-2.0, 2.0]:
					_line(Vector2(centre.x + side, at.y), Vector2(centre.x + side, at.y + CELL.y))
			elif CORNERS.has(character):
				var turn: Vector2 = CORNERS[character]
				for side: float in [-2.0, 2.0]:
					var corner := centre + turn * side
					_line(corner, Vector2(corner.x, centre.y + turn.y * CELL.y / 2.0))
					_line(corner, Vector2(centre.x + turn.x * CELL.x / 2.0, corner.y))


func _line(from: Vector2, to: Vector2) -> void:
	_print.draw_line(from, to, INK, 2.0)


static func _money(cents: int) -> String:
	return "$%d.%02d" % [cents / 100, cents % 100]
