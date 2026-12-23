class_name StoryData
extends RefCounted
## Cómo va una historia.

var type: StoryType
var step: StoryStep   # null = se terminó sin nada más que anotar
var ready_in := 1   # desde qué zona aparece el paso
var place_id := 0   # dónde está el encuentro en este mapa; 0 = no está
var notes: Array[String] = []
var is_over: bool:
	get:
		return step == null or step.scene == null


func _init(story_type: StoryType) -> void:
	type = story_type
	step = type.steps[0]
	ready_in += step.zones_later


func is_late(zone: int) -> bool:
	return not is_over and step.waits_zones > 0 and zone >= ready_in + step.waits_zones


## Pasa a otro paso y lo anota.
func go_to(id: StringName, zone: int) -> void:
	place_id = 0
	step = type.find(id)
	if step != null:
		notes.append(step.note)
		ready_in = zone + step.zones_later
	EventBus.publish(StoryAdvancedEvent.new(self))
