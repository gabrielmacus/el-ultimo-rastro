class_name PlaceView
extends Node2D
## Hace que la escena donde está se pueda visitar. El papelito avisa de lejos que ahí se puede hacer algo.

@export var type: PlaceType
## A cuántos píxeles del piso va el papelito.
@export var sign_up := 134.0
## Desde cuántos metros se ve el papelito. 0 = siempre.
@export var sign_from := 0.0

var _id: int


func _ready() -> void:
	(get_node("Mark") as Node2D).position.y = -sign_up
	_id = PlacesModule.add_place.handle(type, IsoProjection.to_world(global_position))
	TargetView.show_as(OfferPlacesHandler.KIND, _id, _shape())
	EventBus.subscribe(OptionChosenEvent, _on_option_chosen)


func _process(_delta: float) -> void:
	if sign_from > 0:
		(get_node("Mark") as Node2D).visible = is_seen_from(self, sign_from)


## Si el explorador, que está en el medio de la pantalla, está a menos de esos metros.
static func is_seen_from(thing: Node2D, meters: float) -> bool:
	var camera := thing.get_viewport().get_camera_2d()
	return camera != null and IsoProjection.to_world(camera.global_position).distance_to(IsoProjection.to_world(thing.global_position)) <= meters


# Lo que se resalta: en una aldea, solo las chozas
func _shape() -> Node2D:
	var shape: Node2D = owner.get_node("Shape")
	return shape.get_node("Huts") as Node2D if shape.has_node("Huts") else shape


func _exit_tree() -> void:
	EventBus.unsubscribe(OptionChosenEvent, _on_option_chosen)


func _on_option_chosen(event: OptionChosenEvent) -> void:
	if event.place.id == _id and PlacesModule.find_place.handle(_id) == null:
		hide()
