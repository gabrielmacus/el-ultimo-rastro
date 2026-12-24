class_name RuinShutEvent
extends GameEvent
## La entrada de una ruina se vino abajo: no se vuelve a entrar.

var ruin: RuinData


func _init(what: RuinData) -> void:
	ruin = what
