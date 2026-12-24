class_name RunChamberHandler
extends RefCounted
## La sala que se cierra. Con un explorador en el medio se traban las puertas y avanzan dos paredes, despacio. Se frenan con la
## palanca que corresponde o con la columna atravesada. Aplastan a quien esté adentro, sea quien sea.

const MIDDLE := 1.3       # metros a lo largo: recién ahí se cierra, con las puertas ya lejos
const CRUSHES := 0.45     # metros del medio a cada pared
const LURCHES := 3.0      # metros por segundo, de un golpe
const GIVES_WAY := 2.0    # metros por segundo a los que vuelven a su lugar

var _ruins: RuinRepository
var _get_position: GetPositionHandler
var _get_health: GetHealthHandler


func _init(ruins: RuinRepository, get_position: GetPositionHandler, get_health: GetHealthHandler) -> void:
	_ruins = ruins
	_get_position = get_position
	_get_health = get_health


func handle(delta: float) -> void:
	for ruin in _ruins.ruins:
		if ruin.chamber == null:
			continue
		match ruin.chamber.state:
			ChamberData.State.WAITING:
				_wait(ruin)
			ChamberData.State.CLOSING:
				_close_in(ruin, delta)
			ChamberData.State.OPENING:
				ruin.chamber.half = minf(ruin.chamber.half_wide, ruin.chamber.half + GIVES_WAY * delta)
				_fill(ruin)


func _wait(ruin: RuinData) -> void:
	var chamber := ruin.chamber
	var is_in_the_middle := func(id: int) -> bool:
		var place := _get_position.handle(id)
		return chamber.has_point(place) and absf(chamber.local(place).y) <= MIDDLE
	if not ruin.inside.any(is_in_the_middle) or _is_someone_at_the_doors(ruin):
		return
	chamber.state = ChamberData.State.CLOSING
	chamber.waits = ruin.type.walls.warns_for
	_set_doors(ruin, Terrain.Kind.THICKET)
	EventBus.publish(RuinChangedEvent.new(ruin, chamber.center, false))
	EventBus.publish(ChamberClosedEvent.new(ruin))


func _close_in(ruin: RuinData, delta: float) -> void:
	var chamber := ruin.chamber
	if chamber.waits > 0:
		chamber.waits -= delta
		return
	var jolt := minf(chamber.lurch, LURCHES * delta)
	chamber.lurch -= jolt
	chamber.half -= ruin.type.walls.speed * chamber.hurry * delta + jolt
	_fill(ruin)
	if chamber.column() != null and chamber.column().is_used and chamber.half <= MechanismData.COLUMN_REACH:
		chamber.half = MechanismData.COLUMN_REACH
		let_go(ruin, ChamberData.State.JAMMED)
	elif chamber.half <= CRUSHES:
		_crush(ruin)


## Se frenan, y se abren las puertas.
static func let_go(ruin: RuinData, state: ChamberData.State) -> void:
	ruin.chamber.state = state
	_set_doors(ruin, Terrain.Kind.DIRT)
	EventBus.publish(RuinChangedEvent.new(ruin, ruin.chamber.center, true))
	EventBus.publish(ChamberFreedEvent.new(ruin, state == ChamberData.State.JAMMED))


# Al explorador lo deja en las últimas, y sale a la rastra. Después todo vuelve a su lugar: se puede intentar de nuevo
func _crush(ruin: RuinData) -> void:
	var chamber := ruin.chamber
	var caught: Array[int] = (ruin.inside + _ruins.others).filter(
		func(id: int) -> bool: return chamber.has_point(_get_position.handle(id)))
	chamber.state = ChamberData.State.WAITING
	chamber.half = chamber.half_wide
	chamber.hurry = 1.0
	chamber.lurch = 0
	for mechanism in chamber.mechanisms:
		mechanism.is_used = false
	_fill(ruin)
	_set_doors(ruin, Terrain.Kind.DIRT)
	EventBus.publish(RuinChangedEvent.new(ruin, chamber.center, true))
	for id in caught:
		var hurt := mini(ruin.type.walls.damage, _get_health.handle(id) - (1 if id in ruin.inside else 0))
		EventBus.publish(ActorStruckEvent.new(id, HazardData.new(0, ruin.type.walls, _get_position.handle(id)), hurt, 0))


# Lo que ya tapan las paredes no se pisa
func _fill(ruin: RuinData) -> void:
	var chamber := ruin.chamber
	for cell in chamber.cells:
		var far := absf(chamber.local(ruin.origin + Vector2(cell) + Vector2(0.5, 0.5)).x)
		ruin.map.set_terrain(cell, Terrain.Kind.DIRT if far < chamber.half else Terrain.Kind.THICKET)


static func _set_doors(ruin: RuinData, kind: Terrain.Kind) -> void:
	for cell in ruin.chamber.doors:
		ruin.map.set_terrain(cell, kind)


func _is_someone_at_the_doors(ruin: RuinData) -> bool:
	return (ruin.inside + _ruins.others).any(func(id: int) -> bool:
		var place := _get_position.handle(id) - ruin.origin
		return ruin.chamber.doors.any(func(cell: Vector2i) -> bool: return Rect2(cell, Vector2.ONE).grow(0.4).has_point(place)))
