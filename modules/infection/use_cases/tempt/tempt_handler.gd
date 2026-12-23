class_name TemptHandler
extends RefCounted
## La primera vez que un explorador está por perder, la planta le habla. Desde ahí la puede escuchar cuando quiera.

var _infections: InfectionRepository
var _get_encounter: GetEncounterHandler
var _get_health: GetHealthHandler
var _get_maximum: GetMaximumHealthHandler


func _init(
		infections: InfectionRepository, get_encounter: GetEncounterHandler, get_health: GetHealthHandler,
		get_maximum: GetMaximumHealthHandler,
) -> void:
	_infections = infections
	_get_encounter = get_encounter
	_get_health = get_health
	_get_maximum = get_maximum


func handle() -> void:
	var encounter := _get_encounter.handle()
	if encounter == null or _infections.was_tempted(encounter.explorer_id):
		return
	var health := _get_health.handle(encounter.explorer_id)
	if health * 2 <= _get_maximum.handle(encounter.explorer_id) or encounter.damage_to_take() >= health:
		_infections.tempt(encounter.explorer_id)
		EventBus.publish(PlantSpokeEvent.new(encounter.explorer_id))
