class_name PlacesModule
extends RefCounted
## Registro del módulo: los lugares donde se elige qué hacer. Va después de TargetsModule, GatheringModule, EnergyModule,
## InfectionModule, RuinsModule y TribesModule: les pregunta si se puede pagar una opción. Lo que pasa lo aplica cada módulo.

static var add_place: AddPlaceHandler
static var move_place: MovePlaceHandler
static var remove_place: RemovePlaceHandler
static var find_place: FindPlaceHandler
static var enter_place: EnterPlaceHandler
static var can_choose: CanChooseHandler
static var remembers: RemembersHandler
static var choose_option: ChooseOptionHandler
static var leave_place: LeavePlaceHandler

static var _offer_places: OfferPlacesHandler


static func register() -> void:
	var places := PlaceRepository.new()
	add_place = AddPlaceHandler.new(places)
	move_place = MovePlaceHandler.new(places)
	remove_place = RemovePlaceHandler.new(places)
	find_place = FindPlaceHandler.new(places)
	enter_place = EnterPlaceHandler.new(places)
	can_choose = CanChooseHandler.new(
		places, GatheringModule.has_resources, EnergyModule.get_energy, InfectionModule.get_infection,
		TribesModule.get_host, TribesModule.get_attitude, RuinsModule.find_ruin,
		TribesModule.get_guards, TribesModule.get_opinion, DayModule.get_day)
	remembers = RemembersHandler.new(places)
	choose_option = ChooseOptionHandler.new(places, can_choose, RandomNumberGenerator.new())
	leave_place = LeavePlaceHandler.new(places)
	_offer_places = OfferPlacesHandler.new(places)
	TargetsModule.add_offer.handle(_offer_places.handle)
	EventBus.subscribe(TargetUsedEvent, func(event: TargetUsedEvent) -> void:
		if event.target.kind == OfferPlacesHandler.KIND:
			enter_place.handle(event.explorer_id, event.target.id))
	EventBus.subscribe(MapGeneratedEvent, func(_event: MapGeneratedEvent) -> void: places.clear())
