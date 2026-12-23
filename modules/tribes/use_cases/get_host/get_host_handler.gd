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
	if _tribes.visitor != null and _tribes.visitor.meeting == place:
		return _tribes.visitor
	return _tribes.owner
