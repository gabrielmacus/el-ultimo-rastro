class_name CanTradeHandler
extends RefCounted
## Consulta: si una tribu está dispuesta a hacer un intercambio. Los mejores, solo con quien los entiende un poco.

var _language: LanguageRepository


func _init(language: LanguageRepository) -> void:
	_language = language


func handle(talk: TalkData, trade: TradeType) -> bool:
	return talk.patience > 0 and trade in talk.trades and _language.known_count() >= trade.words_needed
