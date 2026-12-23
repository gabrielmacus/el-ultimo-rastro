class_name TribesView
extends Node2D
## Pone en pantalla la gente de las tribus.

@export var explorer: PlayerView
@export var tribes: Array[TribeType] = []
@export var tribesman_scene: PackedScene
## Dónde vive la tribu dueña de la zona.
@export var home: ThingKind


func _ready() -> void:
	EventBus.subscribe(MapGeneratedEvent, _on_map_generated)
	EventBus.subscribe(TribesmanAppearedEvent, _on_appeared)


func _exit_tree() -> void:
	EventBus.unsubscribe(MapGeneratedEvent, _on_map_generated)
	EventBus.unsubscribe(TribesmanAppearedEvent, _on_appeared)


func _on_map_generated(event: MapGeneratedEvent) -> void:
	TribesModule.settle_tribes.handle(event.map, tribes, home)


func _on_appeared(event: TribesmanAppearedEvent) -> void:
	var view: TribesmanView = tribesman_scene.instantiate()
	view.tribesman_id = event.id
	view.tribe = event.tribe
	view.explorer_id = explorer.explorer_id
	view.position = IsoProjection.to_screen(event.position)
	add_child(view)
