class_name MoveActorHandler
extends RefCounted
## Un actor quiere ir hacia un lado (o quedarse quieto, con dirección cero). Decide a qué velocidad va y avisa
## solo los cambios: empezó a caminar, paró o giró. Los choques los resuelve la pantalla.

const QUIET := 0.45   # qué parte de su velocidad lleva quien camina sin hacer ruido

var _actors: ActorRepository
var _get_pace: GetPaceHandler


func _init(actors: ActorRepository, get_pace: GetPaceHandler) -> void:
	_actors = actors
	_get_pace = get_pace


## Dirección en el plano del mundo. Devuelve la velocidad, en metros por segundo.
func handle(id: int, direction: Vector2, is_quiet := false) -> Vector2:
	var actor := _actors.get_actor(id)
	actor.is_quiet = is_quiet
	if direction.is_zero_approx():
		if actor.is_walking:
			actor.is_walking = false
			EventBus.publish(ActorStoppedWalkingEvent.new(id))
		return Vector2.ZERO

	var heading := direction.normalized()
	_face(id, actor, heading)
	if not actor.is_walking:
		actor.is_walking = true
		EventBus.publish(ActorStartedWalkingEvent.new(id))
	return heading * actor.speed * _get_pace.handle(id) * (QUIET if is_quiet else 1.0)


func _face(id: int, actor: ActorData, heading: Vector2) -> void:
	var eighth := snappedf(heading.angle(), PI / 4)
	var facing := Vector2i(Vector2.from_angle(eighth).round())
	if facing == actor.facing:
		return
	actor.facing = facing
	EventBus.publish(ActorTurnedEvent.new(id, facing))
