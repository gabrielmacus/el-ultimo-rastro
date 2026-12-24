extends GutTest
## Qué fila y qué cuadro de la hoja se ve según hacia dónde va y cuánto caminó.

var _sheet: WalkSheet


func before_each() -> void:
	_sheet = WalkSheet.new()
	_sheet.strides = [2.0]


func test_each_direction_has_its_row() -> void:
	# En el orden de la hoja: frente, y girando por la derecha
	var directions: Array[Vector2] = [Vector2(1, 1), Vector2(1, 0), Vector2(1, -1), Vector2(0, -1),
		Vector2(-1, -1), Vector2(-1, 0), Vector2(-1, 1), Vector2(0, 1)]
	for row in directions.size():
		for current in directions.size():
			assert_eq(_sheet.row_toward(directions[row], current), row, "%s desde %d" % [directions[row], current])


func test_the_row_matches_what_is_seen_on_screen() -> void:
	assert_eq(_sheet.row_toward(IsoProjection.to_world(Vector2.DOWN), 4), 0)
	assert_eq(_sheet.row_toward(IsoProjection.to_world(Vector2.RIGHT), 4), 2)
	assert_eq(_sheet.row_toward(IsoProjection.to_world(Vector2.UP), 0), 4)
	assert_eq(_sheet.row_toward(IsoProjection.to_world(Vector2.LEFT), 0), 6)


func test_between_two_directions_it_does_not_flicker() -> void:
	var middle := deg_to_rad(58.3)   # en pantalla, justo entre frente (0) y frente-derecha (1)
	for shake: float in [-0.05, 0.05]:
		assert_eq(_sheet.row_toward(IsoProjection.to_world(Vector2.from_angle(middle + shake)), 0), 0)
		assert_eq(_sheet.row_toward(IsoProjection.to_world(Vector2.from_angle(middle + shake)), 1), 1)


func test_it_never_runs_sideways() -> void:
	# Con ocho dibujos, lo más que se puede desviar es la mitad de lo que hay entre dos
	for degrees in range(0, 360, 5):
		var way := Vector2.from_angle(deg_to_rad(degrees))
		for current in 8:
			var row := _sheet.row_toward(IsoProjection.to_world(way), current)
			var drawn := IsoProjection.to_screen(Vector2.from_angle(PI / 4 - row * PI / 4))
			assert_lt(absf(rad_to_deg(drawn.angle_to(way))), 37.0, "yendo a %d° desde la fila %d" % [degrees, current])


func test_with_one_row_it_is_mirrored_to_go_left() -> void:
	_sheet.rows = 1
	assert_eq(_sheet.row_toward(Vector2(-1, -1), 0), 0)
	assert_false(_sheet.is_mirrored_toward(Vector2(1, -1), true))
	assert_true(_sheet.is_mirrored_toward(Vector2(-1, 1), false))
	assert_true(_sheet.is_mirrored_toward(Vector2(1, 1), true), "derecho hacia abajo, queda como estaba")
	assert_false(_sheet.is_mirrored_toward(Vector2(1, 1), false))


func test_steps_advance_with_the_turns_and_start_again() -> void:
	assert_eq(_sheet.column_at(0), 1, "la primera columna es quieto")
	assert_eq(_sheet.column_at(0.25), 3)
	assert_eq(_sheet.column_at(0.99), 10)
	assert_eq(_sheet.column_at(1.01), 1)


func test_each_direction_can_have_its_stride() -> void:
	assert_eq(_sheet.stride_of(5), 2.0, "con uno solo, vale para todas")
	_sheet.strides = [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0]
	assert_eq(_sheet.stride_of(5), 6.0)


func test_a_walker_walks_and_stands_still_looking_the_same_way() -> void:
	var walker := _walker()
	_move(walker, 0.02, 5)
	assert_eq(walker.picture.frame_coords.y, 2)
	assert_gt(walker.picture.frame_coords.x, 0)
	_move(walker, 0, 1)
	assert_eq(walker.picture.frame_coords, Vector2i(0, 2))


func test_the_steps_follow_the_meters_it_really_moved() -> void:
	# Media vuelta son 1 m, a cualquier velocidad
	for steps: int in [30, 60]:
		var walker := _walker()
		_move(walker, 1.01 / steps, steps)
		assert_eq(walker.picture.frame_coords.x, 6, "en %d pasos" % steps)


func test_stuck_against_something_it_does_not_move_its_legs() -> void:
	var walker := _walker()
	_move(walker, 0.02, 5)
	walker.walk(Vector2(60, 0))   # quiere, pero no avanza
	walker._physics_process(1.0 / 60)
	walker._process(1.0 / 60)
	assert_eq(walker.picture.frame_coords.x, 0)


