extends GutTest
## Un archivo de pruebas con un error no corre, y GUT solo avisa: sin esto, parece que pasó todo.


func test_every_test_loads() -> void:
	for path in _tests_in("res://tests"):
		var script := load(path) as GDScript
		assert_true(script != null and script.can_instantiate(), path + " no compila")


func _tests_in(folder: String) -> Array[String]:
	var found: Array[String] = []
	for file in DirAccess.get_files_at(folder):
		if file.begins_with("test_") and file.ends_with(".gd"):
			found.append(folder.path_join(file))
	for inner in DirAccess.get_directories_at(folder):
		found.append_array(_tests_in(folder.path_join(inner)))
	return found
