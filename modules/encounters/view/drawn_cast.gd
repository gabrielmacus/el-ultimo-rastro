class_name DrawnCast
extends Node
## Los dibujos de pelea. Pesan mucho: se traen de fondo cuando alguien está por pelear, y se sueltan un rato después de que
## nadie los necesita. Cada escena dice sola qué imágenes usa; acá solo se nombra la escena.

const KEEPS := 20.0      # segundos sin que nadie los pida, por si hay otra pelea enseguida
const HURRIED := 6       # cuántos archivos a la vez con la pantalla tapada
const PICTURE := ".png"

static var _known: Dictionary[String, PackedStringArray] = {}   # las imágenes de cada escena

## Con qué escena pelea cada uno, por su ruta.
var paths: Dictionary[AnimalType, String] = {}
var explorer_path: String
## Lo que ya está. El que no figura, todavía no.
var ready_scenes: Dictionary[AnimalType, PackedScene] = {}
var ready_explorer: PackedScene

var _idle: Dictionary[String, float] = {}      # hace cuánto que nadie pide cada escena
var _waiting: Dictionary[String, Array] = {}   # lo que le falta traer a cada una; la escena, al final
var _loading: Array[String] = []
var _brought: Dictionary[String, Array] = {}   # las imágenes, hasta que las tenga su escena


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for path: String in paths.values() + [explorer_path]:
		_pictures_of(path)   # leerlas ahora, y no en medio del mapa


func want(type: AnimalType) -> void:
	if paths.has(type):
		_want(paths[type])


func want_explorer() -> void:
	_want(explorer_path)


## Empieza una pelea de estos con el explorador: lo demás se suelta ya, para que no se junten los de una pelea tras otra.
func keep_only(types: Array[AnimalType]) -> void:
	for path: String in _idle.keys():
		if path == explorer_path or types.any(func(type: AnimalType) -> bool: return paths.get(type, "") == path):
			continue
		_waiting.erase(path)
		_brought.erase(path)
		_let_go(path)


## Si todavía se está trayendo algo de lo que hace falta para que peleen estos con el explorador.
func is_bringing(types: Array[AnimalType]) -> bool:
	return not types.is_empty() and (_waiting.has(explorer_path) or types.any(func(type: AnimalType) -> bool: return _waiting.has(paths.get(type, ""))))


func _want(path: String) -> void:
	_idle[path] = 0.0
	if _waiting.has(path) or _is_ready(path):
		return
	_waiting[path] = Array(_pictures_of(path)) + [path]
	_brought[path] = []


func _process(delta: float) -> void:
	_bring()
	if get_tree().paused:
		return
	for path: String in _idle.keys():
		_idle[path] += delta
		if _idle[path] > KEEPS and not _waiting.has(path):
			_let_go(path)


# De a una imagen, para que el mapa no pegue tirones; con la pantalla tapada, varias
func _bring() -> void:
	for file: String in _loading.duplicate():
		if ResourceLoader.load_threaded_get_status(file) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		_loading.erase(file)
		_receive(file, ResourceLoader.load_threaded_get(file))
	for path: String in _waiting:
		for file: String in _waiting[path]:
			if _loading.size() >= (HURRIED if get_tree().paused else 1):
				return
			if file not in _loading and (file != path or _waiting[path].size() == 1):
				# Sin pantalla, como en las pruebas, Godot no aguanta crear imágenes desde otro hilo
				if DisplayServer.get_name() == "headless":
					_receive(file, load(file))
					return
				if ResourceLoader.load_threaded_request(file) != OK:
					_receive(file, null)   # sin eso igual se pelea
					return
				_loading.append(file)


func _receive(file: String, resource: Resource) -> void:
	for path: String in _waiting.keys():
		if file not in _waiting[path]:
			continue
		_waiting[path].erase(file)
		_brought[path].append(resource)
		if _waiting[path].is_empty():
			_waiting.erase(path)
			_brought.erase(path)
			_put(path, resource as PackedScene)


func _put(path: String, scene: PackedScene) -> void:
	if path == explorer_path:
		ready_explorer = scene
	for type in paths:
		if paths[type] == path and scene != null:
			ready_scenes[type] = scene


func _is_ready(path: String) -> bool:
	return ready_explorer != null if path == explorer_path else ready_scenes.has(paths.find_key(path))


# Si alguien lo está usando todavía, la imagen dura hasta que termine
func _let_go(path: String) -> void:
	_idle.erase(path)
	if path == explorer_path:
		ready_explorer = null
	for type in paths:
		if paths[type] == path:
			ready_scenes.erase(type)


# Las que nombra la escena y las que nombran sus fichas
static func _pictures_of(path: String) -> PackedStringArray:
	if not _known.has(path):
		var found := PackedStringArray()
		var seen: Array[String] = [path]
		for file in seen:   # crece mientras se recorre
			for needed in ResourceLoader.get_dependencies(file):
				var name := needed.get_slice("::", needed.get_slice_count("::") - 1)
				if name.ends_with(PICTURE) and name not in found:
					found.append(name)
				elif name.get_extension() in ["tscn", "tres"] and name not in seen:
					seen.append(name)
		_known[path] = found
	return _known[path]
