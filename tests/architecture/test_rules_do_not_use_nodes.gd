extends GutTest
## Regla de arquitectura: en modules/ y shared/, solo las carpetas view/ usan nodos, escenas o input.

const FORBIDDEN := "\\b(Input|InputEvent\\w*|Node|Node2D|SceneTree|PackedScene|preload|load|get_tree)\\b"


func test_only_views_use_nodes() -> void:
	var files := _scripts_in("res://modules") + _scripts_in("res://shared")
	assert_gt(files.size(), 0)
	var forbidden := RegEx.create_from_string(FORBIDDEN)
	for path: String in files:
		var script: GDScript = load(path)
		assert_false(ClassDB.is_parent_class(script.get_instance_base_type(), "Node"), path + " no puede ser un nodo")
		for line: String in script.source_code.split("\n"):
			assert_null(forbidden.search(line.get_slice("#", 0)), "%s: %s" % [path, line])


func _scripts_in(folder: String) -> Array[String]:
	var found: Array[String] = []
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			found.append(folder.path_join(file))
	for child: String in DirAccess.get_directories_at(folder):
		if child != "view":
			found.append_array(_scripts_in(folder.path_join(child)))
	return found
