class_name CanRepairHandler
extends RefCounted
## Consulta: si se puede arreglar el objeto de una carta. En el campamento, si está usado y alcanzan los recursos.

var _is_camping: IsCampingHandler
var _has_resources: HasResourcesHandler


func _init(is_camping: IsCampingHandler, has_resources: HasResourcesHandler) -> void:
	_is_camping = is_camping
	_has_resources = has_resources


func handle(card: CardData) -> bool:
	return not card.type.repair_cost.is_empty() and card.uses_left < card.type.uses \
		and _is_camping.handle() and _has_resources.handle(card.type.repair_cost)
