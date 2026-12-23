class_name AdvanceStoryHandler
extends RefCounted
## Lo que se eligió en un encuentro lleva la historia al paso que corresponde, o la termina.

var _stories: StoryRepository
var _get_zone: GetZoneHandler
var _show_people: ShowPeopleHandler


func _init(stories: StoryRepository, get_zone: GetZoneHandler, show_people: ShowPeopleHandler) -> void:
	_stories = stories
	_get_zone = get_zone
	_show_people = show_people


func handle(event: OptionChosenEvent) -> void:
	for story in _stories.stories:
		if story.place_id == event.place.id:
			story.go_to(event.outcome.next_step, _get_zone.handle())
			_show_people.handle()
			return
