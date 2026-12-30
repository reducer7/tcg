class_name Booster
extends Resource
## One booster pack: the design of its wrapper and the series of the cards inside.

var design: PackedScene
var series := "A"


static func make(of_design: PackedScene, of_series: String) -> Booster:
	var booster := Booster.new()
	booster.design = of_design
	booster.series = of_series
	return booster


func get_title() -> String:
	return "Series " + series
