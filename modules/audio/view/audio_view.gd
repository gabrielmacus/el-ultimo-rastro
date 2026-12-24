class_name AudioView
extends Node
## Le pone sonido a lo que pasa. Nadie más sabe que hay sonido: escucha los eventos y los avisos de las pantallas, y
## busca en la ficha general qué suena.

const EFFECTS := &"Effects"
const NIGHTFALL := 5.0   # segundos que tarda la música en pasar del día a la noche
const CUT := 0.25   # segundos en que la música y el ambiente del mapa dejan lugar a la pelea
const HEARS_FROM := 14.0   # metros: lo que pasa más lejos no se oye
const CALL_REST := 30.0   # segundos hasta que un grupo pueda repetir el mismo grito
const HEARD_WHOLE := 2.0   # metros: más lejos, el grito se oye más bajo
const FADES := 1.5   # decibeles menos por cada metro de más
const VOICES := 4   # cuántas veces puede sonar lo mismo a la vez
const COLLAPSE_EVERY := 2.4   # segundos entre un temblor y otro mientras una ruina se cae

@export var sounds: SoundSet
## De quién se oyen los pasos.
@export var walker: WalkerSprite
@export var gathering: GatheringView
@export var encounters: EncountersView

var _players: Dictionary[SoundType, AudioStreamPlayer] = {}
var _is_fighting := false
var _fighters: Dictionary[int, AnimalType] = {}   # quién es cada uno en esta pelea
var _call_rests: Dictionary[SoundType, float] = {}   # segundos que faltan para que cada grito se pueda repetir
var _next_calls: Dictionary[AnimalType, ExplorerNoticedEvent] = {}   # lo que cada grupo grita cuando termine el anterior
var _struck := -1   # a quién ya le sonó el golpe, hasta que se cuente su daño. 0 = al explorador
var _day := 0   # el último que se vio; 0 = recién empieza

@onready var _music: BackgroundSound = $Music
@onready var _ambience: BackgroundSound = $Ambience


func _ready() -> void:
	_music.change_to(_theme_at(DayModule.get_day.handle().phase()))
	if walker != null:
		walker.stepped.connect(_on_stepped)
	if gathering != null:
		gathering.struck.connect(func(type: ResourceSourceType) -> void: play(sounds.strokes.get(type)))
	if encounters != null:
		encounters.battle_opened.connect(_on_battle_opened)
		encounters.clashes.attacked.connect(_on_attacked)
		encounters.clashes.landed.connect(_on_landed)
	EventBus.subscribe(ResourceGatheredEvent, _on_gathered)
	EventBus.subscribe(RockSetOffEvent, _on_rock_set_off)
	EventBus.subscribe(RockStoppedEvent, _on_rock_stopped)
	EventBus.subscribe(ActorStruckEvent, _on_struck)
	EventBus.subscribe(TreasureTakenEvent, _on_treasure_taken)
	EventBus.subscribe(RuinChangedEvent, _on_ruin_changed)
	EventBus.subscribe(ChamberClosedEvent, _on_chamber_closed)
	EventBus.subscribe(RuinCollapsingEvent, _on_ruin_collapsing)
	EventBus.subscribe(MechanismUsedEvent, _on_mechanism_used)
	EventBus.subscribe(ChamberFreedEvent, _on_chamber_freed)
	EventBus.subscribe(BelongingsFoundEvent, _on_belongings_found)
	EventBus.subscribe(AnimalLurkedEvent, _on_lurked)
	EventBus.subscribe(AnimalPouncedEvent, _on_pounced)
	EventBus.subscribe(AnimalGreetedEvent, _on_greeted)
	EventBus.subscribe(AnimalWokeEvent, _on_woke)
	EventBus.subscribe(ExplorerNoticedEvent, _on_noticed)


