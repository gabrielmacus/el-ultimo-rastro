extends GutTest
## La infección se siente: al empezar, cuando empeora y cuando afloja. El juego se frena un momento y siempre vuelve.

var _main: Node
var _view: InfectionView
var _player: PlayerView


func before_each() -> void:
	_main = (load("res://main.tscn") as PackedScene).instantiate()
	_main.set("map_seed", 7)
	add_child(_main)
	_view = _main.get_node("Infection")
	_player = _main.get_node("Player")
	await wait_physics_frames(3)


func after_each() -> void:
	get_tree().paused = false
	_main.free()


func test_you_wake_up_on_the_floor_and_any_key_skips_it() -> void:
	_view.wake_up()
	assert_true(get_tree().paused)
	assert_false((_main.get_node("Screen") as CanvasLayer).visible)
	await wait_process_frames(5)
	assert_true((_player.get_node("Shape") as PlayerSprite).is_out, "tendido")
	var zoom := (_player.get_node("Camera") as Camera2D).zoom
	var key := InputEventKey.new()
	key.keycode = KEY_SPACE
	key.pressed = true
	_view._input(key)
	await wait_process_frames(2)
	assert_false(get_tree().paused)
	assert_true((_main.get_node("Screen") as CanvasLayer).visible)
	assert_lt((_player.get_node("Camera") as Camera2D).zoom.x, zoom.x)


func test_getting_worse_and_better_stop_the_game_a_moment() -> void:
	watch_signals(_view)
	for level: int in [3, 2] as Array[int]:
		if level == 3:
			EventBus.publish(InfectionSpreadEvent.new(_player.explorer_id, level, 2, null))
		else:
			EventBus.publish(InfectionRecededEvent.new(_player.explorer_id, level, 2, null))
		await wait_process_frames(3)
		assert_true(get_tree().paused)
		assert_eq((_main.get_node("Screen/Mark") as MarkView)._glyph.level, 5 - level, "crece cuando se lo ve sentirla")
		for i in 400:
			if not get_tree().paused:
				break
			await wait_process_frames(1)
		assert_false(get_tree().paused)
		assert_eq((_main.get_node("Screen/Mark") as MarkView)._glyph.level, level)
	assert_signal_emit_count(_view, "beat", 2)
	assert_signal_emit_count(_view, "eased", 1)


## Quien aprieta E mientras se mira el brazo saltea el gesto, y la tecla no se pierde: hace lo que iba a hacer.
func test_the_key_that_skips_it_still_does_its_thing() -> void:
	var village: Vector2 = TribesModule.get_guards._tribes.home
	var used: Array[TargetUsedEvent] = []
	EventBus.subscribe(TargetUsedEvent, func(event: TargetUsedEvent) -> void: used.append(event))
	_player.global_position = IsoProjection.to_screen(village + Vector2(0, 2.6))
	await wait_physics_frames(3)
	EventBus.publish(InfectionRecededEvent.new(_player.explorer_id, 1, 2, null))
	await wait_process_frames(3)
	assert_true(get_tree().paused)
	assert_true(used.is_empty())
	var key := InputEventAction.new()
	key.action = &"gather"
	key.pressed = true
	Input.parse_input_event(key)
	await wait_physics_frames(3)
	key = key.duplicate()
	key.pressed = false
	Input.parse_input_event(key)
	assert_eq(used.size(), 1)


## Con la marca al máximo las raíces le buscan los pies; la caída siguiente lo tapa, y en normal despierta en otro mapa de la misma zona.
func test_the_last_fall_covers_you_with_roots_and_the_zone_starts_again() -> void:
	var roots := _view._body_roots
	assert_eq(roots.grown, 0.0)
	for i in 3:
		EventBus.publish(ExplorerBeatenEvent.new(_player.explorer_id))
	_view._waiting.clear()
	_view._seen = InfectionRepository.MAXIMUM
	await wait_process_frames(20)
	assert_gt(roots.grown, 0.0, "se nota antes")
	var maps: Array[MapGeneratedEvent] = []
	EventBus.subscribe(MapGeneratedEvent, func(event: MapGeneratedEvent) -> void: maps.append(event))
	EventBus.publish(ExplorerBeatenEvent.new(_player.explorer_id))
	await wait_process_frames(3)
	assert_true(get_tree().paused)
	assert_true((_player.get_node("Shape") as PlayerSprite).is_out)
	_view._playing.custom_step(60)
	await wait_process_frames(3)
	assert_eq(maps.size(), 1)
	assert_eq(JourneyModule.get_zone.handle(), 1)
	assert_eq(_view._seen, InfectionRepository.MAXIMUM - 1)
	_view._playing.custom_step(60)
	await wait_process_frames(3)
	assert_false(get_tree().paused)
	assert_false((_player.get_node("Shape") as PlayerSprite).is_out)
	assert_eq((_player.get_node("Shape") as PlayerSprite).modulate.a, 1.0)


func test_a_new_game_asks_how_hard_and_then_you_wake_up() -> void:
	var difficulty: DifficultyView = _main.get_node("Difficulty")
	assert_false(difficulty.visible, "al repetir un mapa no pregunta")
	difficulty.ask()
	assert_true(get_tree().paused)
	assert_true((difficulty._options.get_child(0) as Button).has_focus(), "normal ya viene elegida")
	(difficulty._options.get_child(2) as Button).pressed.emit()
	assert_true(JourneyModule.get_difficulty.handle().starts_over)
	assert_false(difficulty.visible)
	assert_not_null(_view._playing, "despierta")


## Las raíces entran desde los bordes con la infección avanzada, y no antes.
func test_the_roots_close_in_only_when_it_is_advanced() -> void:
	var roots := _view._roots
	assert_eq(roots.size, _main.get_viewport().get_visible_rect().size, "toda la pantalla")
	assert_eq(roots._reach, 0.0)
	_view._show_level(5)
	await _until(func() -> bool: return is_equal_approx(roots._reach, EdgeRoots.reach_at(5)))
	assert_almost_eq(roots._reach, EdgeRoots.reach_at(5), 0.01)
	assert_lt(_view.layer, (_main.get_node("Screen") as CanvasLayer).layer, "nunca tapan un cartel")


func _until(is_done: Callable) -> void:
	for i in 200:
		if is_done.call():
			return
		await wait_process_frames(1)


## El que la conoce está en la primera zona, con el remedio a la vista, y reconoce la marca.
func test_the_first_zone_has_someone_who_can_ease_it() -> void:
	var host := TribesModule.get_host.handle(null)
	assert_true(host.has_cure())
	assert_eq(_stands().size(), 1)
	var noticed: Array[int] = []
	EventBus.subscribe(MarkNoticedEvent, func(event: MarkNoticedEvent) -> void: noticed.append(event.tribesman_id))
	for view: Node in _main.get_node("Tribes").get_children():
		if view is TribesmanView and (view as TribesmanView).tribe == host:
			_player.global_position = (view as TribesmanView).global_position + Vector2(60, 0)
			await wait_physics_frames(6)
			break
	assert_eq(noticed.size() > 0, true, "le mira la marca")
	var ways := 0
	for option in host.meeting.options:
		if option.least <= Attitude.Kind.WARY and option.outcomes.any(func(outcome: PlaceOutcome) -> bool: return outcome.resources.has(host.cure())):
			ways += 1
	assert_gte(ways, 3, "aunque desconfíen hay tres maneras")


func _stands() -> Array:
	return _main.get_children().filter(func(one: Node) -> bool: return one is RemedyStand)
