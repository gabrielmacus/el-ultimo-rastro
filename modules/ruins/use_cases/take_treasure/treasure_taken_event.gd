class_name TreasureTakenEvent
extends GameEvent
## Un explorador sacó algo de una ruina. Es suyo recién cuando sale.

var explorer_id: int
var ruin: RuinData
var treasure: TreasureData


func _init(id: int, from: RuinData, taken: TreasureData) -> void:
	explorer_id = id
	ruin = from
	treasure = taken
