class_name GuideAnimalHandler
extends RefCounted
## Hacia dónde va uno de los que andan por el mapa, animal o persona. Las reglas son las mismas para todos: mira quién
## tiene cerca, y lo que hace depende de lo que ese otro le provoca (`Feeling`). Rodea lo que tenga en el medio.
## Devuelve su velocidad en metros por segundo.

const CATCH := 1.0       # metros
const JOIN_REACH := Company.JOINS_FROM   # metros hasta donde otro que también andaba peleando entra en la pelea
const PACK := 3   # cuántos entran, a lo sumo
const FIRE_REACH := 6.0  # metros
const KEEPS_TRACK := 1.5   # cuánto más lejos ve si ya le estaba prestando atención
const TALKS_AT := 2.5   # metros: se queda quieto para que le hablen
const GREETS_FOR := 8.0   # segundos; después sigue con lo suyo
const CALM_MINUTES := 150.0   # hasta volver a arrimarse
const TOGETHER := 4.0   # metros: con uno de los suyos a esta distancia, caminan juntos
const CATCHES_UP := 1.4   # cuánto más rápido camina el que se quedó atrás
const HOME_REACH := 8.0   # metros
const SEEN_FROM := 13.0   # metros: entre ellos se buscan solo si hay un explorador para verlo
const FACE_TO_FACE := Vector2(0.7071, -0.7071)   # de izquierda a derecha para quien mira
const GIVES_UP := 12.0   # segundos persiguiendo a otro sin alcanzarlo
const RESTS_MINUTES := 60.0   # hasta buscar a otro, si no lo alcanzó
const LEAVES_MINUTES := 20.0   # lo más que tarda en irse el que abandona una pelea
const KEEPS_OFF := 0.5   # metros que deja hasta el borde de un pozo
const HEADLONG := 3.0   # metros: con el otro así de cerca, no mira por dónde pisa
const AT_POST := 0.6   # metros: el que cuida un lugar no se aparta más que esto
const TOUCHES := 1.1   # metros: tan cerca, despierta aunque no haya ruido

var _animals: AnimalRepository
var _get_position: GetPositionHandler
var _get_pace: GetPaceHandler
var _get_day: GetDayHandler
var _get_camp: GetCampHandler
var _steering: Steering
var _clash: Clash
var _company: Company
var _stalk: Stalk
var _random: RandomNumberGenerator


func _init(
		animals: AnimalRepository, get_position: GetPositionHandler, get_pace: GetPaceHandler, get_day: GetDayHandler,
		get_camp: GetCampHandler, steering: Steering, get_health: GetHealthHandler, random: RandomNumberGenerator,
) -> void:
	_animals = animals
	_get_position = get_position
	_get_pace = get_pace
	_get_day = get_day
	_get_camp = get_camp
	_steering = steering
	_random = random
	_clash = Clash.new(animals, get_health, random)
	_company = Company.new(animals, get_position)
	_stalk = Stalk.new(animals, steering)


func handle(id: int, delta: float) -> Vector2:
	if _get_pace.handle(id) == 0:   # atrapado: ni camina, ni agarra a nadie, ni sigue con lo que hacía
		var trapped := _animals.get_animal(id)
		if trapped.rival != 0:
			_clash.stop(id)
		trapped.mood = Mood.Kind.ROAMING
		trapped.is_hidden = false
		return Vector2.ZERO
	if _is_still(id, delta):
		return Vector2.ZERO
	return _steering.unstick(_animals.get_animal(id), _get_position.handle(id), _go_round(id, _decide(id, delta)) * _get_pace.handle(id), delta)


