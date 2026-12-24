extends GutTest
## Los avisos de las pantallas se vuelven sonido, y lo que no tiene archivo queda mudo.

var _view: AudioView
var _music: BackgroundSound
var _ambience: BackgroundSound
var _gathering: GatheringView
var _encounters: EncountersView
var _battle: BattleView
var _theme: SoundType   # la música de exploración, a toda hora


func before_each() -> void:
	EventBus.clear()
	for module: Script in [ActorsModule, TargetsModule, WorldModule, EnergyModule, DayModule, GatheringModule, CampModule, CardsModule,
			HealthModule, AnimalsModule, EncountersModule]:
		module.call("register")
	# Sueltos: solo importan sus señales
	_gathering = autofree(GatheringView.new())
	_encounters = autofree(EncountersView.new())
	_encounters.clashes = autofree(ClashStage.new())
	_battle = autofree(BattleView.new())
	_view = (load("res://modules/audio/view/audio.tscn") as PackedScene).instantiate()
	_view.sounds = SoundSet.new()
	_explore_with(_sound())
	_view.sounds.fighting = _sound()
	_view.gathering = _gathering
	_view.encounters = _encounters
	_music = _view.get_node("Music")
	_ambience = _view.get_node("Ambience")
	_music.fade_seconds = 0.1


func after_all() -> void:
	EventBus.clear()


func test_every_bus_exists() -> void:
	add_child_autofree(_view)
	for bus: StringName in [&"Music", &"Ambience", AudioView.EFFECTS]:
		assert_ne(AudioServer.get_bus_index(bus), -1, bus)


func test_without_files_nothing_sounds_and_nothing_fails() -> void:
	_explore_with(SoundType.new())
	_view.sounds.step = SoundType.new()
	_view.sounds.step.files = [null]
	add_child_autofree(_view)
	_view.play(null)
	_view.play(_view.sounds.step)
	await wait_physics_frames(2)
	assert_eq(_heard(_view), 0)
	assert_eq(_heard(_music), 0)


func test_each_stroke_sounds_like_what_is_being_gathered() -> void:
	var tree := ResourceSourceType.new()
	_view.sounds.strokes = {tree: _sound()}
	add_child_autofree(_view)
	_gathering.struck.emit(ResourceSourceType.new())
	assert_eq(_heard(_view), 0)
	_gathering.struck.emit(tree)
	assert_eq(_heard(_view), 1)


func test_who_fights_on_the_map_sounds_with_its_own_voice() -> void:
	var loud := AnimalType.new()
	_view.sounds.voices = {loud: _sound()}
	add_child_autofree(_view)
	_encounters.clashes.attacked.emit(AnimalType.new(), 0.0)
	assert_eq(_heard(_view), 0)
	_encounters.clashes.attacked.emit(loud, 0.0)
	assert_eq(_heard(_view), 1)


func test_one_of_the_group_calls_at_a_time_and_does_not_repeat_soon() -> void:
	var man := AnimalType.new()
	var alarm := _sound()
	var charge := _sound()
	_view.sounds.alarms = {man: alarm}
	_view.sounds.charges = {man: charge}
	add_child_autofree(_view)
	_view.set_process(false)
	_notice(AnimalType.new(), ExplorerNoticedEvent.Why.SPOTTED)
	assert_eq(_heard(_view), 0, "no tiene qué gritar")
	_notice(man, ExplorerNoticedEvent.Why.SPOTTED)
	assert_eq(_heard(_view), 1)
	_notice(man, ExplorerNoticedEvent.Why.CHASED, 6)
	assert_eq(_heard(_view), 1, "todavía está gritando otro")
	_view._players[alarm].stop()
	_notice(man, ExplorerNoticedEvent.Why.SPOTTED)
	assert_eq(_heard(_view), 0, "recién lo gritaron")
	_view._process(0.1)
	assert_true(_view._players[charge].playing, "esperó su turno")
	assert_lt(_view._players[charge].volume_db, _view._players[alarm].volume_db, "de lejos se oye más bajo")
	_view._players[charge].stop()
	_view._process(AudioView.CALL_REST + 1)
	_notice(man, ExplorerNoticedEvent.Why.SPOTTED)
	assert_eq(_heard(_view), 1)


