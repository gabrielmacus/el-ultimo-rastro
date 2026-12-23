class_name OpinionChangedEvent
extends GameEvent
## Una tribu piensa mejor o peor de los exploradores.

var tribe: TribeType
var deed: Deed.Kind   # por qué
var before: int
var now: int


func _init(of_tribe: TribeType, why: Deed.Kind, it_was: int, it_is: int) -> void:
	tribe = of_tribe
	deed = why
	before = it_was
	now = it_is