# El pozo que ya se ve, o que pusieron los suyos, lo rodea. Persiguiendo o escapando muy justo, no lo mira
func _go_round(id: int, velocity: Vector2) -> Vector2:
	if not _animals.has_animal(id) or velocity.is_zero_approx():
		return velocity
	var animal := _animals.get_animal(id)
	var place := _get_position.handle(id)
	if animal.mood in [Mood.Kind.CHASING, Mood.Kind.LEAVING] \
			and place.distance_to(_place_of(animal.target, _get_position.handle(_nearest_explorer(place)))) <= HEADLONG:
		return velocity
	for hole in _animals.holes:
		if hole.is_filled or not (hole.is_open or (hole.side != &"" and hole.side == animal.type.side)):
			continue
		var towards := place.direction_to(hole.position)
		if place.distance_to(hole.position) > hole.hole() + KEEPS_OFF or velocity.dot(towards) <= 0:
			continue
		var aside := towards.orthogonal()
		return aside * velocity.length() * (1.0 if velocity.dot(aside) >= 0 else -1.0)
	return velocity


# Duerme, se está levantando o quedó aturdido. Quien corre cerca lo inquieta, y si sigue lo despierta; quien casi lo toca, enseguida
func _is_still(id: int, delta: float) -> bool:
	var animal := _animals.get_animal(id)
	if animal.is_asleep and animal.type.hears > 0:
		var hears := false
		for explorer_id in _animals.explorers:
			var distance := _get_position.handle(id).distance_to(_get_position.handle(explorer_id))
			if distance <= animal.type.hears and _get_pace.is_heard(explorer_id):
				hears = true
				animal.disturbed_by = explorer_id
			animal.unrest = 1.0 if distance <= TOUCHES else animal.unrest
		animal.unrest = clampf(animal.unrest + (delta / AnimalData.STIRS if hears else -delta / AnimalData.SETTLES if animal.unrest < 1 else 0.0), 0, 1)
		if animal.unrest >= 1:
			animal.wake()
			EventBus.publish(AnimalWokeEvent.new(id, animal.type, _get_position.handle(id)))
	animal.still_for -= 0.0 if animal.is_asleep else delta
	if not animal.is_asleep and animal.still_for <= 0:
		return false
	animal.mood = Mood.Kind.ASLEEP
	return true


func _decide(id: int, delta: float) -> Vector2:
	var animal := _animals.get_animal(id)
	var position := _get_position.handle(id)
	var explorer_id := _nearest_explorer(position)
	var explorer := _get_position.handle(explorer_id)
	_clash.forget_if_gone(animal)
	if animal.rival == 0 and _is_free(animal):
		animal.rival = _company.whom_to_fight(id)
	if animal.rival == 0:
		animal.fights_on = false
	elif position.distance_to(explorer) > CATCH * 2:
		animal.leaves_until = 0   # el explorador ya se apartó: si vuelve a meterse, entra
	var mood := Mood.Kind.CLASHING if animal.rival != 0 else _look_around(id, animal, position, explorer_id)
	_notice(id, animal, mood, position.distance_to(explorer), explorer_id)
	if mood != animal.mood:
		_tell_if_it_stalks(id, animal, mood)
		animal.looks_in = 0
		animal.busy_for = 0
		if mood == Mood.Kind.GREETING and _comes_to_talk(animal):
			EventBus.publish(AnimalGreetedEvent.new(id, animal.type))
	animal.looks_in -= delta
	animal.busy_for += delta
	animal.mood = mood
	if animal.type.fears_fire and _is_by_the_fire(position):
		return _steering.run_from(animal, position, [_get_camp.handle().position]) * animal.type.chase_speed
	if animal.would_fight_explorers() and mood != Mood.Kind.LEAVING and position.distance_to(explorer) <= CATCH and _get_pace.handle(explorer_id) > 0 \
			and not _is_safe(animal, explorer) and _get_day.handle().minutes >= animal.leaves_until:
		var pack := _pack(id, explorer)
		var ally := _company.ally_against(pack.keys(), explorer_id)
		var left_out := _stop_clashes(pack)
		if ally != 0:
			_clash.stop(ally)
		EventBus.publish(ExplorerCaughtEvent.new(
			explorer_id, pack, left_out, ally, null if ally == 0 else _animals.get_animal(ally).type))
		return Vector2.ZERO
	match mood:
		Mood.Kind.CLASHING:
			return _fight(id, animal, position)
		Mood.Kind.CHASING:
			return _chase(id, animal, position)
		Mood.Kind.LURKING:
			return _creep(animal, position, delta)
		Mood.Kind.LEAVING:
			return _steering.run_from(animal, position, _scary_places(animal, explorer)) * animal.type.chase_speed
		Mood.Kind.WARNING, Mood.Kind.EATING:
			animal.direction = Vector2.ZERO
			return Vector2.ZERO
		Mood.Kind.GREETING:
			return _greet(animal, position, explorer)
	return _wander(id, animal, position, explorer, delta) * animal.type.roam_speed


