class_name RollRockHandler
extends RefCounted
## Suelta una piedra por un camino. Primero tiembla en su lugar, y no persigue a nadie: alcanza con correrse.

var _hazards: HazardRepository


func _init(hazards: HazardRepository) -> void:
	_hazards = hazards


func handle(type: HazardType, way: PackedVector2Array) -> void:
	var rock := _hazards.add(type, way[0])
	rock.way = way
	EventBus.publish(RockSetOffEvent.new(rock))
