class_name PutOutFireHandler
extends RefCounted
## La fogata dura hasta el amanecer: quedarse otra noche cuesta encenderla de nuevo.

var _camp: CampData


func _init(camp: CampData) -> void:
	_camp = camp


func handle(_event: DayStartedEvent) -> void:
	if not _camp.has_fire:
		return
	_camp.has_fire = false
	EventBus.publish(FireWentOutEvent.new())
