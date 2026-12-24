class_name FinishEncounterHandler
extends RefCounted
## Después de un encuentro, los que quedaron en pie se van lejos y por un rato no molestan. Si entre ellos hay dos de
## bandos distintos, siguen peleando hasta el final. Quien ayudaba al explorador, también: todos contra él.

const STUNNED := 4.0   # segundos que se queda quieto el que no se da por vencido
const LEAVES_MINUTES := 20.0   # lo más que tarda en irse, por si se traba

var _animals: AnimalRepository
var _get_day: GetDayHandler
var _clash: Clash


func _init(animals: AnimalRepository, get_day: GetDayHandler, clash: Clash) -> void:
	_animals = animals
	_get_day = get_day
	_clash = clash


func handle(event: EncounterEndedEvent) -> void:
	var now := _get_day.handle().minutes
	for id in event.standing:
		var animal := _animals.get_animal(id)
		if animal.type.never_gives_up:
			animal.mood = Mood.Kind.ASLEEP
			animal.still_for = STUNNED
			continue
		animal.calm_until = now + animal.type.calm_minutes
		animal.mood = Mood.Kind.LEAVING
		animal.target = event.explorer_id
		animal.leaves_until = now + LEAVES_MINUTES
	if event.ally_id != 0 and not event.standing.is_empty():
		_clash.start(event.ally_id, event.standing[0], now)
		_animals.get_animal(event.ally_id).fights_on = true
		for id in event.standing:
			_animals.get_animal(id).rival = event.ally_id
			_animals.get_animal(id).fights_on = true
	for one in event.standing:
		for other in event.standing:
			var first := _animals.get_animal(one)
			var second := _animals.get_animal(other)
			if first.rival == 0 and second.rival == 0 and first.type.side != second.type.side:
				_clash.start(one, other, now)
				first.fights_on = true
				second.fights_on = true
