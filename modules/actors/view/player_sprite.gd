class_name PlayerSprite
extends WalkerSprite
## El explorador: gira según lo que avisan las reglas.

## Cómo se ve cada trabajo, por su gesto. El que no está no tiene dibujo: se queda parado.
@export var works: Dictionary[StringName, WorkDrawing] = {}

var actor_id: int


func _ready() -> void:
	super()
	EventBus.subscribe(ActorTurnedEvent, _on_turned)


func _exit_tree() -> void:
	EventBus.unsubscribe(ActorTurnedEvent, _on_turned)


## Trabaja en algo que está para ese lado del mundo. `progress` va de 0 a 1 en cada golpe.
func work(gesture: StringName, toward: Vector2, progress: float) -> void:
	face(toward)
	if not works.has(gesture):
		return
	var way := IsoProjection.to_screen(toward)
	var action := works[gesture].toward(way)
	act_out(action.texture, action.columns, action.rows, action.foot,
		WorkDrawing.frame_at(action, progress, works[gesture].hit_at()), way.x < 0)


## En qué parte de cada golpe llega. Sin dibujo, al empezar.
func hit_at(gesture: StringName) -> float:
	return works[gesture].hit_at() if works.has(gesture) else 0.0


func _on_turned(event: ActorTurnedEvent) -> void:
	if event.actor_id == actor_id:
		face(event.facing)
