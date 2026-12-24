class_name LimpAwayHandler
extends RefCounted
## El que logró salir de un pozo quedó malherido: se va, y por un rato no molesta a nadie.

const LEAVES_MINUTES := 20.0

var _animals: AnimalRepository
var _get_day: GetDayHandler


func _init(animals: AnimalRepository, get_day: GetDayHandler) -> void:
	_animals = animals
	_get_day = get_day


func handle(event: ActorFreedEvent) -> void:
	if not _animals.has_animal(event.actor_id) or _animals.explorers.is_empty():
		return
	var animal := _animals.get_animal(event.actor_id)
	if animal.type.never_gives_up:
		return
	var now := _get_day.handle().minutes
	animal.calm_until = now + animal.type.calm_minutes
	animal.leaves_until = now + LEAVES_MINUTES
	animal.target = _animals.explorers[0]
	animal.mood = Mood.Kind.LEAVING
