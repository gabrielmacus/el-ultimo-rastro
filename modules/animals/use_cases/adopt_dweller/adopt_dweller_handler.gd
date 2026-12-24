class_name AdoptDwellerHandler
extends RefCounted
## Alguien vive adentro de una ruina: duerme, y cuando despierta se mueve con las mismas reglas que todos.

var _animals: AnimalRepository


func _init(animals: AnimalRepository) -> void:
	_animals = animals


func handle(event: DwellerAppearedEvent) -> void:
	var dweller := AnimalData.new(event.type)
	dweller.is_asleep = true
	dweller.mood = Mood.Kind.ASLEEP
	_animals.add(event.id, dweller)
	EventBus.publish(AnimalAppearedEvent.new(event.id, event.type, event.position))


func stir(event: DwellerStirredEvent) -> void:
	if not _animals.has_animal(event.id):
		return
	if event.is_awake:
		_animals.get_animal(event.id).wake()
	else:
		_animals.get_animal(event.id).is_asleep = true
