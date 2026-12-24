class_name RepeatZoneHandler
extends RefCounted
## Volver a empezar la zona en otro mapa, con todo lo aprendido y lo que se lleva encima. Si la dificultad no deja, no pasa nada.

var _journey: JourneyData


func _init(journey: JourneyData) -> void:
	_journey = journey


## Devuelve si se repite.
func handle() -> bool:
	if _journey.difficulty.starts_over:
		return false
	EventBus.publish(ZoneRepeatedEvent.new(_journey.zone))
	return true
