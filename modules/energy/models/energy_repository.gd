class_name EnergyRepository
extends RefCounted
## Las fuerzas de cada explorador, por su identificador.

const MAXIMUM := 100

var _current: Dictionary[int, int] = {}


func add(explorer_id: int) -> void:
	_current[explorer_id] = MAXIMUM


func explorers() -> Array[int]:
	return _current.keys()


func energy_of(explorer_id: int) -> int:
	return _current[explorer_id]


## Suma (o resta, si es negativo) sin pasarse de los topes. Devuelve si cambió algo.
func change(explorer_id: int, amount: int) -> bool:
	var before := _current[explorer_id]
	_current[explorer_id] = clampi(before + amount, 0, MAXIMUM)
	return _current[explorer_id] != before
