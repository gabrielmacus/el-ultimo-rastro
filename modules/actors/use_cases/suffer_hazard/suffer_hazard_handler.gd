class_name SufferHazardHandler
extends RefCounted
## Lo que un peligro le hace al paso de cualquiera: queda atrapado un rato, y después rengo. La renguera se va en el campamento.

var _actors: ActorRepository


func _init(actors: ActorRepository) -> void:
	_actors = actors


func handle(event: ActorStruckEvent) -> void:
	var actor := _actors.get_actor(event.actor_id)
	if event.held_for > 0:
		actor.is_held = true
		actor.held_at = event.hazard.position
		actor.held_wide = event.hazard.hole()
		actor.climbs_to = Vector2.INF
	actor.is_lame = actor.is_lame or event.hazard.type.leaves_lame


func climb(event: ActorClimbedEvent) -> void:
	_actors.get_actor(event.actor_id).climbs_to = event.position


func let_go(event: ActorFreedEvent) -> void:
	_actors.get_actor(event.actor_id).is_held = false


func heal(ids: Array[int]) -> void:
	for id in ids:
		_actors.get_actor(id).is_lame = false
