class_name RecoverByEatingHandler
extends RefCounted
## Comer le devuelve un poco de energía a quien comió.

var _energy: EnergyRepository


func _init(energy: EnergyRepository) -> void:
	_energy = energy


func handle(explorer_id: int, food: ResourceType) -> void:
	if _energy.change(explorer_id, food.energy_when_used):
		EventBus.publish(EnergyChangedEvent.new(explorer_id, _energy.energy_of(explorer_id)))
