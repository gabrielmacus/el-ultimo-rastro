class_name JourneyModule
extends RefCounted
## Registro del módulo: el viaje de zona en zona, siguiendo las señales de la planta. Va después de TribesModule:
## le pregunta de quién es la tierra.

static var get_zone: GetZoneHandler
static var spread_roots: SpreadRootsHandler
static var choose_difficulty: ChooseDifficultyHandler
static var get_difficulty: GetDifficultyHandler
static var repeat_zone: RepeatZoneHandler

static var _advance: AdvanceHandler


static func register() -> void:
	var journey := JourneyData.new()
	get_zone = GetZoneHandler.new(journey)
	spread_roots = SpreadRootsHandler.new(TribesModule.get_host)
	choose_difficulty = ChooseDifficultyHandler.new(journey)
	get_difficulty = GetDifficultyHandler.new(journey)
	repeat_zone = RepeatZoneHandler.new(journey)
	_advance = AdvanceHandler.new(journey)
	EventBus.subscribe(PlaceLeftEvent, _advance.handle)
