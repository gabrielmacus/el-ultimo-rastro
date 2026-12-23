class_name StoryAdvancedEvent
extends GameEvent
## Una historia siguió, o se terminó.

var story: StoryData


func _init(advanced: StoryData) -> void:
	story = advanced
