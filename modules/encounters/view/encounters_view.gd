class_name EncountersView
extends CanvasLayer
## Lleva del mapa a la escena de pelea y de vuelta. El mapa queda en pausa, como estaba, detrás.

## Empieza a taparse la pantalla para pasar a esta pelea.
signal battle_opened(battle: BattleView)

@export var battle_scene: PackedScene
## Con qué escena pelea cada animal.
@export var fighters: Dictionary[AnimalType, PackedScene] = {}
## Los que ya tienen dibujo para pelear, y el explorador.
@export var drawn_fighters: Dictionary[AnimalType, PackedScene] = {}
@export var drawn_explorer: PackedScene
## De noche la pelea también se ve de noche.
@export var daylight: DaylightView

## Las que se ven en el mapa, sin el explorador.
@onready var clashes: ClashStage = $Clashes

@onready var _transition: BattleTransition = $Transition


func _ready() -> void:
	clashes.scenes = drawn_fighters
	EventBus.subscribe(EncounterStartedEvent, _on_started)


func _exit_tree() -> void:
	MapCurtain.open()
	EventBus.unsubscribe(EncounterStartedEvent, _on_started)


func _on_started(_event: EncounterStartedEvent) -> void:
	get_tree().paused = true
	# Se crea ya, para que no se pierda ningún evento, pero se muestra recién con la pantalla tapada
	var battle: BattleView = battle_scene.instantiate()
	battle.animal_scenes = fighters
	battle.drawn_scenes = drawn_fighters
	battle.drawn_explorer = drawn_explorer
	battle.light = daylight.color
	battle.minutes_since_dawn = daylight.shown.minutes_since_dawn()
	battle.is_underground = daylight.is_underground
	battle.hide()
	add_child(battle)
	move_child(battle, 0)
	battle.closed.connect(_on_closed.bind(battle))
	battle_opened.emit(battle)
	await _transition.cover()
	MapCurtain.close(self)
	battle.show()
	await _transition.uncover()
	battle.begin()


func _on_closed(battle: BattleView) -> void:
	await _transition.cover()
	battle.queue_free()
	MapCurtain.open()
	await _transition.uncover()
	get_tree().paused = false
