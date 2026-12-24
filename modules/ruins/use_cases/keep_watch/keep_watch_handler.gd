class_name KeepWatchHandler
extends RefCounted
## Los que viven adentro de una ruina. La estatua que la cuida empieza en la entrada y, apenas queda sola, aparece al fondo;
## con cada cosa que se saca cambia otra vez de lugar. Nunca se la ve caminar. Al derrumbarse todo, despierta. Los otros duermen lejos del paso.

const UNSEEN := 13.0     # metros: más cerca de un explorador se la vería en la pantalla, y no se mueve
const APART := 2.0       # metros entre los que duermen
const FROM_PRIZE := 2.6  # metros: no espera encima de lo que cuida

var _ruins: RuinRepository
var _get_position: GetPositionHandler
var _add_actor: AddActorHandler


func _init(ruins: RuinRepository, get_position: GetPositionHandler, add_actor: AddActorHandler) -> void:
	_ruins = ruins
	_get_position = get_position
	_add_actor = add_actor


func appear(event: RuinDugEvent) -> void:
	var ruin := event.ruin
	if ruin.type.guardian != null:
		_add(ruin, ruin.type.guardian, _watching_places(ruin))
	var beds := _beds(ruin)
	for i in mini(beds.size(), ruin.type.sleepers.size()):
		_add(ruin, ruin.type.sleepers[i], PackedVector2Array([beds[i]]))


func on_treasure_taken(event: TreasureTakenEvent) -> void:
	_owe(event.ruin)


## Apenas entra alguien, ya quiere cambiar de lugar.
func on_entered(event: RuinEnteredEvent) -> void:
	_owe(event.ruin)


func on_collapsing(event: RuinCollapsingEvent) -> void:
	for dweller in event.ruin.dwellers:
		if dweller.is_guardian() and not dweller.is_awake:
			dweller.is_awake = true
			EventBus.publish(DwellerStirredEvent.new(dweller.id, true))


## El explorador se fue: cada uno vuelve a su lugar.
func rest(event: RuinLeftEvent) -> void:
	for dweller in event.ruin.dwellers:
		dweller.stands = 0
		dweller.owes = 0
		dweller.is_awake = false
		EventBus.publish(ActorSentEvent.new(dweller.id, dweller.places[0]))
		EventBus.publish(DwellerStirredEvent.new(dweller.id, false))


func forget(event: AnimalLeftEvent) -> void:
	for ruin in _ruins.ruins:
		for dweller: DwellerData in ruin.dwellers.duplicate():
			if dweller.id == event.animal_id:
				ruin.dwellers.erase(dweller)


## Cambia de lugar recién cuando nadie ve ni de dónde se va ni adónde llega.
func handle() -> void:
	for ruin in _ruins.ruins:
		for dweller in ruin.dwellers:
			if dweller.owes == 0 or dweller.is_awake:
				continue
			var next := dweller.stands + 1 if dweller.stands + 1 < dweller.places.size() else 1
			if ruin.inside.all(func(id: int) -> bool:
					return _is_unseen(id, dweller.places[dweller.stands]) and _is_unseen(id, dweller.places[next])):
				dweller.owes -= 1
				dweller.stands = next
				EventBus.publish(ActorSentEvent.new(dweller.id, dweller.places[next]))


func _is_unseen(explorer_id: int, place: Vector2) -> bool:
	return _get_position.handle(explorer_id).distance_to(place) > UNSEEN


func _add(ruin: RuinData, type: AnimalType, places: PackedVector2Array) -> void:
	var id := _add_actor.handle(places[0], type.chase_speed)
	ruin.dwellers.append(DwellerData.new(id, type, places))
	EventBus.publish(DwellerAppearedEvent.new(id, type, places[0]))


func _owe(ruin: RuinData) -> void:
	for dweller in ruin.dwellers:
		if dweller.is_guardian():
			dweller.owes += 1


# Primero, una estatua más de la entrada. Después, al fondo, del lado contrario a la salida
func _watching_places(ruin: RuinData) -> PackedVector2Array:
	var places := PackedVector2Array([ruin.statues()[RuinData.GUARDED]])
	var way_out: Vector2 = ruin.halls[RuinPlan.Hall.FAR].ends[0]
	var spots := Array(ruin.wall_spots(RuinPlan.Room.DEEPEST, false))
	var fires := Array(ruin.spread(ruin.wall_spots(RuinPlan.Room.DEEPEST, true), RuinData.FIRES))
	spots = spots.filter(func(spot: Vector2) -> bool:
		return fires.all(func(fire: Vector2) -> bool: return fire.distance_to(spot) > 0.9) \
			and ruin.treasures.all(func(treasure: TreasureData) -> bool: return treasure.position.distance_to(spot) > FROM_PRIZE))
	spots.sort_custom(func(one: Vector2, other: Vector2) -> bool: return one.distance_to(way_out) > other.distance_to(way_out))
	for i in mini(3, spots.size()):
		places.append(spots[i * 2 if i * 2 < spots.size() else i])
	return places


# Contra las paredes de la sala de las raíces, lo más lejos posible de por donde se pasa
func _beds(ruin: RuinData) -> PackedVector2Array:
	var from: Vector2 = ruin.halls[RuinPlan.Hall.BACK].ends[1]
	var to: Vector2 = ruin.halls[RuinPlan.Hall.FAR].ends[-1]
	var away := func(spot: Vector2) -> float: return Geometry2D.get_closest_point_to_segment(spot, from, to).distance_to(spot)
	var spots := Array(ruin.wall_spots(RuinPlan.Room.LOOSE, false))
	spots.sort_custom(func(one: Vector2, other: Vector2) -> bool: return away.call(one) > away.call(other))
	var beds := PackedVector2Array()
	for spot: Vector2 in spots:
		if Array(beds).all(func(bed: Vector2) -> bool: return bed.distance_to(spot) >= APART):
			beds.append(spot)
	return beds
