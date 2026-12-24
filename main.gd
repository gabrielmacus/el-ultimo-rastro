class_name Main
extends Node2D
## Punto de arranque: registra los módulos antes de que arranque cualquier otro nodo y pide un mapa.

## Con la misma semilla sale siempre el mismo mapa (0 = uno distinto cada vez).
@export var map_seed := 0

@onready var _map: MapView = $Map
@onready var _help: Label = $Screen/Help
@onready var _journey: JourneyView = $Journey
@onready var _infection: InfectionView = $Infection
@onready var _difficulty: DifficultyView = $Difficulty

var _seed: int


func _enter_tree() -> void:
	EventBus.clear()
	ActorsModule.register()
	TargetsModule.register()
	WorldModule.register()
	EnergyModule.register()
	DayModule.register()
	LoreModule.register()
	GatheringModule.register()
	CampModule.register()
	CardsModule.register()
	HealthModule.register()
	AnimalsModule.register()
	EncountersModule.register()
	InfectionModule.register()
	BackpackModule.register()
	HazardsModule.register()
	RuinsModule.register()
	TribesModule.register()
	CluesModule.register()
	PlacesModule.register()
	LanguageModule.register()
	JourneyModule.register()
	StoriesModule.register()


# Sin esto, cerrar el juego en plena pelea hace que Godot 4.7.2 termine con un error de memoria
func _exit_tree() -> void:
	EventBus.clear()


func _ready() -> void:
	_help.visible = not TouchControls.is_used()
	_journey.crossing.connect(func() -> void: _open_map(_seed + 1))
	_infection.rooted.connect(_on_rooted)
	_difficulty.chosen.connect(_infection.wake_up)
	_open_map(map_seed if map_seed != 0 else randi_range(1, 999_999))
	if map_seed == 0:   # al repetir un mapa se va derecho a jugar
		_difficulty.ask()


# Está todo oscuro: o despierta en otro mapa de la misma zona, o se termina la partida
func _on_rooted() -> void:
	if JourneyModule.repeat_zone.handle():
		_open_map(_seed + 1)
		_infection.wake_up()
	else:
		get_tree().paused = false
		get_tree().reload_current_scene()


func _open_map(chosen: int) -> void:
	_seed = chosen
	_help.text = "WASD: caminar   E (mantener): juntar   C (mantener): acampar   I: mochila   N: empezar de nuevo   (zona %d, mapa %d)" % [
		JourneyModule.get_zone.handle(), chosen]
	_map.generate(chosen)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("new_map"):
		get_tree().reload_current_scene()
