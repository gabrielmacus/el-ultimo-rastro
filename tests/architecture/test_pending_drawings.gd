extends GutTest
## Controla que nada se haga sin su movimiento ni se muestre sin su dibujo, y además cuenta qué sigue con formas provisorias, sin sonido o con el dibujo de otra cosa. Sale al correr las
## pruebas, así nadie tiene que acordarse. Qué hacer con cada una está en DIBUJOS.md.

const RESOURCES := "res://modules/gathering/definitions/resources/"
const CARDS := "res://modules/cards/definitions/cards/"
const SOURCES := "res://modules/gathering/definitions/sources/"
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


## Cada carta y cada trabajo dicen con qué movimiento se hacen y qué se tiene en la mano. Un trabajo nunca se ve con otra herramienta.
func test_every_act_says_its_gesture_and_what_is_held() -> void:
	for file in DirAccess.get_files_at(CARDS):
		if file.ends_with(".tres"):
			var card: CardType = load(CARDS + file)
			assert_ne(card.animation, &"", file)
			assert_ne(card.held, &"", file)
	var works := _works()
	for file in DirAccess.get_files_at(SOURCES):
		var source: ResourceSourceType = load(SOURCES + file)
		assert_ne(source.gesture, &"", file)
		assert_ne(source.held, &"", file)
		assert_true(works.has(source.gesture), "%s: falta el dibujo de su movimiento" % file)
		if works.has(source.gesture):
			for sheet: ActionSheet in [works[source.gesture].down, works[source.gesture].up]:
				assert_eq(sheet.holds, source.held, file)


func test_every_card_and_resource_has_its_picture() -> void:
	for folder: String in [CARDS, RESOURCES]:
		for file in DirAccess.get_files_at(folder):
			if file.ends_with(".tres"):
				assert_not_null(load(folder + file).get(&"picture"), file)


## Lo que se hace en el mapa sin juntar nada también se ve en el cuerpo.
func test_every_act_on_the_map_has_its_gesture() -> void:
	var works := _works()
	for gesture: StringName in [CampView.GESTURE, PlacesView.REACH, PlacesView.TALK]:
		assert_true(works.has(gesture), gesture)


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
		var own := StringName("%s_%s" % [card.animation, card.held])
		if drawing.clips.has(own):
			assert_eq(drawing.clips[own].sheet.holds, card.held, file)
		elif not drawing.clips.has(card.animation):
			missing.append("carta sin movimiento: %s (%s)" % [card.display_name, card.animation])
		elif owners[drawing.clips[card.animation]] != card.animation:
			missing.append("carta con el movimiento de otra: %s (%s usa %s)" % [card.display_name, card.animation, owners[drawing.clips[card.animation]]])
		elif drawing.clips[card.animation].sheet.holds != card.held:
			missing.append("carta con otra cosa en la mano: %s (%s, se ve %s)" % [card.display_name, card.held, drawing.clips[card.animation].sheet.holds])
	return missing


# Sin abrir la escena, que trae la cámara
func _works() -> Dictionary[StringName, WorkDrawing]:
	var scene := (load("res://modules/actors/view/player.tscn") as PackedScene).get_state()
	for node in scene.get_node_count():
		for i in scene.get_node_property_count(node):
			if scene.get_node_property_name(node, i) == &"works":
				return scene.get_node_property_value(node, i)
	return {}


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
