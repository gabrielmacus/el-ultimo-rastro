extends GutTest
## Lo más fuerte de cada golpe cae cuando se lo ve: para cualquier carta y para cualquiera que pelee, lea lo que lea su dibujo.

const LATE := 0.03   # segundos: más que esto se nota separado
const CARDS := "res://modules/cards/definitions/cards/"
const EXPLORER := "res://modules/encounters/view/explorer_drawn.tscn"
const NO_BLOW: Array[StringName] = [&"heal"]   # una venda no golpea

var _sounds: SoundSet
var _peaks: Dictionary[String, float] = {}   # buscarlos es lento: una vez por archivo


func before_all() -> void:
	_sounds = load("res://modules/audio/definitions/sounds.tres")


func test_a_sound_waits_for_its_blow_or_starts_further_on() -> void:
	var sound := SoundType.new()
	sound.hits_at = 0.4
	assert_almost_eq(sound.wait_for(1.0), 0.6, 0.001)
	assert_eq(sound.skip_for(1.0), 0.0)
	assert_eq(sound.wait_for(0.3), 0.0)
	assert_almost_eq(sound.skip_for(0.3), 0.1, 0.001)


func test_every_card_sounds_when_its_blow_is_seen() -> void:
	var explorer := _fighter(EXPLORER)
	var one: Array[int] = [1]
	for file in DirAccess.get_files_at(CARDS):
		if not file.ends_with(".tres"):
			continue
		var type: CardType = load(CARDS + file)
		for at_its_moment: bool in [false, true]:
			var event := CardPlayedEvent.new(one[0], CardData.new(type), at_its_moment)
			var sound := _sounds.in_battle(event)
			assert_not_null(sound, "%s no tiene sonido" % file)
			explorer.holding = type.held
			var act := type.act(at_its_moment)
			if sound != null and act not in NO_BLOW:
				_lands(sound, explorer.time_to_hit(act), "%s, %s" % [file, act])


func test_a_blunt_edge_sounds_dull_and_on_time() -> void:
	var explorer := _fighter(EXPLORER)
	var card := CardData.new(load(CARDS + "machete.tres") as CardType)
	var sharp := _sounds.in_battle(CardPlayedEvent.new(1, card, false))
	card.wear.uses_left = 0
	var blunt := _sounds.in_battle(CardPlayedEvent.new(1, card, false))
	assert_ne(blunt, sharp)
	explorer.holding = card.type.held
	_lands(blunt, explorer.time_to_hit(card.type.act(false)), "sin filo")


func test_every_attack_sounds_when_it_is_seen() -> void:
	var encounters: EncountersView = autofree((load("res://modules/encounters/view/encounters.tscn") as PackedScene).instantiate())
	for type in encounters.fighters:   # con su dibujo o, si no tiene, con sus formas
		var fighter := _fighter(encounters.drawn_fighters.get(type, encounters.fighters[type].resource_path))
		var fighters: Dictionary[int, AnimalType] = {1: type}
		for move in type.moves:
			for sound in _sounds.blow_in(AnimalActedEvent.new(1, move, 0, false), fighters):
				if sound != null:
					_lands(sound, fighter.time_to_hit(move.animation), "%s, %s" % [type.display_name, move.animation])


func test_what_sounds_at_the_blow_starts_with_it() -> void:
	for sound: SoundType in [_sounds.hurt, _sounds.card, _sounds.step, _sounds.hard_step] + _sounds.strokes.values():
		if sound != null:
			_lands(sound, 0, sound.resource_path.get_file())


# Cada versión tiene su golpe donde dice la ficha, y hay tiempo para oírla entera
func _lands(sound: SoundType, hits_in: float, who: String) -> void:
	assert_true(sound.hits_at <= hits_in + 0.001, "%s: el golpe se ve a los %.2f y el sonido necesita %.2f" % [who, hits_in, sound.hits_at])
	for file in sound.ready_files():
		assert_almost_eq(_peak(file), sound.hits_at, LATE, "%s: %s" % [who, file.resource_path.get_file()])


# El segundo más fuerte del archivo original: el importado está comprimido
func _peak(stream: AudioStream) -> float:
	if _peaks.has(stream.resource_path):
		return _peaks[stream.resource_path]
	var file := AudioStreamWAV.load_from_file(stream.resource_path)
	var channels := 2 if file.stereo else 1
	var samples := file.data.size() / 2
	var loudest := 0
	var where := 0
	for i in samples:
		var value := absi(file.data.decode_s16(i * 2))
		if value > loudest:
			loudest = value
			where = i
	_peaks[stream.resource_path] = float(where / channels) / file.mix_rate
	return _peaks[stream.resource_path]


func _fighter(path: String) -> FighterView:
	var fighter: FighterView = (load(path) as PackedScene).instantiate()
	add_child_autofree(fighter)
	return fighter
