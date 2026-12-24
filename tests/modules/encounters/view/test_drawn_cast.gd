extends GutTest
## Los dibujos de pelea se traen cuando hacen falta y se sueltan un rato después.

const JAGUAR: AnimalType = preload("res://modules/animals/definitions/jaguar.tres")
const PUMA: AnimalType = preload("res://modules/animals/definitions/puma.tres")
const FOLDER := "res://modules/encounters/view/"
const SHEET := FOLDER + "sheets/jaguar_pounce.png"

var _cast: DrawnCast


func before_each() -> void:
	_cast = DrawnCast.new()
	_cast.paths = {JAGUAR: FOLDER + "jaguar_drawn.tscn", PUMA: FOLDER + "puma_drawn.tscn"}
	_cast.explorer_path = FOLDER + "explorer_drawn.tscn"
	add_child_autofree(_cast)


func test_nothing_is_brought_until_someone_needs_it() -> void:
	await wait_process_frames(3)
	assert_true(_cast.ready_scenes.is_empty())
	assert_null(_cast.ready_explorer)
	assert_false(ResourceLoader.has_cached(SHEET))


func test_only_who_is_needed_is_brought() -> void:
	_cast.want(JAGUAR)
	assert_true(_cast.is_bringing([JAGUAR]))
	await _brought()
	assert_true(_cast.ready_scenes.has(JAGUAR))
	assert_false(_cast.is_bringing([JAGUAR]))
	assert_false(_cast.ready_scenes.has(PUMA))
	assert_null(_cast.ready_explorer)


func test_they_are_kept_a_while_and_then_let_go() -> void:
	_cast.want(JAGUAR)
	await _brought()
	_cast._process(DrawnCast.KEEPS * 0.6)
	assert_true(_cast.ready_scenes.has(JAGUAR))
	_cast.want(JAGUAR)
	_cast._process(DrawnCast.KEEPS * 0.6)
	assert_true(_cast.ready_scenes.has(JAGUAR), "volvió a hacer falta")
	_cast._process(DrawnCast.KEEPS * 0.6)
	assert_false(_cast.ready_scenes.has(JAGUAR))
	await wait_process_frames(2)
	assert_false(ResourceLoader.has_cached(SHEET), "la imagen también se suelta")


func test_a_fight_only_keeps_its_own() -> void:
	_cast.want(JAGUAR)
	await _brought()
	_cast.want(PUMA)
	_cast.keep_only([PUMA])
	assert_false(_cast.ready_scenes.has(JAGUAR))
	assert_true(_cast.is_bringing([PUMA]), "el que pelea se sigue trayendo")
	_cast.keep_only([JAGUAR])
	assert_false(_cast.is_bringing([PUMA]), "ya no hace falta")


func test_what_is_still_seen_is_not_lost() -> void:
	_cast.want(JAGUAR)
	await _brought()
	var fighter: Node = _cast.ready_scenes[JAGUAR].instantiate()
	add_child(fighter)
	_cast._process(DrawnCast.KEEPS + 1)
	assert_true(ResourceLoader.has_cached(SHEET))
	fighter.free()
	await wait_process_frames(2)
	assert_false(ResourceLoader.has_cached(SHEET))


func test_measuring_a_picture_does_not_keep_it() -> void:
	var picture: Texture2D = load(SHEET)
	Footing.of(picture, 8, 3)
	picture = null
	assert_false(ResourceLoader.has_cached(SHEET))


## Si una escena del juego nombra un dibujo de pelea, se carga al empezar y no se suelta nunca.
func test_the_game_does_not_carry_them_from_the_start() -> void:
	assert_true("res://modules/actors/view/explorer.png" in DrawnCast._pictures_of("res://main.tscn"))
	for file in DrawnCast._pictures_of("res://main.tscn"):
		assert_false(file.begins_with(FOLDER + "sheets/"), file)


func test_every_fighter_has_its_scene() -> void:
	var encounters: EncountersView = autofree((load(FOLDER + "encounters.tscn") as PackedScene).instantiate())
	for path: String in encounters.drawn_fighters.values() + [encounters.drawn_explorer]:
		assert_true(ResourceLoader.exists(path), path)
		assert_false(DrawnCast._pictures_of(path).is_empty(), path)


# Las pruebas corren más rápido que el reloj, y el disco no
func _brought() -> void:
	for i in 1000:
		if not _cast.is_bringing([JAGUAR]):
			return
		OS.delay_msec(5)
		await get_tree().process_frame
	fail_test("no llegó")
