class_name TargetUsedEvent
extends GameEvent
## El explorador usa algo. Lo atiende el módulo que lo ofreció, mirando `kind`.

var explorer_id: int
var target: TargetData


func _init(explorer: int, used: TargetData) -> void:
	explorer_id = explorer
	target = used
