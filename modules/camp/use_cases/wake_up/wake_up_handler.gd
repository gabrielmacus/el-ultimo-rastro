class_name WakeUpHandler
extends RefCounted
## Perder un encuentro, o no aguantar una caída, no termina la partida: se despierta en el último lugar seguro.

var _camp: CampData


func _init(camp: CampData) -> void:
	_camp = camp


func handle(event: EncounterEndedEvent) -> void:
	if event.result == EncounterResult.Kind.LOST:
		EventBus.publish(WokeUpEvent.new(_camp.position))


func after_falling(_event: ExplorerBeatenEvent) -> void:
	EventBus.publish(WokeUpEvent.new(_camp.position))
