class_name HealthRepository
extends RefCounted
## La vida de cada actor que puede salir lastimado, sea explorador o animal.

var _current: Dictionary[int, int] = {}
var _maximum: Dictionary[int, int] = {}


func add(actor_id: int, maximum: int) -> void:
	_current[actor_id] = maximum
	_maximum[actor_id] = maximum


func remove(actor_id: int) -> void:
	_current.erase(actor_id)
	_maximum.erase(actor_id)


func actors() -> Array[int]:
	return _current.keys()


func health_of(actor_id: int) -> int:
	return _current[actor_id]


func maximum_of(actor_id: int) -> int:
	return _maximum[actor_id]


func change_maximum(actor_id: int, amount: int) -> void:
	_maximum[actor_id] = maxi(1, _maximum[actor_id] + amount)
	_current[actor_id] = mini(_current[actor_id], _maximum[actor_id])


## Suma (o resta, si es negativo) sin pasarse de los topes. Devuelve si cambió algo.
func change(actor_id: int, amount: int) -> bool:
	var before := _current[actor_id]
	_current[actor_id] = clampi(before + amount, 0, _maximum[actor_id])
	return _current[actor_id] != before
