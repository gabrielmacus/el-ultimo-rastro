class_name PlayCardHandler
extends RefCounted
## Jugar una carta de la mano. No sabe si es una lanza o una venda: aplica lo que dice su ficha.

var _encounters: EncounterRepository
var _animal_turn: AnimalTurn


func _init(encounters: EncounterRepository, animal_turn: AnimalTurn) -> void:
	_encounters = encounters
	_animal_turn = animal_turn


## Las que van contra uno necesitan saber cuál. Las que cuidan son para el explorador, o para su compañero si se lo
## elige, y valen contra todos los que vayan contra el que se cuida.
func handle(card: CardData, target_id := 0) -> void:
	var encounter := _encounters.current
	if encounter == null or not encounter.can_play(card):
		return
	var target: FoeData = null   # si alcanza a todos, ninguno en particular
	if card.type.needs_target():
		target = encounter.get_foe(target_id) if target_id != 0 else encounter.foes[0]
		if target == null:
			return
	var helped := encounter.ally if target == null and encounter.ally != null and encounter.ally.id == target_id else null
	var helped_id := 0 if helped == null else helped.id
	var countered := encounter.foes.filter(func(foe: FoeData) -> bool:
		return (foe == target or (target == null and foe.target_id == helped_id)) and foe.is_countered_by(card.type))
	if card.type.reaches_all:
		countered = encounter.foes.filter(func(foe: FoeData) -> bool: return foe.is_countered_by(card.type))
	encounter.plays_left -= 1
	if helped == null:
		encounter.block += card.type.block
	else:
		helped.block += card.type.block
	for foe: FoeData in countered:
		foe.strength = foe.strength * (100 - card.type.counter_prevents) / 100
	EventBus.publish(CardPlayedEvent.new(
		encounter.explorer_id, card, not countered.is_empty(), 0 if target == null else target.id, helped_id))
	if card.type.heal > 0:
		EventBus.publish(ActorHealedEvent.new(
			encounter.explorer_id if helped == null else helped.id, card.type.heal))
	if card.type.reaches_all:
		for foe: FoeData in encounter.foes.duplicate():
			_hit(encounter, card, foe, foe in countered)
	elif target != null:
		_hit(encounter, card, target, not countered.is_empty())
	encounter.discard(card)
	if encounter.foes.is_empty():
		_encounters.current = null
		EventBus.publish(EncounterEndedEvent.new(encounter, EncounterResult.Kind.WON))


func _hit(encounter: EncounterData, card: CardData, target: FoeData, is_counter: bool) -> void:
	var damage := encounter.statuses.hit(card.damage() * (CardType.COUNTER_TIMES if is_counter else 1))
	if is_counter:
		damage += card.type.counter_damage
	for status in card.type.statuses:
		if status.turns_away and target.type.fearless:
			EventBus.publish(StatusResistedEvent.new(target.id))
			continue
		var amount := card.type.amount_of(status, is_counter)
		target.statuses.add(status, amount)
		EventBus.publish(StatusLeftEvent.new(target.id, status, amount))
	encounter.turn_away(target)
	if damage > 0:
		EventBus.publish(ActorHurtEvent.new(target.id, damage))
		_animal_turn.drop_if_fallen(encounter, target)
