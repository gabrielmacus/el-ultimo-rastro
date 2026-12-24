class_name RuinSound
extends Node
## Lo que se oye adentro de una ruina, y los fuegos de su entrada. Casi silencio, para que lo fuerte se sienta.

const HUSHED := -60.0        # decibeles
const RISES := 160.0         # decibeles por segundo al empezar
const FALLS := 70.0          # y al terminar
const THUDS := Vector2(14, 32)   # segundos entre un golpe lejano y otro
const PULLS := 0.35          # segundos que tarda una palanca en llegar abajo
const ROCK_FADES := 1.6      # decibeles menos por cada metro
const FIRE_FADES := 3.0
const FIRE_REACH := 7.0      # metros
const HALF_HIDDEN := 4.0     # decibeles menos de lo que se oye de fondo
const AMBIENCE := &"Ambience"

var _loops: Dictionary[SoundType, AudioStreamPlayer] = {}
var _rocks: Dictionary[int, HazardData] = {}   # las que ruedan
var _thud_in := THUDS.x

@onready var _audio: AudioView = get_parent()
@onready var _sounds := _audio.sounds.ruin


func _ready() -> void:
	EventBus.subscribe(RockSetOffEvent, _on_rock_set_off)
	EventBus.subscribe(RockStoppedEvent, _on_rock_stopped)
	EventBus.subscribe(TreasureTakenEvent, _on_treasure_taken)
	EventBus.subscribe(RuinChangedEvent, _on_ruin_changed)
	EventBus.subscribe(ChamberClosedEvent, _on_chamber_closed)
	EventBus.subscribe(ChamberFreedEvent, _on_chamber_freed)
	EventBus.subscribe(MechanismUsedEvent, _on_mechanism_used)
	EventBus.subscribe(BelongingsFoundEvent, _on_belongings_found)
	EventBus.subscribe(MapGeneratedEvent, _on_map_generated)


func _exit_tree() -> void:
	EventBus.unsubscribe(RockSetOffEvent, _on_rock_set_off)
	EventBus.unsubscribe(RockStoppedEvent, _on_rock_stopped)
	EventBus.unsubscribe(TreasureTakenEvent, _on_treasure_taken)
	EventBus.unsubscribe(RuinChangedEvent, _on_ruin_changed)
	EventBus.unsubscribe(ChamberClosedEvent, _on_chamber_closed)
	EventBus.unsubscribe(ChamberFreedEvent, _on_chamber_freed)
	EventBus.unsubscribe(MechanismUsedEvent, _on_mechanism_used)
	EventBus.unsubscribe(BelongingsFoundEvent, _on_belongings_found)
	EventBus.unsubscribe(MapGeneratedEvent, _on_map_generated)
	for player: AudioStreamPlayer in _loops.values():
		player.stop()


# En pausa todo se calla: una pelea, la mochila
func _process(delta: float) -> void:
	if _audio.walker == null:
		return
	var here := IsoProjection.to_world(_audio.walker.global_position)
	var runs := not get_tree().paused
	var ruin := RuinsModule.find_ruin.at(here)
	var chamber := ruin.chamber if ruin != null else null
	var closes := chamber != null and chamber.state == ChamberData.State.CLOSING and chamber.waits <= 0
	var falls := ruin != null and ruin.collapse != null
	_keep(_sounds.ambience, runs and ruin != null and not falls, delta, HALF_HIDDEN)
	_keep(_sounds.walls, runs and closes, delta, 0.0, chamber.hurry if closes else 1.0)
	_keep(_sounds.collapse, runs and falls, delta)
	var rock := _nearest(here, _rolling())
	_keep(_sounds.rock, runs and rock <= AudioView.HEARS_FROM, delta, rock * ROCK_FADES)
	var fire := _nearest(here, _fires())
	_keep(_sounds.fire, runs and fire <= FIRE_REACH, delta, fire * FIRE_FADES)
	if runs and ruin != null and not closes and not falls:
		_thud_in -= delta
		if _thud_in <= 0:
			_thud_in = randf_range(THUDS.x, THUDS.y)
			_audio.play(_sounds.far_thud)


# Algo que se oye mientras dura: entra y se va sin cortarse
func _keep(sound: SoundType, is_on: bool, delta: float, quieter := 0.0, pitch := 1.0) -> void:
	if sound == null or sound.ready_files().is_empty() or (not is_on and not _loops.has(sound)):
		return
	if not _loops.has(sound):
		var made := AudioStreamPlayer.new()
		made.stream = sound.ready_files()[0]
		made.volume_db = HUSHED
		made.bus = AMBIENCE if sound == _sounds.ambience else AudioView.EFFECTS
		add_child(made)
		_loops[sound] = made
	var player := _loops[sound]
	player.pitch_scale = pitch
	player.volume_db = move_toward(player.volume_db, sound.volume - quieter if is_on else HUSHED, (RISES if is_on else FALLS) * delta)
	if is_on and not player.playing:
		player.play()
	elif not is_on and player.playing and player.volume_db <= HUSHED:
		player.stop()


func _nearest(here: Vector2, places: PackedVector2Array) -> float:
	var nearest := INF
	for place in places:
		nearest = minf(nearest, here.distance_to(place))
	return nearest


func _rolling() -> PackedVector2Array:
	var places := PackedVector2Array()
	for rock: HazardData in _rocks.values():
		if rock.waits <= 0:
			places.append(rock.position)
	return places


func _fires() -> PackedVector2Array:
	var places := PackedVector2Array()
	for fire: Node2D in get_tree().get_nodes_in_group(RuinFires.GROUP):
		if fire.is_visible_in_tree():
			places.append(IsoProjection.to_world(fire.global_position))
	return places


func _on_map_generated(_event: MapGeneratedEvent) -> void:
	_rocks.clear()


func _on_rock_set_off(event: RockSetOffEvent) -> void:
	_rocks[event.hazard.id] = event.hazard


func _on_rock_stopped(event: RockStoppedEvent) -> void:
	_rocks.erase(event.hazard_id)


func _on_treasure_taken(event: TreasureTakenEvent) -> void:
	_audio.play(_audio.sounds.gathered)
	_audio.play_at(_sounds.stirs, event.treasure.position)


func _on_ruin_changed(_event: RuinChangedEvent) -> void:
	_audio.play(_audio.sounds.rock_stops)


func _on_chamber_closed(event: ChamberClosedEvent) -> void:
	_audio.play(_sounds.slab)
	_audio.play(_audio.sounds.hazard_starts.get(event.ruin.type.walls))


# Trabadas de golpe por la columna, o de vuelta a su lugar
func _on_chamber_freed(event: ChamberFreedEvent) -> void:
	_audio.play(_audio.sounds.rock_stops if event.is_jammed else _sounds.slab)


func _on_mechanism_used(event: MechanismUsedEvent) -> void:
	if event.mechanism.is_column():
		_audio.play_toward(_sounds.column, ChamberView.FALLS_IN)
	else:
		_audio.play_toward(_sounds.lever, PULLS)


func _on_belongings_found(_event: BelongingsFoundEvent) -> void:
	_audio.play(_audio.sounds.gathered)
