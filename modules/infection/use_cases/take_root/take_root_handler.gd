class_name TakeRootHandler
extends RefCounted
## Cada caída le da un paso a la infección. Si ya no le quedaban, el explorador echa raíces ahí mismo, como los que se ven en el camino.

var _infections: InfectionRepository


func _init(infections: InfectionRepository) -> void:
	_infections = infections


func handle(explorer_id: int) -> void:
	if _infections.level_of(explorer_id) < InfectionRepository.MAXIMUM:
		_infections.grow(explorer_id, null)
		EventBus.publish(InfectionSpreadEvent.new(
			explorer_id, _infections.level_of(explorer_id), _infections.cost_of(explorer_id), null))
		return
	_infections.root(explorer_id)
	EventBus.publish(RootedEvent.new(explorer_id))
