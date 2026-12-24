class_name BelongingsFoundEvent
extends GameEvent
## Un explorador revisó lo que dejó otro. Es suyo desde ya, esté donde esté.

var explorer_id: int
var treasure: TreasureData


func _init(id: int, found: TreasureData) -> void:
	explorer_id = id
	treasure = found
