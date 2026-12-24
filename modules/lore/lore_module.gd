class_name LoreModule
extends RefCounted
## Registro del módulo: lo que las tribus le enseñan al explorador. Va antes que los que preguntan si ya lo sabe.

static var knows: KnowsLoreHandler

static var _learn: LearnLoreHandler


static func register() -> void:
	var lores := LoreRepository.new()
	knows = KnowsLoreHandler.new(lores)
	_learn = LearnLoreHandler.new(lores)
	EventBus.subscribe(OptionChosenEvent, _learn.handle)
