class_name LetGoHandler
extends RefCounted
## Las raíces lo sueltan para que repita la zona: la infección baja un paso, así la próxima caída avisa y no vuelve a ser la última.

var _infections: InfectionRepository


func _init(infections: InfectionRepository) -> void:
	_infections = infections


func handle(_event: ZoneRepeatedEvent) -> void:
	for explorer_id in _infections.explorers():
		if not _infections.is_rooted(explorer_id):
			continue
		_infections.unroot(explorer_id)
		var returned := _infections.cost_of(explorer_id)
		var gift := _infections.recede(explorer_id)
		EventBus.publish(InfectionRecededEvent.new(explorer_id, _infections.level_of(explorer_id), returned, gift))
