class_name GetAttitudeHandler
extends RefCounted
## Consulta: cómo recibe una tribu a un explorador. Suma la primera impresión y lo que fue haciendo.

const SHOWS := 2   # desde cuánta infección se le nota

var _get_opinion: GetOpinionHandler
var _get_infection: GetInfectionHandler


func _init(get_opinion: GetOpinionHandler, get_infection: GetInfectionHandler) -> void:
	_get_opinion = get_opinion
	_get_infection = get_infection


func handle(tribe: TribeType, explorer_id: int) -> Attitude.Kind:
	return Attitude.of(opinion(tribe, explorer_id))


func opinion(tribe: TribeType, explorer_id: int) -> int:
	return Attitude.at_first(tribe.bond, _get_infection.handle(explorer_id) >= SHOWS) + _get_opinion.handle(tribe).trust
