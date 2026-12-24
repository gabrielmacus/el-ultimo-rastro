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
