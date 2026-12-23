class_name AnimalTurn
extends RefCounted
## Lo que pasa cuando les toca a los que pelean solos: cada uno hace lo que anunció, contra el explorador o contra otro,
## salvo que haya perdido la jugada, y a todos les corren los estados que tienen encima.

var _get_health: GetHealthHandler


func _init(get_health: GetHealthHandler) -> void:
	_get_health = get_health


func play(encounter: EncounterData, attackers: Array[FoeData]) -> void:
	# Los del explorador valieron en su turno. Los que reciba ahora son para el que viene
	encounter.statuses.pass_turn()
	for foe in attackers:
		if foe in encounter.foes or foe == encounter.ally:
			_act(encounter, foe)
		if _get_health.handle(encounter.explorer_id) == 0:
			return
	_drain(encounter.statuses, encounter.explorer_id)


## Saca de la pelea al que ya no tiene vida.
func drop_if_fallen(encounter: EncounterData, foe: FoeData, by: AnimalType = null) -> void:
	if _get_health.handle(foe.id) > 0:
		return
	var was_ally := foe == encounter.ally
	encounter.remove(foe)
	if was_ally:
		EventBus.publish(AllyFellEvent.new(encounter.explorer_id, foe.id, foe.type))
		return
	EventBus.publish(AnimalFellEvent.new(encounter.explorer_id, foe.id, foe.type, by))


func _act(encounter: EncounterData, foe: FoeData) -> void:
	var move := foe.next_move
	var target := encounter.get_fighter(foe.target_id)
	var lost_move := foe.lost_move
	var damage := 0 if lost_move else foe.expected_damage()
	if target == null:
		var blocked := mini(encounter.block, damage)
		encounter.block -= blocked
		damage -= blocked
	elif target == encounter.ally:
		var blocked := mini(target.block, damage)
		target.block -= blocked
		damage -= blocked
	var target_id := encounter.explorer_id if target == null else target.id
	EventBus.publish(AnimalActedEvent.new(foe.id, move, damage, lost_move, 0 if target == null else target_id))
	if damage > 0:
		EventBus.publish(ActorHurtEvent.new(target_id, damage))
	if move.damage > 0 or lost_move:
		foe.statuses.spend_power()
	if not lost_move:
		_leave(foe.statuses, foe.id, move.on_itself)
		if damage > 0 or move.damage == 0:
			_leave(encounter.statuses if target == null else target.statuses, target_id, move.on_explorer)
	if target != null:
		if target != encounter.ally:
			encounter.turn_away(target)
		drop_if_fallen(encounter, target, foe.type)
	_drain(foe.statuses, foe.id)
	foe.statuses.pass_turn()
	drop_if_fallen(encounter, foe)


func _leave(on_someone: StatusSet, actor_id: int, statuses: Dictionary[StatusType, int]) -> void:
	for status in statuses:
		on_someone.add(status, statuses[status])
		EventBus.publish(StatusLeftEvent.new(actor_id, status, statuses[status]))


func _drain(on_someone: StatusSet, actor_id: int) -> void:
	var lost := on_someone.drain()
	if lost > 0:
		EventBus.publish(ActorHurtEvent.new(actor_id, lost, true))
