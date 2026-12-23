class_name LearnWordHandler
extends RefCounted
## Entender una palabra, por haber visto qué nombraba.

var _language: LanguageRepository


func _init(language: LanguageRepository) -> void:
	_language = language


func handle(word: WordType) -> void:
	if word == null or _language.knows(word):
		return
	_language.learn(word)
	EventBus.publish(WordLearnedEvent.new(word))
