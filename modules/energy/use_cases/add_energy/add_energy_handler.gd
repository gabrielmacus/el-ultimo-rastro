class_name AddEnergyHandler
extends RefCounted
## Cada explorador que entra empieza descansado.

var _energy: EnergyRepository


func _init(energy: EnergyRepository) -> void:
	_energy = energy


func handle(event: ExplorerJoinedEvent) -> void:
	_energy.add(event.explorer_id)
