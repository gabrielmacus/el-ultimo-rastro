class_name LoreLearnedEvent
extends GameEvent
## Un explorador aprendió algo de una tribu.

var explorer_id: int
var lore: Lore.Kind


func _init(id: int, learned: Lore.Kind) -> void:
	explorer_id = id
	lore = learned
