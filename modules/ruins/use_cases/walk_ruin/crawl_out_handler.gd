class_name CrawlOutHandler
extends RefCounted
## Un peligro nunca tumba al explorador: si adentro de una ruina lo deja en las últimas, se arrastra afuera.

const LAST := 1   # vida

var _ruins: RuinRepository
var _get_health: GetHealthHandler


func _init(ruins: RuinRepository, get_health: GetHealthHandler) -> void:
	_ruins = ruins
	_get_health = get_health


func handle(event: ActorStruckEvent) -> void:
	var ruin := _ruins.around(event.actor_id)
	if ruin != null and _get_health.handle(event.actor_id) <= LAST:
		RuinExit.leave(event.actor_id, ruin, true)
