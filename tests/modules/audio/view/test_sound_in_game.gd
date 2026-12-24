extends GutTest
## Con el juego entero abierto: las pantallas avisan en el momento justo.

const JAGUAR := "res://modules/animals/definitions/jaguar.tres"

var _game: Main
var _explorer: PlayerView


func before_each() -> void:
	_game = (load("res://main.tscn") as PackedScene).instantiate()
	_game.map_seed = 5
	add_child_autofree(_game)
	_explorer = _game.get_node("Player")
	await wait_physics_frames(2)


func after_each() -> void:
	Input.action_release("gather")
	Input.action_release("move_right")
	get_tree().paused = false


func test_the_game_is_wired_to_its_sound() -> void:
	var audio: AudioView = _game.get_node("Audio")
	assert_not_null(audio.walker)
	assert_not_null(audio.gathering)
	assert_not_null(audio.encounters)


func test_each_footfall_of_the_explorer_sounds() -> void:
	var audio: AudioView = _game.get_node("Audio")
	var file := AudioStreamWAV.new()
	file.format = AudioStreamWAV.FORMAT_16_BITS
	var data := PackedByteArray()
	data.resize(44100)
	file.data = data
	var sound := SoundType.new()
	sound.files = [file]
	audio.sounds = SoundSet.new()   # la ficha del juego no se toca
	audio.sounds.step = sound
	watch_signals(audio.walker)
	await wait_physics_frames(10)
	assert_signal_not_emitted(audio.walker, "stepped", "quieto no pisa")
	Input.action_press("move_right")
	await wait_seconds(1)
	assert_signal_emitted(audio.walker, "stepped")
	var players := audio.get_children().filter(func(child: Node) -> bool: return child is AudioStreamPlayer)
	assert_eq(players.size(), 1)
	assert_true((players[0] as AudioStreamPlayer).playing)


func test_a_blow_is_told_when_it_is_seen() -> void:
	var told: Array[String] = []
	var promised: Array[float] = []   # cuándo iba a llegar el golpe
	(_game.get_node("Encounters") as EncountersView).battle_opened.connect(func(battle: BattleView) -> void:
		battle.card_thrown.connect(func() -> void: told.append("carta"))
		battle.shown.connect(func(event: GameEvent, hits_in: float) -> void:
			if event is CardPlayedEvent:
				promised.append(Engine.get_process_frames() / 60.0 + hits_in)
			told.append((event.get_script() as Script).get_global_name())))
	# El reparto es al azar: con un mazo solo de armas, siempre hay con qué pegar
	var deck := CardsModule.get_cards.handle(_explorer.explorer_id)
	deck.assign(deck.filter(func(card: CardData) -> bool: return card.type.damage > 0))
	EventBus.publish(AnimalAppearedEvent.new(999, load(JAGUAR) as AnimalType, Vector2.ZERO))
	EventBus.publish(ExplorerCaughtEvent.new(_explorer.explorer_id, {999: load(JAGUAR) as AnimalType}))
	var encounters: EncountersView = _game.get_node("Encounters")
	while encounters.get_child(0) is not BattleView:   # se traen los dibujos
		OS.delay_msec(5)
		await get_tree().process_frame
	await _wait_in_battle(3)
	EncountersModule.play_card.handle(EncountersModule.get_encounter.handle().hand[0], 999)
	assert_does_not_have(told, "ActorHurtEvent", "ya se resolvió, pero todavía no se ve")
	# Cada carta tarda lo suyo en pegar
	var explorer: DrawnFighter = (encounters.get_child(0) as BattleView)._explorer
	while promised.is_empty() or explorer._frame != explorer._clip.sheet.hit:
		await get_tree().process_frame
		if not promised.is_empty() and Engine.get_process_frames() / 60.0 > promised[0] + 1:
			break
	assert_almost_eq(Engine.get_process_frames() / 60.0, promised[0], 0.05, "el golpe se ve cuando la jugada dijo")
	for i in 12:
		if told.has("ActorHurtEvent"):
			break
		await _wait_in_battle(1)
	assert_eq(told, ["carta", "CardPlayedEvent", "ActorHurtEvent"] as Array[String])


func test_a_log_takes_two_strokes() -> void:
	var tree: ResourceSourceType = load("res://modules/gathering/definitions/sources/fallen_log.tres")
	var strokes: Array[ResourceSourceType] = []
	(_game.get_node("Gathering") as GatheringView).struck.connect(
		func(type: ResourceSourceType) -> void: strokes.append(type))
	_explorer.set_physics_process(false)
	_explorer.global_position = IsoProjection.to_screen(_near(tree))
	ActorsModule.place_actor.handle(_explorer.explorer_id, _near(tree))
	await wait_physics_frames(2)
	Input.action_press("gather")
	await wait_seconds(3)
	assert_eq(strokes, [tree, tree] as Array[ResourceSourceType])


# La pelea pone el juego en pausa, y con él las esperas de GUT
func _wait_in_battle(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _near(type: ResourceSourceType) -> Vector2:
	for x in 84:
		for y in 84:
			var found := GatheringModule.find_source.handle(_explorer.explorer_id, Vector2(x, y))
			if found != null and found.type == type:
				return Vector2(x, y)
	fail_test("no hay ninguno en el mapa")
	return Vector2.ZERO