# Cuenta que se fijó en el explorador, una vez por motivo. A quien confía en él, o quiere que lo dejen en paz, no le llama la atención
func _notice(id: int, animal: AnimalData, mood: Mood.Kind, distance: float, explorer_id: int) -> void:
	var had_seen := animal.sees_explorer
	animal.sees_explorer = not _is_slipped_by(animal, explorer_id, distance) and distance <= _sight(animal) * (KEEPS_TRACK if had_seen else 1.0)
	if mood == Mood.Kind.CLASHING or _is_calm(animal) or animal.feeling_for_explorers() == Feeling.Kind.GREETS:
		return
	var why := ExplorerNoticedEvent.Why.SPOTTED
	if mood == Mood.Kind.CHASING and animal.mood != mood and animal.target == explorer_id:
		why = ExplorerNoticedEvent.Why.CHASED
	elif mood == Mood.Kind.GREETING and animal.mood != mood:
		why = ExplorerNoticedEvent.Why.TOO_CLOSE
	elif had_seen or not animal.sees_explorer:
		return
	EventBus.publish(ExplorerNoticedEvent.new(id, animal.type, why, distance))


# Si puede ir a ayudar: no se está yendo ni persigue a un explorador
func _is_free(animal: AnimalData) -> bool:
	return _get_day.handle().minutes >= animal.leaves_until \
		and not (animal.mood == Mood.Kind.CHASING and animal.target in _animals.explorers)


# El más cercano de los que le provocan algo. Al que ya seguía lo suelta más tarde
func _look_around(id: int, animal: AnimalData, position: Vector2, explorer_id: int) -> Mood.Kind:
	var now := _get_day.handle().minutes
	var explorer := _get_position.handle(explorer_id)
	var sight := _sight(animal)
	if now < animal.leaves_until and position.distance_to(_place_of(animal.target, explorer)) <= sight * KEEPS_TRACK:
		return Mood.Kind.LEAVING
	animal.leaves_until = 0
	var feared := animal.fears
	animal.fears = []
	if now < animal.eats_until:
		return Mood.Kind.EATING
	var is_attentive := animal.mood in [Mood.Kind.WARNING, Mood.Kind.CHASING, Mood.Kind.LEAVING, Mood.Kind.LURKING]
	var nearest := INF
	var found := 0
	var mood := Mood.Kind.ROAMING
	var others := _animals.ids()
	others.append(explorer_id)
	for other in others:
		if other == id or (other != explorer_id and _get_pace.handle(other) == 0):
			continue   # el que está en un pozo no es de temer, ni se lo alcanza
		var distance := position.distance_to(_get_position.handle(other))
		var reach := sight * KEEPS_TRACK if is_attentive and (other == animal.target or other in feared) else sight
		if distance > reach:
			continue
		if other == explorer_id and _is_slipped_by(animal, explorer_id, distance):
			continue
		var wants := _towards_explorer(animal, explorer, distance) if other == explorer_id \
			else _towards_other(id, animal, other, distance, position.distance_to(explorer))
		if wants == Mood.Kind.LEAVING:
			animal.fears.append(other)
		if wants != Mood.Kind.ROAMING and distance < nearest:
			nearest = distance
			found = other
			mood = wants
	if mood != Mood.Kind.ROAMING:
		var is_after := animal.mood == Mood.Kind.CHASING and animal.target == found
		animal.target = found
		if mood == Mood.Kind.CHASING and not is_after and _can_stalk(animal, position, nearest):
			return Mood.Kind.LURKING
		return mood
	if animal.is_posted:
		return Mood.Kind.ROAMING   # no deja su lugar para saludar
	return _welcome(animal, position.distance_to(explorer))


