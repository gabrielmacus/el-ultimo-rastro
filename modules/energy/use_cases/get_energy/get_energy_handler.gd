class_name GetEnergyHandler
extends RefCounted
## Consulta: cuánta energía le queda a un explorador. La usan también otros módulos.

var _energy: EnergyRepository


func _init(energy: EnergyRepository) -> void:
	_energy = energy


func handle(explorer_id: int) -> int:
	return _energy.energy_of(explorer_id)
