class_name TakeTreasureHandler
extends RefCounted
## Sacar algo despierta a la ruina. Con lo primero ya hay piedras que ruedan. Lo que la sostenía, al salir, derrumba el paso por donde
## se llegó, abre el que estaba tapado y afloja más losas.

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
	if treasure.type.is_left_behind:
		EventBus.publish(BelongingsFoundEvent.new(event.explorer_id, treasure))
		return
	ruin.carried.append(treasure)
	var is_first := not treasure.has_woken
	if is_first:
		treasure.has_woken = true
		ruin.awake += treasure.type.wakes
	ruin.rolls_in = minf(ruin.rolls_in, AT_ONCE)
	if is_first and treasure.type.brings_down:
		_close_the_way_back(ruin, treasure.position)
		_open_what_was_sealed(ruin)
		for place in ruin.spare_floors:
			EventBus.publish(TrapSetEvent.new(ruin.type.loose_floor, PackedVector2Array([place]), ruin.landing))
	EventBus.publish(TreasureTakenEvent.new(event.explorer_id, ruin, treasure))   # con los pasos ya cambiados


func _close_the_way_back(ruin: RuinData, place: Vector2) -> void:
	for hall in ruin.way_back(place):
		if hall.plug.is_empty():
			continue
		_change(ruin, hall, false)
		return


func _open_what_was_sealed(ruin: RuinData) -> void:
	for hall in ruin.halls:
		if hall.is_sealed and hall.is_closed:
			_change(ruin, hall, true)


func _change(ruin: RuinData, hall: HallData, opens: bool) -> void:
	var middle := Vector2.ZERO
	for cell in hall.plug:
		ruin.map.set_terrain(cell, Terrain.Kind.DIRT if opens else Terrain.Kind.THICKET)
		middle += ruin.origin + Vector2(cell) + Vector2(0.5, 0.5)
	hall.is_closed = not opens
	EventBus.publish(RuinChangedEvent.new(ruin, middle / hall.plug.size(), opens))
