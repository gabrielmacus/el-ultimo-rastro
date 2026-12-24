class_name OfferTreasuresHandler
extends RefCounted
## Consulta: lo que se puede sacar desde donde está parado un explorador. Lo ofrece para la tecla de acción.

const KIND := &"treasure"
const REACH := 1.5   # metros

var _ruins: RuinRepository


func _init(ruins: RuinRepository) -> void:
	_ruins = ruins


func handle(position: Vector2) -> Array[TargetData]:
	var found: Array[TargetData] = []
	for ruin in _ruins.ruins:
		for treasure in ruin.treasures:
			if not treasure.is_taken and treasure.position.distance_to(position) <= REACH:
				found.append(TargetData.new(KIND, treasure.id, treasure.position))
	return found
