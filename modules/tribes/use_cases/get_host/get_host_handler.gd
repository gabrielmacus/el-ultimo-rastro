class_name GetHostHandler
extends RefCounted
## Consulta: de qué tribu es la gente de un lugar. Si no es alguien con nombre, ni uno que anda de paso, ni los que
## cuidan el paso, de la dueña de la zona.

var _tribes: TribeRepository


func _init(tribes: TribeRepository) -> void:
	_tribes = tribes


func handle(place: PlaceType) -> TribeType:
	if place != null and place.person != null:
		return place.person.tribe
	if place != null and place.is_guarded and _tribes.guardian != null:
		return _tribes.guardian
	for tribe in _tribes.visitors:
		if tribe.meeting == place:
			return tribe
	return _tribes.owner
