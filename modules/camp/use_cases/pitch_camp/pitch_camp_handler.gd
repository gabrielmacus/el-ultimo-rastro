class_name PitchCampHandler
extends RefCounted
## Armar el campamento, a cualquier hora. Lleva tiempo pero no energía, y si no alcanza para la fogata se arma
## igual, sin fuego: así nadie queda trabado.

var _camp: CampData
var _can_pitch: CanPitchHandler
var _has_resources: HasResourcesHandler


func _init(camp: CampData, can_pitch: CanPitchHandler, has_resources: HasResourcesHandler) -> void:
	_camp = camp
	_can_pitch = can_pitch
	_has_resources = has_resources


func handle(explorer_id: int, position: Vector2, type: CampType) -> void:
	if not _can_pitch.handle(explorer_id, position):
		return
	_camp.type = type
	_camp.position = position
	_camp.has_fire = false
	_camp.is_inside = true
	EventBus.publish(CampPitchedEvent.new(position, type.pitch_minutes))
	# Después de que pase el tiempo: si amaneció mientras se armaba, la fogata es la del día nuevo
	if _has_resources.handle(type.fire_cost):
		_camp.has_fire = true
		EventBus.publish(FireLitEvent.new(type.fire_cost))
	EventBus.publish(CampEnteredEvent.new())
