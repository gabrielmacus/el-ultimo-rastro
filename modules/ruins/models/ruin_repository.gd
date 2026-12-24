class_name RuinRepository
extends RefCounted
## Las ruinas de esta zona que se recorren por dentro.

var ruins: Array[RuinData] = []
var explorers: Array[int] = []


## La ruina donde está un explorador, o null si está afuera.
func around(explorer_id: int) -> RuinData:
	for ruin in ruins:
		if explorer_id in ruin.inside:
			return ruin
	return null


func treasure(id: int) -> TreasureData:
	for ruin in ruins:
		for one in ruin.treasures:
			if one.id == id:
				return one
	return null
