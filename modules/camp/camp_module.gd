class_name CampModule
extends RefCounted
## Registro del módulo: crea los datos, los casos de uso y lo que reacciona a otros módulos. Va después de EnergyModule,
## DayModule y GatheringModule: les pregunta por la energía, la hora, los recursos y si el lugar está despejado.

static var get_camp: GetCampHandler
static var is_camping: IsCampingHandler
static var is_near_camp: IsNearCampHandler
static var can_pitch: CanPitchHandler
static var pitch_camp: PitchCampHandler
static var enter_camp: EnterCampHandler
static var leave_camp: LeaveCampHandler
static var light_fire: LightFireHandler
static var cook: CookHandler
static var brew: BrewHandler
static var rest: RestHandler
static var can_sleep: CanSleepHandler
static var sleep: SleepHandler

static var _put_out_fire: PutOutFireHandler
static var _wake_up: WakeUpHandler


static func register() -> void:
	var camp := CampData.new()
	get_camp = GetCampHandler.new(camp)
	is_camping = IsCampingHandler.new(camp)
	is_near_camp = IsNearCampHandler.new(camp)
	can_pitch = CanPitchHandler.new(camp, GatheringModule.find_source)
	pitch_camp = PitchCampHandler.new(camp, can_pitch, GatheringModule.has_resources)
	enter_camp = EnterCampHandler.new(camp, is_near_camp)
	leave_camp = LeaveCampHandler.new(camp)
	light_fire = LightFireHandler.new(camp, GatheringModule.has_resources)
	cook = CookHandler.new(camp, GatheringModule.has_resources)
	brew = BrewHandler.new(camp, GatheringModule.has_resources, LoreModule.knows)
	rest = RestHandler.new(camp)
	can_sleep = CanSleepHandler.new(DayModule.get_day)
	sleep = SleepHandler.new(camp, can_sleep)
	_put_out_fire = PutOutFireHandler.new(camp)
	_wake_up = WakeUpHandler.new(camp)
	EventBus.subscribe(DayStartedEvent, _put_out_fire.handle)
	EventBus.subscribe(EncounterEndedEvent, _wake_up.handle)
	EventBus.subscribe(ExplorerBeatenEvent, _wake_up.after_falling)
	EventBus.subscribe(MapGeneratedEvent,
		func(event: MapGeneratedEvent) -> void: camp.leave_behind(event.map))
