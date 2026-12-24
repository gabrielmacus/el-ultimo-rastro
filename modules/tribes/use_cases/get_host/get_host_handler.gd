class_name GetHostHandler
extends RefCounted
## Consulta: de qué tribu es la gente de un lugar. Si no es alguien con nombre ni uno que anda de paso, de la dueña
## de la zona.

var _tribes: TribeRepository


func _init(tribes: TribeRepository) -> void:
	_tribes = tribes


func handle(place: PlaceType) -> TribeType:
	if place != null and place.person != null:
		return place.person.tribe
	for tribe in _tribes.visitors:
		if tribe.meeting == place:
			return tribe
	return _tribes.owner
