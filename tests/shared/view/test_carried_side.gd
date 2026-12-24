extends GutTest
## Quien lleva algo en una mano no se dibuja espejado: al girar, le cambiaría de mano. La regla es de la ficha, no de quién es.

const CELL := 256


func test_who_carries_something_never_uses_mirrored_drawings() -> void:
	var checked := 0
	for path in _sheets_in("res://modules"):
		var sheet: WalkSheet = load(path)
		if not sheet.carries_on_one_side:
			continue
		checked += 1
		assert_eq(sheet.rows, 8, "%s: necesita un dibujo por dirección" % path)
		# El archivo tal cual: al importarlo, Godot retoca los bordes transparentes
		var picture := Image.load_from_file(ProjectSettings.globalize_path(sheet.texture.resource_path))
		for row: int in [1, 2, 3]:
			assert_eq(_mirrored(picture, row), 0, "%s: la fila %d es la %d espejada" % [path, 8 - row, row])
		if sheet.faster:
			assert_true(sheet.faster.carries_on_one_side, "%s: corriendo lleva lo mismo" % path)
	assert_gt(checked, 0)


# Cuántos cuadros de la fila de enfrente son los de esta, dados vuelta
func _mirrored(picture: Image, row: int) -> int:
	var flipped: Array[int] = []
	for column in WalkSheet.STEPS + 1:
		var cell := _cell(picture, row, column)
		cell.flip_x()
		flipped.append(hash(cell.get_data()))
	var count := 0
	for column in WalkSheet.STEPS + 1:
		if hash(_cell(picture, 8 - row, column).get_data()) in flipped:
			count += 1
	return count


func _cell(picture: Image, row: int, column: int) -> Image:
	return picture.get_region(Rect2i(column * CELL, row * CELL, CELL, CELL))


func _sheets_in(folder: String) -> Array[String]:
	var found: Array[String] = []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with("_sheet.tres"):
			found.append(folder.path_join(file))
	for inner in DirAccess.get_directories_at(folder):
		found.append_array(_sheets_in(folder.path_join(inner)))
	return found
