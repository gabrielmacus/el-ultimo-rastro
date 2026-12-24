class_name TargetsModule
extends RefCounted
## Registro del módulo: qué se usa con la tecla de acción. Va después de ActorsModule y antes de los que ofrecen algo
## para usar, que se anotan con `add_offer` y escuchan TargetUsedEvent.

static var add_offer: AddOfferHandler
static var choose_target: ChooseTargetHandler
static var use_target: UseTargetHandler


static func register() -> void:
	var board := TargetBoard.new()
	add_offer = AddOfferHandler.new(board)
	choose_target = ChooseTargetHandler.new(board, ActorsModule.get_position, ActorsModule.get_facing)
	use_target = UseTargetHandler.new(board)
