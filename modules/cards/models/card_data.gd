class_name CardData
extends RefCounted
## Una carta en particular y el desgaste del objeto que la da. No sabe si se fabricó, se encontró o vino de entrada.

const WORN_DAMAGE := 2   # gastada, pega dividido esto

var type: CardType
var wear: WearData
var uses_left: int:
	get:
		return wear.uses_left


func _init(card_type: CardType, shared_wear: WearData = null) -> void:
	type = card_type
	wear = shared_wear if shared_wear != null else WearData.new(card_type.uses)


func is_worn_out() -> bool:
	return type.uses > 0 and uses_left == 0


## Se gastó y no hay forma de arreglarla.
func is_lost() -> bool:
	return is_worn_out() and type.repair_cost.is_empty()


func damage() -> int:
	return type.damage / WORN_DAMAGE if is_worn_out() else type.damage
