extends GutTest
## Todo lo que se pinta con formas de Godot en lugar de un dibujo tiene que estar declarado: o es a propósito, y acá dice por qué, o es
## provisorio y está en la tabla de Pendientes de DIBUJOS.md. Mira el código y no las escenas, así no se escapa lo que una vista pinta por su cuenta.

const PENDING := "res://DIBUJOS.md"
const STROKES := "\\bdraw_(line|polyline|polygon|colored_polygon|circle|rect|arc|multiline)\\(|(?<!StoryText)\\.(polygon|line)\\(|\\b(Polygon2D|Line2D|ColorRect)\\.new\\("
const HOW_TO_DECLARE := "%s pinta %d formas y hay %d declaradas. Si es provisorio, sumá este renglón a la tabla de Pendientes de DIBUJOS.md: | `%s` | qué es | quién lo pidió |. Si es a propósito, sumalo a ON_PURPOSE de esta prueba"
const SHAPES := "type=\"(Polygon2D|Line2D)\""

## Cuántos trazos tiene cada una y qué son. Si suma otro, hay que mirar si también es a propósito.
const ON_PURPOSE: Dictionary[String, Array] = {
	"outline.gd": [1, "el contorno de lo que se puede usar"],
	"stepped_floor.gd": [2, "las huellas en la tierra, un punto cada una"],
	"thing_picture.gd": [1, "el color de lo que no tiene dibujo: una prueba controla que nada llegue ahí"],
	"painted_ground.gd": [1, "el piso, con sus imágenes"],
	"water_view.gd": [1, "el agua, con su imagen"],
	"old_paving.gd": [1, "las lajas, con la imagen de la piedra"],
	"smoke.gd": [1, "humo"],
	"hideout.gd": [3, "los ojos que brillan en el pasto"],
	"pit_view.gd": [3, "moscas, hojas que vuelan y el borde, que recorta la imagen"],
	"rolling_rock.gd": [1, "la piedra que gira, con su sombreador"],
	"collapse_view.gd": [1, "el rayo de luz"],
	"flooded_floor.gd": [1, "los círculos en el agua"],
	"closed_roots.gd": [3, "las raíces de la raíz madre, con su imagen"],
	"root_stretch_view.gd": [6, "las raíces del piso, con su imagen: sombra, tierra y brotes, de a un punto"],
	"glyph_view.gd": [1, "los signos de las tribus, a tinta"],
	"old_drawing.gd": [14, "el dibujo antiguo, a tinta: se aclara por partes"],
	"battle_transition.gd": [1, "la pantalla que se tapa"],
	"hazards_view.gd": [1, "la pantalla que se oscurece si el explorador no aguanta la caída"],
	"ink_brush.gd": [3, "el pincel de las formas provisorias de la pelea, que se ven solo si alguien no tiene dibujo"],
	"carved_stone.gd": [1, "el signo tallado en la piedra, según la palabra"],
	"watching_eyes.gd": [2, "los ojos que miran desde las hojas"],
	"sign_stone.gd": [1, "el signo tallado, que cambia según la palabra"],
	"ruin_view.gd": [7, "los muros y el piso, con sus imágenes, la línea del borde y lo oscuro donde se tocan"],
	"chamber_view.gd": [2, "los muros que se cierran, con sus imágenes, y la línea del borde"],
	"jaguar_fighter.tscn": [5, "las ondas del rugido, y las formas de cuando falta el dibujo"],
	"explorer_fighter.tscn": [21, "el brillo de curarse, y las formas de cuando falta el dibujo"],
	"statue_fighter_shape.gd": [9, "las formas de cuando falta el dibujo"],
	"battle_backdrop.gd": [7, "las formas de cuando falta el dibujo"],
	"explorer_fighter_shape.gd": [7, "las formas de cuando falta el dibujo"],
	"animal_shape.gd": [10, "la forma para probar un animal que no tiene dibujo"],
}


func test_everything_drawn_with_shapes_is_written_down() -> void:
	var provisional := _provisional(FileAccess.get_file_as_string(PENDING))
	var waiting: Array[String] = []
	var files := _files_in("res://modules") + _files_in("res://shared")
	var all_text := ""
	for path in files:
		all_text += FileAccess.get_file_as_string(path)
	for path in files:
		var file := path.get_file()
		var strokes := _count(path)
		if strokes == 0 or not _is_used(path, all_text):
			continue
		if provisional.has(file):
			waiting.append(file)
			continue
		var known: int = ON_PURPOSE[file][0] if ON_PURPOSE.has(file) else 0
		assert_true(strokes <= known, HOW_TO_DECLARE % [file, strokes, known, file])
	gut.p("Provisorios declarados que se ven con formas (%d):" % waiting.size())
	for file in waiting:
		gut.p("  - %s: %s" % [file, provisional[file]])


func test_a_provisional_shape_says_what_it_is_and_who_asked() -> void:
	var table := "x\n## Pendientes\n\n| Archivo | Qué es | Quién lo pidió |\n|---|---|---|\n| `a.gd` | Un pozo | Ana |\n| `b.gd` | Una choza | |\n"
	assert_eq(_provisional(table), {"a.gd": "Un pozo, lo pidió Ana"} as Dictionary[String, String])


# Los renglones completos de la tabla: archivo, qué es y quién lo pidió
func _provisional(text: String) -> Dictionary[String, String]:
	var found: Dictionary[String, String] = {}
	for line in text.get_slice("## Pendientes", 1).split("\n"):
		var cells := line.strip_edges().trim_prefix("|").trim_suffix("|").split("|")
		if cells.size() == 3 and cells[0].contains("`") and cells[1].strip_edges() != "" and cells[2].strip_edges() != "":
			found[cells[0].strip_edges().trim_prefix("`").trim_suffix("`")] = "%s, lo pidió %s" % [cells[1].strip_edges(), cells[2].strip_edges()]
	return found


func _count(path: String) -> int:
	var strokes := RegEx.create_from_string(SHAPES if path.ends_with(".tscn") else STROKES)
	return strokes.search_all(FileAccess.get_file_as_string(path)).size()


# Las formas que ya tienen su dibujo quedan de ejemplo, y nadie las nombra
func _is_used(path: String, all_text: String) -> bool:
	if path.ends_with(".tscn"):
		return true
	var named := RegEx.create_from_string("class_name (\\w+)").search(FileAccess.get_file_as_string(path))
	if all_text.contains(path):
		return true
	return named != null and RegEx.create_from_string("\\b%s\\b" % named.get_string(1)).search_all(all_text).size() > 1


func _files_in(folder: String) -> Array[String]:
	var found: Array[String] = []
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() in ["gd", "tscn"]:
			found.append(folder.path_join(file))
	for inner in DirAccess.get_directories_at(folder):
		found.append_array(_files_in(folder.path_join(inner)))
	return found
