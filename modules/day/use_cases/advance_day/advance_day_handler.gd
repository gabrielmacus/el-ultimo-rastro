class_name AdvanceDayHandler
extends RefCounted
## Pasan minutos del juego: solos mientras se camina, y de golpe con cada trabajo o descanso. Si la noche termina
## sin que nadie duerma, amanece igual y nadie recupera nada.

var _day: DayData


func _init(day: DayData) -> void:
	_day = day


func handle(minutes: float) -> void:
	var before := _day.number()
	_day.minutes += minutes
	if _day.number() != before:
		EventBus.publish(DayStartedEvent.new())
