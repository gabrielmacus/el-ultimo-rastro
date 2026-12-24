class_name TakeTreasureHandler
extends RefCounted
## Sacar algo despierta a la ruina. Con lo primero ya hay piedras que ruedan; si despierta más, se derrumba el paso por donde se
## volvía derecho, y se aflojan más losas.

const AT_ONCE := 1.2   # segundos hasta la piedra que sigue a cada cosa que se saca

var _ruins: RuinRepository


func _init(ruins: RuinRepository) -> void:
	_ruins = ruins


func handle(event: TargetUsedEvent) -> void:
	if event.target.kind != OfferTreasuresHandler.KIND:
		return
	var ruin := _ruins.around(event.explorer_id)
	var treasure := _ruins.treasure(event.target.id)
	if ruin == null or treasure == null or treasure.is_taken:
		return
	treasure.is_taken = true
	ruin.carried.append(treasure)
	var before := ruin.awake
	if not treasure.has_woken:
		treasure.has_woken = true
		ruin.awake += treasure.type.wakes
	ruin.rolls_in = minf(ruin.rolls_in, AT_ONCE)
	EventBus.publish(TreasureTakenEvent.new(event.explorer_id, ruin, treasure))
	if before < ruin.type.closes_at and ruin.awake >= ruin.type.closes_at:
		_close_the_way_back(ruin, treasure.position)
		for place in ruin.spare_floors:
			EventBus.publish(TrapSetEvent.new(ruin.type.loose_floor, PackedVector2Array([place]), ruin.landing))


func _close_the_way_back(ruin: RuinData, place: Vector2) -> void:
	for hall in ruin.way_back(place):
		if hall.plug.is_empty():
			continue
		var middle := Vector2.ZERO
		for cell in hall.plug:
			ruin.map.set_terrain(cell, Terrain.Kind.THICKET)
			middle += ruin.origin + Vector2(cell) + Vector2(0.5, 0.5)
		hall.is_closed = true
		EventBus.publish(RuinChangedEvent.new(ruin, middle / hall.plug.size(), false))
		return
