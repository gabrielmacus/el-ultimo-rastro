class_name ChangeByChoiceHandler
extends RefCounted
## Lo que se hace en un lugar cansa, y a veces descansa.

var _energy: EnergyRepository


func _init(energy: EnergyRepository) -> void:
	_energy = energy


func handle(event: OptionChosenEvent) -> void:
	if _energy.change(event.explorer_id, event.outcome.energy - event.option.energy):
		EventBus.publish(EnergyChangedEvent.new(event.explorer_id, _energy.energy_of(event.explorer_id)))
