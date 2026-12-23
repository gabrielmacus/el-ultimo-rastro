class_name RepairCardHandler
extends RefCounted
## Dejar como nuevo el objeto de una carta, y con él todas las cartas que da.

var _can_repair: CanRepairHandler


func _init(can_repair: CanRepairHandler) -> void:
	_can_repair = can_repair


func handle(explorer_id: int, card: CardData) -> void:
	if not _can_repair.handle(card):
		return
	card.wear.uses_left = card.type.uses
	EventBus.publish(CardRepairedEvent.new(explorer_id, card.type))
