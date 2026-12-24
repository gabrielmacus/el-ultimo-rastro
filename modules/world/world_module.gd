class_name WorldModule
extends RefCounted
## Registro del módulo: crea los datos y los casos de uso.

static var generate_map: GenerateMapHandler
static var add_obstacle: AddObstacleHandler
static var remove_obstacle: RemoveObstacleHandler
static var find_way: FindWayHandler
static var trace_way: TraceWayHandler


static func register() -> void:
	var grid := WalkGrid.new()
	generate_map = GenerateMapHandler.new()
	add_obstacle = AddObstacleHandler.new(grid)
	remove_obstacle = RemoveObstacleHandler.new(grid)
	find_way = FindWayHandler.new(grid)
	trace_way = TraceWayHandler.new(grid)
	EventBus.subscribe(MapGeneratedEvent, func(event: MapGeneratedEvent) -> void:
		grid.open(event.map)
		find_way.forget_insides())
	EventBus.subscribe(RuinDugEvent, func(event: RuinDugEvent) -> void: find_way.open_inside(event.ruin.bounds(), event.ruin.map))
	EventBus.subscribe(RuinChangedEvent,
		func(event: RuinChangedEvent) -> void: find_way.open_inside(event.ruin.bounds(), event.ruin.map))