func _notice(type: AnimalType, why: ExplorerNoticedEvent.Why, distance := 1.0) -> void:
	EventBus.publish(ExplorerNoticedEvent.new(1, type, why, distance))


func test_the_battle_has_its_music_until_it_ends() -> void:
	add_child_autofree(_view)
	assert_eq(_music.playing, _theme)
	_encounters.battle_opened.emit(_battle)
	assert_eq(_music.playing, _view.sounds.fighting)
	var none: Array[FoeData] = []
	var cards: Array[CardData] = []
	_battle.shown.emit(EncounterEndedEvent.new(
		EncounterData.new(1, none, cards, RandomNumberGenerator.new()), EncounterResult.Kind.WON), 0.0)
	assert_null(_music.playing)
	_battle.closed.emit()
	assert_eq(_music.playing, _theme)


func test_a_battle_sounds_when_it_is_shown_and_not_when_it_is_resolved() -> void:
	_view.sounds.hurt = _sound()
	add_child_autofree(_view)
	_encounters.battle_opened.emit(_battle)
	EventBus.publish(AnimalAppearedEvent.new(1, AnimalType.new(), Vector2.ZERO))
	EventBus.publish(ActorHurtEvent.new(1, 3))
	assert_eq(_heard(_view), 0)
	_battle.shown.emit(ActorHurtEvent.new(1, 3), 0.0)
	assert_eq(_heard(_view), 1)


func test_a_wound_sounds_with_its_blow_and_not_again_when_it_is_counted() -> void:
	_view.sounds.hurt = _sound()
	add_child_autofree(_view)
	_encounters.battle_opened.emit(_battle)
	_battle.shown.emit(AnimalActedEvent.new(5, AnimalMove.new(), 3, false), 0.0)
	assert_eq(_heard(_view), 1)
	_view._players[_view.sounds.hurt].stop()
	_battle.shown.emit(ActorHurtEvent.new(1, 3), 0.0)
	assert_eq(_heard(_view), 0, "ya había sonado")
	_battle.shown.emit(ActorHurtEvent.new(1, 3), 0.0)
	assert_eq(_heard(_view), 1, "este es otro")


func test_the_background_follows_the_day_but_waits_for_the_battle() -> void:
	var by_day := _sound()
	var by_night := _sound()
	_view.sounds.ambience = {DayPhase.Kind.MORNING: by_day, DayPhase.Kind.NIGHT: by_night}
	_view.sounds.dawn = _sound()
	add_child_autofree(_view)
	await wait_process_frames(2)
	assert_eq(_ambience.playing, by_day)
	DayModule.advance_day.handle(DayPhase.NIGHT_START)
	await wait_process_frames(2)
	assert_eq(_ambience.playing, by_night)
	_encounters.battle_opened.emit(_battle)
	DayModule.advance_day.handle(DayData.MINUTES_PER_DAY - DayPhase.NIGHT_START)
	await wait_process_frames(2)
	assert_null(_ambience.playing, "la pelea no tiene el ruido del mapa")
	assert_eq(_heard(_view), 0)
	_battle.closed.emit()
	await wait_process_frames(2)
	assert_eq(_ambience.playing, by_day)
	assert_eq(_heard(_view), 1, "amaneció")


