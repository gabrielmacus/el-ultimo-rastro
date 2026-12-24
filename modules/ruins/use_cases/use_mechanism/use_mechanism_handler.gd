class_name UseMechanismHandler
extends RefCounted
## Bajar una palanca o empujar la columna. La palanca con el signo de lo que está dibujado en el piso frena las paredes; otra las
## apura. La columna queda atravesada, y las traba cuando llegan.

const HURRY := 1.25   # cuánto más rápido van con cada palanca equivocada
const LURCH := 0.2   # metros que pegan de golpe

var _ruins: RuinRepository


func _init(ruins: RuinRepository) -> void:
	_ruins = ruins


func handle(event: TargetUsedEvent) -> void:
	if event.target.kind != OfferMechanismsHandler.KIND:
		return
	var ruin := _ruins.around(event.explorer_id)
	var mechanism := _ruins.mechanism(event.target.id)
	if ruin == null or mechanism == null or ruin.chamber.state != ChamberData.State.CLOSING \
			or not OfferMechanismsHandler.is_free(ruin.chamber, mechanism):
		return
	mechanism.is_used = true
	if not mechanism.is_column() and not mechanism.is_right:
		ruin.chamber.hurry *= HURRY
		ruin.chamber.waits = 0
		ruin.chamber.lurch = LURCH
	EventBus.publish(MechanismUsedEvent.new(event.explorer_id, ruin, mechanism))
	if mechanism.is_right:
		RunChamberHandler.let_go(ruin, ChamberData.State.OPENING)
