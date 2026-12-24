class_name SufferHazardHandler
extends RefCounted
## Lo que un peligro le hace al paso de cualquiera: queda atrapado un rato, y después rengo. La renguera se va en el campamento.

var _actors: ActorRepository


func _init(actors: ActorRepository) -> void:
	_actors = actors


func fall(event: ActorFellEvent) -> void:
	var actor := _actors.get_actor(event.actor_id)
	actor.is_held = true
	actor.held_at = event.hazard.position
	actor.held_wide = event.hazard.hole()
	actor.climbs_to = Vector2.INF


## Cayó a otro lado: queda aturdido ahí.
func land_elsewhere(event: ActorSentEvent) -> void:
	var actor := _actors.get_actor(event.actor_id)
	actor.held_at = event.position
	actor.held_wide = 0


func handle(event: ActorStruckEvent) -> void:
	var actor := _actors.get_actor(event.actor_id)
	actor.is_lame = actor.is_lame or event.hazard.type.leaves_lame


func climb(event: ActorClimbedEvent) -> void:
	_actors.get_actor(event.actor_id).climbs_to = event.position


func let_go(event: ActorFreedEvent) -> void:
	_actors.get_actor(event.actor_id).is_held = false


func seize(event: SpasmEvent) -> void:
	_actors.get_actor(event.explorer_id).is_seized = event.is_starting


func heal(ids: Array[int]) -> void:
	for id in ids:
		_actors.get_actor(id).is_lame = false
