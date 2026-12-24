class_name DayModule
extends RefCounted
## Registro del módulo: crea los datos, los casos de uso y lo que reacciona a otros módulos.

static var get_day: GetDayHandler
static var advance_day: AdvanceDayHandler

static var _start_next_day: StartNextDayHandler


static func register() -> void:
	var day := DayData.new()
	get_day = GetDayHandler.new(day)
	advance_day = AdvanceDayHandler.new(day)
	_start_next_day = StartNextDayHandler.new(day)
	EventBus.subscribe(ResourceGatheredEvent,
		func(event: ResourceGatheredEvent) -> void: advance_day.handle(event.minutes))
	EventBus.subscribe(CampPitchedEvent,
		func(event: CampPitchedEvent) -> void: advance_day.handle(event.minutes))
	EventBus.subscribe(RestedEvent,
		func(event: RestedEvent) -> void: advance_day.handle(event.minutes))
	EventBus.subscribe(OptionChosenEvent,
		func(event: OptionChosenEvent) -> void: advance_day.handle(event.option.minutes))
	EventBus.subscribe(SleptEvent, func(_event: SleptEvent) -> void: _start_next_day.handle())
	EventBus.subscribe(ExplorerBeatenEvent, func(_event: ExplorerBeatenEvent) -> void: _start_next_day.handle())
	EventBus.subscribe(EncounterEndedEvent, func(event: EncounterEndedEvent) -> void:
		if event.result == EncounterResult.Kind.LOST:
			_start_next_day.handle()
		else:
			advance_day.handle(event.minutes))
