class_name EnergyView
extends PanelContainer
## La barra de energía de un explorador.

@export var explorer: PlayerView

@onready var _bar: ProgressBar = $Bar


func _ready() -> void:
	_bar.max_value = EnergyRepository.MAXIMUM
	_bar.value = EnergyModule.get_energy.handle(explorer.explorer_id)
	EventBus.subscribe(EnergyChangedEvent, _on_changed)


func _exit_tree() -> void:
	EventBus.unsubscribe(EnergyChangedEvent, _on_changed)


func _on_changed(event: EnergyChangedEvent) -> void:
	if event.explorer_id == explorer.explorer_id:
		_bar.value = event.current
