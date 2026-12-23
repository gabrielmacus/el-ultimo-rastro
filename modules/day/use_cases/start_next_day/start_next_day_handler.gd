class_name StartNextDayHandler
extends RefCounted
## Dormir, o caer en un encuentro, lleva al amanecer siguiente.

var _day: DayData


func _init(day: DayData) -> void:
	_day = day


func handle() -> void:
	_day.start_next()
	EventBus.publish(DayStartedEvent.new())
