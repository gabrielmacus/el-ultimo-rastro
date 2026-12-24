class_name AdoptTribesmanHandler
extends RefCounted
## Alguien de una tribu anda por el mapa: desde ahora se mueve con las mismas reglas que todos.

var _animals: AnimalRepository


func _init(animals: AnimalRepository) -> void:
	_animals = animals


func handle(event: TribesmanAppearedEvent) -> void:
	var man := AnimalData.new(event.tribe.fighter)
	man.is_person = true
	man.welcome = _feeling(event.attitude)
	man.has_home = event.is_resident
	man.home = event.home
	man.is_posted = event.is_posted
	_animals.add(event.id, man)


func change_welcome(event: WelcomeChangedEvent) -> void:
	for id in event.people:
		_animals.get_animal(id).welcome = _feeling(event.attitude)


func _feeling(attitude: Attitude.Kind) -> Feeling.Kind:
	match attitude:
		Attitude.Kind.FRIENDLY, Attitude.Kind.KIN:
			return Feeling.Kind.GREETS
		Attitude.Kind.HOSTILE:
			return Feeling.Kind.GUARDS
	return Feeling.Kind.IGNORES
