class_name CanSleepHandler
extends RefCounted
## Consulta: si ya se puede dormir. Recién desde que atardece, para que nadie saltee el día.

var _get_day: GetDayHandler


func _init(get_day: GetDayHandler) -> void:
	_get_day = get_day


func handle() -> bool:
	return _get_day.handle().phase() in [DayPhase.Kind.DUSK, DayPhase.Kind.NIGHT]
