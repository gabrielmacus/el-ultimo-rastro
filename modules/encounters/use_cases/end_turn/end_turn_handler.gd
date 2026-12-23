class_name EndTurnHandler
extends RefCounted
## Les toca al compañero y después a los animales, y si quedan de los dos lados empieza otro turno.

var _encounters: EncounterRepository
var _get_health: GetHealthHandler
var _animal_turn: AnimalTurn


func _init(encounters: EncounterRepository, get_health: GetHealthHandler, animal_turn: AnimalTurn) -> void:
	_encounters = encounters
	_get_health = get_health
	_animal_turn = animal_turn


func handle() -> void:
	var encounter := _encounters.current
	if encounter == null:
		return
	var fighters := encounter.foes.duplicate()
	if encounter.ally != null:
		fighters.push_front(encounter.ally)
	_animal_turn.play(encounter, fighters)
	if _get_health.handle(encounter.explorer_id) == 0:
		_end(encounter, EncounterResult.Kind.LOST)
	elif encounter.foes.is_empty():
		_end(encounter, EncounterResult.Kind.WON)
	else:
		encounter.begin_turn()
		EventBus.publish(TurnStartedEvent.new())


func _end(encounter: EncounterData, result: EncounterResult.Kind) -> void:
	_encounters.current = null
	EventBus.publish(EncounterEndedEvent.new(encounter, result))
