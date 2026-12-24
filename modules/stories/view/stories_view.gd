class_name StoriesView
extends Node2D
## Pone en pantalla a la gente de las historias. Va después del mapa, para que ya se pueda trazar el camino.

@export var stories: Array[StoryType] = []
@export var person_scene: PackedScene
## Hacia dónde va el explorador.
@export var target: ThingKind

var _people: Dictionary[int, StoryPersonView] = {}


func _ready() -> void:
	EventBus.subscribe(MapGeneratedEvent, _on_map_generated)
	EventBus.subscribe(StoryPersonAppearedEvent, _on_appeared)
	EventBus.subscribe(OptionChosenEvent, _on_option_chosen)


func _exit_tree() -> void:
	EventBus.unsubscribe(MapGeneratedEvent, _on_map_generated)
	EventBus.unsubscribe(StoryPersonAppearedEvent, _on_appeared)
	EventBus.unsubscribe(OptionChosenEvent, _on_option_chosen)


func _on_map_generated(event: MapGeneratedEvent) -> void:
	for id: int in _people.keys():
		_remove(id)
	for thing in event.map.things:
		if thing.kind == target:
			StoriesModule.show_people.start(stories, WorldModule.trace_way.handle(event.map.start, thing.position))
			return


func _on_appeared(event: StoryPersonAppearedEvent) -> void:
	var view: StoryPersonView = person_scene.instantiate()
	view.person = event.person
	view.position = IsoProjection.to_screen(event.position)
	add_child(view)
	_people[event.place_id] = view
	TargetView.show_as(OfferPlacesHandler.KIND, event.place_id, view)


# Ya habló con el explorador: sigue su camino
func _on_option_chosen(event: OptionChosenEvent) -> void:
	if _people.has(event.place.id):
		_remove(event.place.id)


func _remove(id: int) -> void:
	_people[id].queue_free()
	_people.erase(id)
