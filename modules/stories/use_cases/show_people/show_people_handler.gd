class_name ShowPeopleHandler
extends RefCounted
## Pone en el mapa a quienes esperan al explorador en cada historia. Van cerca de adonde él tiene que llegar,
## porque nada le marca por dónde ir.

const FIRST := 0.75   # a qué altura del camino está el primero
const APART := 0.1   # y cuánto más adelante cada uno de los otros
const ASIDE: Array[float] = [1.5, -1.5, 1.0, -1.0, 0.5, -0.5]   # metros: el primero donde se pueda estar parado

var _stories: StoryRepository
var _get_zone: GetZoneHandler
var _add_place: AddPlaceHandler
var _find_way: FindWayHandler


func _init(stories: StoryRepository, get_zone: GetZoneHandler, add_place: AddPlaceHandler, find_way: FindWayHandler) -> void:
	_stories = stories
	_get_zone = get_zone
	_add_place = add_place
	_find_way = find_way


## Al llegar a un mapa. Las historias son las mismas en todos: solo cambia por dónde van.
func start(types: Array[StoryType], way: PackedVector2Array) -> void:
	if _stories.stories.is_empty():
		for type in types:
			_stories.stories.append(StoryData.new(type))
	_stories.way = way
	for story in _stories.stories:
		story.place_id = 0
		if story.is_late(_get_zone.handle()):
			story.go_to(story.step.if_late, _get_zone.handle())
	handle()


func handle() -> void:
	if _stories.way.is_empty():
		return
	for i in _stories.stories.size():
		var story := _stories.stories[i]
		if story.is_over or story.place_id != 0 or _get_zone.handle() < story.ready_in:
			continue
		# Los pasos que siguen en el mismo mapa van más adelante que el anterior
		var along := minf(0.9, FIRST + APART * (i + story.notes.size() * int(story.step.zones_later == 0)))
		var position := _beside(roundi(along * (_stories.way.size() - 1)))
		story.place_id = _add_place.handle(story.step.scene, position)
		EventBus.publish(StoryPersonAppearedEvent.new(story.place_id, story.step.scene.person, position))


func _beside(index: int) -> Vector2:
	var here := _stories.way[index]
	var ahead := _stories.way[mini(index + 1, _stories.way.size() - 1)]
	var side := here.direction_to(ahead).orthogonal()
	for meters in ASIDE:
		if _find_way.is_clear(here, here + side * meters):
			return here + side * meters
	return here
