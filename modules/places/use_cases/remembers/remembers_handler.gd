class_name RemembersHandler
extends RefCounted
## Consulta: lo que la gente recuerda del explorador, y qué se lee por eso al volver.

var _places: PlaceRepository


func _init(places: PlaceRepository) -> void:
	_places = places


func handle(what: StringName) -> bool:
	return what in _places.remembered


## Lo que se lee al llegar: lo último de la lista que haya pasado. Si no pasó nada, lo de la primera vez.
func text_of(type: PlaceType) -> String:
	var text := type.text
	for what in type.again:
		if handle(what):
			text = type.again[what]
	return text


## Si la gente de ahí se deja ver.
func shows_people(type: PlaceType) -> bool:
	return type.hides_until == &"" or handle(type.hides_until)
