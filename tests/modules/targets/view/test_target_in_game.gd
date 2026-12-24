extends GutTest
## Lo que se resalta, lo que dice el cartel y lo que hace la tecla es siempre lo mismo.

const HERB := "res://modules/world/view/healing_herb.tscn"

var _main: Main
var _player: PlayerView
var _entered: Array[PlaceEnteredEvent] = []
var _gathered: Array[ResourceGatheredEvent] = []


func before_each() -> void:
	_entered.clear()
	_gathered.clear()
	_main = (load("res://main.tscn") as PackedScene).instantiate()
	_main.map_seed = 7
	(_main.get_node("Animals") as AnimalsView).animals = {}
	(_main.get_node("Tribes") as TribesView).tribes = []
	add_child_autofree(_main)
	EventBus.subscribe(PlaceEnteredEvent, _on_entered)
	EventBus.subscribe(ResourceGatheredEvent, _on_gathered)
	_player = _main.get_node("Player")


func after_each() -> void:
	_press(false)
	get_tree().paused = false


func after_all() -> void:
	EventBus.clear()


## La captura: mira a la derecha, con la hierba a los pies y alguien con quien hablar un poco más arriba.
func test_the_herb_at_your_feet_is_gathered_even_with_someone_near() -> void:
	var here := _clear_place()
	_add(HERB, here + Vector2(0.6, -0.3))
	PlacesModule.add_place.handle(load("res://modules/places/definitions/tender_meeting.tres"), here + Vector2(0.2, -2.2))
	ActorsModule.move_actor.handle(_player.explorer_id, Vector2(1, -1))
	await wait_physics_frames(3)
	_press()
	await wait_physics_frames(60)

	assert_eq(_entered.size(), 0, "abrió el diálogo")
	assert_eq(_gathered.size(), 1, "no juntó")


## Cualquier par de cosas para usar, a distintas distancias y mirando a una o a la otra: se resalta, se nombra y se usa la misma.
func test_every_pair_agrees() -> void:
	var here := _clear_place()
	var things := _one_of_each(here)
	assert_gt(things.size(), 14)
	var targets: TargetView = _main.get_node("Targets")
	for a in things.size():
		for b in range(a + 1, things.size()):
			for near: float in [0.3, 0.9]:
				for looked: int in [a, b]:
					for thing in things:
						_put(thing, here + Vector2(50, 50))
					# Una adelante a la derecha y la otra a la izquierda, la que se mira más lejos
					_put(things[looked], here + Vector2(1.2, 0))
					_put(things[a + b - looked], here + Vector2(0, near))
					ActorsModule.move_actor.handle(_player.explorer_id, Vector2.RIGHT)
					targets._physics_process(0)
					var where := "%s junto a %s" % [things[looked].name, things[a + b - looked].name]
					assert_true(targets.target.is_same(things[looked].target), "elige lo que mira: " + where)
					assert_eq(targets._outline._thing, things[looked].shape, "resalta: " + where)
					assert_true(targets._prompt.text.contains(things[looked].words), "%s: %s" % [where, targets._prompt.text])
					assert_eq(TargetsModule.use_target._board.current, targets.target, "la tecla usa eso")


func test_the_nearest_wins_when_both_are_ahead_and_it_does_not_flicker() -> void:
	var here := _clear_place()
	var things := _one_of_each(here)
	var targets: TargetView = _main.get_node("Targets")
	for thing in things:
		_put(thing, here + Vector2(50, 50))
	ActorsModule.move_actor.handle(_player.explorer_id, Vector2.RIGHT)
	_put(things[0], here + Vector2(0.6, 0))
	_put(things[-1], here + Vector2(1.3, 0))
	targets._physics_process(0)
	assert_true(targets.target.is_same(things[0].target))
	_put(things[0], here + Vector2(1.35, 0))
	targets._physics_process(0)
	assert_true(targets.target.is_same(things[0].target), "por tan poco no cambia")
	_put(things[-1], here + Vector2(0.6, 0))
	targets._physics_process(0)
	assert_true(targets.target.is_same(things[-1].target))


func test_what_you_are_doing_does_not_change_until_you_let_go() -> void:
	var here := _clear_place()
	_add(HERB, here + Vector2(0.6, 0))
	var place := PlacesModule.add_place.handle(load("res://modules/places/definitions/tender_meeting.tres"), here + Vector2(0, 1.5))
	ActorsModule.move_actor.handle(_player.explorer_id, Vector2.RIGHT)
	await wait_physics_frames(2)
	_press()
	await wait_physics_frames(4)
	ActorsModule.move_actor.handle(_player.explorer_id, Vector2.DOWN)
	await wait_physics_frames(50)
	assert_eq(_gathered.size(), 1, "terminó lo que hacía")
	assert_eq(_entered.size(), 0, "con la tecla todavía apretada no pasa a otra cosa")
	_press(false)
	await wait_physics_frames(2)
	_press()
	await wait_physics_frames(2)
	assert_eq(_entered.size(), 1)
	assert_eq(_entered[0].place.id, place)