func test_the_legs_have_a_top_speed() -> void:
	var walker := _walker()
	_move(walker, 1.0, 5)   # 60 metros por segundo
	assert_eq(walker.picture.frame_coords.x, _sheet.column_at(WalkerSprite.FASTEST * 5 / 60 + 0.001))


func test_going_fast_it_changes_to_the_faster_sheet() -> void:
	assert_eq(_sheet.gait_at(9, _sheet), _sheet, "sin otra, usa la misma")
	_sheet.faster = WalkSheet.new()
	assert_eq(_sheet.gait_at(2.4, _sheet), _sheet)
	assert_eq(_sheet.gait_at(2.6, _sheet), _sheet.faster)
	assert_eq(_sheet.gait_at(2.4, _sheet.faster), _sheet.faster, "en el límite sigue como estaba")
	assert_eq(_sheet.gait_at(2.0, _sheet.faster), _sheet)


func test_changing_sheet_the_steps_go_on_from_where_they_were() -> void:
	_sheet.faster = WalkSheet.new()
	_sheet.faster.strides = [4.0]
	var walker := _walker()
	_move(walker, 1.01 / 60, 60)   # media vuelta caminando
	_move(walker, 0.06, 2)         # y arranca a correr
	assert_eq(walker.picture.frame_coords.x, 6)


func test_each_footfall_is_told_once_even_skipping_frames() -> void:
	# Tres vueltas, con pasos de a poco o salteándose cuadros
	for frames: int in [300, 61]:
		var walker := _walker()
		watch_signals(walker)
		_move(walker, 6.01 / frames, frames)
		assert_signal_emit_count(walker, "stepped", 6, "en %d cuadros" % frames)


func test_standing_still_there_are_no_footfalls() -> void:
	var walker := _walker()
	watch_signals(walker)
	_move(walker, 0, 60)
	assert_signal_not_emitted(walker, "stepped")


func test_every_sheet_has_its_picture_and_fits_its_cells() -> void:
	for path: String in ["res://modules/actors/view/explorer_sheet.tres",
			"res://modules/tribes/view/tribesman_sheet.tres", "res://modules/animals/view/jaguar_sheet.tres",
			"res://modules/animals/view/puma_sheet.tres", "res://modules/animals/view/ocelot_sheet.tres",
			"res://modules/ruins/view/taken_sheet.tres", "res://modules/ruins/view/guardian_sheet.tres"]:
		_check_sheet(load(path) as WalkSheet, path)


func _check_sheet(sheet: WalkSheet, path: String) -> void:
	assert_eq(sheet.texture.get_width() % (WalkSheet.STEPS + 1), 0, path)
	assert_eq(sheet.texture.get_width() / (WalkSheet.STEPS + 1), sheet.texture.get_height() / sheet.rows, path)
	assert_true(sheet.strides.size() in [1, sheet.rows], path)
	# Quien arrastra un pie pisa con el otro solo. Nadie más
	assert_eq(sheet.footfalls.size() == 1, sheet.drags_a_foot, path)
	for step in sheet.footfalls:
		assert_between(step, 1, WalkSheet.STEPS, path)
	if sheet.faster != null:
		assert_eq(sheet.faster.rows, sheet.rows, path)
		assert_eq(sheet.faster.mask == null, sheet.mask == null, path)
		_check_sheet(sheet.faster, path + " (rápido)")


func _walker() -> WalkerSprite:
	var walker := WalkerSprite.new()
	walker.sheet = _sheet
	add_child_autofree(walker)
	walker.set_physics_process(false)
	return walker


## Hacia la derecha de la pantalla, tantos metros por cuadro.
func _move(walker: WalkerSprite, meters: float, frames: int) -> void:
	for i in frames:
		var step := IsoProjection.to_screen(Vector2(1, -1).normalized() * meters)
		walker.position += step
		walker.walk(step * 60)
		walker._physics_process(1.0 / 60)
	walker._process(0)


func test_pushed_aside_it_looks_where_it_really_goes() -> void:
	var walker := WalkerSprite.new()
	_sheet.texture = PlaceholderTexture2D.new()
	walker.sheet = _sheet
	add_child_autofree(walker)
	for degrees in range(0, 360, 45):
		var way := Vector2.from_angle(deg_to_rad(degrees))
		for i in 5:
			walker.walk(Vector2.RIGHT * 100)   # quiere ir para la derecha, pero algo lo lleva para otro lado
			walker.position += way
			await wait_physics_frames(1)
		var drawn := IsoProjection.to_screen(Vector2.from_angle(PI / 4 - walker._row * PI / 4))
		assert_lt(absf(rad_to_deg(drawn.angle_to(way))), 37.0, "yendo a %d°" % degrees)
