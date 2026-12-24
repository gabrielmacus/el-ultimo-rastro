class_name RunHazardsHandler
extends RefCounted
## Hace correr los peligros: la piedra rueda, y a quien alcanza le pasa lo mismo sea quien sea. Un pozo abierto sigue siendo un pozo:
## cae todo el que lo pise, las veces que sea.

const LANDS := 0.32     # segundos que dura la caída
const DAZED := 0.7      # y lo que queda aturdido el que cayó a otro lado
const LIES := 2.0       # y tendido, el explorador que no lo aguantó
const CLIMBS := 1.2     # segundos, al final de lo que queda atrapado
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
	for id: int in _hazards.falling.keys():
		_hazards.falling[id] -= delta
		if _hazards.falling[id] <= 0:
			_hazards.falling.erase(id)
			_land(id)
	for id: int in _hazards.beaten.keys():
		_hazards.beaten[id] -= delta
		if _hazards.beaten[id] <= 0:
			_hazards.beaten.erase(id)
			EventBus.publish(ActorFreedEvent.new(id))
			EventBus.publish(ExplorerBeatenEvent.new(id))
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
		if _hazards.held.has(id) or _hazards.falling.has(id) or _hazards.beaten.has(id) or (hazard.type.speed > 0 and id in hazard.struck) \
				or _get_position.handle(id).distance_to(hazard.position) > hazard.reach():
			continue
		if not is_explorer and not hazard.is_open and hazard.side != &"" and _hazards.others[id] == hazard.side:
			continue   # los suyos saben dónde está
		if not hazard.is_open and _still_bears(hazard, delta):
			continue
		if falls or _holds(id, hazard) > 0:
			_hazards.falling[id] = LANDS
			_hazards.jumped[id] = falls and hazard.is_open   # ya se veía: baja con cuidado, sin golpearse
			_hazards.held_by[id] = hazard
			_hazards.comes_from[id] = _get_position.handle(id)
			var was_open := hazard.is_open
			hazard.is_open = true
			EventBus.publish(ActorFellEvent.new(id, hazard, was_open))
			return
		if hazard.is_open:
			continue
		hazard.struck.append(id)
		hazard.is_open = hazard.type.speed == 0
		EventBus.publish(ActorStruckEvent.new(id, hazard, _damage_to(id, hazard.type), 0))


func _holds(id: int, hazard: HazardData) -> float:
	return hazard.type.holds_explorer if id in _hazards.explorers else hazard.type.holds_others


# Llegó al fondo: ahí le duele. Lo que tiene un lugar abajo, al explorador lo deja allá
func _land(id: int) -> void:
	var hazard := _hazards.held_by[id]
	if id in _hazards.explorers and hazard.type.drops and hazard.leads_to != HazardData.NOWHERE:
		_hazards.held[id] = DAZED
		_hazards.climbing[id] = true   # ya está afuera
		EventBus.publish(ActorStruckEvent.new(id, hazard, 0 if _hazards.jumped[id] else _damage_to(id, hazard.type), DAZED))
		EventBus.publish(ActorSentEvent.new(id, hazard.leads_to))
		return
	var seconds := _holds(id, hazard)
	var hurt := _damage_to(id, hazard.type)
	if id in _hazards.explorers and hurt >= _get_health.handle(id):
		_hazards.beaten[id] = LIES
	else:
		_hazards.held[id] = seconds
	EventBus.publish(ActorStruckEvent.new(id, hazard, hurt, seconds))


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
		return type.damage if type.is_deadly else mini(type.damage, _get_health.handle(id) - 1)
	return type.damage_others if type.damage_others > 0 else type.damage
