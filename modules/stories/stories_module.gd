class_name StoriesModule
extends RefCounted
## Registro del módulo: las historias, que siguen de una zona a otra. Va después de PlacesModule y JourneyModule: cada
## encuentro es un lugar donde se elige, y aparece según la zona.

static var show_people: ShowPeopleHandler
static var get_stories: GetStoriesHandler

static var _advance_story: AdvanceStoryHandler


static func register() -> void:
	var stories := StoryRepository.new()
	show_people = ShowPeopleHandler.new(stories, JourneyModule.get_zone, PlacesModule.add_place, WorldModule.find_way)
	get_stories = GetStoriesHandler.new(stories)
	_advance_story = AdvanceStoryHandler.new(stories, JourneyModule.get_zone, show_people)
	EventBus.subscribe(OptionChosenEvent, _advance_story.handle)
