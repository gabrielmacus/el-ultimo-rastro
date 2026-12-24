class_name LearnRuleHandler
extends RefCounted
## Se aprende probando: la primera vez que una carta se juega en su momento, su regla queda sabida contra cualquiera.

var _learned: LearnedRuleRepository


func _init(learned: LearnedRuleRepository) -> void:
	_learned = learned


func handle(event: CardPlayedEvent) -> void:
	if event.is_counter and _learned.add(event.explorer_id, event.card.type.id):
		EventBus.publish(RuleLearnedEvent.new(event.explorer_id, event.card.type))
