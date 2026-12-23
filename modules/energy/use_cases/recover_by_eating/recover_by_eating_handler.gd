class_name RecoverByEatingHandler
extends RefCounted
## Comer le devuelve un poco de energía a quien comió.

var _energy: EnergyRepository


func _init(energy: EnergyRepository) -> void:
	_energy = energy


func handle(event: ItemUsedEvent) -> void:
	if _energy.change(event.explorer_id, event.item.energy_when_used):
		EventBus.publish(EnergyChangedEvent.new(event.explorer_id, _energy.energy_of(event.explorer_id)))
