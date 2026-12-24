class_name GetAttitudeHandler
extends RefCounted
## Consulta: cómo recibe una tribu a un explorador. Suma la primera impresión y lo que fue haciendo.

const SHOWS := 2   # desde cuánta infección se le nota

var _tribes: TribeRepository
var _get_opinion: GetOpinionHandler
var _get_infection: GetInfectionHandler


func _init(tribes: TribeRepository, get_opinion: GetOpinionHandler, get_infection: GetInfectionHandler) -> void:
	_tribes = tribes
	_get_opinion = get_opinion
	_get_infection = get_infection


func handle(tribe: TribeType, explorer_id: int) -> Attitude.Kind:
	return Attitude.of(opinion(tribe, explorer_id))


## Cómo lo recibe uno en particular, que puede saber algo que los suyos no.
func of_person(id: int, explorer_id: int) -> Attitude.Kind:
	var tribe := _tribes.tribe_of(id)
	return Attitude.Kind.NEUTRAL if tribe == null else Attitude.of(opinion(tribe, explorer_id) + _tribes.grudge(id))


## Lo mismo, contando lo que sepa ese con quien está hablando.
func of_host(tribe: TribeType, explorer_id: int) -> Attitude.Kind:
	if _tribes.tribe_of(_tribes.with) == tribe:
		return of_person(_tribes.with, explorer_id)
	return handle(tribe, explorer_id)


func opinion(tribe: TribeType, explorer_id: int) -> int:
	return Attitude.at_first(tribe.bond, _get_infection.handle(explorer_id) >= SHOWS) + _get_opinion.handle(tribe).trust
