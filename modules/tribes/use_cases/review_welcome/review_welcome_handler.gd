class_name ReviewWelcomeHandler
extends RefCounted
## Algo cambió en lo que las tribus miran de un explorador: las que cambian de opinión lo avisan, y su gente lo recibe
## distinto desde ahora.

var _tribes: TribeRepository
var _get_opinion: GetOpinionHandler
var _get_attitude: GetAttitudeHandler


func _init(tribes: TribeRepository, get_opinion: GetOpinionHandler, get_attitude: GetAttitudeHandler) -> void:
	_tribes = tribes
	_get_opinion = get_opinion
	_get_attitude = get_attitude


func handle(explorer_id: int, deed: Deed.Kind) -> void:
	for tribe in _tribes.opinions:
		var known := _get_opinion.handle(tribe)
		var before := known.opinion
		known.opinion = _get_attitude.opinion(tribe, explorer_id)
		if known.opinion == before:
			continue
		known.last_deed = deed
		known.last_change = known.opinion - before
		for id in _tribes.of(tribe):
			tell_one(id, explorer_id)
		EventBus.publish(OpinionChangedEvent.new(tribe, deed, before, known.opinion))


## Uno solo cambió de opinión.
func tell_one(id: int, explorer_id: int) -> void:
	EventBus.publish(WelcomeChangedEvent.new([id] as Array[int], _get_attitude.of_person(id, explorer_id)))


## La primera impresión, cuando todavía no hay nada que avisar.
func meet(tribe: TribeType, explorer_id: int) -> void:
	_get_opinion.handle(tribe).opinion = _get_attitude.opinion(tribe, explorer_id)
