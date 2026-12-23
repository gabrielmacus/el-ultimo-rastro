class_name RememberDeedHandler
extends RefCounted
## Un explorador hizo algo que a una tribu le importa: confía más o menos en él. Solo cuenta lo que alguno de ellos vio.

const SEEN_FROM := 13.0   # metros

var _tribes: TribeRepository
var _get_position: GetPositionHandler
var _get_opinion: GetOpinionHandler
var _get_host: GetHostHandler
var _review_welcome: ReviewWelcomeHandler


func _init(
		tribes: TribeRepository, get_position: GetPositionHandler, get_opinion: GetOpinionHandler,
		get_host: GetHostHandler, review_welcome: ReviewWelcomeHandler,
) -> void:
	_tribes = tribes
	_get_position = get_position
	_get_opinion = get_opinion
	_get_host = get_host
	_review_welcome = review_welcome


func on_place_entered(event: PlaceEnteredEvent) -> void:
	_tribes.visited = _get_host.handle(event.place.type)


func on_item_offered(event: ItemOfferedEvent) -> void:
	if event.answer == TradeAnswer.Kind.ACCEPTED:
		_remember(_tribes.visited, event.explorer_id, Deed.Kind.TRADED)


func on_option_chosen(event: OptionChosenEvent) -> void:
	var trust := event.outcome.trust
	if trust != 0:
		_remember(_tribes.visited, event.explorer_id, Deed.Kind.HELPED if trust > 0 else Deed.Kind.WRONGED, trust)


## Vencer a uno enoja a los suyos y les cae bien a sus enemigos. Si lo tumbó otro, no fue el explorador.
func on_fell(event: AnimalFellEvent) -> void:
	if event.by != null:
		return
	for tribe: TribeType in _tribes.opinions.keys():
		if not _saw(tribe, event.explorer_id):
			continue
		if tribe.fighter == event.type:
			_remember(tribe, event.explorer_id, Deed.Kind.FELLED)
		elif event.type.side in tribe.fighter.enemies:
			_remember(tribe, event.explorer_id, Deed.Kind.FELLED_ENEMY)


## Llevarse lo que dejó uno de los suyos, delante de ellos, es robarles.
func on_gathered(event: ResourceGatheredEvent) -> void:
	for tribe: TribeType in _tribes.opinions.keys():
		if tribe.fighter.side == event.belonged_to and _saw(tribe, event.explorer_id):
			_remember(tribe, event.explorer_id, Deed.Kind.LOOTED)


func on_caught(event: ExplorerCaughtEvent) -> void:
	_tribes.lost_friend = null
	_tribes.saved.clear()
	for id in event.saved:
		var tribe := _tribes.tribe_of(id)
		if tribe != null and tribe not in _tribes.saved:
			_tribes.saved.append(tribe)


func on_ally_fell(event: AllyFellEvent) -> void:
	for tribe: TribeType in _tribes.opinions.keys():
		if tribe.fighter == event.type:
			_tribes.lost_friend = tribe
			_tribes.saved.erase(tribe)


## Le sacó de encima al que lo atacaba, peleó con uno al lado, o lo dejó solo.
func on_encounter_ended(event: EncounterEndedEvent) -> void:
	var friends := _tribes.tribe_of(event.ally_id)
	if event.result == EncounterResult.Kind.WON:
		for tribe in _tribes.saved:
			_remember(tribe, event.explorer_id, Deed.Kind.SAVED)
		if friends not in _tribes.saved:
			_remember(friends, event.explorer_id, Deed.Kind.FOUGHT_BESIDE)
		_remember(_tribes.lost_friend, event.explorer_id, Deed.Kind.FELL_BESIDE)
	elif event.result == EncounterResult.Kind.FLED:
		_remember(friends, event.explorer_id, Deed.Kind.ABANDONED)
	_tribes.saved.clear()


# El que cayó ya no lo puede contar
func _saw(tribe: TribeType, explorer_id: int) -> bool:
	var here := _get_position.handle(explorer_id)
	return _tribes.of(tribe).any(
		func(id: int) -> bool: return _get_position.handle(id).distance_to(here) <= SEEN_FROM)


func _remember(tribe: TribeType, explorer_id: int, deed: Deed.Kind, worth: int = Deed.WORTH.get(deed, 0)) -> void:
	if tribe == null:
		return
	_get_opinion.handle(tribe).trust_more(worth)
	_review_welcome.handle(explorer_id, deed)
