class_name WordLearnedEvent
extends GameEvent
## Desde ahora se entiende una palabra de las tribus.

var word: WordType


func _init(learned: WordType) -> void:
	word = learned