func _exit_tree() -> void:
	EventBus.unsubscribe(ResourceGatheredEvent, _on_gathered)
	EventBus.unsubscribe(RockSetOffEvent, _on_rock_set_off)
	EventBus.unsubscribe(RockStoppedEvent, _on_rock_stopped)
	EventBus.unsubscribe(ActorStruckEvent, _on_struck)
	EventBus.unsubscribe(TreasureTakenEvent, _on_treasure_taken)
	EventBus.unsubscribe(RuinChangedEvent, _on_ruin_changed)
	EventBus.unsubscribe(ChamberClosedEvent, _on_chamber_closed)
	EventBus.unsubscribe(RuinCollapsingEvent, _on_ruin_collapsing)
	EventBus.unsubscribe(MechanismUsedEvent, _on_mechanism_used)
	EventBus.unsubscribe(ChamberFreedEvent, _on_chamber_freed)
	EventBus.unsubscribe(BelongingsFoundEvent, _on_belongings_found)
	EventBus.unsubscribe(AnimalLurkedEvent, _on_lurked)
	EventBus.unsubscribe(AnimalPouncedEvent, _on_pounced)
	EventBus.unsubscribe(AnimalGreetedEvent, _on_greeted)
	EventBus.unsubscribe(AnimalWokeEvent, _on_woke)
	EventBus.unsubscribe(ExplorerNoticedEvent, _on_noticed)


# El día se consulta, como hace la luz: si se pierde una pelea ya amaneció, pero recién se oye al volver al mapa
func _process(delta: float) -> void:
	for call in _call_rests:
		_call_rests[call] -= delta
	if _is_fighting:
		return
	for type: AnimalType in _next_calls.keys():
		if not _is_calling(type):
			var next := _next_calls[type]
			_next_calls.erase(type)
			_on_noticed(next)
	var day := DayModule.get_day.handle()
	_music.change_to(_theme_at(day.phase()), NIGHTFALL)
	var is_below := walker != null and RuinsModule.find_ruin.at(IsoProjection.to_world(walker.global_position)) != null
	_ambience.change_to(null if is_below else sounds.ambience.get(day.phase()))
	if _day != 0 and day.number() != _day:
		play(sounds.dawn)
	_day = day.number()


func _theme_at(phase: DayPhase.Kind) -> SoundType:
	return sounds.exploring.get(phase)


## Un efecto, encima de lo que ya suena. Sin ficha o sin archivos, nada.
func play(sound: SoundType, quieter := 0.0, from := 0.0) -> void:
	if sound == null or sound.ready_files().is_empty():
		return
	if not _players.has(sound):
		_players[sound] = _player_for(sound)
	_players[sound].volume_db = sound.volume - quieter
	_players[sound].play(from)


## Para que su golpe caiga justo cuando se ve, dentro de esos segundos. Si no hay tiempo, empieza más adelante en el archivo.
func play_toward(sound: SoundType, hits_in: float) -> void:
	if sound != null:
		_play_in(sound, sound.wait_for(hits_in), sound.skip_for(hits_in))


## La voz se adelanta al golpe, pero nunca se corta: si no hay tiempo, empieza ya.
func _call_toward(voice: SoundType, hits_in: float) -> void:
	if voice != null:
		_play_in(voice, voice.wait_for(hits_in), 0)


func _play_in(sound: SoundType, seconds: float, from: float) -> void:
	if seconds > 0:
		await get_tree().create_timer(seconds).timeout
	if is_inside_tree():
		play(sound, 0, from)


func _player_for(sound: SoundType) -> AudioStreamPlayer:
	var versions := AudioStreamRandomizer.new()
	versions.random_pitch_semitones = sound.pitch_change
	for file in sound.ready_files():
		versions.add_stream(-1, file)
	var player := AudioStreamPlayer.new()
	player.stream = versions
	player.volume_db = sound.volume
	player.bus = EFFECTS
	player.max_polyphony = VOICES
	add_child(player)
	return player


func _on_gathered(_event: ResourceGatheredEvent) -> void:
	play(sounds.gathered)


# Lo que pasa en el mapa se oye si es cerca de quien camina
func _play_at(sound: SoundType, place: Vector2) -> void:
	if walker == null or IsoProjection.to_world(walker.global_position).distance_to(place) <= HEARS_FROM:
		play(sound)


func _on_rock_set_off(event: RockSetOffEvent) -> void:
	_play_at(sounds.hazard_starts.get(event.hazard.type), event.hazard.position)


func _on_rock_stopped(event: RockStoppedEvent) -> void:
	_play_at(sounds.rock_stops, event.position)


func _on_struck(event: ActorStruckEvent) -> void:
	_play_at(sounds.hazard_strikes.get(event.hazard.type), event.hazard.position)


func _on_treasure_taken(event: TreasureTakenEvent) -> void:
	play(sounds.gathered)
	_play_at(sounds.ruin_stirs, event.treasure.position)


func _on_ruin_changed(_event: RuinChangedEvent) -> void:
	play(sounds.rock_stops)


