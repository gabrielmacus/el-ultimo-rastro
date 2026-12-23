class_name GatherableView
extends Node2D
## Hace que la escena donde está se pueda juntar: la da de alta y la saca cuando se agota.

@export var type: ResourceSourceType

var _source_id: int


func _ready() -> void:
	_source_id = GatheringModule.add_source.handle(type, IsoProjection.to_world(global_position))
	EventBus.subscribe(SourceDepletedEvent, _on_depleted)


func _exit_tree() -> void:
	EventBus.unsubscribe(SourceDepletedEvent, _on_depleted)


func _on_depleted(event: SourceDepletedEvent) -> void:
	if event.source_id == _source_id:
		owner.queue_free()
