extends GutTest
## Las peleas del mapa: se ven con el dibujo de pelea solo mientras pelean, y el que cae lo hace por un golpe.

const JAGUAR: AnimalType = preload("res://modules/animals/definitions/jaguar.tres")

var _stage: ClashStage
var _animals: AnimalRepository
var _view: Node2D
var _walker: WalkerSprite


func before_each() -> void:
	EventBus.clear()
	DayModule.register()
	_animals = AnimalRepository.new()
	AnimalsModule.get_rival = GetRivalHandler.new(_animals)
	AnimalsModule.get_clash_time = GetClashTimeHandler.new(_animals)
	_stage = autofree(ClashStage.new())
	_stage.scenes = {JAGUAR: load("res://modules/encounters/view/jaguar_drawn.tscn")}
	add_child(_stage)
	_stage.set_process(false)
	_view = autofree((load("res://modules/animals/view/jaguar.tscn") as PackedScene).instantiate())
	_view.set_script(null)
	add_child(_view)
	_walker = _view.get_node("Shape")


# Lo que queda suscripto al cerrar hace caer a Godot
func after_all() -> void:
	EventBus.clear()


func test_it_shows_the_fighting_drawing_only_while_it_stands_and_fights() -> void:
	ClashStage.follow(_view, _walker, 1, JAGUAR, Mood.Kind.CLASHING)
	assert_false(_walker.visible)
	assert_true(_stage._fighters.has(1))
	ClashStage.follow(_view, _walker, 1, JAGUAR, Mood.Kind.ROAMING)
	assert_true(_walker.visible)
	assert_false(_stage._fighters.has(1))


func test_the_warning_is_only_at_the_start() -> void:
	ClashStage.follow(_view, _walker, 1, JAGUAR, Mood.Kind.CLASHING)
	assert_true(ClashStage.is_alerting(1))
	_stage._fighters[1].seconds = ClashStage.ALERT_FOR
	assert_false(ClashStage.is_alerting(1))


func test_the_one_who_falls_waits_for_the_blow() -> void:
	ClashStage.follow(_view, _walker, 1, JAGUAR, Mood.Kind.CLASHING)
	var one := _stage._fighters[1]
	var pair := ClashPair.new(one, one)
	pair.blows.append(ClashBlow.new(one, one, true))
	_stage._pairs.append(pair)
	assert_true(ClashStage.lay(1))
	assert_false(one.has_fallen, "todavía no le llegó")
	assert_false(ClashStage.lay(2), "a ese no se lo veía pelear")


func test_the_one_decided_while_they_circled_still_loses() -> void:
	_animals.add(1, AnimalData.new(JAGUAR))
	_animals.get_animal(1).is_beaten = true
	ClashStage.follow(_view, _walker, 1, JAGUAR, Mood.Kind.CLASHING)
	assert_true(_stage._fighters[1].is_beaten)


# Dos que ya están peleando, cada uno con su vista
func _two_fighting() -> Array[Node2D]:
	var views: Array[Node2D] = []
	for id: int in [1, 2]:
		var animal := AnimalData.new(JAGUAR)
		animal.rival = 3 - id
		animal.mood = Mood.Kind.CLASHING
		_animals.add(id, animal)
		var view: Node2D = (load("res://modules/animals/view/jaguar.tscn") as PackedScene).instantiate()
		view.set_script(null)
		add_child(view)
		view.position.x = id * 100
		views.append(view)
		ClashStage.follow(view, view.get_node("Shape") as WalkerSprite, id, JAGUAR, Mood.Kind.CLASHING)
	_stage._process(0.01)
	assert_eq(_stage._pairs.size(), 1)
	return views


# Lo que hace su vista en cada paso, ya sin rival
func _goes_on(view: Node2D, id: int) -> void:
	ClashStage.follow(view, view.get_node("Shape") as WalkerSprite, id, JAGUAR, Mood.Kind.ROAMING)


func test_if_one_vanishes_the_other_goes_back_to_its_own() -> void:
	for gone: int in [0, 1]:
		var views := _two_fighting()
		var stays := 2 - gone
		_animals.remove(gone + 1)
		views[gone].free()
		assert_false(ClashStage.holds(stays), "nadie lo retiene")
		_stage._process(0.01)
		assert_eq(_stage._pairs.size(), 0, "la pelea se cerró")
		_goes_on(views[1 - gone], stays)
		assert_true((views[1 - gone].get_node("Shape") as Node2D).visible, "se lo ve caminar otra vez")
		assert_true(_stage._fighters.is_empty())
		views[1 - gone].free()


func test_if_the_winner_vanishes_the_beaten_one_still_falls() -> void:
	var views := _two_fighting()
	var pair := _stage._pairs[0]
	pair.blows = [ClashBlow.new(pair.one, pair.other, true)]
	assert_true(ClashStage.lay(2), "espera el golpe")
	views[0].free()
	assert_true(pair.other.has_fallen, "el golpe ya no llega: cae igual")
	views[1].free()


func test_who_dies_of_something_else_falls_there_and_the_other_is_not_beaten() -> void:
	var views := _two_fighting()
	var pair := _stage._pairs[0]
	pair.other.weaken()
	pair.blows = [ClashBlow.new(pair.one, pair.other, true)]
	_animals.remove(1)
	assert_true(ClashStage.lay(1))
	assert_true(pair.one.has_fallen)
	_stage._process(1.0)
	assert_false(pair.other.has_fallen, "el golpe del que murió ya no cuenta")
	assert_false(pair.other.is_beaten, "si sigue contra otro, no va perdiendo")
	_goes_on(views[1], 2)
	_stage._process(0.01)
	assert_eq(_stage._pairs.size(), 0)
	assert_true((views[1].get_node("Shape") as Node2D).visible)
	assert_false(ClashStage.lay(1), "cae una sola vez")
	for view in views:
		view.free()
