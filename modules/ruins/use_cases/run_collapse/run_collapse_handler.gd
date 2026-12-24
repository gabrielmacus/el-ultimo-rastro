class_name RunCollapseHandler
extends RefCounted
## El derrumbe avanza hacia la salida, más despacio que alguien corriendo. A quien alcanza le cae una piedra y le deja un poco de
## ventaja otra vez: nunca queda encerrado.

const AGAIN := 6.0   # metros que se aleja después de golpear
const FOLLOWS := 7.0   # metros: al que corre nunca lo pierde de vista

var _ruins: RuinRepository
var _get_position: GetPositionHandler
var _get_health: GetHealthHandler


func _init(ruins: RuinRepository, get_position: GetPositionHandler, get_health: GetHealthHandler) -> void:
	_ruins = ruins
	_get_position = get_position
	_get_health = get_health


func handle(delta: float) -> void:
	for ruin in _ruins.ruins:
		if ruin.collapse == null:
			continue
		if ruin.inside.is_empty():
			ruin.collapse = null   # salió: si quedó adentro lo que la sostenía, se puede volver
			continue
		if ruin.collapse.waits > 0:
			ruin.collapse.waits -= delta
			continue
		ruin.collapse.limit = minf(ruin.collapse.limit - ruin.type.ceiling.speed * delta, _last(ruin) + FOLLOWS)
		_strike(ruin)


# A cuánto de la salida está el explorador que va más atrás
func _last(ruin: RuinData) -> float:
	var last := 0.0
	for id in ruin.inside:
		last = maxf(last, ruin.collapse.far(ruin.cell_at(_get_position.handle(id))))
	return last


func _strike(ruin: RuinData) -> void:
	var collapse := ruin.collapse
	for id: int in ruin.inside + _ruins.others:
		var place := _get_position.handle(id)
		if not ruin.is_floor(place) or collapse.far(ruin.cell_at(place)) <= collapse.limit:
			continue
		if ruin.dwellers.any(func(dweller: DwellerData) -> bool: return dweller.id == id and dweller.is_guardian()):
			continue   # es de la misma piedra: no la para nada
		var is_explorer := id in ruin.inside
		if is_explorer:
			collapse.limit = collapse.far(ruin.cell_at(place)) + AGAIN
		var type := ruin.type.ceiling
		var hurt := mini(type.damage, _get_health.handle(id) - 1) if is_explorer else type.damage_others
		EventBus.publish(ActorStruckEvent.new(id, HazardData.new(0, type, place), hurt, 0))