func test_what_cannot_be_done_says_why() -> void:
	var here := _clear_place()
	_add(HERB, here + Vector2(0.6, 0))
	var source: SourceData = GatheringModule.find_source._sources._sources.values()[0]
	source.type = source.type.duplicate()
	source.type.energy_cost = 999
	await wait_physics_frames(2)
	var targets: TargetView = _main.get_node("Targets")
	assert_string_contains(targets._prompt.text, "Sin energía")
	assert_false(targets._outline.is_available)


## Si algo nuevo escucha la tecla por su cuenta, esto falla: tiene que ofrecerse en TargetsModule.
func test_only_the_target_view_reads_the_key() -> void:
	for path in _scripts_in("res://modules") + _scripts_in("res://shared"):
		# La palanca táctil la manda, pero no la lee
		if not path.ends_with("target_view.gd") and not path.ends_with("touch_controls.gd"):
			assert_false((load(path) as GDScript).source_code.contains("\"gather\""), path)


func _scripts_in(folder: String) -> Array[String]:
	var found: Array[String] = []
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			found.append(folder.path_join(file))
	for child: String in DirAccess.get_directories_at(folder):
		found.append_array(_scripts_in(folder.path_join(child)))
	return found


# Todo lo que se puede usar: lo que hay en el mapa, lo que deja un caído y cada persona o lugar
func _one_of_each(here: Vector2) -> Array[Usable]:
	var found: Array[Usable] = []
	var map: MapView = _main.get_node("Map")
	for kind in map.things:
		_note(found, map.things[kind].instantiate(), here)
	var bundle: Node2D = (load("res://modules/animals/view/bundle.tscn") as PackedScene).instantiate()
	(bundle.get_node("Gatherable") as GatherableView).type = load("res://modules/gathering/definitions/sources/vines.tres")
	_note(found, bundle, here)
	for tribe: StringName in [&"tender", &"burner", &"hidden"]:
		var type: PlaceType = load("res://modules/places/definitions/%s_meeting.tres" % tribe)
		var person := WalkerSprite.new()
		person.sheet = load("res://modules/tribes/view/tribesman_sheet.tres")
		_main.get_node("Map/Things").add_child(person)
		var usable := Usable.new()
		usable.name = type.display_name
		usable.words = type.verb
		usable.shape = person
		usable.target = TargetData.new(OfferPlacesHandler.KIND, PlacesModule.add_place.handle(type, here), here)
		TargetView.show_as(OfferPlacesHandler.KIND, usable.target.id, person)
		found.append(usable)
	return found


func _note(found: Array[Usable], thing: Node2D, here: Vector2) -> void:
	_main.get_node("Map/Things").add_child(thing)
	var usable := Usable.new()
	usable.name = thing.name
	usable.shape = thing.get_node_or_null("Shape")
	if thing.has_node("Gatherable"):
		var gatherable: GatherableView = thing.get_node("Gatherable")
		usable.target = TargetData.new(OfferSourcesHandler.KIND, gatherable._source_id, here)
		usable.words = gatherable.type.verb
		if usable.shape == null:
			usable.shape = gatherable
	elif thing.has_node("Place"):
		var place: PlaceView = thing.get_node("Place")
		usable.target = TargetData.new(OfferPlacesHandler.KIND, place._id, here)
		usable.words = place.type.verb
	else:
		thing.free()   # no se usa
		return
	found.append(usable)


func _put(thing: Usable, place: Vector2) -> void:
	if thing.target.kind == OfferSourcesHandler.KIND:
		GatheringModule.find_source._sources.get_source(thing.target.id).position = place
	else:
		PlacesModule.move_place.handle(thing.target.id, place)


func _add(path: String, place: Vector2) -> Node2D:
	var thing: Node2D = (load(path) as PackedScene).instantiate()
	thing.position = IsoProjection.to_screen(place)
	_main.get_node("Map/Things").add_child(thing)
	return thing


# Un lugar sin nada para usar alrededor
func _clear_place() -> Vector2:
	for thing: Node in _main.get_node("Map/Things").get_children():
		thing.free()
	GatheringModule.find_source._sources.clear()
	PlacesModule.find_place._places.clear()
	return IsoProjection.to_world(_player.global_position)


func _on_entered(event: PlaceEnteredEvent) -> void:
	_entered.append(event)


func _on_gathered(event: ResourceGatheredEvent) -> void:
	_gathered.append(event)


# Como el teclado de verdad: llega como evento y además queda apretada
func _press(is_pressed := true) -> void:
	var event := InputEventAction.new()
	event.action = &"gather"
	event.pressed = is_pressed
	Input.parse_input_event(event)


class Usable:
	extends RefCounted
	var name: String
	var words: String
	var shape: Node2D
	var target: TargetData
