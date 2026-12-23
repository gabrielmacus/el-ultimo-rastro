class_name HasReadRuinsHandler
extends RefCounted
## Consulta: si ya se vio lo que está escrito en las ruinas.

var _language: LanguageRepository


func _init(language: LanguageRepository) -> void:
	_language = language


func handle() -> bool:
	return _language.has_read_ruins
