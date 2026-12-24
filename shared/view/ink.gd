class_name Ink
extends RefCounted
## Con qué se escribe en la interfaz. Los estilos (letra, tamaño, contorno) están en el tema, `shared/view/theme`: acá se los
## nombra, y están los pocos colores que dependen de lo que pasa.

const PLAIN := Color("3a2413")
const FAINT := Color("6d4c2c")
const RED := Color("9c2f1b")
const GREEN := Color("41702a")
const OCHRE := Color("8a5a16")


## Un renglón con uno de los estilos del tema. El color va solo si lo decide lo que pasa.
static func write(text: String, style: StringName = &"Label", color := Color.TRANSPARENT) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = style
	if color != Color.TRANSPARENT:
		label.add_theme_color_override("font_color", color)
	return label
