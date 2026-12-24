class_name CanUseHandler
extends RefCounted
## Consulta: si a un explorador le sirve usar algo ahora. Tiene que llevarlo y hacerle falta, para no tirarlo.

var _has_resources: HasResourcesHandler
var _get_energy: GetEnergyHandler
var _get_health: GetHealthHandler
var _get_maximum: GetMaximumHealthHandler
var _get_infection: GetInfectionHandler


func _init(
		has_resources: HasResourcesHandler, get_energy: GetEnergyHandler, get_health: GetHealthHandler,
		get_maximum: GetMaximumHealthHandler, get_infection: GetInfectionHandler,
) -> void:
	_has_resources = has_resources
	_get_energy = get_energy
	_get_health = get_health
	_get_maximum = get_maximum
	_get_infection = get_infection


func handle(explorer_id: int, item: ResourceType) -> bool:
	if not _has_resources.handle({item: 1}):
		return false
	return (item.energy_when_used > 0 and _get_energy.handle(explorer_id) < EnergyRepository.MAXIMUM) \
		or (item.health_when_used > 0 and _get_health.handle(explorer_id) < _get_maximum.handle(explorer_id)) \
		or (item.cures_infection and _get_infection.can_recede(explorer_id))
