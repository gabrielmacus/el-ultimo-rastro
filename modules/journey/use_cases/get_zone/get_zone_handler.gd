class_name GetZoneHandler
extends RefCounted
## Consulta: por qué zona va el viaje. La primera es la 1.

var _journey: JourneyData


func _init(journey: JourneyData) -> void:
	_journey = journey


func handle() -> int:
	return _journey.zone
