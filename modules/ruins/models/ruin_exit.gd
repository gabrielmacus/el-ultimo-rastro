class_name RuinExit
extends RefCounted
## Cómo se sale de una ruina: caminando, con lo que se sacó, o a la rastra y sin nada.

const STEP_OUT := Vector2(0.95, 0.95)   # metros desde la entrada hasta donde aparece


## Con las manos vacías se puede volver a entrar. Al salir con algo, la entrada se viene abajo.
## `is_elsewhere`: ya despertó en otro lado.
static func leave(explorer_id: int, ruin: RuinData, is_hurt: bool, is_elsewhere := false) -> void:
	var resources: Dictionary[ResourceType, int] = {}
	var cards: Array[CardType] = []
	for treasure in ruin.carried:
		if is_hurt:
			treasure.is_taken = false   # quedó donde estaba
			continue
		cards.append_array(treasure.type.cards)
		for resource in treasure.type.resources:
			resources[resource] = resources.get(resource, 0) + treasure.type.resources[resource]
	var shuts := not ruin.carried.is_empty() and not is_hurt
	ruin.carried.clear()
	ruin.inside.erase(explorer_id)
	if not is_elsewhere:
		EventBus.publish(ActorSentEvent.new(explorer_id, ruin.door + STEP_OUT))
	EventBus.publish(RuinLeftEvent.new(explorer_id, ruin, resources, cards, is_hurt))
	if shuts:
		ruin.is_shut = true
		EventBus.publish(RuinShutEvent.new(ruin))
