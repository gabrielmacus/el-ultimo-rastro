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
## Cada pisada. En piso duro, `hard_step`.
@export var step: SoundType
@export var hard_step: SoundType
## Cada golpe mientras se junta, según de dónde se saca.
@export var strokes: Dictionary[ResourceSourceType, SoundType] = {}
@export var gathered: SoundType
## Cuando un peligro del entorno se suelta, y cuando le toca a alguien.
@export var hazard_starts: Dictionary[HazardType, SoundType] = {}
## Lo que se oye adentro de una ruina.
@export var ruin: RuinSounds
@export var hazard_strikes: Dictionary[HazardType, SoundType] = {}
## La piedra que rodaba, al frenarse.
@export var rock_stops: SoundType
## El latido, cuando la infección se hace sentir. Y cuando afloja.
@export var mark_beats: SoundType
@export var mark_eases: SoundType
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
## Lo que hace el explorador con la carta, según su animación. Si depende de lo que tiene en la mano, como "shoot_net".
@export var card_acts: Dictionary[StringName, SoundType] = {}
## Cuando pega con algo que ya no tiene filo, en lugar de lo suyo: un golpe sordo.
@export var blunt: SoundType
## Cómo suena cada uno cuando ataca, según su ficha. Quien no está no suena: nadie usa la voz de otro.
@export var voices: Dictionary[AnimalType, SoundType] = {}
## Con qué pega cada uno, según su ficha: garras, una lanza. Un rugido o un grito no lo usa.
@export var weapons: Dictionary[AnimalType, SoundType] = {}
@export var hurt: SoundType
## Un golpe que se frenó entero.
@export var blocked: SoundType
## Cómo se queja cada uno al recibir un golpe. Suena junto con el golpe.
@export var groans: Dictionary[AnimalType, SoundType] = {}
@export var endings: Dictionary[EncounterResult.Kind, SoundType] = {}


## Lo que suena cuando la pelea muestra un evento, sabiendo quién es cada uno. null = nada.
func in_battle(event: GameEvent, fighters: Dictionary[int, AnimalType] = {}) -> SoundType:
	if event is CardPlayedEvent:
		var played: CardPlayedEvent = event
		if played.was_worn and played.card.type.damage > 0:
			return blunt
		var act := played.card.type.act(played.is_counter)
		return card_acts.get(StringName("%s_%s" % [act, played.card.type.held]), card_acts.get(act))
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


## Lo que suena justo al llegar el golpe, además de la voz o del arma del explorador: con qué pega el otro, y el cuerpo que lo
## recibe o lo que lo frena.
func blow_in(event: GameEvent, fighters: Dictionary[int, AnimalType]) -> Array[SoundType]:
	var found: Array[SoundType] = []
	if wounds(event):
		found.append(hurt)
	var acted := event as AnimalActedEvent
	if acted == null or acted.lost_move or acted.move.damage == 0:
		return found
	if acted.move.gesture != Gesture.Kind.ROAR:
		found.append(weapons.get(fighters.get(acted.animal_id)))
	if acted.damage == 0:
		found.append(blocked)
	return found


## Si esta jugada lastima a uno. El daño se cuenta después, a veces varios segundos: el golpe suena ahora.
func wounds(event: GameEvent) -> bool:
	if event is CardPlayedEvent:
		var played: CardPlayedEvent = event
		var type := played.card.type
		return played.target_id != 0 and type.damage + (type.counter_damage if played.is_counter else 0) > 0
	var acted := event as AnimalActedEvent
	return acted != null and not acted.lost_move and acted.damage > 0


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
	if wounds(event):
		return groans.get(fighters.get(target_of(event)))
	var hit := event as ActorHurtEvent
	return null if hit == null or hit.is_poison else groans.get(fighters.get(hit.actor_id))


## A quién va dirigida una jugada. 0 = al explorador, o a nadie en particular.
func target_of(event: GameEvent) -> int:
	return (event as CardPlayedEvent).target_id if event is CardPlayedEvent else (event as AnimalActedEvent).target_id
