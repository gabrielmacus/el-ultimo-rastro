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
## Cuando un peligro del entorno se suelta, y cuando le toca a alguien.
@export var hazard_starts: Dictionary[HazardType, SoundType] = {}
## Una ruina que se mueve: sacaron algo, o se derrumbó un paso.
@export var ruin_stirs: SoundType
@export var hazard_strikes: Dictionary[HazardType, SoundType] = {}
## La piedra que rodaba, al frenarse.
@export var rock_stops: SoundType
## Uno que se mete en el pasto a acechar.
@export var lurking: SoundType
## Cómo se oye al que dormía y se levanta.
@export var wakings: Dictionary[AnimalType, SoundType] = {}
## Cómo saluda cada uno cuando se arrima, según su ficha.
@export var greetings: Dictionary[AnimalType, SoundType] = {}
## Qué grita cada uno, si no confía en el explorador, al verlo.
@export var alarms: Dictionary[AnimalType, SoundType] = {}
## Cuando duda de él y se le arrima demasiado.
@export var warnings: Dictionary[AnimalType, SoundType] = {}
## Cuando empieza a perseguirlo.
@export var charges: Dictionary[AnimalType, SoundType] = {}
@export_group("Pelea")
@export var encounter: SoundType
@export var card: SoundType
## Lo que hace el explorador con la carta, según su animación.
@export var card_acts: Dictionary[StringName, SoundType] = {}
## Cómo suena cada uno cuando ataca, según su ficha. Quien no está no suena: nadie usa la voz de otro.
@export var voices: Dictionary[AnimalType, SoundType] = {}
@export var hurt: SoundType
## Cómo se queja cada uno al recibir un golpe. Suena junto con el golpe.
@export var groans: Dictionary[AnimalType, SoundType] = {}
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


## Lo que grita el que se fijó en el explorador. null = nada.
func call_in(event: ExplorerNoticedEvent) -> SoundType:
	match event.why:
		ExplorerNoticedEvent.Why.TOO_CLOSE:
			return warnings.get(event.type)
		ExplorerNoticedEvent.Why.CHASED:
			return charges.get(event.type)
	return alarms.get(event.type)


## El quejido del que recibe el golpe. Quien no tiene uno propio, o al que lastima el veneno, no se queja.
func groan_in(event: GameEvent, fighters: Dictionary[int, AnimalType]) -> SoundType:
	var hit := event as ActorHurtEvent
	return null if hit == null or hit.is_poison else groans.get(fighters.get(hit.actor_id))
