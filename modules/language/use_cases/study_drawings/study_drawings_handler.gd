class_name StudyDrawingsHandler
extends RefCounted
## Los dibujos de una ruina, o alguien de una tribu, enseñan algunas palabras que todavía no se sabían.

var _language: LanguageRepository
var _learn_word: LearnWordHandler
var _random: RandomNumberGenerator


func _init(language: LanguageRepository, learn_word: LearnWordHandler, random: RandomNumberGenerator) -> void:
	_language = language
	_learn_word = learn_word
	_random = random


func handle(event: OptionChosenEvent) -> void:
	if event.outcome.shows_writing:
		_language.has_read_ruins = true
	for i in event.outcome.teaches:
		var left := _language.unknown()
		if not left.is_empty():
			_learn_word.handle(left[_random.randi_range(0, left.size() - 1)])
