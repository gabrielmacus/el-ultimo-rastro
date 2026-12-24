extends GutTest
## No controla nada: cuenta qué sigue con formas provisorias, sin sonido o con el dibujo de otra cosa. Sale al correr las
## pruebas, así nadie tiene que acordarse. Qué hacer con cada una está en DIBUJOS.md.

const CARDS := "res://modules/cards/definitions/cards/"
const SOUNDS := "res://modules/audio/definitions/sounds/"


func test_list_what_still_needs_a_drawing() -> void:
	var missing: Array[String] = []
	var map: MapView = _open("res://modules/world/view/map.tscn")
	missing.append_array(_without_picture("mapa", map.things))
	var animals: AnimalsView = _open("res://modules/animals/view/animals.tscn")
	missing.append_array(_without_picture("mapa", animals.animals))
	var places: PlacesView = _open("res://modules/places/view/places.tscn")
	missing.append_array(_without_picture("lugar", places.pictures))
	var encounters: EncountersView = _open("res://modules/encounters/view/encounters.tscn")
	for type in encounters.fighters:
		if not encounters.drawn_fighters.has(type):
			missing.append("pelea: %s" % _name_of(type))
	missing.append_array(_borrowed_acts(encounters.drawn_explorer))
	missing.append_array(_mute(encounters.fighters.keys()))
	gut.p("Falta dibujo o sonido (%d), ver DIBUJOS.md:" % missing.size())
	for line in missing:
		gut.p("  - " + line)
	pass_test("Solo informa.")


func _without_picture(where: String, scenes: Dictionary) -> Array[String]:
	var missing: Array[String] = []
	for kind: Resource in scenes:
		var scene: Node = autofree((scenes[kind] as PackedScene).instantiate())
		var parts := scene.find_children("*", "", true, false)
		parts.append(scene)
		var is_seen := parts.any(func(part: Node) -> bool: return part.name == &"Shape")   # la orilla, por ejemplo, no se ve aparte
		if is_seen and not parts.any(func(part: Node) -> bool: return part is StillSprite or part is WalkerSprite):
			missing.append("%s: %s" % [where, _name_of(kind)])
	return missing


# Las cartas que se juegan con el movimiento de otra, o sin ninguno
func _borrowed_acts(explorer: PackedScene) -> Array[String]:
	var missing: Array[String] = []
	var drawing: DrawnFighter = autofree(explorer.instantiate())
	var owners: Dictionary[FighterClip, StringName] = {}
	for act in drawing.clips:
		if not owners.has(drawing.clips[act]):
			owners[drawing.clips[act]] = act
	for file in DirAccess.get_files_at(CARDS):
		if not file.ends_with(".tres"):
			continue
		var card: CardType = load(CARDS + file)
		if not drawing.clips.has(card.animation):
			missing.append("carta sin movimiento: %s (%s)" % [card.display_name, card.animation])
		elif owners[drawing.clips[card.animation]] != card.animation:
			missing.append("carta con el movimiento de otra: %s (%s usa %s)" % [card.display_name, card.animation, owners[drawing.clips[card.animation]]])
	return missing


func _mute(fighters: Array) -> Array[String]:
	var missing: Array[String] = []
	var sounds: SoundSet = load("res://modules/audio/definitions/sounds.tres")
	for type: AnimalType in fighters:
		if not sounds.voices.has(type) or sounds.voices[type].files.is_empty():
			missing.append("sin voz: %s" % _name_of(type))
	for file in DirAccess.get_files_at(SOUNDS):
		if file.ends_with(".tres") and (load(SOUNDS + file) as SoundType).files.is_empty():
			missing.append("sonido vacío: %s" % file.get_basename())
	return missing


func _open(path: String) -> Node:
	return autofree((load(path) as PackedScene).instantiate())


func _name_of(kind: Resource) -> String:
	return kind.resource_path.get_file().get_basename()
