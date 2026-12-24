class_name BeCrushedHandler
extends RefCounted
## Si un peligro deja sin vida a uno de los que andan por el mapa, cae ahí y deja lo mismo que si lo vencía otro.

var _animals: AnimalRepository
var _get_health: GetHealthHandler
var _get_position: GetPositionHandler


func _init(animals: AnimalRepository, get_health: GetHealthHandler, get_position: GetPositionHandler) -> void:
	_animals = animals
	_get_health = get_health
	_get_position = get_position


func handle(event: ActorStruckEvent) -> void:
	if not _animals.has_animal(event.actor_id) or _get_health.handle(event.actor_id) > 0:
		return
	var dropped := Clash.drop(_animals.get_animal(event.actor_id).type)
	_animals.remove(event.actor_id)
	EventBus.publish(AnimalCrushedEvent.new(event.actor_id, dropped, _get_position.handle(event.actor_id)))
	EventBus.publish(AnimalLeftEvent.new(event.actor_id))
