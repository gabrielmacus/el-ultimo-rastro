class_name EncountersView
extends CanvasLayer
## Lleva del mapa a la escena de pelea y de vuelta. El mapa queda en pausa, como estaba, detrás.

## Empieza a taparse la pantalla para pasar a esta pelea.
signal battle_opened(battle: BattleView)

const GRABS := 0.28   # segundos que se ve quién lo agarró, antes de taparse la pantalla

@export var battle_scene: PackedScene
## Con qué escena pelea cada animal.
@export var fighters: Dictionary[AnimalType, PackedScene] = {}
## La escena dibujada de cada uno, y la del explorador, por su ruta: así se traen recién cuando hacen falta (`DrawnCast`).
@export var drawn_fighters: Dictionary[AnimalType, String] = {}
@export_file("*.tscn") var drawn_explorer: String
## De noche la pelea también se ve de noche.
@export var daylight: DaylightView

## Las que se ven en el mapa, sin el explorador.
@onready var clashes: ClashStage = $Clashes

var cast: DrawnCast

@onready var _transition: BattleTransition = $Transition


func _ready() -> void:
	cast = DrawnCast.new()
	cast.paths = drawn_fighters
	cast.explorer_path = drawn_explorer
	add_child(cast)
	clashes.scenes = cast.ready_scenes
	clashes.about_to_fight.connect(_on_about_to_fight)
	EventBus.subscribe(EncounterStartedEvent, _on_started)


func _exit_tree() -> void:
	MapCurtain.open()
	EventBus.unsubscribe(EncounterStartedEvent, _on_started)


func _on_about_to_fight(id: int, type: AnimalType) -> void:
	cast.want(type)
	if AnimalsModule.get_mood.is_after_explorer(id):
		cast.want_explorer()


func _on_started(_event: EncounterStartedEvent) -> void:
	get_tree().paused = true
	var types := _call_cast(EncountersModule.get_encounter.handle())
	cast.keep_only(types)
	if not cast.is_bringing(types):
		# Se crea ya, para que no se pierda ningún evento, pero se muestra recién con la pantalla tapada
		var battle := _open_battle()
		await get_tree().create_timer(GRABS).timeout
		await _transition.cover()
		_show(battle)
		return
	await get_tree().create_timer(GRABS).timeout
	await _transition.cover()
	while cast.is_bringing(types):
		await get_tree().process_frame
	if EncountersModule.get_encounter.handle() == null:   # terminó antes de verse
		_close()
		return
	var battle := _open_battle()
	battle.catch_up()
	_show(battle)


# Los que van a hacer falta: si a alguno le falta el dibujo, se ven todos con formas y no se trae ninguno
func _call_cast(encounter: EncounterData) -> Array[AnimalType]:
	var types: Array[AnimalType] = []
	for foe in encounter.foes:
		types.append(foe.type)
	if encounter.ally != null:
		types.append(encounter.ally.type)
	if not types.all(func(type: AnimalType) -> bool: return drawn_fighters.has(type)):
		return []
	for type in types:
		cast.want(type)
	cast.want_explorer()
	return types


func _open_battle() -> BattleView:
	var battle: BattleView = battle_scene.instantiate()
	battle.animal_scenes = fighters
	battle.drawn_scenes = cast.ready_scenes
	battle.drawn_explorer = cast.ready_explorer
	battle.light = daylight.color
	battle.minutes_since_dawn = daylight.shown.minutes_since_dawn()
	battle.is_underground = daylight.is_underground
	battle.hide()
	add_child(battle)
	move_child(battle, 0)
	battle.closed.connect(_on_closed.bind(battle))
	battle_opened.emit(battle)
	return battle


# La pantalla ya está tapada
func _show(battle: BattleView) -> void:
	MapCurtain.close(self)
	battle.show()
	await _transition.uncover()
	battle.begin()


func _on_closed(battle: BattleView) -> void:
	await _transition.cover()
	battle.queue_free()
	_close()


func _close() -> void:
	MapCurtain.open()
	await _transition.uncover()
	get_tree().paused = false
