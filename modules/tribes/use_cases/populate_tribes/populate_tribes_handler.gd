class_name PopulateTribesHandler
extends RefCounted
## Pone la gente que falte: al llegar a la zona, y cada mañana. Los de la aldea cerca de ella, los que cuidan el paso al lado, los otros
## por ahí.

const RESIDENTS := 3
const VISITORS := 2   # de cada una
const AROUND_HOME := Vector2(4, 9)   # metros, desde y hasta
const AROUND_EXPLORER := Vector2(10, 26)   # metros, desde y hasta
const GUARDS := 2
const AROUND_POST := Vector2(3.2, 4.2)   # metros, desde y hasta
const ATTEMPTS := 500

var _tribes: TribeRepository
var _add_actor: AddActorHandler
var _get_position: GetPositionHandler
var _get_attitude: GetAttitudeHandler
var _random: RandomNumberGenerator


func _init(
		tribes: TribeRepository, add_actor: AddActorHandler, get_position: GetPositionHandler,
		get_attitude: GetAttitudeHandler, random: RandomNumberGenerator,
) -> void:
	_tribes = tribes
	_add_actor = add_actor
	_get_position = get_position
	_get_attitude = get_attitude
	_random = random


func handle() -> void:
	if _tribes.owner == null:
		return
	for i in RESIDENTS - _tribes.count(true):
		_place(_tribes.owner, true, _tribes.home, AROUND_HOME)
	if _tribes.guardian != null:
		for i in GUARDS - _tribes.guards.size():
			var id := _place(_tribes.guardian, false, _tribes.post, AROUND_POST, true)
			if id != 0:
				_tribes.guards.append(id)
	for tribe in _tribes.visitors:
		for i in VISITORS - _tribes.passing(tribe):
			_place(tribe, false, _get_position.handle(_tribes.explorers[0]), AROUND_EXPLORER)


# Devuelve quién es, o 0 si no hubo lugar
func _place(tribe: TribeType, is_resident: bool, center: Vector2, reach: Vector2, is_posted := false) -> int:
	for attempt in ATTEMPTS:
		var position := center + Vector2.from_angle(_random.randf() * TAU) * _random.randf_range(reach.x, reach.y)
		var is_behind := is_posted and (position.x + position.y) < center.x + center.y   # atrás de lo que cuida no lo ve nadie
		if is_behind or not _tribes.map.is_walkable(Vector2i(position.floor())):
			continue
		var id := _add_actor.handle(position, tribe.fighter.chase_speed)
		_tribes.add(id, tribe, is_resident)
		EventBus.publish(TribesmanAppearedEvent.new(
			id, tribe, _get_attitude.handle(tribe, _tribes.explorers[0]), position, is_resident,
			position if is_posted else _tribes.home, is_posted))
		return id
	return 0
