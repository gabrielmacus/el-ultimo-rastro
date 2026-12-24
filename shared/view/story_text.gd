class_name StoryText
extends Resource
## Lo que se lee de la historia, todo junto: se edita la ficha y no hace falta tocar nada más.

const FILE := "res://shared/texts/story_text.tres"

@export var lines: Dictionary[StringName, String] = {}


## Lo que empieza con @ es una clave de acá; lo demás ya es el texto.
static func read(text: String) -> String:
	return line(StringName(text.substr(1))) if text.begins_with("@") else text


## El texto de esa clave. Si falta, se ve la clave: así se nota.
static func line(key: StringName) -> String:
	return (load(FILE) as StoryText).lines.get(key, String(key))
