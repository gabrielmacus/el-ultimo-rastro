class_name PlaceView
extends Node2D
## Hace que la escena donde está se pueda visitar. El papelito avisa de lejos que ahí se puede hacer algo.

@export var type: PlaceType
## A cuántos píxeles del piso va el papelito.
@export var sign_up := 134.0

var _id: int


func _ready() -> void:
	(get_node("Mark") as Node2D).position.y = -sign_up
	_id = PlacesModule.add_place.handle(type, IsoProjection.to_world(global_position))
	TargetView.show_as(OfferPlacesHandler.KIND, _id, owner.get_node("Shape") as Node2D)
	EventBus.subscribe(OptionChosenEvent, _on_option_chosen)


func _exit_tree() -> void:
	EventBus.unsubscribe(OptionChosenEvent, _on_option_chosen)


func _on_option_chosen(event: OptionChosenEvent) -> void:
	if event.place.id == _id and PlacesModule.find_place.handle(_id) == null:
		hide()
