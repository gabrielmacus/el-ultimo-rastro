class_name ClashStage
extends Node
## Las peleas del mapa entre los que no son exploradores, con los mismos dibujos que la escena de pelea: por turnos, uno
## avisa y ataca y el otro lo recibe. Quién gana y cuánto dura lo deciden las reglas; acá solo se ve.

const ALERT_FOR := 0.8   # segundos que se ve el aviso al empezar
const WARNS_FOR := 0.35   # segundos que se lo ve venir

static var _current: ClashStage

## Empieza a atacar uno de estos: para que suene.
signal attacked(type: AnimalType)
## A alguien le llegó un golpe.
signal landed

## Con qué escena pelea cada uno.
var scenes: Dictionary[AnimalType, PackedScene] = {}

var _fighters: Dictionary[int, ClashFighter] = {}
var _blows: Array[ClashBlow] = []


func _enter_tree() -> void:
	_current = self
	EventBus.subscribe(ClashDecidedEvent, _on_decided)


func _exit_tree() -> void:
	EventBus.unsubscribe(ClashDecidedEvent, _on_decided)
	if _current == self:
		_current = null


## Lo llama en cada paso quien está en el mapa. Mientras pelea plantado, en su lugar se ve su dibujo de pelea; si se va o
## camina, vuelve el de siempre.
static func follow(view: Node2D, walker: WalkerSprite, id: int, type: AnimalType, mood: Mood.Kind) -> void:
	if _current == null:
		return
	var is_fighting := mood == Mood.Kind.CLASHING and walker.speed == 0
	if is_fighting and not _current._fighters.has(id) and _current.scenes.has(type):
		_current._fighters[id] = ClashFighter.new(view, walker, type, _current.scenes[type])
	elif not is_fighting and _current._fighters.has(id):
		_current._leave(id)


## Si la pelea ya terminó pero todavía está dando el último golpe: hasta que vuelva a su lugar no se mueve.
static func holds(id: int) -> bool:
	return _current != null and _current._blows.any(
		func(blow: ClashBlow) -> bool: return blow.is_over and blow.attacker == _current._fighters.get(id))


## Si todavía hay que mostrarle el aviso: al empezar, nada más.
static func is_alerting(id: int) -> bool:
	return _current == null or not _current._fighters.has(id) or _current._fighters[id].seconds < ALERT_FOR


## Cae en el golpe que está por llegar, y queda tirado. Falso si no se lo estaba viendo pelear.
static func lay(id: int) -> bool:
	if _current == null or not _current._fighters.has(id):
		return false
	var fallen := _current._fighters[id]
	_current._fighters.erase(id)
	fallen.rest()
	for blow in _current._blows:
		if blow.is_last and blow.target == fallen:
			blow.is_over = true
			return true
	fallen.fall()
	return true


func _process(delta: float) -> void:
	for fighter: ClashFighter in _fighters.values():
		fighter.seconds += delta
		fighter.waited += delta
	for blow: ClashBlow in _blows.duplicate():
		_go_on(blow, delta)
	for id in _fighters:
		_take_turn(id)


# Por turnos: ataca el que lleva más tiempo sin hacerlo, si ninguno de los dos está en otra cosa
func _take_turn(id: int) -> void:
	var one := _fighters[id]
	var other: ClashFighter = _fighters.get(AnimalsModule.get_rival.handle(id))
	if other == null or one.has_fallen or other.has_fallen or _is_busy(one) or _is_busy(other):
		return
	if one.is_beaten != other.is_beaten:
		_blows.append(ClashBlow.new(other if one.is_beaten else one, one if one.is_beaten else other, true))
	elif one.waited >= other.waited:
		var left := Clash.SECONDS - Clash.LAST_BLOW - minf(one.seconds, other.seconds)
		var move := one.pick_move(left)
		if move != null:
			_blows.append(ClashBlow.new(one, other, false, move))
		else:
			one.waited = 0   # que pruebe el otro


func _go_on(blow: ClashBlow, delta: float) -> void:
	if blow.attacker.is_gone() or blow.target.is_gone():
		_blows.erase(blow)
		return
	blow.time += delta
	if blow.hits_at < 0 and blow.time >= WARNS_FOR:
		blow.launch()
		attacked.emit(blow.attacker.type)
	elif blow.hits_at >= 0 and not blow.has_landed and blow.time >= blow.hits_at:
		blow.has_landed = true
		landed.emit()
		if blow.is_last:
			blow.target.fall()
		else:
			blow.target.drawing.act(&"hurt")
	elif blow.has_landed and blow.attacker.drawing.is_still():
		_blows.erase(blow)


func _is_busy(fighter: ClashFighter) -> bool:
	return _blows.any(func(blow: ClashBlow) -> bool: return blow.attacker == fighter or blow.target == fighter)


func _leave(id: int) -> void:
	_fighters[id].leave()
	_fighters.erase(id)


func _on_decided(event: ClashDecidedEvent) -> void:
	if _fighters.has(event.loser_id):
		_fighters[event.loser_id].is_beaten = true