# De noche, el que cuida un lugar no ve a quien pasa despacio y sin ruido, salvo que ya lo siga o casi lo toque
func _is_slipped_by(animal: AnimalData, explorer_id: int, distance: float) -> bool:
	return animal.is_posted and animal.mood != Mood.Kind.CHASING and distance > TOUCHES \
		and _get_day.handle().phase() == DayPhase.Kind.NIGHT and not _get_pace.is_heard(explorer_id)


func _towards_explorer(animal: AnimalData, explorer: Vector2, distance: float) -> Mood.Kind:
	if _is_calm(animal) or _is_safe(animal, explorer):
		return Mood.Kind.ROAMING
	match animal.feeling_for_explorers():
		Feeling.Kind.ATTACKS:
			return Mood.Kind.CHASING
		Feeling.Kind.GUARDS:
			return Mood.Kind.CHASING if animal.mood == Mood.Kind.CHASING or distance <= animal.type.space \
				else Mood.Kind.WARNING
		Feeling.Kind.AVOIDS:
			return Mood.Kind.ROAMING if distance <= CATCH else Mood.Kind.LEAVING
	return Mood.Kind.ROAMING


# Buscarse, se buscan de vez en cuando y si hay alguien para verlo. Escapar, siempre
func _towards_other(id: int, animal: AnimalData, other_id: int, distance: float, explorer_distance: float) -> Mood.Kind:
	var other := _animals.get_animal(other_id)
	var now := _get_day.handle().minutes
	var feeling := Feeling.between(animal.type, other.type)
	if feeling == Feeling.Kind.AVOIDS:
		return Mood.Kind.LEAVING
	if feeling == Feeling.Kind.IGNORES or now < _animals.quiet_until or explorer_distance > SEEN_FROM \
			or now < other.leaves_until or other.rival != 0:
		return Mood.Kind.ROAMING
	if _company.is_outmatched(id, other_id):
		return Mood.Kind.LEAVING
	var is_after := animal.mood == Mood.Kind.CHASING and animal.target == other_id
	if feeling == Feeling.Kind.ATTACKS or is_after or distance <= animal.type.space:
		return Mood.Kind.CHASING
	# Al que ya viene por él, lo espera
	return Mood.Kind.WARNING if other.target == id and other.mood == Mood.Kind.CHASING else Mood.Kind.ROAMING


func _welcome(animal: AnimalData, distance: float) -> Mood.Kind:
	if animal.would_fight_explorers():
		return Mood.Kind.ROAMING
	var is_near := distance <= TALKS_AT or (_comes_to_talk(animal) and distance <= _sight(animal))
	return Mood.Kind.GREETING if is_near else Mood.Kind.ROAMING


# Si se arrima por su cuenta. A los demás apenas les importa que uno pase cerca
func _comes_to_talk(animal: AnimalData) -> bool:
	return animal.feeling_for_explorers() == Feeling.Kind.GREETS and not _is_calm(animal)


# Una vez que saltó, ya no se vuelve a esconder
func _can_stalk(animal: AnimalData, position: Vector2, distance: float) -> bool:
	return distance > animal.type.pounces_from and animal.type.pounces_from > 0 \
		and _stalk.has_cover(position, _get_position.handle(animal.target), animal.type.pounces_from)


# De pasto en pasto, y quieto de a ratos. Al que no es un explorador no lo espera para siempre
func _creep(animal: AnimalData, position: Vector2, delta: float) -> Vector2:
	if _animals.has_animal(animal.target) and animal.busy_for >= GIVES_UP:
		_animals.quiet_until = _get_day.handle().minutes + RESTS_MINUTES
	return _stalk.creep(animal, position, _get_position.handle(animal.target), delta)


