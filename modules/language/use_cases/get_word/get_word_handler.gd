class_name GetWordHandler
extends RefCounted
## Consulta: cómo se dice una cosa. Null si las tribus no tienen palabra para eso.

var _language: LanguageRepository


func _init(language: LanguageRepository) -> void:
	_language = language


func handle(meaning: ResourceType) -> WordType:
	return _language.word_for(meaning)
