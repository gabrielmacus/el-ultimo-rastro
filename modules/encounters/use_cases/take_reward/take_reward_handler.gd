class_name TakeRewardHandler
extends RefCounted
## Quedarse con una de las cartas ofrecidas. Las otras se pierden.

var _encounters: EncounterRepository


func _init(encounters: EncounterRepository) -> void:
	_encounters = encounters


func handle(type: CardType) -> void:
	if type not in _encounters.reward:
		return
	_encounters.reward.clear()
	EventBus.publish(RewardTakenEvent.new(_encounters.winner_id, type))
