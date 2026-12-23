class_name GetOpinionHandler
extends RefCounted
## Consulta: lo que una tribu piensa de los exploradores, y por qué.

var _tribes: TribeRepository


func _init(tribes: TribeRepository) -> void:
	_tribes = tribes


func handle(tribe: TribeType) -> OpinionData:
	return _tribes.opinions.get_or_add(tribe, OpinionData.new())
