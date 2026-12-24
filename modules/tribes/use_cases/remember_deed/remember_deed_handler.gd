class_name RememberDeedHandler
extends RefCounted
## Un explorador hizo algo que a una tribu le importa: confía más o menos en él. Solo cuenta lo que alguno de ellos vio. Lo que
## pasó a solas con uno lo sabe ese, hasta que se lo cuenta a los suyos.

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
	_tribes.with = _who_is_at(event.place)


func on_item_offered(event: ItemOfferedEvent) -> void:
	if event.answer == TradeAnswer.Kind.ACCEPTED:
		_remember(_tribes.visited, event.explorer_id, Deed.Kind.TRADED)


func on_option_chosen(event: OptionChosenEvent) -> void:
	var trust := event.outcome.trust
	if trust != 0:
		_learn(event.explorer_id, Deed.Kind.HELPED if trust > 0 else Deed.Kind.WRONGED, trust)
	for tribe: TribeType in _tribes.opinions.keys():
		if event.outcome.upsets.has(tribe.bond) and tribe != _tribes.visited:
			_tribes.news.append(NewsData.new(0, tribe, Deed.Kind.BETRAYED, -event.outcome.upsets[tribe.bond]))


## A la noche se cuentan todo, y también mientras el explorador va a otra zona. El que ya no está no cuenta nada.
func spread_news() -> void:
	var news := _tribes.news
	_tribes.news = []
	for one in news:
		_remember(one.tribe, _tribes.explorers[0], one.deed, one.worth)


# Si otro de los suyos lo vio, ya lo saben todos
func _learn(explorer_id: int, deed: Deed.Kind, worth: int) -> void:
	var id := _tribes.with
	if id == 0 or _saw(_tribes.visited, explorer_id, id):
		_remember(_tribes.visited, explorer_id, deed, worth)
		return
	_tribes.news.append(NewsData.new(id, _tribes.visited, deed, worth))
	_review_welcome.tell_one(id, explorer_id)


# Con quién se habla, si es uno que anda por el mapa. 0 = con todos
func _who_is_at(place: PlaceData) -> int:
	if _tribes.visited == null or place.type != _tribes.visited.meeting:
		return 0
	var nearest := 0
	for id in _tribes.of(_tribes.visited):
		if nearest == 0 or _get_position.handle(id).distance_to(place.position) < _get_position.handle(nearest).distance_to(place.position):
			nearest = id
	return nearest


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
func _saw(tribe: TribeType, explorer_id: int, but := 0) -> bool:
	var here := _get_position.handle(explorer_id)
	return _tribes.of(tribe).any(
		func(id: int) -> bool: return id != but and _get_position.handle(id).distance_to(here) <= SEEN_FROM)


func _remember(tribe: TribeType, explorer_id: int, deed: Deed.Kind, worth: int = Deed.WORTH.get(deed, 0)) -> void:
	if tribe == null:
		return
	_get_opinion.handle(tribe).trust_more(worth)
	_review_welcome.handle(explorer_id, deed)
