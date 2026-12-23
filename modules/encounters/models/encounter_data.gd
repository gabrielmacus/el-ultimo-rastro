class_name EncounterData
extends RefCounted
## La mesa: quiénes se enfrentan y las cartas repartidas.

const HAND_SIZE := 4
const PLAYS_PER_TURN := 2
const SWAPS_PER_TURN := 1

var explorer_id: int
var foes: Array[FoeData] = []   # los que siguen en pie
var fallen: Array[AnimalType] = []
var ally: FoeData   # quien pelea al lado del explorador; null = nadie
var is_crowd: bool:   # empezó contra más de uno
	get:
		return foes.size() + fallen.size() > 1
var hand: Array[CardData] = []
var plays_left := 0
var swaps_left := 0
var block := 0   # se va gastando con cada golpe del turno
var statuses := StatusSet.new()   # los del explorador

var _draw_pile: Array[CardData] = []
var _discard_pile: Array[CardData] = []
var _random: RandomNumberGenerator


func _init(
		new_explorer_id: int, new_foes: Array[FoeData], deck: Array[CardData], random: RandomNumberGenerator,
		new_ally: FoeData = null,
) -> void:
	explorer_id = new_explorer_id
	foes = new_foes
	ally = new_ally
	if ally != null:
		ally.is_ally = true
	_random = random
	_discard_pile.assign(deck)


## Las cartas que no se jugaron siguen en la mano: solo se repone lo que falta. Contra varios se juega una más por
## cada uno, para que tenga respuesta.
func begin_turn() -> void:
	plays_left = maxi(1, PLAYS_PER_TURN + foes.size() - 1 - statuses.actions_lost())
	swaps_left = SWAPS_PER_TURN
	block = 0
	for foe in foes:
		foe.prepare(_random)
		# El explorador es uno más de los que tiene en contra
		var targets := rivals_of(foe)
		targets.append(0)
		foe.target_id = targets[_random.randi_range(0, targets.size() - 1)]
		turn_away(foe)
	if ally != null:
		ally.block = 0
		ally.prepare(_random)
		ally.target_id = foes[_random.randi_range(0, foes.size() - 1)].id
	for i in HAND_SIZE - hand.size():
		_draw_card()


func get_foe(id: int) -> FoeData:
	for foe in foes:
		if foe.id == id:
			return foe
	return null


## Cualquiera de los que pelean solos, de los dos lados.
func get_fighter(id: int) -> FoeData:
	return ally if ally != null and ally.id == id else get_foe(id)


## Sale de la pelea. El que iba contra él se queda sin a quién pegarle este turno, salvo el compañero, que busca a otro.
func remove(fallen_foe: FoeData) -> void:
	if fallen_foe == ally:
		ally = null
	else:
		foes.erase(fallen_foe)
		fallen.append(fallen_foe.type)
		if ally != null and ally.target_id == fallen_foe.id and not foes.is_empty():
			ally.target_id = foes[0].id
	for foe in foes:
		if foe.target_id == fallen_foe.id:
			foe.target_id = 0
			foe.strength = 0


## Los otros que no son de su bando. El compañero del explorador está en contra de todos.
func rivals_of(foe: FoeData) -> Array[int]:
	var rivals: Array[int] = []
	for other in foes:
		if other.type.side != foe.type.side:
			rivals.append(other.id)
	if ally != null and foe != ally:
		rivals.append(ally.id)
	return rivals


## Si algo que tiene encima lo aparta del explorador, se va contra otro. Sin otro, se queda.
func turn_away(foe: FoeData) -> void:
	var rivals := rivals_of(foe)
	if foe.target_id == 0 and foe.statuses.turns_away() and not rivals.is_empty():
		foe.turn_to(rivals[_random.randi_range(0, rivals.size() - 1)])


## Lo que le va a doler al explorador entre todos, con lo que ya frenó.
func damage_to_take() -> int:
	var damage := 0
	for foe in foes:
		if foe.target_id == 0:
			damage += foe.expected_damage()
	return maxi(0, damage - block)


## Una que lastima no se puede jugar si el explorador no puede pegar.
func can_play(card: CardData) -> bool:
	return plays_left > 0 and card in hand and (card.type.damage == 0 or statuses.can_hit())


func discard(card: CardData) -> void:
	hand.erase(card)
	if not card.is_lost():
		_discard_pile.append(card)


## Si queda otra carta para sacar.
func can_swap() -> bool:
	return swaps_left > 0 and not (_draw_pile.is_empty() and _discard_pile.is_empty())


## Saca primero y deja después: nunca vuelve la misma.
func swap(card: CardData) -> void:
	swaps_left -= 1
	_draw_card()
	discard(card)


func _draw_card() -> void:
	if _draw_pile.is_empty():
		_shuffle_discards()
	if not _draw_pile.is_empty():
		hand.append(_draw_pile.pop_back())


func _shuffle_discards() -> void:
	while not _discard_pile.is_empty():
		_draw_pile.append(_discard_pile.pop_at(_random.randi_range(0, _discard_pile.size() - 1)))
