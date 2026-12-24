class_name OfferMechanismsHandler
extends RefCounted
## Consulta: las palancas y la columna que hay al alcance, mientras las paredes se cierran y todavía no las taparon.

const KIND := &"mechanism"
const REACH := 1.4   # metros

var _ruins: RuinRepository


func _init(ruins: RuinRepository) -> void:
	_ruins = ruins


func handle(position: Vector2) -> Array[TargetData]:
	var found: Array[TargetData] = []
	for ruin in _ruins.ruins:
		if ruin.chamber == null or ruin.chamber.state != ChamberData.State.CLOSING:
			continue
		for mechanism in ruin.chamber.mechanisms:
			if is_free(ruin.chamber, mechanism) and mechanism.position.distance_to(position) <= REACH:
				found.append(TargetData.new(KIND, mechanism.id, mechanism.position))
	return found


## Si no se usó y las paredes no la alcanzaron.
static func is_free(chamber: ChamberData, mechanism: MechanismData) -> bool:
	return not mechanism.is_used and absf(chamber.local(mechanism.position).x) + 0.3 < chamber.half
