class_name CardData
extends Resource
## One card in the collection: its art and how it is printed.

## The order matches the finish numbers in shaders/card.gdshader.
enum Finish {
	STANDARD, FOIL, HOLO, REVERSE_HOLO, COSMOS, CRACKED_ICE, RAINBOW, GOLD,
	BLACK_AND_WHITE, MISPRINT, CURSED, MASCARA_RAIN, BLACK_MOULD, DOT_MATRIX, DOUBLE_CURSED, DEEP_BLACK,
}

const FINISH_NAMES: PackedStringArray = [
	"Standard", "Foil", "Holo", "Reverse holo", "Cosmos", "Cracked ice", "Rainbow", "Gold",
	"B&W", "Misprint", "Cursed", "Mascara rain", "Black mould", "Dot matrix", "Double cursed", "Deep black"]

## Finishes from this one on are a card's bad versions.
const FIRST_BAD := Finish.BLACK_AND_WHITE

@export var art: Texture2D
@export var finish := Finish.STANDARD
## The set it belongs to, and which card of that set it is.
@export var series := ""
@export var card_name := ""
## Where the card is on its art, in pixels, for sheets and cut-outs. Left empty,
## the art is one card with a thin black margin.
@export var region := Rect2()

## Which physical card of the universe this is, and how scarce it is there.
var id := -1
var rarity := -1
## Its floor value in cents.
var value := -1


func get_finish_name() -> String:
	return FINISH_NAMES[finish]


func is_bad() -> bool:
	return finish >= FIRST_BAD


func get_label() -> String:
	var label := card_name if finish == Finish.STANDARD else "%s · %s" % [card_name, get_finish_name()]
	if rarity >= 0:
		label += " · " + CardUniverse.RARITY_NAMES[rarity]
	if value >= 0:
		label += " · " + CardUniverse.money(value)
	return label


## The part of the art holding the card, as a fraction of the whole.
func get_uv_region() -> Rect2:
	if region.has_area():
		return Rect2(region.position / art.get_size(), region.size / art.get_size())
	return Rect2(0.014, 0.018, 0.972, 0.964)


## Width over height.
func get_aspect() -> float:
	var size := get_uv_region().size * art.get_size()
	return size.x / size.y


## Points a card.gdshader material at this card.
func apply(material: ShaderMaterial) -> void:
	var uv := get_uv_region()
	material.set_shader_parameter("card", art)
	material.set_shader_parameter("finish", finish)
	material.set_shader_parameter("region", Vector4(uv.position.x, uv.position.y, uv.size.x, uv.size.y))
	material.set_shader_parameter("half_width", get_aspect() / 2.0)
	material.set_shader_parameter("lure", Vector3.ZERO)


## Lets a cursed card's tentacles drift towards the mouse, or back to rest. card
## is where the card is, in the same space as the mouse.
static func lure(material: ShaderMaterial, mouse: Vector2, card: Rect2, delta: float, drawn := true) -> void:
	var at := (mouse - card.get_center()) / card.size.y
	var target := Vector3(at.x, at.y, 1.0) if drawn else Vector3.ZERO
	var current: Variant = material.get_shader_parameter("lure")
	var from: Vector3 = current if current != null else Vector3.ZERO
	material.set_shader_parameter("lure", from.lerp(target, 1.0 - exp(-2.5 * delta)))
