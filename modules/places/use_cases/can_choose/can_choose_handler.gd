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
var _find_ruin: FindRuinHandler
var _get_guards: GetGuardsHandler
var _get_opinion: GetOpinionHandler
var _get_day: GetDayHandler


func _init(
		places: PlaceRepository, has_resources: HasResourcesHandler, get_energy: GetEnergyHandler,
		get_infection: GetInfectionHandler, get_host: GetHostHandler, get_attitude: GetAttitudeHandler,
		find_ruin: FindRuinHandler, get_guards: GetGuardsHandler, get_opinion: GetOpinionHandler, get_day: GetDayHandler,
) -> void:
	_places = places
	_has_resources = has_resources
	_get_energy = get_energy
	_get_infection = get_infection
	_get_host = get_host
	_get_attitude = get_attitude
	_find_ruin = find_ruin
	_get_guards = get_guards
	_get_opinion = get_opinion
	_get_day = get_day


func handle(option: PlaceOption) -> bool:
	return _places.current != null and _places.outcome == null and option in _places.current.type.options \
		and _has_resources.handle(option.resources) and _get_energy.handle(_places.visitor_id) >= option.energy \
		and (not _infects(option) or _get_infection.handle(_places.visitor_id) < InfectionRepository.MAXIMUM) \
		and (not option.needs_ruin or _find_ruin.is_known()) and _attitude() >= option.least and _attitude() <= option.most \
		and (option.earned == 0 or _trust() >= option.earned) and _is_the_moment(option) \
		and _is_left(option)


## Si vale la pena mostrarla: lo que es solo para los de la familia, o ya no va con un amigo, no se ve.
func is_offered(option: PlaceOption) -> bool:
	return _is_the_moment(option) and _is_left(option) and _attitude() <= option.most and (option.least < Attitude.Kind.KIN or _attitude() >= option.least)


## Si donde está hay alguien vigilando.
func is_watched() -> bool:
	return _places.current != null and _places.current.type.is_guarded and not _get_guards.handle().is_empty()


# Quién vigila y qué hora es
func _is_the_moment(option: PlaceOption) -> bool:
	var is_night := _get_day.handle().phase() == DayPhase.Kind.NIGHT
	return (option.watch == PlaceOption.Watch.ANY or is_watched() == (option.watch == PlaceOption.Watch.WATCHED)) \
		and (option.hour == PlaceOption.Hour.ANY or is_night == (option.hour == PlaceOption.Hour.NIGHT))


# Lo que ya se hizo ahí no se repite, y algunas cosas dependen de lo que recuerdan
func _is_left(option: PlaceOption) -> bool:
	return (not _places.current.type.is_lived_in or option not in _places.current.done) \
		and (option.after == &"" or option.after in _places.remembered) \
		and (option.unless == &"" or option.unless not in _places.remembered)


func _trust() -> int:
	var host := _get_host.handle(_places.current.type)
	return 0 if host == null else _get_opinion.handle(host).trust


# Si no hay nadie, no hay quien se oponga
func _attitude() -> Attitude.Kind:
	var host := _get_host.handle(_places.current.type)
	return Attitude.Kind.NEUTRAL if host == null else _get_attitude.of_host(host, _places.visitor_id)


func _infects(option: PlaceOption) -> bool:
	return option.outcomes.any(func(outcome: PlaceOutcome) -> bool: return outcome.gift != null)
