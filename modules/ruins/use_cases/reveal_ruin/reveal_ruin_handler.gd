class_name RevealRuinHandler
extends RefCounted
## Alguien le muestra a un explorador por dónde se llega a la ruina de la zona.

var _ruins: RuinRepository


func _init(ruins: RuinRepository) -> void:
	_ruins = ruins


func handle(event: OptionChosenEvent) -> void:
	if not event.outcome.shows_ruin:
		return
	for ruin in _ruins.ruins:
		ruin.is_known = true
		EventBus.publish(RuinRevealedEvent.new(event.explorer_id, ruin))
