class_name FollowRockHandler
extends RefCounted
## La ruina sabe por dónde va la piedra que soltó.

var _ruins: RuinRepository


func _init(ruins: RuinRepository) -> void:
	_ruins = ruins


func handle(event: RockSetOffEvent) -> void:
	for ruin in _ruins.ruins:
		if ruin.bounds().has_point(event.hazard.position):
			ruin.rock = event.hazard
