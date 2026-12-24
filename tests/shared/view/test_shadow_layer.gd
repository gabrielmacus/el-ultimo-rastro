extends GutTest
## Cómo caen las sombras según la hora.


func test_shadows_are_longest_when_the_sun_is_low() -> void:
	var noon := ShadowLayer.reach_at(6 * 60)
	assert_gt(ShadowLayer.reach_at(30).x, noon.x * 2)
	assert_gt(ShadowLayer.reach_at(11.5 * 60).x, noon.x * 2)


func test_at_night_they_almost_disappear() -> void:
	assert_lt(ShadowLayer.strength_at(16 * 60), ShadowLayer.strength_at(6 * 60) / 2)


func test_they_can_be_seen_from_the_first_minute_of_the_day() -> void:
	assert_gt(ShadowLayer.strength_at(5), ShadowLayer.strength_at(6 * 60) * 0.7)


func test_they_change_little_by_little_all_day_long() -> void:
	for minute in 24 * 60:
		var next := fmod(minute + 1, 24 * 60)
		assert_almost_eq(ShadowLayer.strength_at(next), ShadowLayer.strength_at(minute), 0.02)
		assert_almost_eq(ShadowLayer.reach_at(next), ShadowLayer.reach_at(minute), Vector2(0.02, 0.02))


func test_a_shadow_leaves_with_its_owner() -> void:
	var layer: ShadowLayer = add_child_autofree(ShadowLayer.new())
	var tree := StillSprite.new()
	tree.pictures = [PlaceholderTexture2D.new()]
	add_child(tree)
	assert_eq(layer.all().size(), 1)
	tree.free()
	await wait_physics_frames(2)
	assert_eq(layer.all().size(), 0)


func test_what_is_seen_in_a_window_leaves_no_shadow_on_the_map() -> void:
	var layer: ShadowLayer = add_child_autofree(ShadowLayer.new())
	var window: CanvasLayer = add_child_autofree(CanvasLayer.new())
	var hut := StillSprite.new()
	hut.pictures = [PlaceholderTexture2D.new()]
	window.add_child(hut)
	assert_eq(layer.all().size(), 0)


func test_the_shadow_hides_and_moves_with_its_owner() -> void:
	var layer: ShadowLayer = add_child_autofree(ShadowLayer.new())
	var tent := StillSprite.new()
	tent.pictures = [PlaceholderTexture2D.new()]
	tent.hide()
	add_child_autofree(tent)
	var shadow: CastShadow = layer.all()[0]
	assert_false(shadow.visible)
	tent.position = Vector2(40, 20)
	tent.show()
	assert_true(shadow.visible)
	assert_eq(shadow.position, Vector2(40, 20))


## Para cualquiera que camine: en cada cuadro la sombra nace donde pisa, y a ninguna hora queda en una raya.
func test_every_shadow_starts_at_the_foot_and_has_a_body() -> void:
	for path in _sheets_in("res://modules"):
		var sheet: WalkSheet = load(path)
		while sheet != null:
			_check_shadow(sheet, path)
			sheet = sheet.faster


func _check_shadow(sheet: WalkSheet, path: String) -> void:
	var picture: Sprite2D = autofree(Sprite2D.new())
	picture.texture = sheet.texture
	picture.hframes = WalkSheet.STEPS + 1
	picture.vframes = sheet.rows
	picture.offset = -sheet.feet
	picture.scale = Vector2.ONE * sheet.size
	var image := Image.load_from_file(ProjectSettings.globalize_path(sheet.texture.resource_path))
	var footing := Footing.new(image, picture.hframes, picture.vframes)
	Footing._known[sheet.texture.resource_path] = footing
	var shadow: CastShadow = autofree(CastShadow.new())
	var farthest := 0.0
	var thinnest := 1.0
	for frame in picture.hframes * picture.vframes:
		picture.frame = frame
		shadow.follow(picture, false, sheet.slope_of(frame / picture.hframes))
		var foot := (footing.point(frame, Vector2.ZERO) + picture.offset) * sheet.size
		farthest = maxf(farthest, shadow._silhouette.position.distance_to(foot) - footing.gap(frame) * sheet.size)
		for hour: float in [0, 180, 360, 540, 720]:
			shadow.stretch(ShadowLayer.reach_at(hour))
			thinnest = minf(thinnest, absf(shadow._silhouette.transform.determinant()) / sheet.size ** 2)
	Footing._known.erase(sheet.texture.resource_path)
	assert_lt(farthest, 0.5, "%s: despegada del pie, en píxeles" % path)
	assert_gt(thinnest, 0.15, "%s: la sombra queda en una raya" % path)


func _sheets_in(folder: String) -> Array[String]:
	var found: Array[String] = []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with("_sheet.tres"):
			found.append(folder.path_join(file))
	for inner in DirAccess.get_directories_at(folder):
		found.append_array(_sheets_in(folder.path_join(inner)))
	return found
