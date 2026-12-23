class_name FoeData
extends RefCounted
## Uno de los que pelean solos, en contra o al lado del explorador: lo que está por hacer y lo que tiene encima.

var id: int
var type: AnimalType
var statuses := StatusSet.new()
var next_move: AnimalMove
var target_id := 0   # contra quién va; 0 = el explorador
var block := 0   # lo que el explorador frena por él, si está de su lado
var is_ally := false
var strength := 100   # con cuánto de su golpe va a llegar, en porcentaje
var lost_move: bool:   # este turno no hace nada
	get:
		var goes_elsewhere := statuses.turns_away() and target_id != 0 and not is_ally
		var is_held := statuses.actions_lost() > 0 and not goes_elsewhere
		return strength == 0 or is_held or (next_move.damage > 0 and not statuses.can_hit())


func _init(animal_id: int, animal_type: AnimalType) -> void:
	id = animal_id
	type = animal_type


## Elige qué va a hacer. No repite la jugada anterior, si tiene otra.
func prepare(random: RandomNumberGenerator) -> void:
	strength = 100
	var options := type.moves.filter(func(move: AnimalMove) -> bool: return move != next_move)
	if options.is_empty():
		options = type.moves
	next_move = options[random.randi_range(0, options.size() - 1)]


## Cambia contra quién va. Lo que el explorador le frenó era para él.
func turn_to(new_target_id: int) -> void:
	target_id = new_target_id
	strength = 100


## Lo que va a doler si no se frena nada.
func expected_damage() -> int:
	if next_move.damage == 0 or lost_move:
		return 0
	return statuses.hit(next_move.damage) * strength / 100


## Si es el momento de esta carta: está por hacer lo que ella contrarresta.
func is_countered_by(card: CardType) -> bool:
	return not lost_move and card.counters != Gesture.Kind.NONE and card.counters == next_move.gesture
