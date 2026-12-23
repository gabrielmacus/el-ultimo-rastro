extends GutTest
## Todas las hojas de quienes caminan pasaron el control de tamaño (`comfy/herramientas/tamano.py`): miden lo mismo en todas
## las direcciones. Si un dibujo cambió, hay que pasarlo de nuevo.

const CHECKED := "res://comfy/herramientas/tamanos.json"


func test_every_sheet_was_checked_and_is_even() -> void:
	var checked: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CHECKED))
	var sheets := _sheets_in("res://modules")
	assert_gt(sheets.size(), 0)
	for path in sheets:
		var sheet: WalkSheet = load(path)
		var picture := sheet.texture.resource_path
		assert_eq(checked.get(picture.trim_prefix("res://"), ""), FileAccess.get_md5(picture),
			"%s: corré comfy/herramientas/tamano.py, que dice si está pareja" % picture)


func _sheets_in(folder: String) -> Array[String]:
	var found: Array[String] = []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with("_sheet.tres"):
			found.append(folder.path_join(file))
	for inner in DirAccess.get_directories_at(folder):
		found.append_array(_sheets_in(folder.path_join(inner)))
	return found
