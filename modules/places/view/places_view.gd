class_name PlacesView
extends CanvasLayer
## Lleva del mapa a la escena de un lugar y de vuelta. Ofrece entrar cuando hay uno cerca.

@export var explorer: PlayerView
@export var daylight: DaylightView
@export var scene: PackedScene
## Con qué dibujo se ve cada lugar de cerca.
@export var pictures: Dictionary[PlaceType, PackedScene] = {}
## Para los que no tienen uno propio.
@export var usual_picture: PackedScene

@onready var _transition: BattleTransition = $Transition
@onready var _prompt: Label = $Prompt


func _ready() -> void:
	EventBus.subscribe(PlaceEnteredEvent, _on_entered)


func _exit_tree() -> void:
	EventBus.unsubscribe(PlaceEnteredEvent, _on_entered)


func _process(_delta: float) -> void:
	var place := PlacesModule.find_place.handle(_where())
	_prompt.visible = place != null and not get_tree().paused
	if place != null:
		_prompt.text = "[E] Acercarse: %s" % place.type.display_name


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("gather") and not get_tree().paused:
		PlacesModule.enter_place.handle(explorer.explorer_id, _where())


func _where() -> Vector2:
	return IsoProjection.to_world(explorer.global_position)


func _on_entered(event: PlaceEnteredEvent) -> void:
	get_tree().paused = true
	await _transition.cover()
	var view: PlaceSceneView = scene.instantiate()
	view.explorer_id = event.explorer_id
	view.place = event.place
	view.picture = pictures.get(event.place.type, usual_picture)
	view.light = daylight.color
	add_child(view)
	move_child(view, 0)
	view.closed.connect(_on_closed.bind(view))
	await _transition.uncover()


func _on_closed(view: PlaceSceneView) -> void:
	await _transition.cover()
	view.queue_free()
	await _transition.uncover()
	get_tree().paused = false
	# Recién ahora: si algo esperaba afuera, empieza la pelea
	PlacesModule.leave_place.handle()
