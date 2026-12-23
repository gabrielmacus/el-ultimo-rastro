class_name PlayerSprite
extends WalkerSprite
## El explorador: gira según lo que avisan las reglas, y lleva encima las raíces de la infección.

var actor_id: int

var _roots := InfectionRoots.new()


func _ready() -> void:
	super()
	add_child(_roots)
	EventBus.subscribe(ActorTurnedEvent, _on_turned)
	EventBus.subscribe(InfectionSpreadEvent, _on_infection_spread)
	EventBus.subscribe(InfectionRecededEvent, _on_infection_receded)


func _exit_tree() -> void:
	EventBus.unsubscribe(ActorTurnedEvent, _on_turned)
	EventBus.unsubscribe(InfectionSpreadEvent, _on_infection_spread)
	EventBus.unsubscribe(InfectionRecededEvent, _on_infection_receded)


func _on_turned(event: ActorTurnedEvent) -> void:
	if event.actor_id == actor_id:
		face(event.facing)


func _on_infection_spread(event: InfectionSpreadEvent) -> void:
	if event.explorer_id == actor_id:
		_roots.level = event.level


func _on_infection_receded(event: InfectionRecededEvent) -> void:
	if event.explorer_id == actor_id:
		_roots.level = event.level
