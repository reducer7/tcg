class_name Booster
extends Resource
## One booster pack: the design of its wrapper and the series of the cards inside.

var design: PackedScene
var series := "A"
## The cards set aside for a bought pack. A pack found or given has none, and
## they are drawn when it is opened.
var cards := PackedInt32Array()


static func make(of_design: PackedScene, of_series: String) -> Booster:
	var booster := Booster.new()
	booster.design = of_design
	booster.series = of_series
	return booster


func get_title() -> String:
	return "Series " + series
