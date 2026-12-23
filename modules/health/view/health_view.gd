class_name HealthView
extends PanelContainer
## La barra de vida de un explorador.

@export var explorer: PlayerView

@onready var _bar: ProgressBar = $Bar


func _ready() -> void:
	_bar.max_value = HealthModule.get_maximum.handle(explorer.explorer_id)
	_bar.value = HealthModule.get_health.handle(explorer.explorer_id)
	EventBus.subscribe(HealthChangedEvent, _on_changed)


func _exit_tree() -> void:
	EventBus.unsubscribe(HealthChangedEvent, _on_changed)


func _on_changed(event: HealthChangedEvent) -> void:
	if event.actor_id == explorer.explorer_id:
		_bar.max_value = HealthModule.get_maximum.handle(event.actor_id)
		_bar.value = event.current
