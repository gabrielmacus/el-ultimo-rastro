class_name AdvanceHandler
extends RefCounted
## Irse de un lugar que abre el paso lleva a la zona siguiente.

var _journey: JourneyData


func _init(journey: JourneyData) -> void:
	_journey = journey


func handle(event: PlaceLeftEvent) -> void:
	if event.outcome == null or not event.outcome.opens_way:
		return
	_journey.zone += 1
	EventBus.publish(ZoneReachedEvent.new(_journey.zone))