func _tell_if_it_stalks(id: int, animal: AnimalData, mood: Mood.Kind) -> void:
	if mood == Mood.Kind.LURKING:
		animal.hides_in = 0
		animal.is_hidden = false
		EventBus.publish(AnimalLurkedEvent.new(id, _get_position.handle(id)))
	elif mood == Mood.Kind.CHASING and animal.mood == Mood.Kind.LURKING:
		EventBus.publish(AnimalPouncedEvent.new(id, animal.type, _get_position.handle(id)))


func _chase(id: int, animal: AnimalData, position: Vector2) -> Vector2:
	var target := _get_position.handle(animal.target)
	if _animals.has_animal(animal.target):
		if position.distance_to(target) <= Clash.APART and _steering.is_open(position, target):
			_clash.start(id, animal.target, _get_day.handle().minutes)
			return Vector2.ZERO
		if animal.busy_for >= GIVES_UP:
			_animals.quiet_until = _get_day.handle().minutes + RESTS_MINUTES
	return _steering.go_to(animal, position, target) * animal.type.chase_speed


func _fight(id: int, animal: AnimalData, position: Vector2) -> Vector2:
	var place := _get_position.handle(animal.rival)
	var rival := _animals.get_animal(animal.rival)
	if rival.rival != id and rival.mood not in [Mood.Kind.CHASING, Mood.Kind.CLASHING]:
		animal.rival = 0   # ya no hace falta
		return Vector2.ZERO
	if position.distance_to(place) > Clash.APART + Clash.IN_PLACE or not _steering.is_open(position, place):
		return _steering.go_to(animal, position, place) * animal.type.chase_speed
	if rival.rival == 0:
		_clash.start(id, animal.rival, _get_day.handle().minutes)
	elif rival.rival == id and not animal.is_beaten and not rival.is_beaten and not animal.fights_on and _company.is_outmatched(id, animal.rival):
		return _give_up(id, animal, position)
	_clash.finish_if_over(id, animal, (position + place) / 2, _get_day.handle().minutes)
	if animal.rival == 0 or not _animals.has_animal(id) or rival.rival != id:
		return Vector2.ZERO
	return _take_place(id, animal, position, place) * animal.type.chase_speed


# Se plantan frente a frente, a un salto, y de costado a quien mira. Si ahí no hay lugar, pelean donde están
func _take_place(id: int, animal: AnimalData, position: Vector2, rival_place: Vector2) -> Vector2:
	var middle := (position + rival_place) / 2
	if animal.stands == Vector2.ZERO:
		animal.stands = FACE_TO_FACE * signf((position - middle).dot(FACE_TO_FACE))
	var turned := clampf((_clash.seconds(id, animal) - Clash.CIRCLES_AT) / Clash.CIRCLES_FOR, 0, 1) if animal.circles else 0.0
	var side := animal.stands.rotated(turned * PI) * Clash.APART / 2
	var spot := middle + side
	if position.distance_to(spot) <= Clash.IN_PLACE or not _steering.is_open(middle, spot) or not _steering.is_open(middle, middle - side):
		return Vector2.ZERO
	return position.direction_to(spot)


# Les cayeron encima los amigos del otro
func _give_up(id: int, animal: AnimalData, position: Vector2) -> Vector2:
	animal.target = animal.rival
	animal.fears = []
	animal.leaves_until = _get_day.handle().minutes + LEAVES_MINUTES
	_clash.stop(id)
	return _steering.run_from(animal, position, [_get_position.handle(animal.target)]) * animal.type.chase_speed


# Se arrima, espera un rato por si le hablan, y sigue
func _greet(animal: AnimalData, position: Vector2, explorer: Vector2) -> Vector2:
	if animal.busy_for >= GREETS_FOR:
		animal.busy_for = 0
		animal.calm_until = maxf(animal.calm_until, _get_day.handle().minutes + CALM_MINUTES)
	if position.distance_to(explorer) <= TALKS_AT:
		return Vector2.ZERO
	return _steering.go_to(animal, position, explorer) * animal.type.roam_speed * 1.5


