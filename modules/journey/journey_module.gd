class_name JourneyModule
extends RefCounted
## Registro del módulo: el viaje de zona en zona, siguiendo las raíces de la planta.

static var get_zone: GetZoneHandler

static var _advance: AdvanceHandler


static func register() -> void:
	var journey := JourneyData.new()
	get_zone = GetZoneHandler.new(journey)
	_advance = AdvanceHandler.new(journey)
	EventBus.subscribe(PlaceLeftEvent, _advance.handle)
