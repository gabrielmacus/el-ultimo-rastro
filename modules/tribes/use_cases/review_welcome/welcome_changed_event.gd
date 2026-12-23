class_name WelcomeChangedEvent
extends GameEvent
## Una tribu cambió su manera de recibir a los exploradores.

var people: Array[int]
var attitude: Attitude.Kind


func _init(
		who: Array[int], now: Attitude.Kind,
) -> void:
	people = who
	attitude = now
