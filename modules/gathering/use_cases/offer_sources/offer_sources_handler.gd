class_name OfferSourcesHandler
extends RefCounted
## Consulta: todo lo que se puede juntar desde una posición.

const KIND := &"source"

var _sources: SourceRepository


func _init(sources: SourceRepository) -> void:
	_sources = sources


func handle(position: Vector2) -> Array[TargetData]:
	var found: Array[TargetData] = []
	for id in _sources.within(position, FindSourceHandler.REACH, FindSourceHandler.FROM_EDGE):
		var source := _sources.get_source(id)
		found.append(TargetData.new(KIND, id, source.position, source.width))
	return found
