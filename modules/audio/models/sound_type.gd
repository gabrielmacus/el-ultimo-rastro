class_name SoundType
extends Resource
## Ficha de un sonido. Sin archivos queda mudo.

## Distintas versiones de lo mismo: suena una al azar, sin repetir la anterior.
@export var files: Array[AudioStream] = []
## Cuánto más fuerte o más bajo que el archivo, en decibeles.
@export_range(-40, 12, 0.5) var volume := 0.0
## Cuánto puede subir o bajar el tono cada vez, en semitonos. Para música y ambiente, 0.
@export_range(0, 6, 0.1) var pitch_change := 0.0
## A los cuántos segundos del archivo cae el golpe: lo de antes es el aire que corta el arma. En una voz, cuánto se adelanta al golpe.
@export_range(0, 3, 0.001) var hits_at := 0.0
## Si es música con introducción: desde qué segundo se repite. 0 = entera.
@export_range(0, 60, 0.001) var loop_from := 0.0


## Cuántos segundos hay que esperar para que su golpe caiga dentro de esos.
func wait_for(hits_in: float) -> float:
	return maxf(hits_in - hits_at, 0)


## Si el golpe cae antes de lo que tarda el archivo, cuánto hay que saltearse.
func skip_for(hits_in: float) -> float:
	return maxf(hits_at - hits_in, 0)


## Los archivos que hay de verdad.
func ready_files() -> Array[AudioStream]:
	return files.filter(func(file: AudioStream) -> bool: return file != null)


## Uno al azar que no sea el anterior, salvo que haya uno solo. null = no hay ninguno.
func file_after(previous: AudioStream) -> AudioStream:
	var options := ready_files()
	if options.size() > 1:
		options.erase(previous)
	return null if options.is_empty() else options.pick_random()
