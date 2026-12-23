class_name KnowsWordHandler
extends RefCounted
## Consulta: si ya se entiende una palabra.

var _language: LanguageRepository


func _init(language: LanguageRepository) -> void:
	_language = language


func handle(word: WordType) -> bool:
	return _language.knows(word)
