class_name MarkView
extends PanelContainer
## La marca que el explorador lleva en el brazo, al lado de su vida: crece un brote por cada paso de la infección. Provisoria.

const STEM := Color("2f4a22")
const FRESH := Color("7a1f3d")   # el último brote
const PULSE := 0.8               # segundos que late al crecer

@export var explorer: PlayerView
@export var notice: NewsNotice

var _level := 0
var _beat := 0.0


func _ready() -> void:
	_level = InfectionModule.get_infection.handle(explorer.explorer_id)
	if _level > 0:
		notice.tell(StoryText.line(&"mark_first"), StoryText.line(&"mark_first_about"), Ink.PLAIN)
	EventBus.subscribe(InfectionSpreadEvent, _on_spread)
	EventBus.subscribe(InfectionRecededEvent, _on_receded)


func _exit_tree() -> void:
	EventBus.unsubscribe(InfectionSpreadEvent, _on_spread)
	EventBus.unsubscribe(InfectionRecededEvent, _on_receded)


func _process(delta: float) -> void:
	if _beat > 0:
		_beat = maxf(0, _beat - delta / PULSE)
		queue_redraw()


func _draw() -> void:
	var middle := size / 2 + Vector2(0, 14)
	draw_circle(middle, 4.0 + _beat * 4, STEM)
	for i in _level:
		var tone := FRESH if i == _level - 1 else STEM
		var along := Vector2.UP.rotated((i - 2) * 0.62)
		var tip := middle + along * (24.0 + _beat * 5)
		draw_line(middle, tip, tone, 3)
		draw_circle(tip, 4, tone)


func _on_spread(event: InfectionSpreadEvent) -> void:
	_show(event.explorer_id, event.level)
	if event.explorer_id == explorer.explorer_id and event.gift == null:   # si lo aceptó, ya lo vio pasar
		notice.tell(StoryText.line(&"mark_grew"), StoryText.line(&"mark_grew_about"), Ink.RED)


func _on_receded(event: InfectionRecededEvent) -> void:
	_show(event.explorer_id, event.level)
	if event.explorer_id == explorer.explorer_id:
		notice.tell(StoryText.line(&"mark_shrank"), StoryText.line(&"mark_shrank_about"), Ink.GREEN)


func _show(explorer_id: int, level: int) -> void:
	if explorer_id == explorer.explorer_id:
		_level = level
		_beat = 1
		queue_redraw()
