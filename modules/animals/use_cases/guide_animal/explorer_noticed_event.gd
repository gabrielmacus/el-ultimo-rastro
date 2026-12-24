class_name ExplorerNoticedEvent
extends GameEvent
## Uno que no confía en el explorador se fijó en él. No cambia lo que hace: solo cuenta por qué.

## SPOTTED lo acaba de ver. TOO_CLOSE se le arrimó demasiado a quien duda de él. CHASED empezó a perseguirlo.
enum Why { SPOTTED, TOO_CLOSE, CHASED }

var animal_id: int
var type: AnimalType
var why: Why
var distance: float   # metros hasta el explorador


func _init(id: int, animal_type: AnimalType, reason: Why, meters: float) -> void:
	animal_id = id
	type = animal_type
	why = reason
	distance = meters
