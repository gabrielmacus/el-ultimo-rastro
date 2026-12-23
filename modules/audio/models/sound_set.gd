class_name SoundSet
extends Resource
## Ficha general: qué suena en cada momento. Lo que falta, o no está en una lista, no suena.

@export_group("Música")
@export var exploring: Dictionary[DayPhase.Kind, SoundType] = {}
@export var fighting: SoundType
@export_group("Mapa")
## Lo que se oye de fondo según la parte del día.
@export var ambience: Dictionary[DayPhase.Kind, SoundType] = {}
@export var dawn: SoundType
@export var step: SoundType
## Cada golpe mientras se junta, según de dónde se saca.
@export var strokes: Dictionary[ResourceSourceType, SoundType] = {}
@export var gathered: SoundType
@export_group("Pelea")
@export var encounter: SoundType
@export var card: SoundType
## Lo que hace el explorador con la carta, según su animación.
@export var card_acts: Dictionary[StringName, SoundType] = {}
## Cómo suena cada uno cuando ataca, según su ficha. Quien no está no suena: nadie usa la voz de otro.
@export var voices: Dictionary[AnimalType, SoundType] = {}
@export var hurt: SoundType
@export var endings: Dictionary[EncounterResult.Kind, SoundType] = {}


## Lo que suena cuando la pelea muestra un evento, sabiendo quién es cada uno. null = nada.
func in_battle(event: GameEvent, fighters: Dictionary[int, AnimalType] = {}) -> SoundType:
	if event is CardPlayedEvent:
		var played: CardPlayedEvent = event
		return card_acts.get(played.card.type.act(played.is_counter))
	if event is AnimalActedEvent:
		var acted: AnimalActedEvent = event
		return null if acted.lost_move else voices.get(fighters.get(acted.animal_id))
	if event is ActorHurtEvent:
		var hit: ActorHurtEvent = event
		return null if hit.is_poison else hurt
	if event is EncounterEndedEvent:
		var ended: EncounterEndedEvent = event
		return endings.get(ended.result)
	return null