## Retumba una y otra vez hasta que el explorador sale.
func _on_ruin_collapsing(event: RuinCollapsingEvent) -> void:
	while is_inside_tree() and event.ruin.collapse != null:
		play(sounds.hazard_starts.get(event.ruin.type.ceiling))
		await get_tree().create_timer(COLLAPSE_EVERY, false).timeout


func _on_chamber_closed(event: ChamberClosedEvent) -> void:
	play(sounds.hazard_starts.get(event.ruin.type.walls))


func _on_mechanism_used(_event: MechanismUsedEvent) -> void:
	play(sounds.ruin_stirs)


func _on_chamber_freed(_event: ChamberFreedEvent) -> void:
	play(sounds.rock_stops)


func _on_belongings_found(_event: BelongingsFoundEvent) -> void:
	play(sounds.gathered)


func _on_lurked(event: AnimalLurkedEvent) -> void:
	_play_at(sounds.lurking, event.position)


func _on_pounced(event: AnimalPouncedEvent) -> void:
	_play_at(sounds.voices.get(event.type), event.position)


func _on_woke(event: AnimalWokeEvent) -> void:
	_play_at(sounds.wakings.get(event.type), event.position)


func _on_greeted(event: AnimalGreetedEvent) -> void:
	play(sounds.greetings.get(event.type))


# De un grupo grita uno solo a la vez, y no repite enseguida
func _on_noticed(event: ExplorerNoticedEvent) -> void:
	var call := sounds.call_in(event)
	if call == null or _is_fighting or _call_rests.get(call, 0.0) > 0:
		return
	if _is_calling(event.type):
		_next_calls[event.type] = event
		return
	_call_rests[call] = CALL_REST
	play(call, maxf(0, event.distance - HEARD_WHOLE) * FADES)


func _is_calling(type: AnimalType) -> bool:
	for call: SoundType in [sounds.alarms.get(type), sounds.warnings.get(type), sounds.charges.get(type)]:
		if _players.has(call) and _players[call].playing:
			return true
	return false


func _on_stepped() -> void:
	var is_hard := SteppedFloor.kind_at(get_tree(), walker.global_position) == FloorKind.Kind.HARD
	play(sounds.hard_step if is_hard and sounds.hard_step != null else sounds.step)


func _on_attacked(type: AnimalType, hits_in: float) -> void:
	_call_toward(sounds.voices.get(type), hits_in)
	play_toward(sounds.weapons.get(type), hits_in)


func _on_landed(on: AnimalType) -> void:
	play(sounds.hurt)
	play(sounds.groans.get(on))


func _on_battle_opened(battle: BattleView) -> void:
	_is_fighting = true
	_next_calls.clear()
	_fighters = _who_fights()
	play(sounds.encounter)
	_music.change_to(sounds.fighting, CUT)
	_ambience.change_to(null, CUT)
	battle.card_thrown.connect(func() -> void: play(sounds.card))
	battle.shown.connect(_on_shown)
	battle.closed.connect(_on_battle_closed)


func _on_shown(event: GameEvent, hits_in: float) -> void:
	if event is EncounterEndedEvent:
		_music.change_to(null)
	var hurt := event as ActorHurtEvent
	if hurt != null and not hurt.is_poison and _struck == (hurt.actor_id if _fighters.has(hurt.actor_id) else 0):
		_struck = -1
		return
	if event is CardPlayedEvent or event is AnimalActedEvent:
		_struck = sounds.target_of(event) if sounds.wounds(event) else -1
	if event is AnimalActedEvent:
		_call_toward(sounds.in_battle(event, _fighters), hits_in)
	else:
		play_toward(sounds.in_battle(event, _fighters), hits_in)
	for blow in sounds.blow_in(event, _fighters):
		play_toward(blow, hits_in)
	play_toward(sounds.groan_in(event, _fighters), hits_in)


func _on_battle_closed() -> void:
	_is_fighting = false
	_music.change_to(_theme_at(DayModule.get_day.handle().phase()))


# Se anota al empezar: cuando algo se ve, las reglas ya pueden haber sacado de la mesa a quien lo hizo
func _who_fights() -> Dictionary[int, AnimalType]:
	var found: Dictionary[int, AnimalType] = {}
	var encounter := EncountersModule.get_encounter.handle()
	if encounter == null:
		return found
	for foe in encounter.foes:
		found[foe.id] = foe.type
	if encounter.ally != null:
		found[encounter.ally.id] = encounter.ally.type
	return found
