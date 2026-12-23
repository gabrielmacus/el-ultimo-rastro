class_name StartEncounterHandler
extends RefCounted
## Uno o más animales alcanzaron a un explorador: se reparten sus cartas.

var _encounters: EncounterRepository
var _get_cards: GetCardsHandler
var _random: RandomNumberGenerator


func _init(encounters: EncounterRepository, get_cards: GetCardsHandler, random: RandomNumberGenerator) -> void:
	_encounters = encounters
	_get_cards = get_cards
	_random = random


func handle(event: ExplorerCaughtEvent) -> void:
	if _encounters.current != null:
		return
	var foes: Array[FoeData] = []
	for id in event.animals:
		foes.append(FoeData.new(id, event.animals[id]))
	var ally: FoeData = null if event.ally == null else FoeData.new(event.ally_id, event.ally)
	_encounters.current = EncounterData.new(
		event.explorer_id, foes, _get_cards.handle(event.explorer_id), _random, ally)
	_encounters.current.begin_turn()
	EventBus.publish(EncounterStartedEvent.new())
	EventBus.publish(TurnStartedEvent.new())
