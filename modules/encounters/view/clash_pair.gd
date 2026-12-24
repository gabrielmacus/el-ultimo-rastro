class_name ClashPair
extends RefCounted
## Dos que pelean en el mapa, para que se vea una pelea: se miden, chocan, se pegan de cerca varias veces, se separan y vuelven.
## Los tiempos nunca son iguales. No decide nada: cuánto dura y quién cae lo dicen las reglas.

const TENSION := Vector2(0.35, 0.8)   # segundos midiéndose
const ANSWERS := Vector2(0.1, 0.28)   # segundos desde que le pegan hasta que contesta
const PARTS := 0.3                    # segundos desde el último golpe hasta que se separan
const TO_PART := 0.9                  # segundos que tardan en separarse
const BOTH := 0.3                     # qué tan seguido atacan los dos a la vez
const AGAIN := 0.3                    # qué tan seguido pega dos veces seguidas el mismo
const LOSER_ANSWERS := 0.35           # qué tan seguido contesta el que va perdiendo

var one: ClashFighter
var other: ClashFighter
var blows: Array[ClashBlow] = []

var _calm := randf_range(TENSION.x, TENSION.y)
var _parts_in := -1.0   # segundos hasta separarse; -1 = no están pegados


func _init(who: ClashFighter, whom: ClashFighter) -> void:
	one = who
	other = whom


## Si alguno está en medio de algo.
func is_busy() -> bool:
	return not blows.is_empty() or _parts_in >= 0 or not one.drawing.is_still() or not other.drawing.is_still()


## Si ya no queda nada por verse: el que ganó también terminó su golpe.
func is_over() -> bool:
	return blows.is_empty() and [one, other].all(func(fighter: ClashFighter) -> bool:
		return fighter.is_gone() or fighter.has_fallen or fighter.drawing.is_still())


## `left` es cuánto falta para que tengan que estar separados; si ya se sabe quién cae, cuánto falta para que caiga.
func go_on(delta: float, left: float) -> void:
	if one.is_gone() or other.is_gone():
		blows.clear()
		return
	if _parts_in >= 0 and blows.is_empty():
		_parts_in -= delta
		if _parts_in < 0:
			_part()
	if is_busy():
		return
	_calm -= delta
	if _calm > 0 or one.has_fallen or other.has_fallen:
		return
	if one.is_beaten or other.is_beaten:
		_finish(left)
	elif left > 2.6:
		_clash(left)


# Uno se le tira encima al otro, o los dos a la vez, y se contestan de cerca
func _clash(left: float) -> void:
	var first := one if randf() < 0.5 else other
	var second := rival_of(first)
	var opening := ClashBlow.new(first, second)
	blows.append(opening)
	var at := opening.time_to_hit()
	if randf() < BOTH:
		at = _join(opening)
	_exchange(first, at, left - PARTS - TO_PART)
	_parts_in = PARTS


# El otro también ataca y se encuentran en el medio. Devuelve cuándo chocan
func _join(opening: ClashBlow) -> float:
	var reply := ClashBlow.new(opening.target, opening.attacker)
	var meets := maxf(opening.time_to_hit(), reply.time_to_hit())
	for blow: ClashBlow in [opening, reply]:
		blow.share = 0.5
		blow.wait = meets - blow.time_to_hit()
	blows.append(reply)
	return meets


# Golpes de cerca, uno detrás de otro, mientras haya tiempo. Hasta tres
func _exchange(last: ClashFighter, at: float, until: float) -> float:
	for i in randi_range(1, 2):
		var next := last if randf() < AGAIN else rival_of(last)
		if next.is_beaten and randf() > LOSER_ANSWERS:
			next = rival_of(next)
		var blow := ClashBlow.new(next, rival_of(next), false, true)
		blow.wait = at + randf_range(ANSWERS.x, ANSWERS.y) + (0.2 if next == last else 0.0)
		if blow.wait + blow.time_to_hit() > until:
			break
		blows.append(blow)
		at = blow.wait + blow.time_to_hit()
		last = next
	return at


# Ya se sabe quién cae: el que pierde contesta poco, y el último golpe llega cuando se cumple el tiempo
func _finish(left: float) -> void:
	var loser := one if one.is_beaten else other
	var winner := rival_of(loser)
	var last := ClashBlow.new(winner, loser, true, true)
	var opening := ClashBlow.new(winner, loser)
	var ends := maxf(left - 0.05, 0)
	var at := opening.time_to_hit()
	if at + ANSWERS.y + last.time_to_hit() > ends:
		opening.is_last = true   # no hay tiempo para más
		opening.wait = maxf(ends - at, 0)
		blows.append(opening)
		return
	blows.append(opening)
	at = _exchange(winner, at, ends - last.time_to_hit() - ANSWERS.x)
	last.wait = maxf(ends - last.time_to_hit(), at + ANSWERS.x)
	blows.append(last)


# De un salto, cada uno a su lugar. El que casi no se movió se queda donde está
func _part() -> void:
	_calm = randf_range(TENSION.x, TENSION.y)
	for fighter: ClashFighter in [one, other]:
		if fighter.drawing.is_away():
			fighter.drawing.spring_back()


## Este ya no pelea: sus golpes no llegan, y el otro deja de ir perdiendo.
func drop_out(fighter: ClashFighter) -> void:
	if fighter not in [one, other]:
		return
	blows = blows.filter(func(blow: ClashBlow) -> bool: return blow.attacker != fighter)
	rival_of(fighter).recover()


func rival_of(fighter: ClashFighter) -> ClashFighter:
	return other if fighter == one else one
