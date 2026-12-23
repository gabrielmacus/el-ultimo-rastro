class_name OfferRewardHandler
extends RefCounted
## Ganar una pelea deja elegir una carta entre algunas de las que dan los vencidos.

const CHOICES := 3

var _encounters: EncounterRepository
var _random: RandomNumberGenerator


func _init(encounters: EncounterRepository, random: RandomNumberGenerator) -> void:
	_encounters = encounters
	_random = random


func handle(event: EncounterEndedEvent) -> void:
	_encounters.reward.clear()
	if event.result != EncounterResult.Kind.WON:
		return
	_encounters.winner_id = event.explorer_id
	var left: Array[CardType] = []
	for type in event.fallen:
		for card in type.rewards:
			if card not in left:
				left.append(card)
	while _encounters.reward.size() < CHOICES and not left.is_empty():
		_encounters.reward.append(left.pop_at(_random.randi_range(0, left.size() - 1)))
