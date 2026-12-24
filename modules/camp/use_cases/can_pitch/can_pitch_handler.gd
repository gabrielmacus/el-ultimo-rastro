class_name CanPitchHandler
extends RefCounted
## Consulta: si ahí se puede armar el campamento. Tiene que ser un lugar despejado y a cielo abierto.

var _camp: CampData
var _find_source: FindSourceHandler


func _init(camp: CampData, find_source: FindSourceHandler) -> void:
	_camp = camp
	_find_source = find_source


func handle(explorer_id: int, position: Vector2) -> bool:
	if _camp.map != null and not _camp.map.has_cell(Vector2i(position.floor())):
		return false
	return not _camp.is_inside and _find_source.handle(explorer_id, position) == null
