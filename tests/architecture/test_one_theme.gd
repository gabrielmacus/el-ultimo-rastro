extends GutTest
## La interfaz se escribe en un solo lugar, `shared/view/theme`: ninguna pantalla trae letra, tamaño ni cajas propias.

const LOOSE: Array[String] = [
	"LabelSettings", "StyleBoxFlat", "theme_override_styles", "theme_override_colors", "theme_override_font",
	"add_theme_font", "add_theme_stylebox", "add_theme_color",
]
## Escribe con los colores del tema, y el color depende de lo que pasa.
const ALLOWED: Array[String] = ["res://shared/view/ink.gd", "res://modules/encounters/view/status_box.gd", "res://modules/backpack/view/news_notice.gd"]


func test_no_screen_brings_its_own_look() -> void:
	for path in _files("res://modules") + _files("res://shared/view") + (["res://main.tscn"] as Array[String]):
		if path in ALLOWED:
			continue
		var text := FileAccess.get_file_as_string(path)
		for loose in LOOSE:
			assert_false(text.contains(loose), "%s tiene %s: usá un estilo del tema (theme_type_variation)" % [path, loose])


func test_every_style_named_exists() -> void:
	var theme: Theme = load("res://shared/view/theme/notebook_theme.tres")
	var known := theme.get_type_list()
	var named := RegEx.create_from_string("(?:theme_type_variation = |Ink\\.write\\([^\\n]*?, )&\"(\\w+)\"")
	for path in _files("res://modules") + _files("res://shared/view") + (["res://main.tscn"] as Array[String]):
		for found in named.search_all(FileAccess.get_file_as_string(path)):
			assert_has(known, found.get_string(1), path)


func _files(folder: String) -> Array[String]:
	var found: Array[String] = []
	for name in DirAccess.get_files_at(folder):
		if name.ends_with(".gd") or name.ends_with(".tscn"):
			found.append(folder + "/" + name)
	for name in DirAccess.get_directories_at(folder):
		found.append_array(_files(folder + "/" + name))
	return found
