extends GutTest
## Los pozos se ven enteros: nada de lo que está adelante los tapa, y el que cae queda adentro.

const SEEDS: Array[int] = [1, 3, 9, 13, 16, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30]
const COVERED := 0.1   # qué parte puede quedar detrás de alguna hoja

var _main: Main
var _laid: Array[HazardData] = []
var _images: Dictionary[String, Image] = {}


func before_each() -> void:
	_laid.clear()
	_main = (load("res://main.tscn") as PackedScene).instantiate()
	_main.map_seed = SEEDS[0]
	_main.tree_entered.connect(func() -> void:
		EventBus.subscribe(HazardLaidEvent, func(event: HazardLaidEvent) -> void: _laid.append(event.hazard)))
	add_child_autofree(_main)


func after_all() -> void:
	EventBus.clear()


func test_nothing_covers_a_pit() -> void:
	var seen := 0
	for map_seed in SEEDS:
		_laid.clear()
		_main._open_map(map_seed)
		await wait_physics_frames(3)
		var drawings := _drawings()
		for pit in _laid:
			if pit.type.motive == Motive.Kind.NONE:
				continue
			seen += 1
			assert_lt(_covered(pit, drawings), COVERED, "mapa %d, pozo en %s" % [map_seed, pit.position])
	assert_gt(seen, 12)


func test_whoever_falls_stays_inside_the_hole() -> void:
	var type: HazardType = load("res://modules/hazards/definitions/hunting_pit.tres")
	var pit := HazardData.new(1, type, Vector2(30, 30))
	for scene: String in ["res://modules/actors/view/player.tscn", "res://modules/animals/view/jaguar.tscn", "res://modules/animals/view/ocelot.tscn"]:
		var whole: Node = (load(scene) as PackedScene).instantiate()
		var shape := whole.get_node("Shape") as WalkerSprite
		whole.remove_child(shape)
		whole.free()
		shape.owner = null
		add_child_autofree(shape)
		shape.position = IsoProjection.to_screen(pit.position)
		shape.lie_in(pit.position, pit.hole())
		await wait_seconds(0.4)
		var look := shape.picture.material as ShaderMaterial
		assert_not_null(look, scene)
		assert_eq(look.get_shader_parameter("hole_at"), IsoProjection.to_screen(pit.position))
		var half: Vector2 = look.get_shader_parameter("hole_half")
		assert_between(half.x, 20.0, 45 * pit.hole(), "se recorta por adentro del borde")
		assert_eq(look.get_shader_parameter("ground_at"), -INF, "del que quedó abajo no asoma nada")


# Todo lo que se dibuja a la altura de las personas: su imagen, dónde está y si va espejada
func _drawings() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for node: Node in _main.get_node("Map").find_children("*", "StillSprite", true, false):
		var still := node as StillSprite
		if still.z_index >= 0 and not still.pictures.is_empty():
			found.append({at = still.global_position, foot = still.foot_now(), picture = still.picture_now(), is_mirrored = still.is_mirrored_now()})
	var undergrowth: UndergrowthView = _main.get_node("Map/Undergrowth")
	for plant: Sprite2D in undergrowth._grown:
		if plant.visible and not undergrowth._flat.is_ancestor_of(plant):
			var size := plant.texture.get_size()
			found.append({at = plant.global_position, foot = -plant.offset, picture = plant.texture, is_mirrored = plant.scale.x < 0, size = size})
	return found


# Qué parte del hueco queda detrás de algún dibujo
func _covered(pit: HazardData, drawings: Array[Dictionary]) -> float:
	var middle := IsoProjection.to_screen(pit.position)
	var half := Vector2(45, 22.6) * pit.hole()
	var close := drawings.filter(func(one: Dictionary) -> bool:
		return (one.at as Vector2).y > middle.y and absf((one.at as Vector2).x - middle.x) < 130 and (one.at as Vector2).y < middle.y + 200)
	var hidden := 0
	var all := 0
	for x in range(-9, 10):
		for y in range(-9, 10):
			var from := Vector2(x, y) / 10.0
			if from.length() > 1:
				continue
			all += 1
			hidden += int(close.any(func(one: Dictionary) -> bool: return _is_drawn(one, middle + from * half)))
	return hidden / float(all)


func _is_drawn(one: Dictionary, place: Vector2) -> bool:
	var from: Vector2 = (place - (one.at as Vector2)) / StillSprite.SIZE
	if one.is_mirrored:
		from.x = -from.x
	var image := _image(one.picture as Texture2D)
	var point := Vector2i(from + (one.foot as Vector2))
	return image != null and Rect2i(Vector2i.ZERO, image.get_size()).has_point(point) and image.get_pixelv(point).a > 0.5


# Sin pantalla la imagen se lee del archivo
func _image(picture: Texture2D) -> Image:
	var path := picture.resource_path
	if not _images.has(path):
		_images[path] = Image.load_from_file(ProjectSettings.globalize_path(path)) if path.ends_with(".png") else null
	return _images[path]
