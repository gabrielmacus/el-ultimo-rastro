class_name StartTalkHandler
extends RefCounted
## Hablar con una tribu. La primera vez eligen qué van a ofrecer; después siguen donde se quedaron.

const OFFERS := 3

var _language: LanguageRepository
var _random: RandomNumberGenerator


func _init(language: LanguageRepository, random: RandomNumberGenerator) -> void:
	_language = language
	_random = random


func handle(place_id: int, trades: Array[TradeType]) -> TalkData:
	if _language.talk_at(place_id) == null:
		_language.start_talk(place_id, TalkData.new(_choose(trades)))
	return _language.talk_at(place_id)


# Uno se puede hacer sin saber nada, y otro muestra para qué sirve aprender
func _choose(trades: Array[TradeType]) -> Array[TradeType]:
	var chosen: Array[TradeType] = []
	var left := trades.duplicate()
	_move_one(left.filter(func(trade: TradeType) -> bool: return trade.words_needed == 0), left, chosen)
	_move_one(left.filter(func(trade: TradeType) -> bool: return trade.words_needed > 0), left, chosen)
	while chosen.size() < OFFERS and not left.is_empty():
		_move_one(left, left, chosen)
	chosen.sort_custom(func(a: TradeType, b: TradeType) -> bool: return a.words_needed < b.words_needed)
	return chosen


func _move_one(from: Array[TradeType], left: Array[TradeType], chosen: Array[TradeType]) -> void:
	if from.is_empty():
		return
	var trade := from[_random.randi_range(0, from.size() - 1)]
	chosen.append(trade)
	left.erase(trade)
