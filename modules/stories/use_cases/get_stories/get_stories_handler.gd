class_name GetStoriesHandler
extends RefCounted
## Consulta: las historias en las que el explorador ya se metió.

var _stories: StoryRepository


func _init(stories: StoryRepository) -> void:
	_stories = stories


func handle() -> Array[StoryData]:
	return _stories.stories.filter(func(story: StoryData) -> bool: return not story.notes.is_empty())
