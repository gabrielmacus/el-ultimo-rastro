class_name RunHazardsHandler
extends RefCounted
## Hace correr los peligros: la piedra rueda, y a quien alcanza le pasa lo mismo sea quien sea. Un pozo abierto sigue siendo un pozo:
## cae todo el que lo pise, las veces que sea.

const CLIMBS := 0.7     # segundos, al final de lo que queda atrapado
const OUTSIDE := 0.4    # metros desde el borde hasta donde queda parado

var _hazards: HazardRepository
var _get_position: GetPositionHandler
var _get_health: GetHealthHandler


func _init(hazards: HazardRepository, get_position: GetPositionHandler, get_health: GetHealthHandler) -> void:
	_hazards = hazards
	_get_position = get_position
	_get_health = get_health


func handle(delta: float) -> void:
	for id: int in _hazards.held.keys():
		_hazards.held[id] -= delta
		if _hazards.held[id] <= CLIMBS and not _hazards.climbing.has(id):
			_hazards.climbing[id] = true
			EventBus.publish(ActorClimbedEvent.new(id, _way_out(id)))
		if _hazards.held[id] <= 0:
			_hazards.held.erase(id)
			_hazards.climbing.erase(id)
			EventBus.publish(ActorFreedEvent.new(id))
	for hazard: HazardData in _hazards.hazards.duplicate():
		if hazard.waits > 0:
			hazard.waits -= delta
			continue
		if hazard.type.speed > 0:
			_roll(hazard, delta)
		_strike(hazard, delta)


func _roll(hazard: HazardData, delta: float) -> void:
	hazard.rolled += hazard.type.speed * delta
	var left := hazard.rolled
	for i in range(1, hazard.way.size()):
		var step := hazard.way[i - 1].distance_to(hazard.way[i])
		if left <= step:
			hazard.position = hazard.way[i - 1].move_toward(hazard.way[i], left)
			return
		left -= step
	hazard.position = hazard.way[-1]
	_hazards.hazards.erase(hazard)
	EventBus.publish(RockStoppedEvent.new(hazard.id, hazard.position))


func _strike(hazard: HazardData, delta: float) -> void:
	for id: int in _hazards.explorers + _hazards.others.keys():
		var is_explorer := id in _hazards.explorers
		var falls := is_explorer and hazard.type.drops and hazard.leads_to != HazardData.NOWHERE
		if _hazards.held.has(id) or (hazard.type.speed > 0 and id in hazard.struck) \
				or _get_position.handle(id).distance_to(hazard.position) > hazard.reach():
			continue
		if not is_explorer and not hazard.is_open and hazard.side != &"" and _hazards.others[id] == hazard.side:
			continue   # los suyos saben dónde está
		if hazard.is_open and falls:
			EventBus.publish(ActorSentEvent.new(id, hazard.leads_to))   # ya se ve: baja con cuidado, sin golpearse
			return
		if not hazard.is_open and _still_bears(hazard, delta):
			continue
		var seconds := 0.0 if falls else hazard.type.holds_explorer if is_explorer else hazard.type.holds_others
		if hazard.is_open and seconds == 0:
			continue
		hazard.struck.append(id)
		if seconds > 0:
			_hazards.held[id] = seconds
			_hazards.held_by[id] = hazard
			_hazards.comes_from[id] = _get_position.handle(id)
		if hazard.type.speed == 0:
			hazard.is_open = true
		EventBus.publish(ActorStruckEvent.new(id, hazard, _damage_to(id, hazard.type), seconds))
		if falls:
			EventBus.publish(ActorSentEvent.new(id, hazard.leads_to))
		if hazard.is_open:
			return


# Del lado por el que venía, o el más cercano donde se pueda estar parado
func _way_out(id: int) -> Vector2:
	var hazard := _hazards.held_by[id]
	var way := hazard.position.direction_to(_hazards.comes_from[id])
	if way == Vector2.ZERO:
		way = Vector2.RIGHT
	for turn: float in [0, 1, -1, 2, -2, 3, -3, 4]:
		var place := hazard.position + way.rotated(turn * PI / 4) * (hazard.hole() + OUTSIDE)
		if _hazards.map.is_walkable(Vector2i(place.floor())):
			return place
	return hazard.position + way * (hazard.hole() + OUTSIDE)


func _still_bears(hazard: HazardData, delta: float) -> bool:
	if hazard.type.bears <= 0:
		return false
	if hazard.borne == 0:
		EventBus.publish(FloorCreakedEvent.new(hazard))
	hazard.borne += delta
	return hazard.borne < hazard.type.bears


func _damage_to(id: int, type: HazardType) -> int:
	if id in _hazards.explorers:
		return mini(type.damage, _get_health.handle(id) - 1)
	return type.damage_others if type.damage_others > 0 else type.damage