# Sin nadie que le importe: con los suyos, cerca de su casa, o para el lado de los exploradores
func _wander(id: int, animal: AnimalData, position: Vector2, explorer: Vector2, delta: float) -> Vector2:
	if animal.is_posted:
		return _steering.go_to(animal, position, animal.home) if position.distance_to(animal.home) > AT_POST else Vector2.ZERO
	if animal.type.walks_together:
		for other in _animals.ids():
			var friend := _animals.get_animal(other)
			var place := _get_position.handle(other)
			if other < id and friend.type.side == animal.type.side and friend.mood == Mood.Kind.ROAMING \
					and position.distance_to(place) <= TOGETHER:
				if position.distance_to(place) > Clash.REACH:
					return _steering.go_to(animal, position, place) * CATCHES_UP
				animal.direction = friend.direction
				return animal.direction
	var towards := position.direction_to(explorer)
	if animal.has_home:
		towards = position.direction_to(animal.home) if position.distance_to(animal.home) > HOME_REACH \
			else Vector2.from_angle(_random.randf() * TAU)
	elif _is_calm(animal):
		towards = -towards
	return _steering.roam(animal, position, towards, delta)


# El que alcanzó al explorador, los suyos, y los que ya andaban peleando cerca. Entran los que le harían frente
func _pack(id: int, explorer: Vector2) -> Dictionary[int, AnimalType]:
	var pack: Dictionary[int, AnimalType] = {id: _animals.get_animal(id).type}
	for other in _animals.ids():
		var animal := _animals.get_animal(other)
		var is_in := animal.mood in [Mood.Kind.CHASING, Mood.Kind.CLASHING] \
			or _company.are_friends(animal, _animals.get_animal(id))
		if pack.size() < PACK and is_in \
				and animal.would_fight_explorers() and _get_position.handle(other).distance_to(explorer) <= JOIN_REACH:
			pack[other] = animal.type
	return pack


# Los que entran dejan lo que estaban haciendo. Devuelve contra quiénes era, si no entran también
func _stop_clashes(pack: Dictionary[int, AnimalType]) -> Array[int]:
	var left_out: Array[int] = []
	for id in pack:
		var rival := _animals.get_animal(id).rival
		if rival != 0 and rival not in pack and rival not in left_out:
			left_out.append(rival)
		_clash.stop(id)
	return left_out


func _is_calm(animal: AnimalData) -> bool:
	return _get_day.handle().minutes < animal.calm_until


func _sight(animal: AnimalData) -> float:
	var is_night := _get_day.handle().phase() == DayPhase.Kind.NIGHT
	return animal.type.sight_at_night if is_night else animal.type.sight


func _is_safe(animal: AnimalData, place: Vector2) -> bool:
	return animal.type.fears_fire and _is_by_the_fire(place)


func _is_by_the_fire(position: Vector2) -> bool:
	var camp := _get_camp.handle()
	return camp.has_fire and camp.position.distance_to(position) <= FIRE_REACH


# Dónde están todos los que lo asustan. El que ya no asusta por sí mismo, pero dejó una pelea, es su `target`
func _scary_places(animal: AnimalData, explorer: Vector2) -> Array[Vector2]:
	var places: Array[Vector2] = [_place_of(animal.target, explorer)]
	for other in animal.fears:
		if other != animal.target and (_animals.has_animal(other) or other in _animals.explorers):
			places.append(_place_of(other, explorer))
	return places


# Si ya no está, no importa dónde: el explorador
func _place_of(id: int, explorer: Vector2) -> Vector2:
	return _get_position.handle(id) if _animals.has_animal(id) else explorer


func _nearest_explorer(position: Vector2) -> int:
	var nearest := _animals.explorers[0]
	for explorer_id in _animals.explorers:
		if _get_position.handle(explorer_id).distance_squared_to(position) \
				< _get_position.handle(nearest).distance_squared_to(position):
			nearest = explorer_id
	return nearest
