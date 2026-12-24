class_name LayHazardHandler
extends RefCounted
## Deja un peligro quieto en un lugar.

var _hazards: HazardRepository


func _init(hazards: HazardRepository) -> void:
	_hazards = hazards


func handle(type: HazardType, place: Vector2, leads_to := HazardData.NOWHERE, side := &"") -> void:
	var hazard := _hazards.add(type, place)
	hazard.leads_to = leads_to
	hazard.side = side
	EventBus.publish(HazardLaidEvent.new(hazard))
