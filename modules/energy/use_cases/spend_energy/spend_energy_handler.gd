class_name SpendEnergyHandler
extends RefCounted
## Juntar algo cansa a quien lo juntó.

var _energy: EnergyRepository


func _init(energy: EnergyRepository) -> void:
	_energy = energy


func handle(event: ResourceGatheredEvent) -> void:
	if _energy.change(event.explorer_id, -event.energy_cost):
		EventBus.publish(EnergyChangedEvent.new(event.explorer_id, _energy.energy_of(event.explorer_id)))
