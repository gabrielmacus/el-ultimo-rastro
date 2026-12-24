class_name LanguageModule
extends RefCounted
## Registro del módulo: el idioma de las tribus, que se aprende intercambiando y mirando dibujos. Va después de
## GatheringModule: le pregunta qué se lleva.

static var set_words: SetWordsHandler
static var get_word: GetWordHandler
static var knows_word: KnowsWordHandler
static var has_read_ruins: HasReadRuinsHandler
static var start_talk: StartTalkHandler
static var can_trade: CanTradeHandler
static var offer_item: OfferItemHandler

static var _learn_word: LearnWordHandler
static var _study_drawings: StudyDrawingsHandler


static func register() -> void:
	var language := LanguageRepository.new()
	var random := RandomNumberGenerator.new()
	set_words = SetWordsHandler.new(language)
	get_word = GetWordHandler.new(language)
	knows_word = KnowsWordHandler.new(language)
	has_read_ruins = HasReadRuinsHandler.new(language)
	start_talk = StartTalkHandler.new(language, random)
	can_trade = CanTradeHandler.new(language)
	_learn_word = LearnWordHandler.new(language)
	offer_item = OfferItemHandler.new(can_trade, GatheringModule.has_resources, get_word, _learn_word)
	_study_drawings = StudyDrawingsHandler.new(language, _learn_word, random)
	EventBus.subscribe(OptionChosenEvent, _study_drawings.handle)
	# El dibujo del piso decía qué era: la palanca que funcionó enseña su signo
	EventBus.subscribe(MechanismUsedEvent, func(event: MechanismUsedEvent) -> void:
		if event.mechanism.is_right:
			_learn_word.handle(event.mechanism.word))
