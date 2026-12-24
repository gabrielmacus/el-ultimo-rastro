class_name StatusSet
extends RefCounted
## Los estados que tiene encima alguien en una pelea, y cuánto de cada uno.

var _amounts: Dictionary[StatusType, int] = {}


func add(type: StatusType, amount: int) -> void:
	_amounts[type] = amount_of(type) + amount


func amount_of(type: StatusType) -> int:
	return _amounts.get(type, 0)


func types() -> Array[StatusType]:
	return _amounts.keys()


## Cuánto pega quien los tiene, con un golpe de este tamaño.
func hit(damage: int) -> int:
	for type in _amounts:
		if type.powers_next_hit or type.powers_every_hit:
			damage += _amounts[type]
	for type in _amounts:
		damage = damage * type.hit_percent / 100
	return damage


func can_hit() -> bool:
	return _amounts.keys().all(func(type: StatusType) -> bool: return type.hit_percent > 0)


func actions_lost() -> int:
	var lost := 0
	for type in _amounts:
		lost += type.actions_lost
	return lost


func turns_away() -> bool:
	return _amounts.keys().any(func(type: StatusType) -> bool: return type.turns_away)


func drain() -> int:
	var lost := 0
	for type in _amounts:
		if type.drains:
			lost += _amounts[type]
	return lost


## Ya pegó, o perdió su oportunidad.
func spend_power() -> void:
	for type in types():
		if type.powers_next_hit:
			_amounts.erase(type)


func pass_turn() -> void:
	for type in types():
		if type.lasts_turns:
			_amounts[type] -= 1
			if _amounts[type] <= 0:
				_amounts.erase(type)
