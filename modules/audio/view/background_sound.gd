class_name BackgroundSound
extends Node
## Música o ambiente: uno a la vez, y pasa de uno a otro de a poco. Cuando un archivo está por terminar entra otro
## encima, así no queda un hueco aunque no esté hecho para repetirse.

const SILENT := -60.0   # decibeles
const LOOP_FADE := 0.3   # segundos que se encima lo que tiene introducción: ahí las dos puntas coinciden

@export var bus: StringName = &"Master"
@export var fade_seconds := 2.0

var playing: SoundType   # null = nada

var _current: AudioStreamPlayer   # null = nada
var _last: Dictionary[SoundType, AudioStream] = {}   # el último archivo de cada uno, aunque en el medio suene otra cosa


func _process(_delta: float) -> void:
	if _current == null:
		return
	var length := _current.stream.get_length()
	# Uno más corto que dos fundidos se repite recién al terminar
	var fade := LOOP_FADE if playing.loop_from > 0 else fade_seconds
	var ahead := fade if length > fade * 2 else 0.0
	var late := ahead - (length - _current.get_playback_position()) if _current.playing else ahead
	if late > 0 or not _current.playing:
		# Lo que se pasó del punto justo se adelanta, así no pierde el ritmo
		_start(fade, playing.loop_from + late if playing.loop_from > 0 else 0.0)


func _exit_tree() -> void:
	for player: AudioStreamPlayer in get_children():
		player.stop()


## Pasa a este sonido, en estos segundos (los de siempre, si no se dice). Si ya es el que suena, sigue como está.
func change_to(sound: SoundType, seconds := fade_seconds) -> void:
	if sound == playing:
		return
	playing = sound
	_start(seconds)


func _start(seconds: float, from := 0.0) -> void:
	_fade_out(_current, seconds)
	_current = null
	var file: AudioStream = null if playing == null else playing.file_after(_last.get(playing))
	if file == null:
		return
	_last[playing] = file
	_current = AudioStreamPlayer.new()
	_current.stream = file
	_current.bus = bus
	_current.volume_db = SILENT
	add_child(_current)
	_current.play(from)
	# Sube rápido y se acerca despacio: en decibeles, parejo sonaría como un hueco en el medio
	create_tween().tween_property(_current, "volume_db", playing.volume, seconds) \
		.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


func _fade_out(player: AudioStreamPlayer, seconds: float) -> void:
	if player == null:
		return
	var tween := create_tween()
	tween.tween_property(player, "volume_db", SILENT, seconds).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tween.tween_callback(player.queue_free)
