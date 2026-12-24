class_name SettleTribesHandler
extends RefCounted
## Al llegar a una zona: qué tribu es la dueña; las demás andan de paso. La dueña nunca es la de la zona anterior, y en la
## primera es una que sepa achicar la infección: el problema y quien lo alivia, en el mismo lugar.

var _tribes: TribeRepository
var _get_attitude: GetAttitudeHandler
var _review_welcome: ReviewWelcomeHandler
var _populate: PopulateTribesHandler
var _random: RandomNumberGenerator


func _init(
		tribes: TribeRepository, get_attitude: GetAttitudeHandler, review_welcome: ReviewWelcomeHandler,
		populate: PopulateTribesHandler, random: RandomNumberGenerator,
) -> void:
	_tribes = tribes
	_get_attitude = get_attitude
	_review_welcome = review_welcome
	_populate = populate
	_random = random


func handle(map: MapData, types: Array[TribeType], home: ThingKind, way_out: ThingKind = null) -> void:
	if types.size() < 2:
		return
	for tribe in types:
		_review_welcome.meet(tribe, _tribes.explorers[0])
	var is_first := _tribes.owner == null
	var candidates := types.filter(func(tribe: TribeType) -> bool:
		return not _is_hostile(tribe) if is_first else tribe != _tribes.owner)
	if is_first and candidates.any(func(tribe: TribeType) -> bool: return tribe.has_cure()):
		candidates = candidates.filter(func(tribe: TribeType) -> bool: return tribe.has_cure())
	_tribes.owner = candidates[_random.randi_range(0, candidates.size() - 1)]
	_tribes.visitors = types.filter(func(tribe: TribeType) -> bool: return tribe != _tribes.owner)
	_tribes.map = map
	_tribes.home = map.start
	_tribes.guards.clear()
	_tribes.guardian = null
	for thing in map.things:
		if thing.kind == home:
			_tribes.home = thing.position
		if thing.kind == way_out:   # lo cuidan los que cuidan a la planta, sea de quien sea la tierra
			_tribes.post = thing.position
			for tribe in types:
				if tribe.bond == Bond.Kind.TENDS:
					_tribes.guardian = tribe
	_populate.handle()


func _is_hostile(tribe: TribeType) -> bool:
	return _get_attitude.handle(tribe, _tribes.explorers[0]) == Attitude.Kind.HOSTILE
