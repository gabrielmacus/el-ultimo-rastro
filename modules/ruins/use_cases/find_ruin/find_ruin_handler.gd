class_name FindRuinHandler
extends RefCounted
## Consulta: la ruina donde está un explorador, o null si está afuera. La usan también las pantallas.

var _ruins: RuinRepository


func _init(ruins: RuinRepository) -> void:
	_ruins = ruins


func handle(explorer_id: int) -> RuinData:
	return _ruins.around(explorer_id)


## La ruina que hay en un lugar, o null.
func at(place: Vector2) -> RuinData:
	for ruin in _ruins.ruins:
		if ruin.bounds().has_point(place):
			return ruin
	return null


## Si algún explorador ya sabe dónde está la de esta zona.
func is_known() -> bool:
	return _ruins.ruins.any(func(ruin: RuinData) -> bool: return ruin.is_known)


func mechanism(id: int) -> MechanismData:
	return _ruins.mechanism(id)


func treasure(id: int) -> TreasureData:
	return _ruins.treasure(id)
