class_name PopulateTribesHandler
extends RefCounted
## Pone la gente que falte: al llegar a la zona, y cada mañana. Los de la aldea cerca de ella, los otros por ahí.

const RESIDENTS := 3
const VISITORS := 2   # de cada una
const AROUND_HOME := Vector2(4, 9)   # metros, desde y hasta
const AROUND_EXPLORER := Vector2(10, 26)   # metros, desde y hasta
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
	for tribe in _tribes.visitors:
		for i in VISITORS - _tribes.of(tribe).size():
			_place(tribe, false, _get_position.handle(_tribes.explorers[0]), AROUND_EXPLORER)


func _place(tribe: TribeType, is_resident: bool, center: Vector2, reach: Vector2) -> void:
	for attempt in ATTEMPTS:
		var position := center + Vector2.from_angle(_random.randf() * TAU) * _random.randf_range(reach.x, reach.y)
		if not _tribes.map.is_walkable(Vector2i(position.floor())):
			continue
		var id := _add_actor.handle(position, tribe.fighter.chase_speed)
		_tribes.add(id, tribe, is_resident)
		EventBus.publish(TribesmanAppearedEvent.new(
			id, tribe, _get_attitude.handle(tribe, _tribes.explorers[0]), position, is_resident, _tribes.home))
		return
