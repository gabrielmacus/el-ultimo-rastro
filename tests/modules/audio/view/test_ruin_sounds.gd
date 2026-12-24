extends GutTest
## Lo que se oye en una ruina, en el juego entero.

const RUIN := preload("res://modules/audio/definitions/ruin_sounds.tres")

var _game: Main
var _sound: RuinSound
var _ruin: RuinData


func before_each() -> void:
	_game = (load("res://main.tscn") as PackedScene).instantiate()
	_game.map_seed = 7
	add_child_autofree(_game)
	_sound = _game.get_node("Audio/Ruin")
	_ruin = RuinsModule._take_treasure._ruins.ruins[0]
	await wait_physics_frames(2)


func after_all() -> void:
	EventBus.clear()


func test_every_moment_has_its_sound() -> void:
	for property in RUIN.get_property_list():
		if property.hint_string == "SoundType":
			assert_false((RUIN.get(property.name as String) as SoundType).ready_files().is_empty(), property.name as String)


func test_below_there_is_only_dripping_until_the_walls_move() -> void:
	assert_false(_is_heard(RUIN.ambience), "afuera no")
	EventBus.publish(ActorSentEvent.new((_game.get_node("Player") as PlayerView).explorer_id, _ruin.arrival))
	await wait_physics_frames(20)
	assert_true(_is_heard(RUIN.ambience))
	assert_false(_is_heard(RUIN.walls))
	assert_null((_game.get_node("Audio/Music") as BackgroundSound).playing)

	_ruin.chamber.state = ChamberData.State.CLOSING
	_ruin.chamber.hurry = 1.25
	await wait_physics_frames(20)
	assert_true(_is_heard(RUIN.walls))
	assert_eq(_sound._loops[RUIN.walls].pitch_scale, 1.25, "más rápido con la palanca equivocada")

	_ruin.chamber.state = ChamberData.State.JAMMED
	await wait_physics_frames(80)
	assert_false(_is_heard(RUIN.walls))


func _is_heard(sound: SoundType) -> bool:
	return _sound._loops.has(sound) and _sound._loops[sound].playing
