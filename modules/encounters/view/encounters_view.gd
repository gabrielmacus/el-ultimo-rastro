class_name EncountersView
extends CanvasLayer
## Lleva del mapa a la escena de pelea y de vuelta. El mapa queda en pausa, como estaba, detrás.

## Empieza a taparse la pantalla para pasar a esta pelea.
signal battle_opened(battle: BattleView)

@export var battle_scene: PackedScene
## Con qué escena pelea cada animal.
@export var fighters: Dictionary[AnimalType, PackedScene] = {}
## De noche la pelea también se ve de noche.
@export var daylight: DaylightView

@onready var _transition: BattleTransition = $Transition


func _ready() -> void:
	EventBus.subscribe(EncounterStartedEvent, _on_started)


func _exit_tree() -> void:
	EventBus.unsubscribe(EncounterStartedEvent, _on_started)


func _on_started(_event: EncounterStartedEvent) -> void:
	get_tree().paused = true
	# Se crea ya, para que no se pierda ningún evento, pero se muestra recién con la pantalla tapada
	var battle: BattleView = battle_scene.instantiate()
	battle.animal_scenes = fighters
	battle.light = daylight.color
	battle.hide()
	add_child(battle)
	move_child(battle, 0)
	battle.closed.connect(_on_closed.bind(battle))
	battle_opened.emit(battle)
	await _transition.cover()
	battle.show()
	await _transition.uncover()
	battle.begin()


func _on_closed(battle: BattleView) -> void:
	await _transition.cover()
	battle.queue_free()
	await _transition.uncover()
	get_tree().paused = false
