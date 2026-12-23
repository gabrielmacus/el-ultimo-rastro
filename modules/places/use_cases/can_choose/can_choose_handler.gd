class_name CanChooseHandler
extends RefCounted
## Consulta: si quien está en un lugar puede elegir una opción. Tiene que poder pagarla, y una sola vez. Para
## algunas, además, lo tienen que recibir.

var _places: PlaceRepository
var _has_resources: HasResourcesHandler
var _get_energy: GetEnergyHandler
var _get_infection: GetInfectionHandler
var _get_host: GetHostHandler
var _get_attitude: GetAttitudeHandler


func _init(
		places: PlaceRepository, has_resources: HasResourcesHandler, get_energy: GetEnergyHandler,
		get_infection: GetInfectionHandler, get_host: GetHostHandler, get_attitude: GetAttitudeHandler,
) -> void:
	_places = places
	_has_resources = has_resources
	_get_energy = get_energy
	_get_infection = get_infection
	_get_host = get_host
	_get_attitude = get_attitude


func handle(option: PlaceOption) -> bool:
	return _places.current != null and _places.outcome == null and option in _places.current.type.options \
		and _has_resources.handle(option.resources) and _get_energy.handle(_places.visitor_id) >= option.energy \
		and (not _infects(option) or _get_infection.handle(_places.visitor_id) < InfectionRepository.MAXIMUM) \
		and (not option.needs_welcome or _is_welcome())


func _is_welcome() -> bool:
	var host := _get_host.handle(_places.current.type)
	return host == null or _get_attitude.handle(host, _places.visitor_id) != Attitude.Kind.HOSTILE


func _infects(option: PlaceOption) -> bool:
	return option.outcomes.any(func(outcome: PlaceOutcome) -> bool: return outcome.gift != null)
