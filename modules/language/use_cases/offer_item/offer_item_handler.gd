class_name OfferItemHandler
extends RefCounted
## Mostrarles algo que se lleva, creyendo que es lo que piden. Si es, se aprende la palabra. Si no, pierden paciencia.

var _can_trade: CanTradeHandler
var _has_resources: HasResourcesHandler
var _get_word: GetWordHandler
var _learn_word: LearnWordHandler


func _init(
		can_trade: CanTradeHandler, has_resources: HasResourcesHandler, get_word: GetWordHandler,
		learn_word: LearnWordHandler,
) -> void:
	_can_trade = can_trade
	_has_resources = has_resources
	_get_word = get_word
	_learn_word = learn_word


func handle(explorer_id: int, talk: TalkData, trade: TradeType, item: ResourceType) -> void:
	if not _can_trade.handle(talk, trade) or not _has_resources.handle({item: 1}):
		return
	if item != trade.asks:
		talk.patience -= 1
		EventBus.publish(ItemOfferedEvent.new(explorer_id, trade, TradeAnswer.Kind.REFUSED))
		return
	_learn_word.handle(_get_word.handle(item))
	if not _has_resources.handle({item: trade.amount}):
		EventBus.publish(ItemOfferedEvent.new(explorer_id, trade, TradeAnswer.Kind.NOT_ENOUGH))
		return
	talk.trades.erase(trade)
	for given in trade.resources:
		_learn_word.handle(_get_word.handle(given))
	EventBus.publish(ItemOfferedEvent.new(explorer_id, trade, TradeAnswer.Kind.ACCEPTED))
