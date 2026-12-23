class_name EncounterEndedEvent
extends GameEvent
## Terminó el encuentro. Cada módulo aplica su parte: lo que se gana, lo que se pierde, el tiempo.

var result: EncounterResult.Kind
var explorer_id: int
var standing: Array[int] = []   # los animales que quedaron en pie
var ally_id := 0   # quien peleaba al lado del explorador, si sigue en pie
var are_rivals := false   # si los que quedaron se pelean entre ellos
var fallen: Array[AnimalType]
var minutes: int   # cuánto del día se fue


func _init(encounter: EncounterData, how: EncounterResult.Kind, spent_minutes: int = 0) -> void:
	result = how
	explorer_id = encounter.explorer_id
	for foe in encounter.foes:
		standing.append(foe.id)
		are_rivals = are_rivals or not encounter.rivals_of(foe).is_empty()
	ally_id = 0 if encounter.ally == null else encounter.ally.id
	fallen = encounter.fallen
	minutes = spent_minutes
