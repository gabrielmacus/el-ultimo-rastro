class_name CanListenHandler
extends RefCounted
## Consulta: si un explorador puede escuchar a la planta. Solo peleando, si ella ya le habló, si no tiene en la
## mano lo que le dio y si a ella le queda algo para dar.

var _infections: InfectionRepository
var _get_encounter: GetEncounterHandler


func _init(infections: InfectionRepository, get_encounter: GetEncounterHandler) -> void:
	_infections = infections
	_get_encounter = get_encounter


func handle(explorer_id: int, gift: CardType) -> bool:
	var encounter := _get_encounter.handle()
	return encounter != null and encounter.explorer_id == explorer_id \
		and not encounter.hand.any(func(card: CardData) -> bool: return card.type == gift) \
		and _infections.was_tempted(explorer_id) \
		and _infections.level_of(explorer_id) < InfectionRepository.MAXIMUM
