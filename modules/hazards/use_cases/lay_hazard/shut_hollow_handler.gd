class_name ShutHollowHandler
extends RefCounted
## Lo hueco que había abajo se llenó de escombros: por esos pozos ya no se baja, y los que estaban tapados se hundieron.

var _hazards: HazardRepository


func _init(hazards: HazardRepository) -> void:
	_hazards = hazards


## `within` es lo que se derrumbó, en metros.
func handle(within: Rect2) -> void:
	for hazard: HazardData in _hazards.hazards.duplicate():
		if hazard.leads_to != HazardData.NOWHERE and within.has_point(hazard.leads_to):
			hazard.leads_to = HazardData.NOWHERE
			hazard.is_filled = true
			_hazards.hazards.erase(hazard)
