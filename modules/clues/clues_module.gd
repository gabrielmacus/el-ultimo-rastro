class_name CluesModule
extends RefCounted
## Registro del módulo: las pistas sobre el origen de la plaga y lo que el explorador va entendiendo.

static var next_clue: NextClueHandler
static var get_clues: GetCluesHandler
static var is_answered: IsAnsweredHandler
static var get_sketches: GetSketchesHandler

static var _discover_clue: DiscoverClueHandler


static func register() -> void:
	var clues := ClueRepository.new()
	next_clue = NextClueHandler.new(clues)
	get_clues = GetCluesHandler.new(clues)
	is_answered = IsAnsweredHandler.new(clues)
	_discover_clue = DiscoverClueHandler.new(clues, next_clue)
	get_sketches = GetSketchesHandler.new(clues)
	EventBus.subscribe(OptionChosenEvent, _discover_clue.handle)
	EventBus.subscribe(BelongingsFoundEvent, func(event: BelongingsFoundEvent) -> void: clues.keep_sketch(event.treasure.type.sketch))
