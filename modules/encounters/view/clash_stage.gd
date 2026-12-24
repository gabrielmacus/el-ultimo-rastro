class_name ClashStage
extends Node
## Las peleas del mapa entre los que no son exploradores, con los mismos dibujos que la escena de pelea. Quién gana y cuánto
## dura lo deciden las reglas; cómo se ve lo arma `ClashPair`.

const ALERT_FOR := 0.8   # segundos que se ve el aviso al empezar

const RESTLESS: Array[Mood.Kind] = [Mood.Kind.WARNING, Mood.Kind.CHASING, Mood.Kind.LURKING, Mood.Kind.CLASHING]

static var _current: ClashStage

## Empieza a atacar uno de estos, y en cuántos segundos llega su golpe: para que suene.
signal attacked(type: AnimalType, hits_in: float)
## Este puede pelear en cualquier momento, o ya está peleando.
signal about_to_fight(id: int, type: AnimalType)
## A alguien le llegó un golpe.
signal landed(on: AnimalType)

## Con qué escena pelea cada uno, de los que ya se trajeron. El que falta sigue con su dibujo de caminar.
var scenes: Dictionary[AnimalType, PackedScene] = {}

var _fighters: Dictionary[int, ClashFighter] = {}
var _pairs: Array[ClashPair] = []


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
	if mood in RESTLESS:
		_current.about_to_fight.emit(id, type)
	var is_fighting := mood == Mood.Kind.CLASHING and walker.speed == 0
	if is_fighting and not _current._fighters.has(id) and _current.scenes.has(type):
		var fighter := ClashFighter.new(view, walker, type, _current.scenes[type])
		_current._fighters[id] = fighter
		fighter.drawing.tree_exiting.connect(_current._on_gone.bind(fighter))
		if AnimalsModule.get_clash_time.is_beaten(id):   # se decidió mientras cambiaban de lado
			_current._fighters[id].weaken()
	elif not is_fighting and _current._fighters.has(id) and not holds(id):   # si ganó, primero termina el golpe
		_current._leave(id)


## Si todavía no se puede mover: está dando el último golpe, o les toca cambiar de lado y no terminaron de separarse.
static func holds(id: int) -> bool:
	if _current == null or not _current._fighters.has(id):
		return false
	var fighter := _current._fighters[id]
	for pair in _current._pairs:
		if fighter not in [pair.one, pair.other]:
			continue
		if pair.one.has_fallen or pair.other.has_fallen or pair.blows.any(func(blow: ClashBlow) -> bool: return blow.is_last):
			return AnimalsModule.get_clash_time.handle(id) < 0 and not fighter.drawing.is_still()
		return pair.is_busy() and AnimalsModule.get_clash_time.circles(id) \
			and AnimalsModule.get_clash_time.handle(id) >= Clash.CIRCLES_AT \
			and AnimalsModule.get_clash_time.handle(id) < Clash.CIRCLES_AT + Clash.CIRCLES_FOR
	# Se quedó sin rival: termina el movimiento y sigue con lo suyo
	return AnimalsModule.get_rival.handle(id) == 0 and not fighter.drawing.is_still()


## Si todavía hay que mostrarle el aviso: al empezar, nada más.
static func is_alerting(id: int) -> bool:
	return _current == null or not _current._fighters.has(id) \
		or (_current._fighters[id].seconds < ALERT_FOR and AnimalsModule.get_clash_time.handle(id) < Clash.CIRCLES_AT)


## Cae en el golpe que está por llegar o, si murió por otra cosa, ahí mismo. Queda tirado. Falso si no se lo estaba viendo pelear.
static func lay(id: int) -> bool:
	if _current == null or not _current._fighters.has(id):
		return false
	var fallen := _current._fighters[id]
	_current._fighters.erase(id)
	fallen.rest()
	for pair in _current._pairs:
		for blow in pair.blows:
			if blow.is_last and blow.target == fallen:
				return true
	fallen.fall()
	for pair in _current._pairs:
		pair.drop_out(fallen)
	return true


func _process(delta: float) -> void:
	for fighter: ClashFighter in _fighters.values():
		fighter.seconds += delta
	_match_up()
	for pair: ClashPair in _pairs.duplicate():
		for blow: ClashBlow in pair.blows.duplicate():
			_go_on(pair, blow, delta)
		pair.go_on(delta, _time_left(pair))
		if pair.is_over() and not (pair.one in _fighters.values() and pair.other in _fighters.values()):
			_pairs.erase(pair)


# Los que se pelean entre ellos y todavía no están en una pareja
func _match_up() -> void:
	for id in _fighters:
		var rival := AnimalsModule.get_rival.handle(id)
		if id < rival and _fighters.has(rival) and AnimalsModule.get_rival.handle(rival) == id \
				and not _pairs.any(func(pair: ClashPair) -> bool: return _fighters[id] in [pair.one, pair.other]):
			_pairs.append(ClashPair.new(_fighters[id], _fighters[rival]))


# Cuánto falta para que cambien de lado o, si no, para que se decida o termine
func _time_left(pair: ClashPair) -> float:
	var id: int = _fighters.find_key(pair.one) if pair.one in _fighters.values() else 0
	var time := AnimalsModule.get_clash_time.handle(id)
	if time < 0:
		return 0
	if pair.one.is_beaten or pair.other.is_beaten:
		return Clash.SECONDS - time
	if time < Clash.CIRCLES_AT and AnimalsModule.get_clash_time.circles(id):
		return Clash.CIRCLES_AT - time
	return Clash.SECONDS - Clash.LAST_BLOW - time


func _go_on(pair: ClashPair, blow: ClashBlow, delta: float) -> void:
	if blow.attacker.is_gone() or blow.target.is_gone():
		pair.blows.erase(blow)
		return
	blow.wait -= delta
	if blow.wait > 0:
		return
	if not blow.is_launched:
		blow.launch()
		attacked.emit(blow.attacker.type, blow.hits_in)
		return
	blow.hits_in -= delta
	if blow.hits_in > 0 or blow.has_landed:
		return
	blow.has_landed = true
	pair.blows.erase(blow)
	landed.emit(blow.target.type)
	blow.target.feel(blow)


func _leave(id: int) -> void:
	_fighters[id].leave()
	_fighters.erase(id)


# Uno dejó de existir, por lo que sea: la pelea se cierra en el momento, antes de que alguien pregunte por él
func _on_gone(fighter: ClashFighter) -> void:
	var id: Variant = _fighters.find_key(fighter)
	if id != null:
		_fighters.erase(id)
	for pair: ClashPair in _pairs.duplicate():
		if fighter not in [pair.one, pair.other]:
			continue
		_pairs.erase(pair)
		pair.drop_out(fighter)
		var left := pair.rival_of(fighter)
		if not left.is_gone() and left not in _fighters.values():
			left.fall()   # ya había perdido y esperaba un golpe que no va a llegar


func _on_decided(event: ClashDecidedEvent) -> void:
	if _fighters.has(event.loser_id):
		_fighters[event.loser_id].weaken()
