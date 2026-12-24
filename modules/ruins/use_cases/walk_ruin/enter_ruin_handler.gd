class_name EnterRuinHandler
extends RefCounted
## Un explorador apareció adentro de una ruina, por la puerta o porque cedió el piso.

var _ruins: RuinRepository


func _init(ruins: RuinRepository) -> void:
	_ruins = ruins


func handle(event: ActorSentEvent) -> void:
	for ruin in _ruins.ruins:
		if event.actor_id in _ruins.explorers and ruin.bounds().has_point(event.position) and event.actor_id not in ruin.inside:
			ruin.inside.append(event.actor_id)
			ruin.rolls_in = ruin.type.rolls_every
			EventBus.publish(RuinEnteredEvent.new(event.actor_id, ruin))
