class_name HealthModule
extends RefCounted
## Registro del módulo: crea los datos, los casos de uso y lo que reacciona a otros módulos.

const EXPLORER_HEALTH := 20
const PERCENT_AFTER_LOSING := 50

static var get_health: GetHealthHandler
static var get_maximum: GetMaximumHealthHandler

static var _change_health: ChangeHealthHandler
static var _heal_everyone: HealEveryoneHandler
static var _change_maximum: ChangeMaximumHandler


static func register() -> void:
	var health := HealthRepository.new()
	var explorers: Array[int] = []
	get_health = GetHealthHandler.new(health)
	get_maximum = GetMaximumHealthHandler.new(health)
	_change_health = ChangeHealthHandler.new(health)
	_heal_everyone = HealEveryoneHandler.new(health)
	_change_maximum = ChangeMaximumHandler.new(health)
	EventBus.subscribe(ExplorerJoinedEvent, func(event: ExplorerJoinedEvent) -> void:
		health.add(event.explorer_id, EXPLORER_HEALTH)
		explorers.append(event.explorer_id))
	EventBus.subscribe(AnimalAppearedEvent,
		func(event: AnimalAppearedEvent) -> void: health.add(event.animal_id, event.type.health))
	EventBus.subscribe(AnimalLeftEvent,
		func(event: AnimalLeftEvent) -> void: health.remove(event.animal_id))
	EventBus.subscribe(TribesmanAppearedEvent,
		func(event: TribesmanAppearedEvent) -> void: health.add(event.id, event.tribe.fighter.health))
	# Al que gana una pelea en el mapa le queda la mitad de la vida
	EventBus.subscribe(ClashEndedEvent, func(event: ClashEndedEvent) -> void:
		_change_health.handle(event.winner_id, -get_health.handle(event.winner_id) / 2))
	EventBus.subscribe(ActorHurtEvent,
		func(event: ActorHurtEvent) -> void: _change_health.handle(event.actor_id, -event.amount))
	EventBus.subscribe(ActorStruckEvent,
		func(event: ActorStruckEvent) -> void: _change_health.handle(event.actor_id, -event.damage))
	EventBus.subscribe(ActorHealedEvent,
		func(event: ActorHealedEvent) -> void: _change_health.handle(event.actor_id, event.amount))
	EventBus.subscribe(ItemCookedEvent,
		func(event: ItemCookedEvent) -> void: _change_health.handle(event.explorer_id, event.item.health_when_cooked))
	EventBus.subscribe(ItemUsedEvent,
		func(event: ItemUsedEvent) -> void: _change_health.handle(event.explorer_id, event.item.health_when_used))
	# En un lugar uno se puede lastimar, pero no caer: eso es de las peleas
	EventBus.subscribe(OptionChosenEvent, func(event: OptionChosenEvent) -> void:
		_change_health.handle(event.explorer_id, maxi(event.outcome.health, 1 - get_health.handle(event.explorer_id))))
	EventBus.subscribe(InfectionSpreadEvent,
		func(event: InfectionSpreadEvent) -> void: _change_maximum.handle(event.explorer_id, -event.health_cost))
	EventBus.subscribe(InfectionRecededEvent, func(event: InfectionRecededEvent) -> void:
		_change_maximum.handle(event.explorer_id, event.health_returned))
	# Al explorador dormir le da energía, no vida: para eso hacen falta remedios
	EventBus.subscribe(SleptEvent,
		func(event: SleptEvent) -> void: _heal_everyone.handle(event.energy_recovered, explorers))
	EventBus.subscribe(WokeUpEvent,
		func(_event: WokeUpEvent) -> void: _heal_everyone.handle(PERCENT_AFTER_LOSING))
