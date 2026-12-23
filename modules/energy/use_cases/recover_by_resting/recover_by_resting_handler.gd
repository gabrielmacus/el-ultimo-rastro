class_name RecoverByRestingHandler
extends RefCounted
## Dormir o descansar le devuelve energía a todo el grupo.

var _energy: EnergyRepository


func _init(energy: EnergyRepository) -> void:
	_energy = energy


func handle(recovered: int) -> void:
	for explorer_id in _energy.explorers():
		if _energy.change(explorer_id, recovered):
			EventBus.publish(EnergyChangedEvent.new(explorer_id, _energy.energy_of(explorer_id)))
