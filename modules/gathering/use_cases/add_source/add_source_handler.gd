class_name AddSourceHandler
extends RefCounted
## Alta de algo que se puede juntar. Devuelve su identificador.

var _sources: SourceRepository


func _init(sources: SourceRepository) -> void:
	_sources = sources


func handle(type: ResourceSourceType, position: Vector2, width := 0.0) -> int:
	return _sources.add(SourceData.new(type, position, width))
