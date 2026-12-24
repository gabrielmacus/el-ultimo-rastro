class_name RunRuinsHandler
extends RefCounted
## Lo que pasa solo: quien camina hasta la boca entra o sale, y la ruina despierta suelta piedras por sus pasillos.

const DOOR := 0.55         # metros hasta el medio de la entrada
const WAY_OUT := 0.75
const SEEN_FROM := 9.0     # metros: ya se ve la entrada
const HEARS_FROM := 16.0   # metros: más lejos de quien esté adentro no se mueve nada
const BREAKS_FROM := 1.7   # metros desde la piedra hasta la pared rajada

var _ruins: RuinRepository
var _get_position: GetPositionHandler


func _init(ruins: RuinRepository, get_position: GetPositionHandler) -> void:
	_ruins = ruins
	_get_position = get_position


func handle(delta: float) -> void:
	for id in _ruins.explorers:
		var place := _get_position.handle(id)
		var ruin := _ruins.around(id)
		if ruin == null:
			_look_for_a_door(id, place)
		elif place.distance_to(ruin.way_out) <= WAY_OUT:
			RuinExit.leave(id, ruin, false)
		else:
			_stir(ruin, place, delta)


func _look_for_a_door(id: int, place: Vector2) -> void:
	for ruin in _ruins.ruins:
		ruin.is_known = ruin.is_known or place.distance_to(ruin.door) <= SEEN_FROM
		if not ruin.is_shut and place.distance_to(ruin.door) <= DOOR:
			EventBus.publish(ActorSentEvent.new(id, ruin.arrival))
			return


func _stir(ruin: RuinData, place: Vector2, delta: float) -> void:
	_break_the_crack(ruin)
	if ruin.awake < ruin.type.rolls_at or ruin.collapse != null or (ruin.chamber != null and ruin.chamber.state == ChamberData.State.CLOSING):
		return
	ruin.rolls_in -= delta
	if ruin.rolls_in > 0:
		return
	ruin.rolls_in = maxf(ruin.type.never_sooner, ruin.type.rolls_every / ruin.awake)
	var nearest: HallData = null
	for hall in ruin.halls:
		if hall.rolls and not hall.is_closed and hall.middle().distance_to(place) <= HEARS_FROM \
				and (nearest == null or hall.middle().distance_to(place) < nearest.middle().distance_to(place)):
			nearest = hall
	if nearest == null:
		return
	# Viene de la punta más lejana: así siempre da tiempo
	var way := nearest.ends.duplicate()
	if way[0].distance_to(place) < way[1].distance_to(place):
		way.reverse()
	EventBus.publish(TrapSetEvent.new(ruin.type.rock, way))


# La piedra que pasa al lado de la pared rajada la termina de romper
func _break_the_crack(ruin: RuinData) -> void:
	if ruin.crack.is_empty() or ruin.rock == null or ruin.rock.waits > 0:
		return
	var middle := Vector2.ZERO
	for cell in ruin.crack:
		middle += ruin.origin + Vector2(cell) + Vector2(0.5, 0.5)
	middle /= ruin.crack.size()
	if ruin.rock.position.distance_to(middle) > BREAKS_FROM:
		return
	for cell in ruin.crack:
		ruin.map.set_terrain(cell, Terrain.Kind.DIRT)
	ruin.crack.clear()
	EventBus.publish(RuinChangedEvent.new(ruin, middle, true))
