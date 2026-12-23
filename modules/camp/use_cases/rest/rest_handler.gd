class_name RestHandler
extends RefCounted
## Descansar una hora: se cambia tiempo del día por un poco de energía.

const MINUTES := 60

var _camp: CampData


func _init(camp: CampData) -> void:
	_camp = camp


func handle() -> void:
	if _camp.is_inside:
		EventBus.publish(RestedEvent.new(MINUTES, _camp.energy_from_resting()))
