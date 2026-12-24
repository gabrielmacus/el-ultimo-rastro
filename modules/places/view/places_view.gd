class_name PlacesView
extends CanvasLayer
## Lleva del mapa a la escena de un lugar y de vuelta.

const REACH := &"reach"   # lo que se hace al llegar, mientras se tapa la pantalla
const TALK := &"talk"

@export var explorer: PlayerView
@export var targets: TargetView
@export var daylight: DaylightView
@export var scene: PackedScene
## Con qué dibujo se ve cada lugar de cerca.
@export var pictures: Dictionary[PlaceType, PackedScene] = {}
## Para los que no tienen uno propio.
@export var usual_picture: PackedScene
## Lo que se ve detrás de cada lugar. Es la ruta: se carga al entrar y se suelta al salir.
@export var backdrops: Dictionary[PlaceType, String] = {}
@export_file("*.png") var usual_backdrop: String

@onready var _transition: BattleTransition = $Transition


func _ready() -> void:
	targets.describe(OfferPlacesHandler.KIND, _describe)
	EventBus.subscribe(PlaceEnteredEvent, _on_entered)


func _exit_tree() -> void:
	MapCurtain.open()
	EventBus.unsubscribe(PlaceEnteredEvent, _on_entered)


func _describe(place_id: int) -> TargetText:
	var place := PlacesModule.find_place.handle(place_id)
	if place == null:
		return null
	return TargetText.new("Hablar con " + place.type.person.display_name if place.type.person != null else place.type.verb)


func _on_entered(event: PlaceEnteredEvent) -> void:
	get_tree().paused = true
	var has_people := event.place.type.person != null or not event.place.type.trades.is_empty()
	explorer.work_ahead(TALK if has_people else REACH, 0.5)
	await _transition.cover()
	MapCurtain.close(self)
	explorer.stop_working()
	var view: PlaceSceneView = scene.instantiate()
	view.explorer_id = event.explorer_id
	view.place = event.place
	view.picture = pictures.get(event.place.type, usual_picture)
	view.backdrop = load(backdrops.get(event.place.type, usual_backdrop))
	view.light = daylight.color
	add_child(view)
	move_child(view, 0)
	view.closed.connect(_on_closed.bind(view))
	await _transition.uncover()


func _on_closed(view: PlaceSceneView) -> void:
	await _transition.cover()
	view.queue_free()
	MapCurtain.open()
	await _transition.uncover()
	get_tree().paused = false
	# Recién ahora: si algo esperaba afuera, empieza la pelea
	PlacesModule.leave_place.handle()
