class_name PlayerView
extends CharacterBody2D
## El jugador en pantalla: lee el teclado, pregunta a las reglas a qué velocidad va, choca y avisa dónde quedó.
## No decide nada.

@export var speed := 4.0          # metros por segundo
@export var body_radius := 0.3    # metros
@export var kit: StartingKit
## Con la palanca corrida menos que esto, camina sin hacer ruido.
@export var softly_below := 0.65

var explorer_id: int

@onready var _shape: PlayerSprite = $Shape
@onready var _collision: CollisionPolygon2D = $Collision
@onready var _camera: Camera2D = $Camera


func _ready() -> void:
	_collision.polygon = IsoProjection.circle_to_screen(body_radius)
	explorer_id = ActorsModule.add_explorer.handle(IsoProjection.to_world(global_position), speed, kit)
	_shape.actor_id = explorer_id
	SeeThrough.keep_seen(self, true)
	EventBus.subscribe(MapGeneratedEvent, _on_map_generated)
	EventBus.subscribe(WokeUpEvent, _on_woke_up)
	EventBus.subscribe(ActorSentEvent, _on_sent)


func _exit_tree() -> void:
	EventBus.unsubscribe(MapGeneratedEvent, _on_map_generated)
	EventBus.unsubscribe(WokeUpEvent, _on_woke_up)
	EventBus.unsubscribe(ActorSentEvent, _on_sent)


func _physics_process(_delta: float) -> void:
	var pressed := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	# "Arriba" es arriba de la pantalla, que en el mundo es una diagonal
	var direction := pressed.rotated(-PI / 4)
	_shape.is_sunk = ActorsModule.get_condition.is_held(explorer_id)
	_shape.is_lame = ActorsModule.get_condition.is_lame(explorer_id)
	var is_quiet := Input.is_action_pressed("walk_softly") or pressed.length() < softly_below
	velocity = IsoProjection.to_screen(
		ActorsModule.move_actor.handle(explorer_id, direction, is_quiet) + ActorsModule.get_condition.slips(explorer_id))
	move_and_slide()
	ActorsModule.place_actor.handle(explorer_id, IsoProjection.to_world(global_position))


## Lo que está haciendo con las manos, en algo que está para ese lado.
func work(gesture: StringName, toward: Vector2, progress: float) -> void:
	_shape.work(gesture, toward, progress)


## Cuánto lo sube el piso donde está parado.
func floor_lift() -> Vector2:
	return _shape.floor_lift()


## Lo mismo, para donde ya está mirando.
func work_ahead(gesture: StringName, progress: float) -> void:
	work(gesture, ActorsModule.get_facing.handle(explorer_id), progress)


func stop_working() -> void:
	_shape.stop_acting()


func hit_at(gesture: StringName) -> float:
	return _shape.hit_at(gesture)


func _on_map_generated(event: MapGeneratedEvent) -> void:
	_appear_at(event.map.start)


func _on_woke_up(event: WokeUpEvent) -> void:
	_appear_at(event.position)


func _on_sent(event: ActorSentEvent) -> void:
	if event.actor_id == explorer_id:
		_appear_at(event.position)


func _appear_at(place: Vector2) -> void:
	global_position = IsoProjection.to_screen(place)
	ActorsModule.place_actor.handle(explorer_id, place)
	reset_physics_interpolation()   # apareció ahí, no lo caminó
	_camera.reset_smoothing()
