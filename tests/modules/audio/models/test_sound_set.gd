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


func test_each_one_attacks_with_its_own_voice_or_none() -> void:
	var loud := AnimalType.new()
	var fighters: Dictionary[int, AnimalType] = {1: loud, 2: AnimalType.new()}
	_set.voices = {loud: _sound}
	assert_eq(_set.in_battle(AnimalActedEvent.new(1, AnimalMove.new(), 0, false), fighters), _sound)
	assert_null(_set.in_battle(AnimalActedEvent.new(1, AnimalMove.new(), 0, true), fighters), "perdió la jugada")
	assert_null(_set.in_battle(AnimalActedEvent.new(2, AnimalMove.new(), 0, false), fighters), "no tiene voz")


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
	for phase: DayPhase.Kind in DayPhase.Kind.values():
		assert_false(real.exploring[phase].ready_files().is_empty(), "música a toda hora")
		assert_false(real.ambience[phase].ready_files().is_empty(), "ambiente a toda hora")
	assert_ne(real.exploring[DayPhase.Kind.NIGHT], real.exploring[DayPhase.Kind.MORNING])
	assert_eq(real.ambience.size(), DayPhase.Kind.size())
	assert_not_null(real.in_battle(_played(&"strike", &"", false)))
	assert_eq(real.step.ready_files().size(), 5)
	var voices: Array[SoundType] = []
	for voice: SoundType in real.voices.values():
		assert_does_not_have(voices, voice, "cada animal tiene la suya")
		voices.append(voice)


func _played(animation: StringName, at_its_moment: StringName, is_counter: bool) -> CardPlayedEvent:
	var type := CardType.new()
	type.animation = animation
	type.counter_animation = at_its_moment
	return CardPlayedEvent.new(1, CardData.new(type), is_counter)


func _ended(how: EncounterResult.Kind) -> EncounterEndedEvent:
	var none: Array[FoeData] = []
	var cards: Array[CardData] = []
	return EncounterEndedEvent.new(EncounterData.new(1, none, cards, RandomNumberGenerator.new()), how)
