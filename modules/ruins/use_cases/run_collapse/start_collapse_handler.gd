class_name StartCollapseHandler
extends RefCounted
## Al sacar lo que sostenía la ruina, empieza a caerse. Cada vez: si alguien salió a la rastra y vuelve por eso, pasa de nuevo.

const HEAD_START := 3.0   # metros de ventaja para el que lo sacó


func handle(event: TreasureTakenEvent) -> void:
	if not event.treasure.type.brings_down or event.ruin.type.ceiling == null:
		return
	var ruin := event.ruin
	var collapse := CollapseData.new()
	collapse.steps = _steps_from(ruin, ruin.cell_at(ruin.way_out))
	# La sala de abajo es un callejón: aguanta lo mismo que su entrada, porque ahí se puede caer
	var mouth := collapse.far(ruin.cell_at(ruin.halls[RuinPlan.Hall.DOWN].ends[0]))
	for cell in collapse.steps:
		if ruin.rooms[RuinPlan.Room.BELOW].grow(RuinPlan.GAP).has_point(ruin.origin + Vector2(cell) + Vector2(0.5, 0.5)):
			collapse.steps[cell] = minf(collapse.steps[cell], mouth)
	collapse.limit = collapse.far(ruin.cell_at(event.treasure.position)) + HEAD_START
	collapse.waits = ruin.type.ceiling.warns_for
	ruin.collapse = collapse
	EventBus.publish(RuinCollapsingEvent.new(ruin))


func _steps_from(ruin: RuinData, start: Vector2i) -> Dictionary[Vector2i, float]:
	var steps: Dictionary[Vector2i, float] = {start: 0.0}
	var pending: Array[Vector2i] = [start]
	var next := 0
	while next < pending.size():
		var cell := pending[next]
		next += 1
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if not steps.has(cell + side) and ruin.map.is_walkable(cell + side):
				steps[cell + side] = steps[cell] + 1
				pending.append(cell + side)
	return steps
