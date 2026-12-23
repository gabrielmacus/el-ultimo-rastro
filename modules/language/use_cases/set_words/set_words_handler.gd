class_name SetWordsHandler
extends RefCounted
## La pantalla avisa qué palabras hay.

var _language: LanguageRepository


func _init(language: LanguageRepository) -> void:
	_language = language


func handle(words: Array[WordType]) -> void:
	_language.words = words
