class_name FleeHandler
extends RefCounted
## Escapar siempre se puede, pero darle la espalda deja que lo alcance el que pega más fuerte, y cuesta tiempo. Los
## que estaban en otra cosa no lo siguen.

const MINUTES := 60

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
	var foes := encounter.foes.filter(func(foe: FoeData) -> bool: return foe.target_id == 0)
	foes.sort_custom(func(a: FoeData, b: FoeData) -> bool: return a.expected_damage() > b.expected_damage())
	_animal_turn.play(encounter, foes.slice(0, 1))
	_encounters.current = null
	if _get_health.handle(encounter.explorer_id) == 0:
		EventBus.publish(EncounterEndedEvent.new(encounter, EncounterResult.Kind.LOST))
	elif encounter.foes.is_empty():
		EventBus.publish(EncounterEndedEvent.new(encounter, EncounterResult.Kind.WON))
	else:
		EventBus.publish(EncounterEndedEvent.new(encounter, EncounterResult.Kind.FLED, MINUTES))
