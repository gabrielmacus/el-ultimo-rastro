class_name LanguageRepository
extends RefCounted
## Las palabras que existen, las que ya se entienden, y las conversaciones con cada tribu.

var words: Array[WordType] = []
var has_read_ruins := false

var _known: Array[WordType] = []
var _talks: Dictionary[int, TalkData] = {}   # por lugar


func word_for(meaning: ResourceType) -> WordType:
	for word in words:
		if word.meaning == meaning:
			return word
	return null


func knows(word: WordType) -> bool:
	return word in _known


func learn(word: WordType) -> void:
	_known.append(word)


func known_count() -> int:
	return _known.size()


func unknown() -> Array[WordType]:
	return words.filter(func(word: WordType) -> bool: return not knows(word))


func talk_at(place_id: int) -> TalkData:
	return _talks.get(place_id)


func start_talk(place_id: int, talk: TalkData) -> void:
	_talks[place_id] = talk