func test_the_night_has_its_own_music() -> void:
	var by_night := _sound()
	_view.sounds.exploring[DayPhase.Kind.NIGHT] = by_night
	add_child_autofree(_view)
	await wait_process_frames(2)
	assert_eq(_music.playing, _theme)
	DayModule.advance_day.handle(DayPhase.NIGHT_START)
	await wait_process_frames(2)
	assert_eq(_music.playing, by_night)
	_encounters.battle_opened.emit(_battle)
	_battle.closed.emit()
	assert_eq(_music.playing, by_night, "después de pelear de noche sigue la de noche")
	DayModule.advance_day.handle(DayData.MINUTES_PER_DAY - DayPhase.NIGHT_START)
	await wait_process_frames(2)
	assert_eq(_music.playing, _theme)


func test_the_battle_music_takes_over_at_once() -> void:
	_music.fade_seconds = 2.0
	add_child_autofree(_view)
	await wait_seconds(0.2)
	_encounters.battle_opened.emit(_battle)
	assert_eq(_heard(_music), 2)
	await wait_seconds(AudioView.CUT + 0.15)
	assert_eq(_heard(_music), 1, "la de explorar ya se fue")


func test_the_mix_cannot_clip() -> void:
	assert_true(AudioServer.get_bus_effect(0, 0) is AudioEffectHardLimiter)


func test_changing_music_overlaps_and_then_leaves_only_one() -> void:
	add_child_autofree(_view)
	_view.set_process(false)   # si no, vuelve a la de esta hora
	_music.change_to(_view.sounds.fighting)
	assert_eq(_heard(_music), 2)
	await wait_seconds(0.3)
	assert_eq(_heard(_music), 1)
	_music.change_to(_view.sounds.fighting)
	assert_eq(_heard(_music), 1, "si ya suena, sigue igual")


func test_the_music_comes_back_before_it_runs_out() -> void:
	_explore_with(_sound(0.5))
	add_child_autofree(_view)
	for i in 80:
		await wait_process_frames(1)
		assert_gt(_heard(_music), 0)


func test_the_introduction_sounds_only_once() -> void:
	_explore_with(_sound(1.5))
	_theme.loop_from = 1.0
	add_child_autofree(_view)
	var until := Time.get_ticks_msec() + 4000
	while _music.get_child_count() == 1 and Time.get_ticks_msec() < until:
		await wait_process_frames(1)
	assert_eq(_music.get_child_count(), 2, "entra encima del final")
	assert_between((_music.get_child(1) as AudioStreamPlayer).get_playback_position(), 0.95, 1.2, "vuelve pasada la introducción")


func test_after_a_battle_exploring_goes_on_with_another_theme() -> void:
	_theme.files.append(_sound().files[0])
	add_child_autofree(_view)
	for i in 10:
		var before := _themes()
		_encounters.battle_opened.emit(_battle)
		_battle.closed.emit()
		assert_ne(_themes().back(), before.back())
		for signal_name: StringName in [&"card_thrown", &"shown", &"closed"]:
			for link in _battle.get_signal_connection_list(signal_name):
				_battle.disconnect(signal_name, link.callable)


# Los temas de los reproductores de música, del más viejo al último
func _themes() -> Array[AudioStream]:
	var themes: Array[AudioStream] = []
	for player: AudioStreamPlayer in _music.get_children():
		themes.append(player.stream)
	return themes


# Cuántos reproductores están sonando ahí
func _heard(parent: Node) -> int:
	return parent.get_children().filter(func(child: Node) -> bool:
		return child is AudioStreamPlayer and (child as AudioStreamPlayer).playing).size()


func _sound(seconds := 5.0) -> SoundType:
	var file := AudioStreamWAV.new()
	file.format = AudioStreamWAV.FORMAT_16_BITS
	file.mix_rate = 8000
	var data := PackedByteArray()
	data.resize(int(seconds * 8000) * 2)
	file.data = data
	var sound := SoundType.new()
	sound.files = [file]
	return sound


func _explore_with(sound: SoundType) -> void:
	_theme = sound
	for phase: DayPhase.Kind in DayPhase.Kind.values():
		_view.sounds.exploring[phase] = sound
