class_name SleepHandler
extends RefCounted
## Dormir hasta la mañana siguiente. Al despertar se sale del campamento, que queda armado.

var _camp: CampData
var _can_sleep: CanSleepHandler


func _init(camp: CampData, can_sleep: CanSleepHandler) -> void:
	_camp = camp
	_can_sleep = can_sleep


func handle() -> void:
	if not _camp.is_inside or not _can_sleep.handle():
		return
	_camp.is_inside = false
	EventBus.publish(SleptEvent.new(_camp.energy_from_sleeping()))
	EventBus.publish(CampLeftEvent.new())
