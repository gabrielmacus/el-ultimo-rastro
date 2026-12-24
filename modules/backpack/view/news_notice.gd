class_name NewsNotice
extends PanelContainer
## Avisa que hay algo nuevo para mirar en la mochila: una tribu cambió de opinión, o siguió una historia. Espera a que se
## vuelva al mapa, para no tapar lo que está pasando. Otras pantallas del mapa también avisan por acá (`tell`).

const LASTS := 3.5   # segundos

var _opinions: Dictionary[TribeType, OpinionChangedEvent] = {}   # varios cambios de la misma tribu son un solo aviso
var _stories: Array[StoryData] = []
var _told: Array[Array] = []   # título, motivo y color
var _is_showing := false
var _showing: Tween

@onready var _title: Label = $Rows/Title
@onready var _reason: Label = $Rows/Reason


func _ready() -> void:
	hide()
	EventBus.subscribe(OpinionChangedEvent, _on_opinion_changed)
	EventBus.subscribe(StoryAdvancedEvent, _on_story_advanced)


func _exit_tree() -> void:
	EventBus.unsubscribe(OpinionChangedEvent, _on_opinion_changed)
	EventBus.unsubscribe(StoryAdvancedEvent, _on_story_advanced)


# En pausa no corre: por eso espera
func _process(_delta: float) -> void:
	if _is_showing:
		return
	if not _told.is_empty():
		var told: Array = _told.pop_front()
		_show(told[0] as String, told[1] as String, told[2] as Color)
	elif not _stories.is_empty():
		var story: StoryData = _stories.pop_front()
		_show(story.type.title, "Terminó esta historia" if story.is_over else "Lo anotaste en la mochila, en Historias", Ink.PLAIN)
	elif not _opinions.is_empty():
		var tribe: TribeType = _opinions.keys()[0]
		var event := _opinions[tribe]
		_opinions.erase(tribe)
		if event.now != event.before:
			_show(OpinionText.change(tribe, event.before, event.now), OpinionText.REASONS[event.deed], OpinionText.COLORS[
				Attitude.Kind.FRIENDLY if event.now > event.before else Attitude.Kind.HOSTILE])


func tell(title: String, reason: String, color: Color) -> void:
	_told.append([title, reason, color])


## Algo que está pasando ahora: ocupa el lugar del aviso que se ve, y los que esperaban ya no salen, para no tapar ese momento.
func warn(title: String, reason: String, color: Color) -> void:
	_told.clear()
	_stories.clear()
	_opinions.clear()
	if _showing != null:
		_showing.kill()
	_show(title, reason, color)


func _on_opinion_changed(event: OpinionChangedEvent) -> void:
	var before := _opinions[event.tribe].before if _opinions.has(event.tribe) else event.before
	_opinions[event.tribe] = OpinionChangedEvent.new(event.tribe, event.deed, before, event.now)


func _on_story_advanced(event: StoryAdvancedEvent) -> void:
	_stories.append(event.story)


func _show(title: String, reason: String, color: Color) -> void:
	_is_showing = true
	_title.text = title
	_title.add_theme_color_override("font_color", color)
	_reason.text = reason
	reset_size()
	position.x = (get_viewport_rect().size.x - size.x) / 2
	modulate.a = 0
	show()
	_showing = create_tween()
	_showing.tween_property(self, "modulate:a", 1.0, 0.25)
	_showing.tween_interval(LASTS)
	_showing.tween_property(self, "modulate:a", 0.0, 0.4)
	_showing.tween_callback(func() -> void:
		hide()
		_is_showing = false)
