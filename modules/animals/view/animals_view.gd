class_name AnimalsView
extends Node2D
## Pone en pantalla los animales que aparecen, y lo que se le cae al que pierde una pelea con otro.

## Qué animales hay y con qué escena se ve cada uno.
@export var animals: Dictionary[AnimalType, PackedScene] = {}
## Los que viven adentro de una ruina: no andan por el mapa.
@export var dwellers: Dictionary[AnimalType, PackedScene] = {}
@export var bundle_scene: PackedScene

var _bundles: Array = []   # sin tipo: los que se juntaron ya no existen


func _ready() -> void:
	EventBus.subscribe(MapGeneratedEvent, _on_map_generated)
	EventBus.subscribe(AnimalAppearedEvent, _on_appeared)
	EventBus.subscribe(ClashEndedEvent, _on_clash_ended)
	EventBus.subscribe(AnimalCrushedEvent, _on_crushed)


func _exit_tree() -> void:
	EventBus.unsubscribe(MapGeneratedEvent, _on_map_generated)
	EventBus.unsubscribe(AnimalAppearedEvent, _on_appeared)
	EventBus.unsubscribe(ClashEndedEvent, _on_clash_ended)
	EventBus.unsubscribe(AnimalCrushedEvent, _on_crushed)


func _on_map_generated(event: MapGeneratedEvent) -> void:
	for bundle: Variant in _bundles:
		if is_instance_valid(bundle):
			(bundle as Node2D).queue_free()
	_bundles.clear()
	AnimalsModule.start_populating.handle(event.map, animals.keys())


func _on_appeared(event: AnimalAppearedEvent) -> void:
	var scene := animals[event.type] if animals.has(event.type) else dwellers[event.type]
	var view: AnimalView = scene.instantiate()
	view.animal_id = event.animal_id
	view.type = event.type
	view.position = IsoProjection.to_screen(event.position)
	add_child(view)


func _on_clash_ended(event: ClashEndedEvent) -> void:
	_leave(event.dropped, event.position)


func _on_crushed(event: AnimalCrushedEvent) -> void:
	_leave(event.dropped, event.position)


func _leave(dropped: ResourceSourceType, place: Vector2) -> void:
	if dropped == null:
		return
	var bundle: Node2D = bundle_scene.instantiate()
	(bundle.get_node("Gatherable") as GatherableView).type = dropped
	bundle.position = IsoProjection.to_screen(place)
	add_child(bundle)
	_bundles.append(bundle)
