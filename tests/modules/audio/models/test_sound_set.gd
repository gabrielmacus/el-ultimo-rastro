extends GutTest
## Qué sonido le toca a cada cosa que muestra la pelea.

var _set: SoundSet
var _sound: SoundType


func before_each() -> void:
	_set = SoundSet.new()
	_sound = SoundType.new()


func test_a_card_sounds_like_what_the_explorer_does() -> void:
	_set.card_acts = {&"strike": _sound}
	assert_eq(_set.in_battle(_played(&"strike", &"", false)), _sound)
	assert_null(_set.in_battle(_played(&"heal", &"", false)))


func test_at_its_moment_a_card_sounds_like_its_other_animation() -> void:
	_set.card_acts = {&"brace": _sound}
	assert_eq(_set.in_battle(_played(&"thrust", &"brace", true)), _sound)
	assert_null(_set.in_battle(_played(&"thrust", &"brace", false)))


func test_an_attack_sounds_like_its_gesture_unless_it_was_lost() -> void:
	var move := AnimalMove.new()
	move.gesture = Gesture.Kind.ROAR
	_set.gestures = {Gesture.Kind.ROAR: _sound}
	assert_eq(_set.in_battle(AnimalActedEvent.new(1, move, 0, false)), _sound)
	assert_null(_set.in_battle(AnimalActedEvent.new(1, move, 0, true)))


func test_a_blow_sounds_and_the_poison_does_not() -> void:
	_set.hurt = _sound
	assert_eq(_set.in_battle(ActorHurtEvent.new(1, 3)), _sound)
	assert_null(_set.in_battle(ActorHurtEvent.new(1, 3, true)))


func test_each_ending_has_its_own_sound() -> void:
	_set.endings = {EncounterResult.Kind.WON: _sound}
	assert_eq(_set.in_battle(_ended(EncounterResult.Kind.WON)), _sound)
	assert_null(_set.in_battle(_ended(EncounterResult.Kind.FLED)))


func test_the_sounds_of_the_game_can_be_opened() -> void:
	var real: SoundSet = load("res://modules/audio/definitions/sounds.tres")
	assert_not_null(real.exploring)
	assert_eq(real.ambience.size(), DayPhase.Kind.size())
	assert_not_null(real.in_battle(_played(&"strike", &"", false)))


func _played(animation: StringName, at_its_moment: StringName, is_counter: bool) -> CardPlayedEvent:
	var type := CardType.new()
	type.animation = animation
	type.counter_animation = at_its_moment
	return CardPlayedEvent.new(1, CardData.new(type), is_counter)


func _ended(how: EncounterResult.Kind) -> EncounterEndedEvent:
	var none: Array[FoeData] = []
	var cards: Array[CardData] = []
	return EncounterEndedEvent.new(EncounterData.new(1, none, cards, RandomNumberGenerator.new()), how)
