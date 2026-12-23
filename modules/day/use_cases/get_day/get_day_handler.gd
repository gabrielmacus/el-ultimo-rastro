class_name GetDayHandler
extends RefCounted
## Consulta: en qué momento del día estamos. La usan también otros módulos, solo para leer.

var _day: DayData


func _init(day: DayData) -> void:
	_day = day


func handle() -> DayData:
	return _day
